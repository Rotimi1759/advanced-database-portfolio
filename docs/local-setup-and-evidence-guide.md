# Local Setup and Evidence Guide (no Docker required)

This guide takes you from a clean machine to a finished, evidenced portfolio. Everything runs natively. Docker is optional and can be ignored.
Commands are shown for **Windows (PowerShell / Git Bash)** and **macOS/Linux**. Do the stages in order; each ends with the screenshots to capture.

---

## Stage 0 - Tools to install (one time, about 30 minutes)

| Tool | Why | Notes |
|---|---|---|
| **Git** (git-scm.com) | version control; on Windows it also gives you **Git Bash**, which runs the `.sh` helper scripts | required |
| **PostgreSQL 16** (EDB installer on Windows, `brew install postgresql@16` on macOS, `apt install postgresql` on Ubuntu) | Portfolios 1, 2, 3, 5 | Windows installer also installs **pgAdmin 4** and `psql`. Remember the `postgres` password you set. Keep the default port **5432**. |
| **MongoDB Community Server + mongosh + Database Tools** (mongodb.com/try/download) | Portfolio 4 | **Alternative:** a free **MongoDB Atlas** cluster (cloud). It needs no local install and even counts as cloud-deployment evidence for Portfolio 5. |
| **VS Code** (optional) | editing, viewing Mermaid ER diagram, Git integration | extension "Markdown Preview Mermaid Support" helps |

**Put PostgreSQL's `bin` folder on your PATH** so `psql`, `pg_basebackup`, `pg_ctl` work.

- Windows PowerShell (current session): `$env:Path = "C:\Program Files\PostgreSQL\16\bin;$env:Path"`
- Windows Git Bash (current session): `export PATH="/c/Program Files/PostgreSQL/16/bin:$PATH"`
- Permanent on Windows: Start > "Edit the system environment variables" > Environment Variables > Path > New.

Verify: `psql --version` prints `psql (PostgreSQL) 16.x`; `mongosh --version` prints a version.

## Stage 1 - Get the repository on your machine and on GitHub

1. Unzip `advanced-database-portfolio.zip` somewhere sensible (for example `Documents\advanced-database-portfolio`).
2. On GitHub: **New repository** > name `advanced-database-portfolio` > **Private** > do not add a README (the folder already has one).
3. **Add your assessor** (Settings > Collaborators) once you know their GitHub username; the brief requires access before submission.
4. In a terminal inside the folder:
```bash
git init
git branch -M main
git remote add origin https://github.com/YOUR-USERNAME/advanced-database-portfolio.git
git config user.name  "Your Name"
git config user.email "you@example.com"
```
5. **Commit progressively, as you finish each step below** (see `docs/commit-plan.md`). Do not commit the whole folder at once and never back-date commits; the brief explicitly looks for continuous development.

Never put your database password in a file you commit. The scripts read it from environment variables.

## Stage 2 - Connect to PostgreSQL and create the database

Set the connection variables once per terminal window:

```powershell
# Windows PowerShell
$env:PGHOST="localhost"; $env:PGPORT="5432"; $env:PGUSER="postgres"; $env:PGPASSWORD="your-postgres-password"; $env:PGDATABASE="portal"
```
```bash
# Git Bash / macOS / Linux
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD='your-postgres-password' PGDATABASE=portal
```
Create the database (connect to the default `postgres` database first):
```bash
psql -d postgres -c "CREATE DATABASE portal;"
psql -c "SELECT version();"      # now connects to portal; take note of the version for your write-up
```
If `psql` says "password authentication failed", the password is wrong; if "connection refused", the PostgreSQL service is not running (Windows: `services.msc` > postgresql-x64-16 > Start).

## Stage 3 - Portfolio 1: Database design (about 30 minutes)

Run from the repository root:
```bash
psql -v ON_ERROR_STOP=1 -f portfolio-1-database-design/schema/01_schema.sql
psql -v ON_ERROR_STOP=1 -f portfolio-1-database-design/schema/02_functions_triggers_views.sql
psql -v ON_ERROR_STOP=1 -f portfolio-1-database-design/schema/03_seed_data.sql
psql -f portfolio-1-database-design/tests/p1_tests.sql
```
Expect ten `PASS` lines. (`NOTICE: drop cascades` on a re-run is normal.)

