# Portfolio 2 - Query Processing and Optimisation

**Case study:** University Student Result Portal (see `../portfolio-1-database-design/docs/01-case-study.md`).

## What this portfolio shows
1. **SQL queries and results** - seven realistic queries (joins, aggregation, `FILTER`, CTEs, window functions) in `sql/01_queries.sql`.
2. **Execution plans** - `EXPLAIN (ANALYZE, BUFFERS)` before and after optimisation.
3. **Indexing / optimisation evidence** - B-tree, partial and expression indexes, and materialised views (`sql/03_optimisation.sql`).
4. **Performance analysis** - `performance-analysis.md`.

## Data
`sql/00_bulk_data.sql` deterministically generates **synthetic** data: 20 departments, 400 lecturers, 600 courses, 4,800 offerings, 20,000 students and **960,000** registrations/grades. No real student data is used.

## How to run
```bash
# PostgreSQL 14+; Portfolio 1 scripts 01 and 02 must already be loaded in the database
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=yourpassword PGDATABASE=portal
bash run_portfolio2.sh
```
Windows: run the same `psql -f` commands one by one in PowerShell, or use WSL / Git Bash for the script.
The script rebuilds the data, so run it in a practice database, not one holding data you want to keep.

## File map
| Path | Purpose |
|---|---|
| `sql/00_bulk_data.sql` | synthetic data generator |
| `sql/01_queries.sql` | the seven queries with business purpose |
| `sql/02_explain_baseline.sql` | plans before optimisation |
| `sql/03_optimisation.sql` | indexes, materialised views, index sizes |
| `sql/04_explain_optimised.sql` | plans after optimisation |
| `performance-analysis.md` | measured comparison table and discussion (to complete) |
| `results/` | generated outputs (evidence) |
| `screenshots/` | your screenshots of plans and timings |

## Summary of techniques
| Technique | Used for | Why it fits |
|---|---|---|
| B-tree index on FK-like column | Q1 | search by `offering_id`, the second column of an existing composite key |
| Partial index | Q2 | only failing rows are indexed, pre-sorted by score |
| Expression index | Q3 | predicate uses `lower(email)` |
| Materialised view | Q5, Q7 | whole-table aggregates that change only when results are published |
| No change | Q4 | already served by the composite unique index |
