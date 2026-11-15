# Portfolio 3 - Transactions and Concurrency

**Case study:** University Student Result Portal.

## Scenarios (all taken from the case study)
| # | Scenario | Concept shown | Script |
|---|---|---|---|
| 1 | Student registers two courses together; another changes their mind; a duplicate fails; a failed step is undone with a savepoint | **A**tomicity, **C**onsistency, **D**urability: `COMMIT`, `ROLLBACK`, `SAVEPOINT` | `sql/01_commit_rollback.sql` |
| 2 | A grade batch contains one score above 70 | consistency: whole transaction undone by a `CHECK` violation | `sql/01_commit_rollback.sql` (test 5) |
| 3 | A student re-reads a score while a lecturer corrects it | **Isolation** levels: non-repeatable read | `sql/10_*.sql`, `sql/11_*.sql` |
| 4 | Two officers adjust the same exam score at once | **Lost update** and its control (`FOR UPDATE` row lock) | `sql/20_session_lostupdate.sql` |
| 5 | Two students register for the last seat at once | **Race condition / overbooking** vs pessimistic locking in `sp_register_course` | `sql/30_session_seat.sql` |
| 6 | Two sessions update the same two rows in opposite order | **Deadlock** detection and prevention | `sql/40_session_deadlock.sql` |

## How to run
```bash
# PostgreSQL 14+; Portfolio 1 scripts 01 and 02 loaded, plus Portfolio 1 seed (03) or Portfolio 2 bulk data
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=yourpassword PGDATABASE=portal
bash run_portfolio3.sh        # about 40 seconds; two-session demos run in parallel
```
Needs `bash` (Linux, macOS, WSL, or Git Bash on Windows). The two-session demos open two `psql` connections and use `pg_sleep` to force the unlucky timing.

## What to look for in the output
1. **Test 3 (`01_commit_rollback`)**: `student3_registrations_kept = 0`. The first registration succeeded, the second failed, so *both* disappeared. That is atomicity.
2. **Test 4**: the savepoint keeps the first registration even though the second statement failed.
3. **READ COMMITTED**: S1's two reads differ (33 then 34). **REPEATABLE READ**: both reads identical (33). Commit order was the same; only the isolation level changed.
4. **Lost update, no lock**: both sessions read the same starting value, so the final value is `start + 10` (the second writer overwrote the first). **With `FOR UPDATE`**: S2 waits for S1, reads the fresh value, and the final result is `start + 15`.
5. **Last seat, naive**: `2 seat(s) taken, capacity = 1`, an inconsistent database. **Safe**: `1 seat(s) taken`, the second session receives "Offering is full".
6. **Deadlock**: PostgreSQL reports `deadlock detected` and aborts one session; the other completes.

## Concepts and how PostgreSQL handles them
| Concept | In this portfolio |
|---|---|
| ACID | Transaction scripts in `01_commit_rollback.sql`; durability comes from the write-ahead log (WAL): once `COMMIT` returns, the change survives a crash. |
| Isolation levels | PostgreSQL implements READ COMMITTED (default), REPEATABLE READ (snapshot isolation) and SERIALIZABLE. READ UNCOMMITTED behaves as READ COMMITTED, so dirty reads never occur. |
| MVCC | Readers never block writers: S1 keeps reading its snapshot while S2 updates. This is why scenario 3 needs no locks. |
| Pessimistic locking | `SELECT ... FOR UPDATE` on the offering row serialises registrations for that course (`sp_register_course`). |
| Optimistic alternative | Add a `version` column and `UPDATE ... WHERE version = :seen`; retry if 0 rows change. Better when conflicts are rare. |
| Deadlock | Prevented by taking locks in a consistent order (for example always lowest `registration_id` first); PostgreSQL detects and breaks any that still occur after `deadlock_timeout` (1 s by default). |
| SERIALIZABLE | Would also stop write skew; the application must be ready to retry on error `40001`. Not demonstrated here, a good extension. |

## Reflection prompts (answer in your own words in the final documentation)
- Why does the safe procedure lock the *offering* row rather than the student row?
- What would happen to throughput on results-release day if every read took `FOR UPDATE` locks?
- When would you choose optimistic over pessimistic control for score entry?
