import 'package:drift/drift.dart';
import 'connection/connection_unsupported.dart'
    if (dart.library.js_util) 'connection/connection_web.dart'
    if (dart.library.io) 'connection/connection_mobile.dart';

part 'app_database.g.dart';

@DataClassName('Profile')
class ProfilesTable extends Table {
  @override String get tableName => 'profiles';
  TextColumn get id => text()(); 
  TextColumn get email => text()();
  TextColumn get fullName => text()();
  TextColumn get role => text()();
  TextColumn get alsCenterId => text().nullable()();
  BoolColumn get isVerified => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('AlsCenter')
class AlsCentersTable extends Table {
  @override String get tableName => 'als_centers';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get location => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get adminId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('CoreSubject')
class CoreSubjectsTable extends Table {
  @override String get tableName => 'core_subjects';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get alsCenterId => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('Subject')
class SubjectsTable extends Table {
  @override String get tableName => 'subjects';
  TextColumn get id => text()();
  TextColumn get teacherId => text()();
  TextColumn get alsCenterId => text()(); 
  TextColumn get coreSubjectId => text()();
  TextColumn get code => text()();
  TextColumn get description => text().nullable()();
  TextColumn get password => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('Enrollment')
class EnrollmentsTable extends Table {
  @override String get tableName => 'enrollments';
  TextColumn get id => text()();
  TextColumn get studentId => text()();
  TextColumn get subjectId => text()();
  DateTimeColumn get enrolledAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('LearningMaterial')
class LearningMaterialsTable extends Table {
  @override String get tableName => 'learning_materials';
  TextColumn get id => text()();
  TextColumn get subjectId => text()();
  TextColumn get title => text()();
  TextColumn get fileType => text()();
  TextColumn get fileUrl => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('Lesson')
class LessonsTable extends Table {
  @override String get tableName => 'lessons';
  TextColumn get id => text()();
  TextColumn get subjectId => text()();
  TextColumn get title => text()();
  TextColumn get content => text().nullable()();
  IntColumn get orderIndex => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('Announcement')
class AnnouncementsTable extends Table {
  @override String get tableName => 'announcements';
  TextColumn get id => text()();
  TextColumn get subjectId => text()();
  TextColumn get teacherId => text()();
  TextColumn get title => text()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('StudentProgressRecord')
class StudentProgressTable extends Table {
  @override String get tableName => 'student_progress';
  TextColumn get id => text()();
  TextColumn get studentId => text()();
  TextColumn get lessonId => text()();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override Set<Column> get primaryKey => {id};
}

@DataClassName('SyncItem')
class SyncQueueTable extends Table {
  @override String get tableName => 'sync_queue';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get tableSource => text()();
  TextColumn get action => text()();
  TextColumn get recordId => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [
  ProfilesTable,
  AlsCentersTable,
  CoreSubjectsTable,
  SubjectsTable,
  EnrollmentsTable,
  LearningMaterialsTable,
  LessonsTable,
  AnnouncementsTable,
  StudentProgressTable,
  SyncQueueTable
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  @override
  int get schemaVersion => 1;
}
