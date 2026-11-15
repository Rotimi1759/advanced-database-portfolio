-- =====================================================================
-- MIT 8103 | Portfolio 3 | 00_setup.sql
-- Creates an OPEN demo term (2099/2100 S1) with three offerings:
--   offering_cap1 : capacity 1  (the "last seat" scenario)
--   offering_a/b  : capacity 100
-- and a deliberately UNSAFE registration procedure used to show a race.
-- Safe to re-run: removes earlier demo registrations first.
-- Works on the small seed (Portfolio 1) or the bulk data (Portfolio 2).
-- =====================================================================
SET search_path TO result_portal, public;

CREATE TABLE IF NOT EXISTS p3_ctx (name TEXT PRIMARY KEY, id BIGINT NOT NULL);

INSERT INTO term(session_label, semester, start_date, end_date, registration_open)
VALUES ('2099/2100', 1, '2099-09-01', '2100-01-31', TRUE)
ON CONFLICT (session_label, semester) DO UPDATE SET registration_open = TRUE;

DELETE FROM registration
 WHERE offering_id IN (SELECT o.offering_id FROM course_offering o
                         JOIN term t ON t.term_id = o.term_id
                        WHERE t.session_label = '2099/2100');

INSERT INTO course_offering(course_id, term_id, lecturer_id, capacity)
SELECT c.course_id, t.term_id,
       (SELECT l.lecturer_id FROM lecturer l
         WHERE l.department_id = c.department_id ORDER BY l.lecturer_id LIMIT 1),
       CASE WHEN c.rn = 1 THEN 1 ELSE 100 END
  FROM (SELECT course_id, department_id, ROW_NUMBER() OVER (ORDER BY course_id) AS rn
          FROM course) c
  JOIN term t ON t.session_label = '2099/2100' AND t.semester = 1
 WHERE c.rn <= 3
ON CONFLICT (course_id, term_id) DO UPDATE SET capacity = EXCLUDED.capacity;

INSERT INTO p3_ctx(name, id)
SELECT x.name, x.id FROM (
  SELECT 'offering_cap1' AS name, MIN(o.offering_id)::BIGINT AS id
    FROM course_offering o JOIN term t USING (term_id) WHERE t.session_label = '2099/2100'
  UNION ALL
  SELECT 'offering_a', (SELECT o.offering_id FROM course_offering o JOIN term t USING (term_id)
                         WHERE t.session_label = '2099/2100' ORDER BY o.offering_id OFFSET 1 LIMIT 1)
  UNION ALL
  SELECT 'offering_b', (SELECT o.offering_id FROM course_offering o JOIN term t USING (term_id)
                         WHERE t.session_label = '2099/2100' ORDER BY o.offering_id OFFSET 2 LIMIT 1)
) x
ON CONFLICT (name) DO UPDATE SET id = EXCLUDED.id;

-- UNSAFE on purpose: checks the seat count, waits, then inserts, with no lock.
CREATE OR REPLACE PROCEDURE sp_register_course_naive(p_student INT, p_offering INT, p_delay NUMERIC DEFAULT 0)
LANGUAGE plpgsql SET search_path = result_portal, public AS $$
DECLARE v_cap INT; v_taken INT;
BEGIN
    SELECT capacity INTO v_cap FROM course_offering WHERE offering_id = p_offering;
    SELECT COUNT(*) INTO v_taken FROM registration
     WHERE offering_id = p_offering AND status = 'REGISTERED';
    IF v_taken >= v_cap THEN
        RAISE EXCEPTION 'Offering % is full (% of % seats)', p_offering, v_taken, v_cap;
    END IF;
    PERFORM pg_sleep(p_delay);        -- simulates app/network latency between check and write
    INSERT INTO registration(student_id, offering_id) VALUES (p_student, p_offering);
END $$;

SELECT name, id FROM p3_ctx ORDER BY name;
