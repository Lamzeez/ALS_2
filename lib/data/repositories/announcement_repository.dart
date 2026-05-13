import 'dart:convert';
import 'package:drift/drift.dart';
import '../local/app_database.dart';

class AnnouncementRepository {
  final AppDatabase db;

  AnnouncementRepository(this.db);

  // Watch announcements for a specific subject
  Stream<List<Announcement>> watchAnnouncements(String subjectId) {
    return (db.select(db.announcementsTable)
      ..where((t) => t.subjectId.equals(subjectId))
      ..orderBy([(t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)]))
      .watch();
  }

  // Watch ALL announcements for a student (across all enrolled subjects)
  Stream<List<Announcement>> watchStudentAnnouncements(String studentId) {
    final query = db.select(db.announcementsTable).join([
      innerJoin(db.enrollmentsTable, db.enrollmentsTable.subjectId.equalsExp(db.announcementsTable.subjectId)),
    ]) ..where(db.enrollmentsTable.studentId.equals(studentId))
       ..orderBy([OrderingTerm(expression: db.announcementsTable.createdAt, mode: OrderingMode.desc)]);

    return query.watch().map((rows) => rows.map((row) => row.readTable(db.announcementsTable)).toList());
  }

  // Create announcement (Offline first)
  Future<void> createAnnouncement({
    required String subjectId,
    required String teacherId,
    required String title,
    required String content,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final announcement = AnnouncementsTableCompanion.insert(
      id: id,
      subjectId: subjectId,
      teacherId: teacherId,
      title: title,
      content: content,
      createdAt: Value(DateTime.now()),
    );

    await db.into(db.announcementsTable).insert(announcement);

    // Queue for sync
    await db.into(db.syncQueueTable).insert(SyncQueueTableCompanion.insert(
      tableSource: 'announcements',
      action: 'INSERT',
      recordId: id,
      payload: jsonEncode({
        'id': id,
        'subject_id': subjectId,
        'teacher_id': teacherId,
        'title': title,
        'content': content,
      }),
    ));
  }
}
