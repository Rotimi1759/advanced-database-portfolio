-- =====================================================================
-- MIT 8103 | Portfolio 5 | 03_failover_promote.sql
-- Manual FAILOVER: promote the replica to be the new primary.
-- Simulate a primary failure first:   docker compose stop primary
-- Then run this against the REPLICA (localhost:5441):
--   psql -h localhost -p 5441 -U postgres -d portal -f 03_failover_promote.sql
-- =====================================================================
SELECT pg_is_in_recovery() AS still_replica_before;
SELECT pg_promote(wait => true, wait_seconds => 30) AS promoted;
SELECT pg_is_in_recovery() AS still_replica_after;      -- expect false
INSERT INTO result_portal.replication_marker(note) VALUES ('written on the promoted server') RETURNING id, note;
-- In production a tool (Patroni, repmgr, or the managed cloud service) automates this and repoints applications.
-- The old primary must NOT be restarted as-is: it would diverge (split brain). Rebuild it as a new replica.
