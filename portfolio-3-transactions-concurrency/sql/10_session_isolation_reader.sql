-- Session 1 (READER) for the isolation-level demo.  Variables: iso, rid
SET search_path TO result_portal, public;
\echo [S1] BEGIN ISOLATION LEVEL :iso
BEGIN ISOLATION LEVEL :iso;
SELECT exam_score AS "[S1] first read of exam_score" FROM grade WHERE registration_id = :rid;
SELECT pg_sleep(4);
SELECT exam_score AS "[S1] second read of exam_score (same transaction)" FROM grade WHERE registration_id = :rid;
COMMIT;
