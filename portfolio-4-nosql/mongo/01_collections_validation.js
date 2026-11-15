// =====================================================================
// MIT 8103 | Portfolio 4 | 01_collections_validation.js   (MongoDB 6/7, mongosh)
// Run:  mongosh "mongodb://localhost:27017" --quiet --file mongo/01_collections_validation.js
// Creates the collections with schema validation.
//   transcripts : one document per student, results EMBEDDED by term (read-optimised)
//   courses     : flexible course catalogue with prerequisites (polymorphic attributes)
// =====================================================================
const rp = db.getSiblingDB("result_portal");
rp.transcripts.drop();
rp.courses.drop();

rp.createCollection("transcripts", {
  validator: { $jsonSchema: {
    bsonType: "object",
    required: ["_id", "name", "programme", "department", "terms"],
    properties: {
      _id:        { bsonType: "string", description: "matric number" },
      name:       { bsonType: "string" },
      programme:  { bsonType: "string" },
      department: { bsonType: "string" },
      entryYear:  { bsonType: "number" },
      cgpa:       { bsonType: ["number", "null"], minimum: 0, maximum: 5 },
      terms: {
        bsonType: "array",
        items: {
          bsonType: "object",
          required: ["session", "semester", "courses"],
          properties: {
            session:  { bsonType: "string", pattern: "^[0-9]{4}/[0-9]{4}$" },
            semester: { bsonType: "number", enum: [1, 2] },
            gpa:      { bsonType: ["number", "null"], minimum: 0, maximum: 5 },
            courses: {
              bsonType: "array",
              items: {
                bsonType: "object",
                required: ["code", "units", "total", "letter", "gradePoint"],
                properties: {
                  code:       { bsonType: "string", pattern: "^[A-Z]{3}[0-9]{3}$" },
                  units:      { bsonType: "number", minimum: 1, maximum: 6 },
                  ca:         { bsonType: "number", minimum: 0, maximum: 30 },
                  exam:       { bsonType: "number", minimum: 0, maximum: 70 },
                  total:      { bsonType: "number", minimum: 0, maximum: 100 },
                  letter:     { enum: ["A", "B", "C", "D", "E", "F"] },
                  gradePoint: { bsonType: "number", minimum: 0, maximum: 5 }
                }
              }
            }
          }
        }
      }
    }
  } },
  validationLevel: "strict",
  validationAction: "error"
});

rp.createCollection("courses");   // flexible catalogue: no rigid validator, attributes differ by department

print("Collections: " + rp.getCollectionNames().join(", "));

// ---- Proof that validation works: this insert must be REJECTED (total = 150) ----
try {
  rp.transcripts.insertOne({
    _id: "BAD/0000/000", name: "Test", programme: "P", department: "CSC",
    terms: [{ session: "2025/2026", semester: 1,
              courses: [{ code: "CSC101", units: 3, total: 150, letter: "A", gradePoint: 5 }] }]
  });
  print("FAIL: invalid document was accepted");
} catch (e) {
  print("PASS: invalid document rejected -> " + e.codeName);
}
