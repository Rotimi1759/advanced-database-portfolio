-- =====================================================================
-- MIT 8103 | Portfolio 5 | 01_sharding_partitioning_demo.sql
-- Single-node demonstration of the SHARDING IDEA using hash partitioning:
-- registrations are split into 4 partitions by student_id, exactly as a
-- sharded cluster (e.g. Citus) would split them across 4 servers.
-- Prerequisite: Portfolio 2 bulk data loaded (needs ~960,000 registrations).
-- Run:  psql -d portal -f 01_sharding_partitioning_demo.sql > ../results/01_sharding_demo.txt
-- =====================================================================
SET search_path TO result_portal, public;
\pset pager off

DROP TABLE IF EXISTS registration_sharded CASCADE;
CREATE TABLE registration_sharded (
    registration_id BIGINT      NOT NULL,
    student_id      INT         NOT NULL,
    offering_id     INT         NOT NULL,
    registered_at   TIMESTAMPTZ NOT NULL,
    status          VARCHAR(10) NOT NULL,
    PRIMARY KEY (student_id, offering_id)        -- a unique key on a partitioned table must include the shard key
) PARTITION BY HASH (student_id);

CREATE TABLE registration_shard_0 PARTITION OF registration_sharded FOR VALUES WITH (MODULUS 4, REMAINDER 0);
CREATE TABLE registration_shard_1 PARTITION OF registration_sharded FOR VALUES WITH (MODULUS 4, REMAINDER 1);
CREATE TABLE registration_shard_2 PARTITION OF registration_sharded FOR VALUES WITH (MODULUS 4, REMAINDER 2);
CREATE TABLE registration_shard_3 PARTITION OF registration_sharded FOR VALUES WITH (MODULUS 4, REMAINDER 3);

INSERT INTO registration_sharded
SELECT registration_id, student_id, offering_id, registered_at, status FROM registration;
ANALYZE registration_sharded;

\echo
\echo '== 1. Rows per shard (hash distribution should be even)'
SELECT tableoid::regclass AS shard, COUNT(*) AS rows
  FROM registration_sharded GROUP BY 1 ORDER BY 1;

\echo
\echo '== 2. Single-student lookup: the planner touches ONE shard (partition pruning)'
EXPLAIN (COSTS OFF)
SELECT * FROM registration_sharded WHERE student_id = 12345;

\echo
\echo '== 3. Query that does not use the shard key: ALL shards must be scanned (scatter-gather)'
EXPLAIN (COSTS OFF)
SELECT * FROM registration_sharded WHERE offering_id = 4500;

\echo
\echo '== 4. Aggregation across shards: each shard aggregates locally, results are combined'
EXPLAIN (COSTS OFF)
SELECT student_id, COUNT(*) FROM registration_sharded GROUP BY student_id;

\echo
\echo '== 5. Why student_id as the shard key?'
\echo '   + transcript, registration and GPA queries are all per student, so they hit one shard'
\echo '   - reports per course offering (grade sheets) must query every shard'
\echo '   - hash sharding spreads load evenly but makes range queries and re-sharding harder'

-- Clean up (comment out to keep the demo tables):
-- DROP TABLE registration_sharded CASCADE;
