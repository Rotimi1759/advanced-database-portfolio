#!/usr/bin/env bash
# Runs the whole of Portfolio 2 and saves the evidence into ./results
# Usage:  export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=... PGDATABASE=portal
#         bash run_portfolio2.sh
# Prerequisite: Portfolio 1 scripts 01 and 02 have been run on the same database.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p results
P="psql -v ON_ERROR_STOP=1 -X"

echo ">> 1/5 generating bulk data (about a minute)"
$P -q -f sql/00_bulk_data.sql | tee results/00_row_counts.txt

echo ">> 2/5 baseline query results + timings"
$P -f sql/01_queries.sql > results/01_query_results.txt

echo ">> 3/5 baseline execution plans (no extra indexes)"
$P -c "DROP INDEX IF EXISTS result_portal.idx_registration_offering, result_portal.idx_grade_failed_score, result_portal.idx_student_lower_email, result_portal.idx_course_offering_term;" \
   -c "DROP MATERIALIZED VIEW IF EXISTS result_portal.mv_department_term_stats, result_portal.mv_student_cgpa;" -q
$P -f sql/02_explain_baseline.sql > results/02_explain_baseline.txt

echo ">> 4/5 creating indexes and materialised views"
$P -f sql/03_optimisation.sql | tee results/03_optimisation_output.txt

echo ">> 5/5 optimised execution plans"
$P -f sql/04_explain_optimised.sql > results/04_explain_optimised.txt

echo
echo "Execution times (ms) - baseline vs optimised:"
for f in results/02_explain_baseline.txt results/04_explain_optimised.txt; do
  echo "--- $f"; grep -E '^Q[0-9]|Execution Time' "$f" | cut -c1-80
done
echo "Done. Now take screenshots of the plans and fill in performance-analysis.md"
