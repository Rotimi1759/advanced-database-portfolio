# Progressive commit plan

The assignment says progressive GitHub activity is part of the evidence and that uploading everything at the deadline
"may reduce the evidence of continuous portfolio development". So **do not push the whole folder in one go**.
Work through it over the semester and commit as you understand and test each piece. Use real dates (never back-date commits).

| Step | Commit message (suggested) | Files |
|---|---|---|
| 1 | `Initial repo structure and README` | folders, root `README.md`, `.gitignore` |
| 2 | `P1: case study statement and ER diagram` | `portfolio-1.../docs/01*, 02*` |
| 3 | `P1: relational schema with keys and constraints` | `schema/01_schema.sql` |
| 4 | `P1: normalisation write-up` | `docs/03*` |
| 5 | `P1: triggers, GPA/transcript functions, registration procedure` | `schema/02*` |
| 6 | `P1: seed data and constraint tests` | `schema/03*`, `tests/` |
| 7 | `P2: bulk data generator and baseline queries` | `portfolio-2.../sql/00, 01` |
| 8 | `P2: baseline execution plans and analysis notes` | `sql/02`, `results/` |
| 9 | `P2: indexes and materialised views, optimised plans` | `sql/03, 04`, `results/`, `performance-analysis.md` |
| 10 | `P3: commit/rollback/savepoint experiments` | `portfolio-3.../sql/00, 01`, `results/` |
| 11 | `P3: isolation, lost update, last-seat race, deadlock demos` | `sql/10-40`, `run_portfolio3.sh`, `results/` |
| 12 | `P4: MongoDB model and validation` | `portfolio-4.../mongo/01, 02` |
| 13 | `P4: queries, aggregation and indexes` | `mongo/03, 04`, `results/` |
| 14 | `P5: replication setup and failover test` | `portfolio-5.../docker/`, `sql/02, 03`, `results/` |
| 15 | `P5: sharding demo and cloud design` | `sql/01`, `README.md` |
| 16 | `Final documentation, reflection and AI-use declaration` | `docs/final-documentation.md` |

Add screenshots in the same commit as the work they prove. Small fixes ("fix typo in index name") are fine and show real development.

```bash
git add portfolio-1-database-design/docs
git commit -m "P1: case study statement and ER diagram"
git push
```

Repository settings: keep it **private** (the brief requires it) and **add the assessor as a collaborator** (Settings > Collaborators)
before submitting; then test the link from a different account or a private browser window.
