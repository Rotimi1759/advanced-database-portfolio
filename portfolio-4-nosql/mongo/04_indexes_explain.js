// =====================================================================
// MIT 8103 | Portfolio 4 | 04_indexes_explain.js : indexes and query plans in MongoDB
// Run:  mongosh "mongodb://localhost:27017" --quiet --file mongo/04_indexes_explain.js > results/04_indexes_explain_output.txt
// Tip: import the larger export first (see README) so the difference is visible.
// =====================================================================
const rp = db.getSiblingDB("result_portal");

function plan(label, cursor) {
  const e = cursor.explain("executionStats");
  const s = e.executionStats;
  const stage = JSON.stringify(e.queryPlanner.winningPlan).match(/COLLSCAN|IXSCAN/g) || ["?"];
  print(label.padEnd(46) + " stage=" + stage.join("+").padEnd(12) +
        " docsExamined=" + String(s.totalDocsExamined).padEnd(7) +
        " keysExamined=" + String(s.totalKeysExamined).padEnd(7) +
        " returned=" + String(s.nReturned).padEnd(6) + " ms=" + s.executionTimeMillis);
}
function run(title) {
  print("\n--- " + title);
  plan("find cgpa >= 3.5 sort cgpa desc",          rp.transcripts.find({ cgpa: { $gte: 3.5 } }).sort({ cgpa: -1 }));
  plan("find terms.courses.code = CSC301",         rp.transcripts.find({ "terms.courses.code": "CSC301" }));
  plan("find department=CSC sort cgpa desc",       rp.transcripts.find({ department: "CSC" }).sort({ cgpa: -1 }));
  plan("courses: prerequisites contains CSC201",   rp.courses.find({ prerequisites: "CSC201" }));
}

rp.transcripts.dropIndexes();
rp.courses.dropIndexes();
run("BEFORE indexes (only the default _id index)");

rp.transcripts.createIndex({ cgpa: -1 });
rp.transcripts.createIndex({ "terms.courses.code": 1 });        // multikey index over nested arrays
rp.transcripts.createIndex({ department: 1, cgpa: -1 });        // compound: equality then sort
rp.courses.createIndex({ prerequisites: 1 });                   // multikey on the prerequisite array
print("\nIndexes on transcripts: " + rp.transcripts.getIndexes().map(i => i.name).join(", "));

run("AFTER indexes");
