-- Sessions for the LAST-SEAT demo.  Variables: stu, off, proc ("naive" or "safe"), who
SET search_path TO result_portal, public;
\set ON_ERROR_STOP off
BEGIN;
\if :{?naive}
CALL sp_register_course_naive(:stu, :off, 3);
\else
CALL sp_register_course(:stu, :off);
SELECT pg_sleep(3);
\endif
COMMIT;
\echo [:who] finished
