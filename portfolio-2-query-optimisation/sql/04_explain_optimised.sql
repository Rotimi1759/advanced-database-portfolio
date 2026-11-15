-- Portfolio 2: execution plans AFTER indexes + materialised views
-- Run: psql -d portal -f 04_explain_optimised.sql > ../results/explain_optimised.txt
SET search_path TO result_portal, public;
SET max_parallel_workers_per_gather = 2;
-- Q1 (lecturer / exams officer) : grade sheet for ONE course offering --------
\echo
\echo Q1 (lecturer / exams officer) : grade sheet for ONE course offering --------
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.matric_no, s.first_name || ' ' || s.last_name AS student,
       g.ca_score, g.exam_score, g.total_score, g.letter_grade
  FROM registration r
  JOIN student s     ON s.student_id = r.student_id
  LEFT JOIN grade g  ON g.registration_id = r.registration_id
 WHERE r.offering_id = 4500
 ORDER BY s.matric_no;

-- Q2 (registry) : all FAILED results in the latest term ----------------------
\echo
\echo Q2 (registry) : all FAILED results in the latest term ----------------------
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.matric_no, c.code, g.total_score
  FROM grade g
  JOIN registration r    ON r.registration_id = g.registration_id
  JOIN student s         ON s.student_id = r.student_id
  JOIN course_offering o ON o.offering_id = r.offering_id
  JOIN course c          ON c.course_id = o.course_id
 WHERE g.letter_grade = 'F'
   AND o.term_id = 8
 ORDER BY g.total_score, s.matric_no
 LIMIT 20;

-- Q3 (student portal login) : find a student by e-mail, case-insensitive -----
\echo
\echo Q3 (student portal login) : find a student by e-mail, case-insensitive -----
EXPLAIN (ANALYZE, BUFFERS)
SELECT student_id, matric_no, first_name, last_name
  FROM student
 WHERE lower(email) = lower('Student12345@student.example.org');

-- Q4 (student portal) : full transcript for one student ----------------------
\echo
\echo Q4 (student portal) : full transcript for one student ----------------------
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM fn_transcript(12345);

-- Q5 (senate / dean) : pass rate per department per term ---------------------
\echo
\echo Q5 (senate / dean) : pass rate per department per term ---------------------
EXPLAIN (ANALYZE, BUFFERS)
SELECT d.code AS department, t.session_label, t.semester,
       COUNT(*)                                                   AS results,
       ROUND(100.0 * COUNT(*) FILTER (WHERE g.grade_point > 0) / COUNT(*), 1) AS pass_rate_pct
  FROM grade g
  JOIN registration r    ON r.registration_id = g.registration_id
  JOIN course_offering o ON o.offering_id = r.offering_id
  JOIN course c          ON c.course_id = o.course_id
  JOIN department d      ON d.department_id = c.department_id
  JOIN term t            ON t.term_id = o.term_id
 GROUP BY d.code, t.session_label, t.semester
 ORDER BY d.code, t.session_label, t.semester
 LIMIT 20;

-- Q6 (head of department) : top 3 students per programme by GPA, latest term -
\echo
\echo Q6 (head of department) : top 3 students per programme by GPA, latest term -
EXPLAIN (ANALYZE, BUFFERS)
WITH term_gpa AS (
    SELECT s.student_id, s.programme_id,
           SUM(g.grade_point * c.credit_units)::NUMERIC / SUM(c.credit_units) AS gpa
      FROM grade g
      JOIN registration r    ON r.registration_id = g.registration_id
      JOIN student s         ON s.student_id = r.student_id
      JOIN course_offering o ON o.offering_id = r.offering_id
      JOIN course c          ON c.course_id = o.course_id
     WHERE o.term_id = 8
     GROUP BY s.student_id, s.programme_id
), ranked AS (
    SELECT *, RANK() OVER (PARTITION BY programme_id ORDER BY gpa DESC) AS rnk
      FROM term_gpa
)
SELECT programme_id, student_id, ROUND(gpa, 2) AS gpa, rnk
  FROM ranked
 WHERE rnk <= 3
 ORDER BY programme_id, rnk, student_id
 LIMIT 20;

-- Q7 (registry) : students with CGPA >= 3.2 (top performers; synthetic data peaks near 3.3) ---------
\echo
\echo Q7 (registry) : students with CGPA >= 3.2 (top performers; synthetic data peaks near 3.3) ---------
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.student_id, s.matric_no,
       ROUND(SUM(g.grade_point * c.credit_units)::NUMERIC / SUM(c.credit_units), 2) AS cgpa
  FROM grade g
  JOIN registration r    ON r.registration_id = g.registration_id
  JOIN student s         ON s.student_id = r.student_id
  JOIN course_offering o ON o.offering_id = r.offering_id
  JOIN course c          ON c.course_id = o.course_id
 GROUP BY s.student_id, s.matric_no
HAVING SUM(g.grade_point * c.credit_units)::NUMERIC / SUM(c.credit_units) >= 3.2
 ORDER BY cgpa DESC, s.student_id
 LIMIT 20;

-- Q5-MV / Q7-MV : same business questions answered from materialised views
\echo
\echo Q5-MV pass rate per department per term (materialised view)
EXPLAIN (ANALYZE, BUFFERS)
SELECT department, session_label, semester, results, pass_rate_pct
  FROM mv_department_term_stats
 ORDER BY department, session_label, semester
 LIMIT 20;

\echo
\echo Q7-MV students with CGPA >= 3.2 (materialised view)
EXPLAIN (ANALYZE, BUFFERS)
SELECT student_id, matric_no, cgpa
  FROM mv_student_cgpa
 WHERE cgpa >= 3.2
 ORDER BY cgpa DESC, student_id
 LIMIT 20;
