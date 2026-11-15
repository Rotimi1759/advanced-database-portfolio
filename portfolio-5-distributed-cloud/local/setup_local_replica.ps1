# Builds a streaming-replication replica of your LOCAL PostgreSQL primary on Windows (no Docker).
# Run in PowerShell. Edit $PgBin to match your installed version.
#   .\local\setup_local_replica.ps1
$PgBin        = "C:\Program Files\PostgreSQL\16\bin"
$PrimaryHost  = "localhost"
$PrimaryPort  = 5432
$ReplicaPort  = 5433
$ReplicaDir   = "C:\portal_replica"
$ReplPassword = "repl_demo_pw"          # demo only
$env:Path = "$PgBin;$env:Path"
# The postgres superuser password is read from $env:PGPASSWORD (set it before running):
#   $env:PGPASSWORD = "your-postgres-password"

if (Test-Path $ReplicaDir) { Write-Error "$ReplicaDir exists. Stop that replica and delete the folder to rebuild."; exit 1 }
$superPw = $env:PGPASSWORD

Write-Host ">> 1/4 creating replication role on the primary"
$sql = "DO `$`$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='replicator') THEN CREATE ROLE replicator WITH REPLICATION LOGIN PASSWORD '$ReplPassword'; END IF; END `$`$;"
psql -X -q -h $PrimaryHost -p $PrimaryPort -U postgres -d postgres -v ON_ERROR_STOP=1 -c $sql
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host ">> 2/4 taking a base backup (fast checkpoint)"
$env:PGPASSWORD = $ReplPassword
pg_basebackup -h $PrimaryHost -p $PrimaryPort -U replicator -D $ReplicaDir -X stream -c fast -P
if ($LASTEXITCODE -ne 0) { exit 1 }
$env:PGPASSWORD = $superPw

Write-Host ">> 3/4 configuring the replica as a hot standby on port $ReplicaPort"
New-Item -ItemType File -Path "$ReplicaDir\standby.signal" | Out-Null
$conf = @"
port = $ReplicaPort
hot_standby = on
primary_conninfo = 'host=$PrimaryHost port=$PrimaryPort user=replicator password=$ReplPassword application_name=replica1'
"@
Add-Content -Path "$ReplicaDir\postgresql.auto.conf" -Value $conf

Write-Host ">> 4/4 starting the replica"
pg_ctl -D $ReplicaDir -l "$ReplicaDir\replica.log" -w start
Write-Host "Replica running on port $ReplicaPort. Check:  psql -h localhost -p $ReplicaPort -U postgres -d portal -c 'select pg_is_in_recovery()'"
Write-Host "Stop it later with:  pg_ctl -D $ReplicaDir stop"
