-- =====================================================================
-- MIT 8103 | Portfolio 5 | 02_replication_checks.sql
-- Run it against BOTH servers; each part runs only where it makes sense.
-- Docker: primary = localhost:5440, replica = localhost:5441 (password portal_pw)
--   psql -h localhost -p 5440 -U postgres -d portal -f 02_replication_checks.sql   (PRIMARY: parts A, B)
--   psql -h localhost -p 5441 -U postgres -d portal -f 02_replication_checks.sql   (REPLICA: parts C, D)
-- =====================================================================
\pset pager off
SELECT pg_is_in_recovery() AS is_replica \gset
SELECT CASE WHEN :'is_replica' = 't' THEN 'REPLICA (read-only standby)' ELSE 'PRIMARY (read-write)' END AS this_server;

\if :is_replica
\echo
\echo '== C. (REPLICA) latest marker rows received from the primary, and replay delay'
SELECT * FROM result_portal.replication_marker ORDER BY id DESC LIMIT 3;
SELECT pg_last_wal_replay_lsn() AS replayed_up_to,
       now() - pg_last_xact_replay_timestamp() AS approx_replay_delay;   -- grows when the primary is idle; that is normal

\echo
\echo '== D. (REPLICA) writes are refused: a standby is read-only (an ERROR below is the expected result)'
\set ON_ERROR_STOP off
INSERT INTO result_portal.replication_marker(note) VALUES ('attempt on replica');
\else
\echo
\echo '== A. (PRIMARY) connected standbys, streaming state and replication lag in bytes'
SELECT application_name, client_addr, state, sync_state,
       pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS replay_lag_bytes
  FROM pg_stat_replication;

\echo
\echo '== B. (PRIMARY) write a marker row, then run this file on the replica to see it arrive'
CREATE TABLE IF NOT EXISTS result_portal.replication_marker (id SERIAL PRIMARY KEY, note TEXT, written_at TIMESTAMPTZ DEFAULT now());
INSERT INTO result_portal.replication_marker(note) VALUES ('written on primary') RETURNING id, note, written_at;
\endif
