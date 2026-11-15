-- Sessions for the LOST UPDATE demo.  Variables: rid, bump, lock (empty or "FOR UPDATE"), who
-- Pattern used by many applications: read the value, compute in the app, write it back.
SET search_path TO result_portal, public;
BEGIN;
SELECT exam_score AS v FROM grade WHERE registration_id = :rid :lock \gset
\echo [:who] read exam_score = :v  (will add :bump)
SELECT pg_sleep(3);
UPDATE grade SET exam_score = :v + :bump WHERE registration_id = :rid;
COMMIT;
\echo [:who] committed exam_score = :v + :bump
