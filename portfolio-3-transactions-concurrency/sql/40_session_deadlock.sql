-- Sessions for the DEADLOCK demo.  Variables: first, second, who
SET search_path TO result_portal, public;
\set ON_ERROR_STOP off
BEGIN;
UPDATE grade SET entered_at = now() WHERE registration_id = :first;
\echo [:who] locked row :first, now asking for row :second
SELECT pg_sleep(2);
UPDATE grade SET entered_at = now() WHERE registration_id = :second;
COMMIT;
\echo [:who] script ended (an ERROR above means PostgreSQL chose this session as the deadlock victim)
