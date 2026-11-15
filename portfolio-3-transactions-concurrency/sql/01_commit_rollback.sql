-- =====================================================================
-- MIT 8103 | Portfolio 3 | 01_commit_rollback.sql
-- Atomicity, consistency and durability in a single session.
-- Run:  psql -d portal -f 01_commit_rollback.sql > ../results/01_commit_rollback.txt
-- (ON_ERROR_STOP is OFF so the script can show errors and carry on.)
-- =====================================================================
SET search_path TO result_portal, public;
\set ON_ERROR_STOP off
\pset pager off
\echo '=== Using student 1 and the demo offerings from 00_setup.sql'
SELECT id AS offering_a FROM p3_ctx WHERE name = 'offering_a' \gset
SELECT id AS offering_b FROM p3_ctx WHERE name = 'offering_b' \gset

\echo
\echo '--- TEST 1: COMMIT - two registrations succeed together and become permanent'
BEGIN;
CALL sp_register_course(1, :offering_a);
CALL sp_register_course(1, :offering_b);
SELECT COUNT(*) AS registrations_inside_txn FROM registration WHERE student_id = 1 AND offering_id IN (:offering_a, :offering_b);
COMMIT;
SELECT COUNT(*) AS registrations_after_commit FROM registration WHERE student_id = 1 AND offering_id IN (:offering_a, :offering_b);

\echo
\echo '--- TEST 2: ROLLBACK - student changes mind, nothing is kept (student 2)'
BEGIN;
CALL sp_register_course(2, :offering_a);
SELECT COUNT(*) AS visible_inside_txn FROM registration WHERE student_id = 2 AND offering_id = :offering_a;
ROLLBACK;
SELECT COUNT(*) AS after_rollback FROM registration WHERE student_id = 2 AND offering_id = :offering_a;

\echo
\echo '--- TEST 3: ATOMICITY - second step fails (duplicate), so the whole transaction is rolled back (student 3)'
BEGIN;
CALL sp_register_course(3, :offering_a);            -- succeeds
CALL sp_register_course(3, :offering_a);            -- fails: already registered -> transaction aborted
COMMIT;                                             -- PostgreSQL turns this into a ROLLBACK
SELECT COUNT(*) AS student3_registrations_kept FROM registration WHERE student_id = 3 AND offering_id = :offering_a;

\echo
\echo '--- TEST 4: SAVEPOINT - undo only the failed step, keep the earlier work (student 4)'
BEGIN;
CALL sp_register_course(4, :offering_a);
SAVEPOINT before_second;
CALL sp_register_course(4, :offering_a);            -- fails
ROLLBACK TO SAVEPOINT before_second;                -- transaction is usable again
CALL sp_register_course(4, :offering_b);            -- different course succeeds
COMMIT;
SELECT o.offering_id, r.status FROM registration r JOIN course_offering o USING (offering_id)
 WHERE r.student_id = 4 AND o.offering_id IN (:offering_a, :offering_b) ORDER BY 1;

\echo
\echo '--- TEST 5: CONSISTENCY - a grade batch with one invalid score is rejected as a whole'
SELECT g.registration_id AS rid1 FROM grade g WHERE g.exam_score <= 50 ORDER BY g.registration_id LIMIT 1 \gset
SELECT g.registration_id AS rid2 FROM grade g WHERE g.exam_score <= 50 AND g.registration_id > :rid1 ORDER BY g.registration_id LIMIT 1 \gset
SELECT registration_id, exam_score AS exam_before FROM grade WHERE registration_id IN (:rid1, :rid2) ORDER BY 1;
BEGIN;
UPDATE grade SET exam_score = exam_score + 5  WHERE registration_id = :rid1;   -- valid
UPDATE grade SET exam_score = 80              WHERE registration_id = :rid2;   -- violates CHECK (0..70)
ROLLBACK;
SELECT registration_id, exam_score AS exam_after_rollback FROM grade WHERE registration_id IN (:rid1, :rid2) ORDER BY 1;

\echo
\echo '--- TEST 6: audit trail - committed grade change is logged, rolled-back change is not'
SELECT COUNT(*) AS audit_rows_before FROM grade_audit WHERE registration_id = :rid1 \gset
BEGIN; UPDATE grade SET exam_score = exam_score + 1 WHERE registration_id = :rid1; ROLLBACK;
SELECT COUNT(*) - :audit_rows_before AS new_audit_rows_after_rollback FROM grade_audit WHERE registration_id = :rid1;
BEGIN; UPDATE grade SET exam_score = exam_score + 1 WHERE registration_id = :rid1; COMMIT;
SELECT COUNT(*) - :audit_rows_before AS new_audit_rows_after_commit FROM grade_audit WHERE registration_id = :rid1;
UPDATE grade SET exam_score = exam_score - 1 WHERE registration_id = :rid1;   -- restore the score
