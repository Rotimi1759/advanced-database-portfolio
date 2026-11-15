// =====================================================================
// MIT 8103 | Portfolio 4 | 03_queries.js : CRUD and aggregation on the document model
// Run:  mongosh "mongodb://localhost:27017" --quiet --file mongo/03_queries.js > results/03_queries_output.txt
// =====================================================================
const rp = db.getSiblingDB("result_portal");
function show(title, value) { print("\n=== " + title); printjson(value); }

// Q1  Retrieve a complete transcript with ONE read (no joins) -----------------
show("Q1 transcript of CSC/2024/001", rp.transcripts.findOne({ _id: "CSC/2024/001" }));

// Q2  Honours shortlist: students with CGPA >= 3.5, best first ----------------
show("Q2 CGPA >= 3.5", rp.transcripts.find({ cgpa: { $gte: 3.5 } }, { name: 1, department: 1, cgpa: 1 })
                                     .sort({ cgpa: -1 }).toArray());

// Q3  Who took CSC301?  (query INTO the nested arrays) -------------------------
show("Q3 students who registered CSC301", rp.transcripts.find({ "terms.courses.code": "CSC301" }, { name: 1 }).toArray());

// Q4  Semester GPA recomputed inside the database ------------------------------
show("Q4 semester GPA per student (recomputed)", rp.transcripts.aggregate([
  { $unwind: "$terms" },
  { $project: { name: 1, session: "$terms.session", semester: "$terms.semester",
      gpa: { $round: [ { $divide: [
        { $sum: { $map: { input: "$terms.courses", as: "c", in: { $multiply: ["$$c.gradePoint", "$$c.units"] } } } },
        { $sum: "$terms.courses.units" } ] }, 2 ] } } },
  { $sort: { name: 1, semester: 1 } }
]).toArray());

// Q5  Pass rate per course code across all students ----------------------------
show("Q5 pass rate per course", rp.transcripts.aggregate([
  { $unwind: "$terms" }, { $unwind: "$terms.courses" },
  { $group: { _id: "$terms.courses.code",
              results: { $sum: 1 },
              passed:  { $sum: { $cond: [{ $gt: ["$terms.courses.gradePoint", 0] }, 1, 0] } },
              avgTotal:{ $avg: "$terms.courses.total" } } },
  { $project: { results: 1, passRatePct: { $round: [{ $multiply: [{ $divide: ["$passed", "$results"] }, 100] }, 1] },
                avgTotal: { $round: ["$avgTotal", 1] } } },
  { $sort: { _id: 1 } }
]).toArray());

// Q6  Average CGPA by department ----------------------------------------------
show("Q6 average CGPA per department", rp.transcripts.aggregate([
  { $group: { _id: "$department", students: { $sum: 1 }, avgCgpa: { $avg: "$cgpa" } } },
  { $project: { students: 1, avgCgpa: { $round: ["$avgCgpa", 2] } } },
  { $sort: { avgCgpa: -1 } }
]).toArray());

// Q7  Graph-style query: full prerequisite chain of CSC401 ---------------------
show("Q7 prerequisite chain of CSC401 ($graphLookup)", rp.courses.aggregate([
  { $match: { _id: "CSC401" } },
  { $graphLookup: { from: "courses", startWith: "$prerequisites", connectFromField: "prerequisites",
                    connectToField: "_id", as: "chain", depthField: "depth" } },
  { $project: { title: 1, chain: { _id: 1, depth: 1 } } }
]).toArray());

// Q8  Update: correct one exam score inside nested arrays ----------------------
show("Q8 update result", rp.transcripts.updateOne(
  { _id: "CSC/2024/002" },
  { $set: { "terms.$[t].courses.$[c].exam": 35 } },
  { arrayFilters: [ { "t.session": "2025/2026", "t.semester": 1 }, { "c.code": "CSC201" } ] }));
// NOTE: total, letter, gradePoint, gpa and cgpa are now STALE. In the relational model a
// trigger recomputes them; in MongoDB the application (or an update pipeline) must.
// This is the main cost of denormalisation: faster reads, harder consistent writes.

// Q9  Polymorphic catalogue: only some courses have lab hours -------------------
show("Q9 courses with labHours (attribute exists only on some documents)",
     rp.courses.find({ labHours: { $exists: true } }, { title: 1, labHours: 1 }).toArray());
