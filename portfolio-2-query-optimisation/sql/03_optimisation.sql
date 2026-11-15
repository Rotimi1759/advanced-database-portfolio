-- =====================================================================
-- MIT 8103 | Portfolio 2 | 03_optimisation.sql
-- Indexes and materialised views chosen from the BASELINE execution plans.
-- Each object states which query it targets and why.
-- Run:  psql -d portal -f 03_optimisation.sql
-- =====================================================================
SET search_path TO result_portal, public;
\timing on

-- Q1: the UNIQUE (student_id, offering_id) index cannot be used to find
--     "all registrations of one offering" because offering_id is its 2nd column.
CREATE INDEX idx_registration_offering ON registration (offering_id);

-- Q2: only ~18% of results are F, but the query wants the 20 LOWEST failing
--     scores. A PARTIAL index holds only failing rows, already sorted by score.
CREATE INDEX idx_grade_failed_score ON grade (total_score) WHERE letter_grade = 'F';

-- Q3: the existing UNIQUE index is on email, but the query searches lower(email).
--     An EXPRESSION index matches the predicate exactly.
CREATE INDEX idx_student_lower_email ON student (lower(email));

-- Q2/Q6: foreign-key column used to filter by term (PostgreSQL does not index FKs automatically)
CREATE INDEX idx_course_offering_term ON course_offering (term_id);

-- Q5: full-table aggregation; no index can avoid reading 960k rows, but the result
--     changes only when grades change, so PRE-COMPUTE it.
DROP MATERIALIZED VIEW IF EXISTS mv_department_term_stats;
CREATE MATERIALIZED VIEW mv_department_term_stats AS
SELECT d.code AS department, t.session_label, t.semester,
       COUNT(*)                                                     AS results,
       ROUND(100.0 * COUNT(*) FILTER (WHERE g.grade_point > 0) / COUNT(*), 1) AS pass_rate_pct
  FROM grade g
  JOIN registration r    ON r.registration_id = g.registration_id
  JOIN course_offering o ON o.offering_id = r.offering_id
  JOIN course c          ON c.course_id = o.course_id
  JOIN department d      ON d.department_id = c.department_id
  JOIN term t            ON t.term_id = o.term_id
 GROUP BY d.code, t.session_label, t.semester;
CREATE UNIQUE INDEX ux_mv_dept_term ON mv_department_term_stats (department, session_label, semester);

-- Q7: CGPA for every student, pre-computed and indexed on the ranking column.
DROP MATERIALIZED VIEW IF EXISTS mv_student_cgpa;
CREATE MATERIALIZED VIEW mv_student_cgpa AS
SELECT s.student_id, s.matric_no,
       ROUND(SUM(g.grade_point * c.credit_units)::NUMERIC / SUM(c.credit_units), 2) AS cgpa
  FROM grade g
  JOIN registration r    ON r.registration_id = g.registration_id
  JOIN student s         ON s.student_id = r.student_id
  JOIN course_offering o ON o.offering_id = r.offering_id
  JOIN course c          ON c.course_id = o.course_id
 GROUP BY s.student_id, s.matric_no;
CREATE UNIQUE INDEX ux_mv_cgpa_student ON mv_student_cgpa (student_id);
CREATE INDEX idx_mv_cgpa_rank ON mv_student_cgpa (cgpa DESC, student_id);

-- Refresh after results are published (CONCURRENTLY needs the unique indexes above
-- and lets students keep reading while it runs):
--   REFRESH MATERIALIZED VIEW CONCURRENTLY mv_department_term_stats;
--   REFRESH MATERIALIZED VIEW CONCURRENTLY mv_student_cgpa;

ANALYZE;

-- Index sizes: an honest look at the cost side (extra storage, slower writes)
SELECT indexrelname AS index_name, pg_size_pretty(pg_relation_size(indexrelid)) AS size
  FROM pg_stat_user_indexes
 WHERE schemaname = 'result_portal'
   AND indexrelname IN ('idx_registration_offering','idx_grade_failed_score',
                        'idx_student_lower_email','idx_course_offering_term',
                        'idx_mv_cgpa_rank')
 ORDER BY indexrelname;