**Screenshots to take** (save in `portfolio-1-database-design/screenshots/`):

| File name | What must be visible |
|---|---|
| `p1-01-er-diagram.png` | the Mermaid ER diagram rendered on GitHub or VS Code preview (`docs/02-er-diagram.md`) |
| `p1-02-pgadmin-erd.png` | **pgAdmin > portal > Schemas > result_portal > right-click Tables or schema > ERD Tool** showing the real tables and keys (strong evidence the diagram matches the database) |
| `p1-03-tables.png` | `psql -c "\dt result_portal.*"` listing the 11 tables |
| `p1-04-registration-structure.png` | `psql -c "\d result_portal.registration"` showing keys, checks, foreign keys |
| `p1-05-tests-pass.png` | the `p1_tests.sql` result table, all PASS |
| `p1-06-transcript.png` | `psql -c "SELECT * FROM result_portal.fn_transcript(1);"` |
| `p1-07-register-course.png` | `psql -c "CALL result_portal.sp_register_course(1, 33);"` followed by a `SELECT` showing the new registration (offering 33 is in the open term of the seed data) |

Commit: `P1: ...` messages from the commit plan, adding screenshots in the same commit.

## Stage 4 - Portfolio 2: Query optimisation (about 20 minutes, mostly waiting)

Runs on the same `portal` database and **replaces the small seed data with about 960,000 rows**. Needs about 1 GB of free disk.
Use Git Bash on Windows (the helper is a bash script):
```bash
bash portfolio-2-query-optimisation/run_portfolio2.sh
```
It saves everything to `portfolio-2-query-optimisation/results/`. Then open `performance-analysis.md` and fill in the table with **your** timings (the `Execution Time` lines).

If you prefer not to use Git Bash, run the five steps by hand: `psql -f` for `00_bulk_data.sql`, `01_queries.sql`, `02_explain_baseline.sql` (redirect to a file), `03_optimisation.sql`, `04_explain_optimised.sql`.

**Screenshots** (`portfolio-2-query-optimisation/screenshots/`). Open the text files in VS Code, or run one query at a time and screenshot the terminal:

| File name | What must be visible |
|---|---|
| `p2-01-row-counts.png` | table row counts after generation |
| `p2-02-q1-baseline-plan.png` | Q1 plan with **Seq Scan on registration** and its Execution Time |
| `p2-03-q1-optimised-plan.png` | Q1 plan with the **index scan** and the new time |
| `p2-04-q2-before-after.png` | Q2 plans (Seq Scan vs partial index) side by side |
| `p2-05-q3-before-after.png` | Q3 plans (Seq Scan vs `idx_student_lower_email`) |
| `p2-06-q5-materialised-view.png` | Q5 baseline time and the materialised view time |
| `p2-07-index-sizes.png` | index list with sizes from `03_optimisation_output.txt` |
| `p2-08-analysis-table.png` | your completed table in `performance-analysis.md` |

## Stage 5 - Portfolio 3: Transactions and concurrency (about 10 minutes)

```bash
bash portfolio-3-transactions-concurrency/run_portfolio3.sh
```
It prints and saves six outputs in `results/`. The two-session demos open two connections at once, so just let it finish (about 40 seconds).

| File name | What must be visible |
|---|---|
| `p3-01-commit-rollback.png` | Tests 1-4 of `01_commit_rollback.txt` (commit kept, rollback removed, atomic failure `= 0`, savepoint) |
| `p3-02-check-constraint-rollback.png` | Test 5 (batch with an invalid score rolled back) and Test 6 (audit rows) |
| `p3-03-isolation.png` | `02_isolation_levels.txt`: READ COMMITTED reads differ, REPEATABLE READ reads equal |
| `p3-04-lost-update.png` | `03_lost_update.txt`: wrong final value without lock, correct with `FOR UPDATE` |
| `p3-05-last-seat.png` | `04_last_seat_race.txt`: naive = 2 seats taken, safe = 1 |
| `p3-06-deadlock.png` | `05_deadlock.txt`: the `deadlock detected` error |

Write two or three sentences under each screenshot (in the portfolio README or your final documentation) saying **what happened and why**. That explanation is what the assessor marks.

