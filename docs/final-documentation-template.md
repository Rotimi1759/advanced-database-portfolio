# MIT 8103 Advanced Database Systems - Portfolio Documentation (2-3 pages)

**Name:** _your name_  **Matric no.:** _your matric number_  **GitHub repository:** _link_ (private; assessor added as collaborator)

## 1. Selected organisation
**Example University Student Result Portal** (simulated Nigerian university; all data synthetic).
It is a central academic-records system used by students, lecturers, heads of department and the registry. It stores departments,
programmes, lecturers, students, terms, courses, offerings, registrations, grades and a grade audit trail, and supports course
registration, grade entry, GPA/CGPA computation and transcript generation.

## 2. Summary of the five portfolio activities
(Write each paragraph in your own words from what you ran. Starting points are given; add your numbers and screenshot references.)

**Portfolio 1 - Design and modelling.** ER model with N entities, the many-to-many between students and course offerings resolved by `registration`,
normalised to BCNF, with a deliberate denormalisation (_which, and why_). Keys and constraints: _examples_. Business rules enforced in triggers: _which_.
Evidence: Figure 1 (ER diagram), Figure 2 (constraint tests: _x_/10 PASS).

**Portfolio 2 - Query processing and optimisation.** _Number_ queries over _number_ rows. Baseline plans showed _what_; after _which indexes_, Q1 went from _x ms_ to _y ms_.
_Which queries did not benefit from indexes, and what did you do instead?_ Evidence: Figure 3 (before/after plans), Table 1 (timings).

**Portfolio 3 - Transactions and concurrency.** Demonstrated commit, rollback, savepoint, atomic failure; non-repeatable read under READ COMMITTED vs REPEATABLE READ;
lost update fixed with `FOR UPDATE`; last-seat overbooking fixed by locking the offering row; deadlock detected by PostgreSQL. _State your observed values._ Evidence: Figure 4-6.

**Portfolio 4 - NoSQL.** MongoDB transcript documents (embedded terms and courses) and a referenced course catalogue with `$graphLookup` for prerequisites.
_Why a document model suits transcripts; the cost you observed when updating a nested score (stale derived fields)._ Evidence: Figure 7.

**Portfolio 5 - Distributed and cloud.** Primary-replica streaming replication, replica read-only behaviour, manual failover, hash-sharding model by `student_id`,
and a managed-cloud design (Multi-AZ, replicas, PITR, encryption, data residency). _Your observed replica lag, what happened at failover, which trade-offs you chose._ Evidence: Figure 8-9.

## 3. Individual technical reflection (write this yourself)
Cover: (a) the two or three most important design choices and the alternatives you rejected; (b) problems you hit and how you solved them
(for example a failed container, a plan that did not use your index, a deadlock); (c) what you would do differently with a real production system;
(d) lessons learned. Specific, honest detail is worth more than general statements.

## 4. References
- PostgreSQL Global Development Group. _PostgreSQL 16 Documentation_ (sections on indexes, EXPLAIN, transaction isolation, high availability and partitioning).
- MongoDB, Inc. _MongoDB Manual_ (schema validation, aggregation, indexes).
- Elmasri, R. and Navathe, S. _Fundamentals of Database Systems_ (or your prescribed textbook) for normalisation and concurrency theory.
- _Add every other source, dataset, library or tutorial you actually used._

## 5. AI Use Declaration
> Complete this truthfully. The assignment requires all three items.
1. **AI tool used:** Claude (Anthropic).
2. **What it was used for:** generating a scaffold of the repository: SQL schema and scripts, test scripts, MongoDB scripts, Docker Compose files and draft README text for the five portfolios.
3. **How I reviewed, corrected, tested and verified the output:** _write what YOU actually did: ran each script on your own PostgreSQL/MongoDB, read the execution plans, changed or fixed things, compared results with textbook behaviour, rewrote explanations in your own words. Do not claim checks you did not perform._
