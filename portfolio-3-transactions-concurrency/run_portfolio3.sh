#!/usr/bin/env bash
# Runs Portfolio 3 and saves evidence in ./results.  Needs bash (Linux, macOS, WSL or Git Bash on Windows).
# Usage:  export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=... PGDATABASE=portal
#         bash run_portfolio3.sh
# Prerequisite: Portfolio 1 scripts 01 and 02 loaded, plus either the seed (03) or the bulk data (P2).
set -uo pipefail
cd "$(dirname "$0")"
mkdir -p results
Q="psql -X -q"
sql() { $Q -At -c "$1"; }
S=sql

echo ">> setup"
psql -X -q -v ON_ERROR_STOP=1 -f sql/00_setup.sql > results/00_setup.txt 2>&1

echo ">> 1. commit / rollback / savepoint"
$Q -f sql/01_commit_rollback.sql > results/01_commit_rollback.txt 2>&1

RID=$(sql "SELECT registration_id FROM result_portal.grade WHERE exam_score <= 50 ORDER BY 1 LIMIT 1")
RID2=$(sql "SELECT registration_id FROM result_portal.grade WHERE exam_score <= 50 AND registration_id > $RID ORDER BY 1 LIMIT 1")
ORIG=$(sql "SELECT exam_score FROM result_portal.grade WHERE registration_id = $RID")
reset() { sql "UPDATE result_portal.grade SET exam_score = $ORIG WHERE registration_id = $RID" >/dev/null; }

{
echo "=== ISOLATION: does a transaction see another session's committed change?"
for iso in "READ COMMITTED" "REPEATABLE READ"; do
  echo; echo "##### S1 uses $iso (row $RID, original exam_score $ORIG)"
  $Q -v "iso=$iso" -v rid=$RID -f sql/10_session_isolation_reader.sql > /tmp/p3_s1.out 2>&1 &
  sleep 1
  $Q -v rid=$RID -f sql/11_session_isolation_writer.sql 2>&1
  wait
  cat /tmp/p3_s1.out
  reset
done
} > results/02_isolation_levels.txt 2>&1

{
echo "=== LOST UPDATE: two lecturers/officers adjust the same score at the same time"
echo "Expected result if both changes survive: $ORIG + 5 + 10 = $(echo "$ORIG + 15" | bc 2>/dev/null || echo "orig+15")"
for mode in "" "FOR UPDATE"; do
  echo; echo "##### lock='${mode:-none}'  (none = plain SELECT; FOR UPDATE = row lock)"
  reset
  $Q -v rid=$RID -v bump=5  -v "lock=$mode" -v who=S1 -f sql/20_session_lostupdate.sql 2>&1 &
  $Q -v rid=$RID -v bump=10 -v "lock=$mode" -v who=S2 -f sql/20_session_lostupdate.sql 2>&1 &
  wait
  echo "FINAL exam_score = $(sql "SELECT exam_score FROM result_portal.grade WHERE registration_id = $RID")"
done
reset
} > results/03_lost_update.txt 2>&1

OFF=$(sql "SELECT id FROM result_portal.p3_ctx WHERE name='offering_cap1'")
{
echo "=== LAST SEAT: offering $OFF has capacity 1; students 1 and 2 register at the same moment"
for mode in naive safe; do
  echo; echo "##### procedure = $mode"
  sql "DELETE FROM result_portal.registration WHERE offering_id = $OFF" >/dev/null
  if [ "$mode" = naive ]; then NV="-v naive=1"; else NV=""; fi
  $Q $NV -v stu=1 -v off=$OFF -v who=S1 -f sql/30_session_seat.sql 2>&1 &
  $Q $NV -v stu=2 -v off=$OFF -v who=S2 -f sql/30_session_seat.sql 2>&1 &
  wait
  echo "RESULT: $(sql "SELECT COUNT(*) FROM result_portal.registration WHERE offering_id=$OFF AND status='REGISTERED'") seat(s) taken, capacity = 1"
done
sql "DELETE FROM result_portal.registration WHERE offering_id = $OFF" >/dev/null
} > results/04_last_seat_race.txt 2>&1

{
echo "=== DEADLOCK: two sessions update rows $RID and $RID2 in opposite order"
$Q -v first=$RID  -v second=$RID2 -v who=S1 -f sql/40_session_deadlock.sql 2>&1 &
$Q -v first=$RID2 -v second=$RID  -v who=S2 -f sql/40_session_deadlock.sql 2>&1 &
wait
} > results/05_deadlock.txt 2>&1

for f in results/0[1-5]*.txt; do echo; echo "################ $f"; cat "$f"; done
echo; echo "Done. Screenshot the outputs above (or open results/*.txt) for your LMS documentation."
