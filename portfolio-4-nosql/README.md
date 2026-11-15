# Portfolio 4 - NoSQL and Advanced Data Models

**Case study:** University Student Result Portal. **NoSQL model chosen:** document database (**MongoDB**), with a short discussion of key-value and graph alternatives.

## 1. Why a document model for part of this case study
The relational design (Portfolio 1) is the right *system of record*: results must be consistent, audited and constrained. But the portal's most frequent request, **"show me my transcript"**, joins seven tables. A transcript is naturally one hierarchical document:

```
student -> terms[] -> courses[] -> (code, units, ca, exam, total, letter, gradePoint)
```
Storing it as one document gives a single-read transcript, and flexible course records (labs, projects, case studies) fit documents better than a table full of NULL columns.

## 2. Data model
| Collection | Document shape | Embed or reference? |
|---|---|---|
| `transcripts` | one document per student (`_id` = matric no.) with `terms[]` and nested `courses[]`, plus `cgpa` | **Embedded**: results are always read with the student, the size is bounded (a few hundred courses at most), and no cross-student updates are needed |
| `courses` | `_id` = course code, `prerequisites[]` (codes), optional attributes such as `labHours`, `topics`, `caseStudies` | **Referenced by code**: the catalogue is shared by all students and changes independently |

## 3. Files
| File | Purpose |
|---|---|
| `docker-compose.yml` | optional: MongoDB 7 in Docker (not needed if you install MongoDB Community Server + `mongosh` or use a free Atlas cluster) |
| `mongo/01_collections_validation.js` | collections, `$jsonSchema` validation, and a proof that an invalid document is rejected |
| `mongo/02_seed_sample.js` | small hand-written data set (works without PostgreSQL) |
| `data/export_transcripts.sql` | exports real relational data as JSON documents (ETL from Portfolio 1/2) |
| `mongo/03_queries.js` | find, projection, nested-array queries, aggregation, `$graphLookup`, update with `arrayFilters` |
| `mongo/04_indexes_explain.js` | `explain("executionStats")` before/after multikey, compound and sorted indexes |
| `graph_prerequisites.cypher` | optional Neo4j illustration (discussion only) |
| `results/`, `screenshots/` | your outputs and screenshots |

## 4. How to run (no Docker)
Install **MongoDB Community Server**, **mongosh** and the **MongoDB Database Tools** (for `mongoimport`), or create a free **MongoDB Atlas** cluster and use its connection string instead of `mongodb://localhost:27017`.
```bash
mongosh "mongodb://localhost:27017" --quiet --file mongo/01_collections_validation.js
mongosh "mongodb://localhost:27017" --quiet --file mongo/02_seed_sample.js
mongosh "mongodb://localhost:27017" --quiet --file mongo/03_queries.js        > results/03_queries_output.txt
mongosh "mongodb://localhost:27017" --quiet --file mongo/04_indexes_explain.js > results/04_indexes_explain_output.txt
```
(Docker alternative: `docker compose up -d`, then `docker compose exec mongo mongosh --quiet /work/mongo/<script>.js`.)

**Optional: load the relational data instead of the sample** (more convincing for the index comparison):
```bash
# 1. export from PostgreSQL (500 students by default; the bulk data set from Portfolio 2 has 20,000)
psql -X -q -At -v limit=2000 -f data/export_transcripts.sql > data/transcripts.jsonl
# 2. import (the validator from script 01 must already exist)
mongoimport --uri "mongodb://localhost:27017/result_portal" --collection transcripts --file data/transcripts.jsonl
```
Commit a *small* sample of `transcripts.jsonl`, not a huge file (see `.gitignore`).

## 5. Explanation of suitability: which model for which job?
| Need in the portal | Best fit | Reason |
|---|---|---|
| Authoritative results, grading rules, audit, registration limits | **Relational (PostgreSQL)** | ACID transactions, constraints and triggers protect integrity (Portfolios 1 and 3) |
| Fast "view my transcript" reads on results day | **Document (MongoDB)** | one read, no joins, horizontally scalable |
| Course catalogue with varied attributes | **Document** | schema flexibility; attributes differ by department |
| "Which courses must I pass before CSC401?" at any depth | **Graph (Neo4j)** or `$graphLookup` | variable-depth traversal is awkward in SQL and natural in a graph |
| Cache of published results, login sessions, rate limiting | **Key-value (Redis)** | in-memory lookups by key with expiry (for example key `result:CSC/2024/001`, TTL 1 hour) |
| Wide, append-only audit/event history at very large scale | **Column-family (Cassandra)** | high write throughput, time-ordered partitions |

**Recommended architecture (polyglot persistence):** PostgreSQL is the source of truth; transcripts are published to MongoDB (read model) after results are approved; Redis caches hot reads.

## 6. Trade-offs shown in the scripts (be ready to explain)
1. **Denormalisation cost.** Q8 changes one exam score, but `total`, `letter`, `gradePoint`, `gpa` and `cgpa` inside the document become stale. In PostgreSQL a trigger fixed this automatically; here the application must recompute, or the document must be rebuilt from the source of truth.
2. **Schema validation exists but is weaker** than relational constraints: no foreign keys, so a transcript can mention a course code that is missing from `courses`.
3. **Transactions.** MongoDB supports multi-document transactions on replica sets, but the document model is designed so that one student's update touches one document and is atomic by default.
4. **Indexes still matter.** Compare `COLLSCAN` and `IXSCAN` in the `04` output; multikey indexes index every element of an array.
5. **Consistency model.** Reads from secondaries can be stale (see Portfolio 5).

## 7. Status note
These scripts were syntax-checked, and the seed logic and the JSON export were verified in testing, but they were **not executed against a live MongoDB server** by the author of this scaffold. Run them yourself, fix anything your MongoDB version rejects, and capture your own screenshots. Expect similar results, not identical ones.
