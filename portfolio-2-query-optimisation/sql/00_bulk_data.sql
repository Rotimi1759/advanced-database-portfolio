-- =====================================================================
-- MIT 8103 | Portfolio 2 | 00_bulk_data.sql
-- Generates a LARGE synthetic data set so execution plans are meaningful.
--   20 departments, 400 lecturers, 600 courses, 8 terms,
--   20,000 students, 960,000 registrations/grades.
-- Deterministic (no random()), so everyone gets the same row counts.
-- Prerequisite: Portfolio 1 scripts 01 and 02 already run.
-- WARNING: empties the portal tables first. Takes roughly 20-60 seconds.
-- =====================================================================
SET search_path TO result_portal, public;

TRUNCATE grade_audit, grade, registration, course_offering, course, term,
         student, programme, lecturer, department, grade_scale
         RESTART IDENTITY CASCADE;

INSERT INTO grade_scale(letter_grade, min_score, grade_point) VALUES
 ('A',70,5.0),('B',60,4.0),('C',50,3.0),('D',45,2.0),('E',40,1.0),('F',0,0.0);

-- 20 departments (id 1..20)
INSERT INTO department(code, name, faculty)
SELECT 'D' || lpad(g::text, 2, '0'),
       'Department ' || g,
       'Faculty ' || (1 + (g - 1) % 5)
FROM generate_series(1, 20) g;

-- 20 lecturers per department (ids contiguous: dept d owns (d-1)*20+1 .. d*20)
INSERT INTO lecturer(department_id, staff_no, first_name, last_name, email, rank_title)
SELECT d, 'S' || lpad(((d-1)*20 + n)::text, 5, '0'),
       'Lecturer' || ((d-1)*20 + n), 'Surname' || ((d-1)*20 + n),
       'lecturer' || ((d-1)*20 + n) || '@uni.example.org',
       (ARRAY['Assistant Lecturer','Lecturer II','Lecturer I','Senior Lecturer','Professor'])[1 + n % 5]
FROM generate_series(1, 20) d, generate_series(1, 20) n;

-- 3 programmes per department
INSERT INTO programme(department_id, name, award, duration_years)
SELECT d, 'Programme ' || d || '-' || p, 'BSc', 4
FROM generate_series(1, 20) d, generate_series(1, 3) p;

-- 8 terms: 2022/2023 .. 2025/2026
INSERT INTO term(session_label, semester, start_date, end_date, registration_open)
SELECT (2022 + s) || '/' || (2023 + s), sem,
       make_date(2022 + s, CASE sem WHEN 1 THEN 9 ELSE 2 END, 15) + CASE sem WHEN 2 THEN 365 ELSE 0 END * 0,
       make_date(2022 + s, CASE sem WHEN 1 THEN 9 ELSE 2 END, 15) + 140,
       FALSE
FROM generate_series(0, 3) s, generate_series(1, 2) sem;
-- Fix dates so semester 2 falls in the following calendar year
UPDATE term SET start_date = start_date + INTERVAL '1 year',
                end_date   = end_date   + INTERVAL '1 year'
 WHERE semester = 2;

-- 600 courses: 30 per department, codes AAA000 style: 'C' + 'DD' + 3 digits
INSERT INTO course(code, title, credit_units, level, department_id)
SELECT 'C' || chr(65 + (d - 1) % 26) || chr(65 + (n - 1) % 26) || lpad((100 + ((n - 1) % 5) * 100 + (n % 10))::text, 3, '0'),
       'Course ' || d || '.' || n,
       2 + (n % 3),                           -- 2, 3 or 4 units
       100 + ((n - 1) % 5) * 100,             -- 100..500
       d
FROM generate_series(1, 20) d, generate_series(1, 30) n;

-- every course offered every term; offering ids are contiguous per term
INSERT INTO course_offering(course_id, term_id, lecturer_id, capacity)
SELECT c.course_id, t.term_id,
       (c.department_id - 1) * 20 + 1 + (c.course_id % 20),
       200
FROM term t CROSS JOIN course c
ORDER BY t.term_id, c.course_id;

-- 20,000 students spread over the 60 programmes
INSERT INTO student(matric_no, first_name, last_name, email, date_of_birth, programme_id, entry_year)
SELECT 'M/' || lpad(g::text, 6, '0'),
       'First' || g,
       (ARRAY['Adeyemi','Okafor','Bello','Musa','Eze','Balogun','Lawal','Obi','Garba','Nwosu',
              'Danjuma','Fashola','Abdullahi','Suleiman','Okonkwo','Ogunleye','Adebayo','Nnamdi'])[1 + g % 18],
       'student' || g || '@student.example.org',
       DATE '2000-01-01' + (g % 2500),
       1 + (g % 60),
       2022 + (g % 3)
FROM generate_series(1, 20000) g;

-- each student registers 6 courses in each of the 8 terms = 960,000 rows (offerings are
-- contiguous per term: offering_id = (term-1)*600 + course_idx)
INSERT INTO registration(student_id, offering_id, registered_at)
SELECT s.student_id,
       (t.term_id - 1) * 600 + 1 + ((s.student_id * 7 + k * 37 + t.term_id * 11) % 600),
       now() - ((9 - t.term_id) || ' months')::interval
FROM student s
CROSS JOIN term t
CROSS JOIN generate_series(0, 5) k;

-- grades for every registration (bypass row triggers for speed; values are set explicitly)
ALTER TABLE grade DISABLE TRIGGER USER;
INSERT INTO grade(registration_id, ca_score, exam_score, letter_grade, grade_point, entered_by)
SELECT r.registration_id, x.ca, x.ex, gs.letter_grade, gs.grade_point, o.lecturer_id
FROM registration r
JOIN course_offering o ON o.offering_id = r.offering_id
CROSS JOIN LATERAL (SELECT 8  + ((r.registration_id * 7  ) % 23)  AS ca,
                           10 + ((r.registration_id * 13 ) % 61)  AS ex) x
JOIN LATERAL (SELECT letter_grade, grade_point FROM grade_scale
               WHERE min_score <= x.ca + x.ex ORDER BY min_score DESC LIMIT 1) gs ON TRUE;
ALTER TABLE grade ENABLE TRIGGER USER;

ANALYZE;

SELECT 'departments' AS tbl, count(*) FROM department UNION ALL
SELECT 'lecturers',     count(*) FROM lecturer UNION ALL
SELECT 'courses',       count(*) FROM course UNION ALL
SELECT 'offerings',     count(*) FROM course_offering UNION ALL
SELECT 'students',      count(*) FROM student UNION ALL
SELECT 'registrations', count(*) FROM registration UNION ALL
SELECT 'grades',        count(*) FROM grade;
