import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

/// Changes made offline that the server has not acknowledged yet. A row stays
/// until the server says it has been applied or refused: nothing is dropped
/// because a connection failed.
class PendingOperations extends Table {
  /// Generated on the phone. The server uses it to apply an operation once,
  /// however many times it is sent.
  TextColumn get operationId => text()();
  TextColumn get userId => text()();

  /// `EXAM_SUBMIT` or `LESSON_PROGRESS`.
  TextColumn get type => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// `pending`, or `rejected` once the server refused it for good.
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {operationId};
}

/// One exam the server authorised for this phone to take offline. The questions
/// carry their right answers for the chat exam; the server alone grades.
class OfflineTickets extends Table {
  TextColumn get ticketId => text()();
  TextColumn get userId => text()();
  TextColumn get packId => text()();

  /// The server-signed ticket. Only the server can check it.
  TextColumn get token => text()();
  TextColumn get questionsJson => text()();
  DateTimeColumn get expiresAt => dateTime()();

  /// `ready`, `started`, `answered` (waiting to be sent), `synced`, `rejected`.
  TextColumn get status => text().withDefault(const Constant('ready'))();
  DateTimeColumn get startedAt => dateTime().nullable()();
  TextColumn get answersJson => text().nullable()();
  IntColumn get durationSec => integer().nullable()();

  /// Filled in from the server's answer once the exam has been graded there.
  TextColumn get resultJson => text().nullable()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {ticketId};
}

/// Answers given so far in an online exam, so closing the app loses nothing.
class ExamDrafts extends Table {
  TextColumn get attemptId => text()();
  TextColumn get userId => text()();
  TextColumn get answersJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  /// How the student chose to take it (an `ExamStyle` name). Also kept for an
  /// offline exam, whose draft uses the ticket id.
  TextColumn get style => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {attemptId};
}

/// Lesson files saved for offline reading.
class DownloadedFiles extends Table {
  TextColumn get resourceId => text()();
  TextColumn get userId => text()();
  TextColumn get title => text()();
  TextColumn get localPath => text()();
  IntColumn get bytes => integer()();
  DateTimeColumn get downloadedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {resourceId, userId};
}

@DriftDatabase(
  tables: [PendingOperations, OfflineTickets, ExamDrafts, DownloadedFiles],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The real database file in the app's private storage.
  AppDatabase.onDevice() : super(driftDatabase(name: 'umuhanda'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // 2: remember whether an open exam is a chat. Everything saved is kept.
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(examDrafts, examDrafts.style);
    },
  );
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.onDevice();
  ref.onDispose(db.close);
  return db;
});
