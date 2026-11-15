# Portfolio 5 - Distributed and Cloud Database Exercise

**Case study:** University Student Result Portal. **Platform:** PostgreSQL 16 (streaming replication in Docker, partitioning as a single-node model of sharding) plus a cloud deployment design.

## 1. The problem to solve
On results-release day tens of thousands of students open the portal within minutes, while lecturers may still be correcting scores. A single database server is a **performance bottleneck** and a **single point of failure**. Result data is also personal data, so the design must keep it available *and* protected.

## 2. What was built
| Technique | Evidence | Files |
|---|---|---|
| **Replication** (primary + streaming hot-standby replica) | replica receives writes, refuses writes, lag is measurable | `local/setup_local_replica.sh` / `.ps1` (optional Docker in `docker/`), `sql/02_replication_checks.sql` |
| **Failover** (promote the replica) | `pg_promote()` turns the standby into a writable primary | `sql/03_failover_promote.sql` |
| **Sharding model** (hash by `student_id`, 4 shards) | even row distribution; one-shard vs all-shard queries in `EXPLAIN` | `sql/01_sharding_partitioning_demo.sql` |
| **Cloud deployment design** | architecture, availability, security, cost | section 5 below |

## 3. How to run
### Replication and failover (no Docker needed: two PostgreSQL servers on your own machine)
Your installed PostgreSQL is the **primary** (port 5432). The script clones it into a second server, the **replica** (port 5433), using streaming replication.
```bash
# Linux / macOS / Windows Git Bash  (PostgreSQL's bin folder must be on PATH)
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD='your-postgres-password' PGDATABASE=portal
bash local/setup_local_replica.sh
```
```powershell
# Windows PowerShell alternative
$env:PGPASSWORD = "your-postgres-password"
.\local\setup_local_replica.ps1
```
Then, with the Portfolio 1 schema already loaded in the primary's `portal` database (load it **before** building the replica, or rebuild the replica afterwards):
```bash
psql -h localhost -p 5432 -U postgres -d portal -f sql/02_replication_checks.sql | tee results/02_primary_checks.txt   # shows the replica streaming + writes a marker row
psql -h localhost -p 5433 -U postgres -d portal -f sql/02_replication_checks.sql | tee results/02_replica_checks.txt   # marker row arrived; write refused

# failover test: stop the primary, then promote the replica
pg_ctl -D "<your primary data folder>" stop            # or stop the PostgreSQL Windows service in services.msc
psql -h localhost -p 5433 -U postgres -d portal -f sql/03_failover_promote.sql | tee results/03_failover.txt
```
Take screenshots of: the script finishing, both check outputs, the "read-only transaction" error, and the promotion.
The Docker files in `docker/` are an **optional alternative** (`docker compose up -d` there) and are not needed.

### Sharding model
Load the bulk data from Portfolio 2 into a normal PostgreSQL database first, then:
```bash
psql -d portal -f sql/01_sharding_partitioning_demo.sql > results/01_sharding_demo.txt
```

> **Status note:** the SQL scripts and the Linux/bash replication procedure were tested on PostgreSQL 16 (base backup, streaming, read-only error, promotion). The PowerShell script and the optional Docker files could not be run by the author of this scaffold; if a step fails, read the error, fix it, and note it in your reflection (good evidence of problem solving).

## 4. Distributed-database concepts applied to the portal

### Replication and availability
- **Asynchronous streaming replication** (used here): the primary commits without waiting for the replica. Fast writes, but if the primary dies, the last few transactions may not have reached the replica (data loss window = replication lag).
- **Synchronous replication** (`synchronous_standby_names`): the primary waits for the replica to confirm. No committed transaction is lost, at the price of write latency and of blocking if the replica is down.
- **Read scaling:** the replica serves read-only traffic (students viewing results), freeing the primary for score entry and registration.
- **High availability:** automated failover (Patroni/repmgr on-premise, or Multi-AZ in the cloud) shortens downtime; the manual promotion here shows the underlying mechanism. Never restart the old primary as-is, it would diverge (**split brain**).

### Consistency
- **CAP / PACELC view.** When the network between primary and replica breaks, the system must choose: keep serving possibly *stale* reads from the replica (availability) or refuse (consistency). For a result portal a stale read of a *published* result is tolerable for seconds; a stale read while a lecturer is *correcting* a score is not.
- **Practical rule used in the design:** all **writes** and "read your own write" reads (a lecturer who just saved a score) go to the primary; **published, read-mostly** pages go to replicas or a cache.
- **Replica lag** is observable (`pg_stat_replication`, `pg_last_wal_replay_lsn`); the demo shows the marker row arriving within milliseconds.

### Sharding (horizontal partitioning)
- **Shard key = `student_id`.** Transcript, registration and GPA queries are per student, so each touches one shard (the `EXPLAIN` in demo step 2 shows a single partition).
- **Cost:** a grade sheet for one course (`WHERE offering_id = ...`) must ask every shard (demo step 3), and unique constraints must include the shard key.
- **Hash vs range:** hash gives an even spread (demo step 1) but poor range scans; range partitioning by `term_id` suits archiving old terms but creates a hot partition for the current term.
- In production this model would be implemented across servers with an extension such as **Citus**, or by application-level routing; the single-node demo proves the data-placement logic, not the network behaviour.

## 5. Cloud deployment design (discussion)
| Layer | Design | Reason |
|---|---|---|
| Database | Managed PostgreSQL (for example Amazon RDS/Aurora, Azure Database for PostgreSQL, Google Cloud SQL) in a **Multi-AZ** configuration with 1-2 **read replicas** | automatic failover, patching, backups; replicas scale reads on results day |
| Backup / recovery | automated daily snapshots + **point-in-time recovery** (WAL archiving); test restore each term | recover from mistakes (wrong grade upload) as well as failures |
| Scaling | vertical scale before registration week, read replicas for results day; cache published results (Redis) | peak is short and predictable |
| Network security | private subnet, no public IP, security groups allow only the application tier, TLS in transit | student data is personal data |
| Access control | separate roles: `portal_app` (limited DML), `lecturer_entry`, `registry_admin`, read-only `reporting`; no shared superuser; secrets in a secrets manager | least privilege, auditable grade changes (Portfolio 1 audit table) |
| Encryption | encryption at rest (managed keys or customer-managed KMS keys) and in transit | confidentiality |
| Data location & compliance | choose a cloud region and provider terms that satisfy Nigerian data protection requirements (NDPA 2023 and NDPC guidance on cross-border transfer); confirm current rules before choosing | personal data of students; verify the up-to-date legal position rather than relying on this note |
| Monitoring | CPU, connections, replica lag, slow-query log, storage alarms | catch trouble before results day |
| Cost control | right-size instances, schedule larger sizes only for peak weeks, reserved capacity for the baseline | a university budget is limited |

**Trade-off to discuss in your reflection:** managed services reduce operational work and give tested failover, but add cost, vendor lock-in and data-residency questions; self-hosting on university servers gives control but needs skilled staff for backups, patching and failover.

## 6. Reflection prompts
- Which would you choose for score entry, synchronous or asynchronous replication, and why?
- Why can't a replica be used to enter grades, and what stops a user from trying?
- Which queries of the portal would break or slow down if the data were sharded by `offering_id` instead?
