-- Session 2 (WRITER) for the isolation-level demo.  Variable: rid
SET search_path TO result_portal, public;
\echo [S2] updating the score and committing while S1 is still open
UPDATE grade SET exam_score = exam_score + 1 WHERE registration_id = :rid;
