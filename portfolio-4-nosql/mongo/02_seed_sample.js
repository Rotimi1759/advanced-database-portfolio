// =====================================================================
// MIT 8103 | Portfolio 4 | 02_seed_sample.js
// Small hand-written data set so Portfolio 4 works even without the PostgreSQL export.
// For the full data set use data/export_transcripts.sql + mongoimport (see README).
// Run:  mongosh "mongodb://localhost:27017" --quiet --file mongo/02_seed_sample.js
// =====================================================================
const rp = db.getSiblingDB("result_portal");

rp.courses.deleteMany({});
rp.courses.insertMany([
  { _id: "CSC201", title: "Data Structures and Algorithms", units: 3, level: 200, department: "CSC", prerequisites: [] },
  { _id: "CSC301", title: "Database Management Systems",    units: 3, level: 300, department: "CSC", prerequisites: ["CSC201"],
    topics: ["relational model", "SQL", "transactions", "NoSQL"], deliveryModes: ["lecture", "lab"], labHours: 24 },
  { _id: "CSC302", title: "Operating Systems",              units: 3, level: 300, department: "CSC", prerequisites: ["CSC201"],
    topics: ["processes", "memory", "file systems"] },
  { _id: "CSC401", title: "Software Engineering",           units: 3, level: 400, department: "CSC", prerequisites: ["CSC301", "CSC302"],
    projectBased: true, teamSize: 4 },
  { _id: "MTH201", title: "Linear Algebra",                 units: 3, level: 200, department: "MTH", prerequisites: [] },
  { _id: "MTH202", title: "Real Analysis I",                units: 3, level: 200, department: "MTH", prerequisites: [] },
  { _id: "MTH301", title: "Numerical Analysis",             units: 3, level: 300, department: "MTH", prerequisites: ["MTH201", "MTH202"] },
  { _id: "EEE201", title: "Circuit Theory",                 units: 3, level: 200, department: "EEE", prerequisites: [], labHours: 30 },
  { _id: "EEE202", title: "Digital Electronics",            units: 3, level: 200, department: "EEE", prerequisites: [], labHours: 30 },
  { _id: "EEE301", title: "Control Systems",                units: 3, level: 300, department: "EEE", prerequisites: ["EEE201", "EEE202"] },
  { _id: "BUS201", title: "Principles of Management",       units: 3, level: 200, department: "BUS", prerequisites: [] },
  { _id: "BUS301", title: "Marketing Strategy",             units: 2, level: 300, department: "BUS", prerequisites: ["BUS201"],
    caseStudies: ["telecoms", "fintech"] }
]);

function c(code, title, units, ca, exam) {
  const total = ca + exam;
  const scale = total >= 70 ? ["A", 5] : total >= 60 ? ["B", 4] : total >= 50 ? ["C", 3]
              : total >= 45 ? ["D", 2] : total >= 40 ? ["E", 1] : ["F", 0];
  return { code, title, units, ca, exam, total, letter: scale[0], gradePoint: scale[1] };
}
function term(session, semester, courses) {
  const u = courses.reduce((s, x) => s + x.units, 0);
  const p = courses.reduce((s, x) => s + x.units * x.gradePoint, 0);
  return { session, semester, gpa: Math.round(100 * p / u) / 100, courses };
}
function student(id, name, programme, dept, entryYear, terms) {
  const all = terms.flatMap(t => t.courses);
  const u = all.reduce((s, x) => s + x.units, 0);
  const p = all.reduce((s, x) => s + x.units * x.gradePoint, 0);
  return { _id: id, name, programme, department: dept, entryYear, cgpa: Math.round(100 * p / u) / 100, terms };
}

rp.transcripts.deleteMany({});
rp.transcripts.insertMany([
  student("CSC/2024/001", "Oluwaseun Adeyemi", "B.Sc. Computer Science", "CSC", 2024, [
    term("2025/2026", 1, [c("CSC201", "Data Structures and Algorithms", 3, 29, 48), c("CSC301", "Database Management Systems", 3, 26, 43)]),
    term("2025/2026", 2, [c("CSC302", "Operating Systems", 3, 22, 20), c("CSC401", "Software Engineering", 3, 25, 51)])]),
  student("CSC/2024/002", "Amina Suleiman", "B.Sc. Computer Science", "CSC", 2024, [
    term("2025/2026", 1, [c("CSC201", "Data Structures and Algorithms", 3, 20, 31), c("CSC301", "Database Management Systems", 3, 18, 26)]),
    term("2025/2026", 2, [c("CSC302", "Operating Systems", 3, 27, 44), c("CSC401", "Software Engineering", 3, 19, 38)])]),
  student("MTH/2024/001", "Zainab Lawal", "B.Sc. Mathematics", "MTH", 2024, [
    term("2025/2026", 1, [c("MTH201", "Linear Algebra", 3, 24, 40), c("MTH202", "Real Analysis I", 3, 14, 21)]),
    term("2025/2026", 2, [c("MTH301", "Numerical Analysis", 3, 28, 52)])]),
  student("EEE/2024/001", "Bamidele Fashola", "B.Sc. Electrical and Electronic Engineering", "EEE", 2024, [
    term("2025/2026", 1, [c("EEE201", "Circuit Theory", 3, 30, 60), c("EEE202", "Digital Electronics", 3, 25, 41)]),
    term("2025/2026", 2, [c("EEE301", "Control Systems", 3, 12, 25)])]),
  student("BUS/2024/001", "Chiamaka Okafor", "B.Sc. Business Administration", "BUS", 2024, [
    term("2025/2026", 1, [c("BUS201", "Principles of Management", 3, 21, 39)]),
    term("2025/2026", 2, [c("BUS301", "Marketing Strategy", 2, 26, 47)])])
]);

print("transcripts: " + rp.transcripts.countDocuments() + ", courses: " + rp.courses.countDocuments());
