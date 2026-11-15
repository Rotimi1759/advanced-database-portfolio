# MIT 8103 Advanced Database Systems - Individual Practical Database Portfolio

<<<<<<< HEAD
**Student:** OHOBU OCHAGU | **Matric no.:** 301929537 | **Programme:** Master of Information Technology, MIVA Open University | **Session:** 2026/2027, first semester
=======
**Student:** OHOBU OCHAGU | **Student Number.:** 301929537 | **Programme:** Master of Information Technology, MIVA Open University | **Session:** 2026/2027, first semester
>>>>>>> 6b309ec (initial repo structure and case study)

## Selected case study / organisation
**University / Student Result Portal** - a simulated university ("Example University") with a central academic-records database.

| Item | Description |
|---|---|
| Organisation / scenario | Simulated Nigerian university result portal (synthetic data only) |
| Nature of the system | Academic records: course registration, grade entry, GPA/CGPA, transcripts |
| Users | Students, lecturers, heads of department, registry/exams officer, portal application |
| Major data | Departments, programmes, lecturers, students, terms, courses, course offerings, registrations, grades, grade scale, grade audit |
| Key operations | Register courses, enter grades, compute GPA, generate transcript, audit grade changes |

The same case study is used consistently in all five portfolios.

## Repository map
| Folder | Portfolio | Marks | Main evidence |
|---|---|---|---|
| [`portfolio-1-database-design/`](portfolio-1-database-design) | Database Design and Modelling | 7 | ER diagram, schema, keys, constraints, normalisation, triggers, tests |
| [`portfolio-2-query-optimisation/`](portfolio-2-query-optimisation) | Query Processing and Optimisation | 7 | queries, execution plans, indexes, materialised views, analysis |
| [`portfolio-3-transactions-concurrency/`](portfolio-3-transactions-concurrency) | Transactions and Concurrency | 7 | commit/rollback, isolation, lost update, race condition, deadlock |
| [`portfolio-4-nosql/`](portfolio-4-nosql) | NoSQL and Advanced Data Models | 7 | MongoDB document model, validation, aggregation, indexes |
| [`portfolio-5-distributed-cloud/`](portfolio-5-distributed-cloud) | Distributed and Cloud Database Exercise | 6 | replication, failover, sharding model, cloud design |
| [`docs/`](docs) | Final documentation | 6 | LMS summary template, commit plan, AI-use declaration |

## Technology
PostgreSQL 16, MongoDB 7, `psql`, `mongosh`, Bash (Docker files are optional). All data is synthetic.

## Setup and evidence guide
Step-by-step local setup (no Docker needed), screenshot checklist and troubleshooting: [`docs/local-setup-and-evidence-guide.md`](docs/local-setup-and-evidence-guide.md).

## Quick start
```bash
createdb portal
psql -d portal -f portfolio-1-database-design/schema/01_schema.sql
psql -d portal -f portfolio-1-database-design/schema/02_functions_triggers_views.sql
psql -d portal -f portfolio-1-database-design/schema/03_seed_data.sql
psql -d portal -f portfolio-1-database-design/tests/p1_tests.sql
```
Each portfolio folder has its own README with run instructions, expected results and the screenshots to capture.
Portfolio 2 (bulk data) replaces the seed data; Portfolio 5 (sharding demo) needs Portfolio 2's bulk data; Portfolio 3 works with either data set.

## How each portfolio was implemented and tested (assignment section 8)
Every portfolio README explains the implementation, the commands used, and where the generated outputs are saved in `results/`.
Screenshots are in each `screenshots/` folder.

## AI use declaration
See `docs/final-documentation-template.md`, section 5 (to be completed by the student).

## References
PostgreSQL documentation; MongoDB manual; course textbook. _(List all sources actually used.)_
