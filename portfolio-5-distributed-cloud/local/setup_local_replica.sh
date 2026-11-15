#!/usr/bin/env bash
# Builds a streaming-replication replica of your LOCAL PostgreSQL primary, with no Docker.
# Works on Linux, macOS, and Windows Git Bash (put PostgreSQL's bin folder on PATH first).
#
#   export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=<your postgres password>
#   bash local/setup_local_replica.sh
#
# Optional overrides: REPLICA_PORT (default 5433), REPLICA_DIR (default ~/portal_replica),
#                     REPL_PASSWORD (default repl_demo_pw; demo only)
set -euo pipefail
PRIMARY_HOST="${PGHOST:-localhost}"; PRIMARY_PORT="${PGPORT:-5432}"
REPLICA_PORT="${REPLICA_PORT:-5433}"
REPLICA_DIR="${REPLICA_DIR:-$HOME/portal_replica}"
REPL_PASSWORD="${REPL_PASSWORD:-repl_demo_pw}"

command -v pg_basebackup >/dev/null || { echo "pg_basebackup not found: add PostgreSQL's bin folder to PATH"; exit 1; }
[ -e "$REPLICA_DIR" ] && { echo "$REPLICA_DIR already exists. Stop that replica and delete the folder to rebuild."; exit 1; }

echo ">> 1/4 creating replication role on the primary"
psql -X -q -d postgres -v ON_ERROR_STOP=1 <<SQL
DO \$\$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'replicator') THEN
    CREATE ROLE replicator WITH REPLICATION LOGIN PASSWORD '$REPL_PASSWORD';
  END IF;
END \$\$;
SQL

echo ">> 2/4 taking a base backup (fast checkpoint)"
PGPASSWORD="$REPL_PASSWORD" pg_basebackup -h "$PRIMARY_HOST" -p "$PRIMARY_PORT" -U replicator \
    -D "$REPLICA_DIR" -X stream -c fast -P

echo ">> 3/4 configuring the replica as a hot standby on port $REPLICA_PORT"
touch "$REPLICA_DIR/standby.signal"
cat >> "$REPLICA_DIR/postgresql.auto.conf" <<CONF
port = $REPLICA_PORT
hot_standby = on
primary_conninfo = 'host=$PRIMARY_HOST port=$PRIMARY_PORT user=replicator password=$REPL_PASSWORD application_name=replica1'
CONF
chmod 700 "$REPLICA_DIR" 2>/dev/null || true

echo ">> 4/4 starting the replica"
pg_ctl -D "$REPLICA_DIR" -l "$REPLICA_DIR/replica.log" -w start
echo
echo "Replica running on port $REPLICA_PORT. Check it:"
echo "  psql -h localhost -p $REPLICA_PORT -U postgres -d portal -c 'select pg_is_in_recovery()'    -- expect t"
echo "Stop it later with:  pg_ctl -D \"$REPLICA_DIR\" stop"
