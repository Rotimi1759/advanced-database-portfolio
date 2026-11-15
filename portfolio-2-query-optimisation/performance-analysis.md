# Performance Analysis (complete this with YOUR measured numbers)

> Run `bash run_portfolio2.sh`, open `results/02_explain_baseline.txt` and `results/04_explain_optimised.txt`,
> copy the **Execution Time** values into the table, then rewrite the "Why" column in your own words.
> Your numbers will differ from anyone else's: hardware, caching and PostgreSQL version all matter.
> Marks go to understanding, so be ready to explain each row.

| Query | Business purpose | Baseline plan (key node) | Baseline ms | Change made | Optimised plan (key node) | Optimised ms | Speed-up |
|---|---|---|---|---|---|---|---|
| Q1 grade sheet, one offering | Lecturer uploads/reviews scores | Parallel Seq Scan on `registration` | _fill in_ | `idx_registration_offering` | Bitmap Index Scan | _fill in_ | _x_ |
| Q2 failed results, latest term | Registry follow-up on carry-overs | Parallel Seq Scan on `grade` + sort | _fill in_ | partial index `idx_grade_failed_score` | Index Scan on partial index | _fill in_ | _x_ |
| Q3 find student by e-mail | Portal login | Seq Scan on `student` | _fill in_ | expression index `lower(email)` | Index Scan | _fill in_ | _x_ |
| Q4 student transcript | Student views results | Bitmap scan via UNIQUE(student_id, offering_id) | _fill in_ | none needed | same | _fill in_ | ~1x |
| Q5 pass rate per dept/term | Senate reports | Seq Scans + hash joins over 960k rows | _fill in_ | materialised view | Index Scan on MV | _fill in_ | _x_ |
| Q6 top 3 per programme | HOD awards list | Seq Scans + window function | _fill in_ | `idx_course_offering_term` | small change | _fill in_ | small |
| Q7 CGPA >= 3.2 | Honours shortlist | Seq Scans + aggregate | _fill in_ | materialised view + index on `cgpa` | Index Scan on MV | _fill in_ | _x_ |

## Points your analysis should make (check each against your own plans)

1. **An index only helps when it matches the predicate.** `UNIQUE(student_id, offering_id)` makes Q4 fast but is useless for Q1, where `offering_id` is the *second* column. Look for the Seq Scan on `registration` in the baseline and the Bitmap Index Scan afterwards.
2. **Partial and expression indexes are smaller and more precise.** Compare index sizes in `results/03_optimisation_output.txt`: the partial index only stores failing rows; the expression index stores `lower(email)` so the query's function call can use it.
3. **Some queries cannot be fixed by indexes.** Q5 and Q7 aggregate every row, so the baseline and "indexed" times are about the same. A materialised view changes the *design* (pre-computation) instead.
4. **Trade-off of materialised views:** data can be stale until `REFRESH MATERIALIZED VIEW CONCURRENTLY` runs, which suits results that only change when grades are published.
5. **Cost of indexes:** each one uses disk and slows INSERT/UPDATE on its table (relevant during the grade-upload rush).
6. **Reading `EXPLAIN (ANALYZE, BUFFERS)`:** estimated vs actual rows (are statistics fresh? run `ANALYZE`), node types (Seq / Index / Bitmap scan; Hash / Nested Loop join), and `shared hit` vs `read` buffers (cache vs disk).
7. **A note on measurement:** run each query a few times; the first run can be slower because data is not yet cached.
