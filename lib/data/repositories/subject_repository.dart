import 'dart:convert';
import 'package:drift/drift.dart';
import '../local/app_database.dart';

class SubjectRepository {
  final AppDatabase db;

  SubjectRepository(this.db);

  // Get subjects from local database
  Stream<List<Subject>> watchEnrolledSubjects(String studentId) {
    return (db.select(db.subjectsTable).join([
      innerJoin(db.enrollmentsTable, db.enrollmentsTable.subjectId.equalsExp(db.subjectsTable.id)),
    ]) ..where(db.enrollmentsTable.studentId.equals(studentId)))
    .watch()
    .map((rows) => rows.map((row) => row.readTable(db.subjectsTable)).toList());
  }

  // Search subjects in the ALS Center (Local first)
  Future<List<Subject>> searchSubjects(String query, String alsCenterId) async {
    return (db.select(db.subjectsTable)
      ..where((t) => t.alsCenterId.equals(alsCenterId) & 
                     (t.code.like('%$query%') | t.description.like('%$query%'))))
      .get();
  }

  // Enroll in a subject (Offline first)
  Future<void> enroll(String studentId, String subjectId, String enteredPassword) async {
    // 1. Verify password locally
    final subject = await (db.select(db.subjectsTable)..where((t) => t.id.equals(subjectId))).getSingle();
    if (subject.password != enteredPassword) {
      throw Exception('Incorrect password');
    }

    // 2. Create enrollment locally
    final enrollmentId = DateTime.now().millisecondsSinceEpoch.toString(); 
    final enrollment = EnrollmentsTableCompanion.insert(
      id: enrollmentId,
      studentId: studentId,
      subjectId: subjectId,
      enrolledAt: Value(DateTime.now()),
    );

    await db.into(db.enrollmentsTable).insert(enrollment);

    // 3. Queue for sync
    await db.into(db.syncQueueTable).insert(SyncQueueTableCompanion.insert(
      tableSource: 'enrollments',
      action: 'INSERT',
      recordId: enrollmentId,
      payload: jsonEncode({
        'id': enrollmentId,
        'student_id': studentId,
        'subject_id': subjectId,
      }),
    ));
  }
}
