-- =====================================================================
-- MIT 8103 | Portfolio 4 | export_transcripts.sql
-- Exports one JSON document per student (a denormalised transcript) from the
-- relational database, ready for mongoimport.  Only synthetic data.
-- Data minimisation: no date of birth, e-mail or other unnecessary personal data.
--
--   psql -X -q -At -v limit=500 -f data/export_transcripts.sql > data/transcripts.jsonl
--   (default limit is 500 students; the bulk data set has 20,000)
-- =====================================================================
\set QUIET on
SET search_path TO result_portal, public;
\if :{?limit}
\else
\set limit 500
\endif

WITH course_rows AS (
    SELECT d.student_id, d.term_id, d.session_label, d.semester, d.start_date,
           jsonb_build_object('code',  d.course_code,
                              'title', d.course_title,
                              'units', d.credit_units,
                              'ca',    d.ca_score,
                              'exam',  d.exam_score,
                              'total', d.total_score,
                              'letter', d.letter_grade,
                              'gradePoint', d.grade_point) AS course,
           d.credit_units, d.grade_point, d.course_code
      FROM v_result_detail d
), term_docs AS (
    SELECT student_id, term_id, session_label, semester, start_date,
           jsonb_build_object(
               'session',  session_label,
               'semester', semester,
               'gpa',      ROUND(SUM(grade_point * credit_units) / NULLIF(SUM(credit_units), 0), 2),
               'courses',  jsonb_agg(course ORDER BY course_code)) AS term_doc
      FROM course_rows
     GROUP BY student_id, term_id, session_label, semester, start_date
), student_docs AS (
    SELECT student_id,
           jsonb_agg(term_doc ORDER BY start_date) AS terms
      FROM term_docs
     GROUP BY student_id
)
SELECT jsonb_build_object(
           '_id',        s.matric_no,
           'name',       s.first_name || ' ' || s.last_name,
           'programme',  p.name,
           'department', d.code,
           'entryYear',  s.entry_year,
           'cgpa',       fn_cgpa(s.student_id),
           'terms',      sd.terms
       )::text
  FROM student s
  JOIN programme p       ON p.programme_id = s.programme_id
  JOIN department d      ON d.department_id = p.department_id
  JOIN student_docs sd   ON sd.student_id = s.student_id
 ORDER BY s.student_id
 LIMIT :limit;