## Stage 6 - Portfolio 4: NoSQL with MongoDB (about 30 minutes)

Start MongoDB (Windows: it runs as a service after install; check `services.msc`; macOS: `brew services start mongodb-community`). Then:
```bash
mongosh "mongodb://localhost:27017" --quiet --file portfolio-4-nosql/mongo/01_collections_validation.js
mongosh "mongodb://localhost:27017" --quiet --file portfolio-4-nosql/mongo/02_seed_sample.js
mongosh "mongodb://localhost:27017" --quiet --file portfolio-4-nosql/mongo/03_queries.js        > portfolio-4-nosql/results/03_queries_output.txt
mongosh "mongodb://localhost:27017" --quiet --file portfolio-4-nosql/mongo/04_indexes_explain.js > portfolio-4-nosql/results/04_indexes_explain_output.txt
```
Using **Atlas**: replace the connection string with your Atlas one (`mongodb+srv://...`) and add your IP in Network Access.

**Recommended:** also load real data exported from PostgreSQL so the index comparison is meaningful (needs Stage 4 data):
```bash
psql -X -q -At -v limit=2000 -f portfolio-4-nosql/data/export_transcripts.sql > portfolio-4-nosql/data/transcripts.jsonl
mongoimport --uri "mongodb://localhost:27017/result_portal" --collection transcripts --drop --file portfolio-4-nosql/data/transcripts.jsonl
```
(`--drop` removes the validator, so re-run script 01's `createCollection` part afterwards if you want validation back, or import into a separate collection with `--collection transcripts_full`.)

> These MongoDB scripts were not executed by the author against a live server. If your MongoDB version rejects something, fix it and write down what you changed; that is genuine evidence of understanding.

| File name | What must be visible |
|---|---|
| `p4-01-validation.png` | collections created and **"PASS: invalid document rejected"** |
| `p4-02-transcript-document.png` | Q1 output: one complete transcript document |
| `p4-03-aggregation.png` | Q4/Q5 aggregation output |
| `p4-04-graphlookup.png` | Q7 prerequisite chain |
| `p4-05-stale-update.png` | Q8 update (and your note that derived fields are now stale) |
| `p4-06-indexes.png` | `04_indexes_explain` output: COLLSCAN before, IXSCAN after |
| `p4-07-compass-or-shell.png` | optional: MongoDB Compass view of the `transcripts` collection |

## Stage 7 - Portfolio 5: Distributed and cloud (about 45 minutes)

### 7a. Sharding model (uses the Stage 4 data)
```bash
psql -f portfolio-5-distributed-cloud/sql/01_sharding_partitioning_demo.sql > portfolio-5-distributed-cloud/results/01_sharding_demo.txt
```
Screenshot `p5-01-shard-distribution.png` (rows per shard) and `p5-02-partition-pruning.png` (single partition for `student_id = 12345` vs all four for `offering_id = 4500`).

### 7b. Replication and failover with two local PostgreSQL servers
```bash
bash portfolio-5-distributed-cloud/local/setup_local_replica.sh        # Git Bash / macOS / Linux
```
```powershell
.\portfolio-5-distributed-cloud\local\setup_local_replica.ps1          # Windows PowerShell
```
(Windows: edit `$PgBin` at the top of the `.ps1` file if your PostgreSQL version or path differs. A `Permission denied` error means run PowerShell as Administrator or choose a replica folder you own.)

Then follow the commands in `portfolio-5-distributed-cloud/README.md` (checks on primary and replica, stop the primary, promote the replica). Disk: the replica is a full copy of the database.

| File name | What must be visible |
|---|---|
| `p5-03-replica-created.png` | script output ending in "Replica running on port 5433" |
| `p5-04-primary-streaming.png` | primary check: replica listed with `state = streaming` |
| `p5-05-replica-readonly.png` | replica shows the marker row **and** `cannot execute INSERT in a read-only transaction` |
| `p5-06-failover.png` | promotion: `still_replica_before = t`, `promoted = t`, `still_replica_after = f`, successful write |
| `p5-07-config.png` | the replica's `postgresql.auto.conf` (shows `primary_conninfo`, **blank out the password**): the "configuration files" evidence the brief lists |

### 7c. Cloud evidence (strongly recommended, about 20 minutes)
The brief allows "discussion **or** setup" with "deployment evidence". The README contains the cloud design discussion. To add real deployment evidence at no cost, create a **free MongoDB Atlas cluster** (or a free tier of a managed PostgreSQL such as Neon or Supabase), load a small data set, and screenshot the cluster dashboard (region, replica set nodes, backups tab). Do not store real student data there, and delete the cluster when you are done. Mention it in your reflection as a managed-service comparison.

## Stage 8 - Documentation and submission

1. In each portfolio README, add an **Evidence** section that embeds your screenshots, for example `![Q1 before](screenshots/p2-02-q1-baseline-plan.png)`, each followed by a short explanation in your own words.
2. Complete `docs/final-documentation-template.md` and turn it into the **2-3 page** LMS document (Word or PDF). Include the GitHub link, selected organisation, a few key screenshots, your reflection, references and the AI-use declaration. Keep the full evidence in GitHub and the key figures in the document.
3. Run the submission checklist from the brief (section 12):

| Brief checklist item | Where you satisfy it |
|---|---|
| Case study clearly stated | root `README.md`, `portfolio-1.../docs/01-case-study.md`, final document section 1 |
| All five activities use it consistently | same `result_portal` database in P1-P3 and P5; exported to MongoDB in P4 |
| All five completed | Stages 3-7 |
| Repository properly organised | structure follows the brief; one README per folder |
| Practical work and evidence included | `results/` + `screenshots/` folders |
| README explains the work | each portfolio README: how run, what to look for |
| Files submitted through LMS | 2-3 page document + screenshots |
| GitHub link works for assessor | private repo + collaborator added; test in a private browser window |
| Sources/datasets/libraries referenced | references section (PostgreSQL docs, MongoDB manual, textbook) |
| AI use declared | final document section 5, completed truthfully |
| Reflection included; you can explain it | final document section 3; read "How to be ready to explain it" below |

## How to be ready to explain it (the brief may select you for verification)

Be able to answer, without notes, for each portfolio:
- **P1:** Why is `registration` separate from `grade`? Which normal form is each table in and why? What does the trigger do?
- **P2:** Why did Q1 need an index when `UNIQUE (student_id, offering_id)` already exists? Why did Q5/Q7 not improve with indexes?
- **P3:** What is a lost update and why did `FOR UPDATE` fix it? What does REPEATABLE READ guarantee that READ COMMITTED does not?
- **P4:** Why embed courses inside a transcript? What goes wrong when you update one embedded score?
- **P5:** What is replica lag? Why must a failed primary not simply be restarted? What is the shard key and what did it cost?

Reading each script once with the README beside it, and changing something small (a threshold, an index, a rule) to see what happens, is the fastest way to own the work.

## Suggested schedule

| Day | Work | Commit |
|---|---|---|
| 1 | Stage 0-2 setup, Stage 3 (P1) | P1 commits |
| 2 | Stage 4 (P2) and analysis table | P2 commits |
| 3 | Stage 5 (P3) | P3 commits |
| 4 | Stage 6 (P4) | P4 commits |
| 5 | Stage 7 (P5) | P5 commits |
| 6 | Stage 8: documentation, reflection, checks | final commits |

Spreading this over several days (and more if your deadline allows) gives the genuine commit history the brief asks for.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `psql: command not found` / not recognised | PATH step in Stage 0 |
| `password authentication failed` | wrong `PGPASSWORD`; reset in pgAdmin or re-export |
| `connection refused` | start the PostgreSQL service |
| `.sh` script not found on Windows | use **Git Bash**, not PowerShell or cmd |
| `database "portal" does not exist` | `psql -d postgres -c "CREATE DATABASE portal;"` |
| Portfolio 3 says relation or function missing | run Portfolio 1 scripts 01 and 02 first |
| Portfolio 5 sharding demo shows 0 rows | load Portfolio 2 bulk data first |
| Replica script: `data directory ... exists` | stop that replica, delete the folder, rerun |
| Replica starts but not streaming | check `replica.log` in the replica folder; usually a wrong password or `pg_hba.conf` lacks a `replication` line for localhost |
| `mongosh` cannot connect | start the MongoDB service, or use your Atlas connection string |
| Numbers differ from the READMEs | expected; hardware and caching differ. Use your own numbers. |
