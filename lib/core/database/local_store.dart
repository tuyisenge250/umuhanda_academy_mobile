import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/random_id.dart';
import 'app_database.dart';

/// Everything the app keeps on the phone, behind questions the rest of the app
/// asks in its own words. Every row belongs to one student, and every query
/// takes the student's id: one student's saved exams are never offered to the
/// next person who signs in.
class LocalStore {
  LocalStore(this.db, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _now;

  // ---- answers given so far ------------------------------------------------

  /// Without a [style], the one already saved is kept.
  Future<void> saveDraft(
    String userId,
    String examId,
    Map<String, String> answers, {
    String? style,
  }) => db
      .into(db.examDrafts)
      .insertOnConflictUpdate(
        ExamDraftsCompanion.insert(
          attemptId: examId,
          userId: userId,
          answersJson: jsonEncode(answers),
          updatedAt: _now(),
          style: Value.absentIfNull(style),
        ),
      );

  Future<String?> draftStyle(String userId, String examId) async =>
      (await (db.select(db.examDrafts)..where(
                (t) => t.attemptId.equals(examId) & t.userId.equals(userId),
              ))
              .getSingleOrNull())
          ?.style;

  Future<Map<String, String>?> loadDraft(String userId, String examId) async {
    final row =
        await (db.select(db.examDrafts)..where(
              (t) => t.attemptId.equals(examId) & t.userId.equals(userId),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    return (jsonDecode(row.answersJson) as Map).cast<String, String>();
  }

  Future<void> clearDraft(String userId, String examId) =>
      (db.delete(db.examDrafts)
            ..where((t) => t.attemptId.equals(examId) & t.userId.equals(userId)))
          .go();

  /// The newest unfinished online exam, if one was saved recently enough to
  /// still be open (an exam lasts 20 minutes).
  Future<String?> openOnlineDraft(String userId) async {
    final since = _now().subtract(const Duration(minutes: 25));
    final tickets = (await _ticketIds(userId)).toSet();
    final rows =
        await (db.select(db.examDrafts)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    // A timed exam is over after its 20 minutes; a chat waits.
                    (t.updatedAt.isBiggerOrEqualValue(since) | t.style.equals('chat')),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
            .get();
    for (final row in rows) {
      if (!tickets.contains(row.attemptId)) return row.attemptId;
    }
    return null;
  }

  Future<List<String>> _ticketIds(String userId) async => (await (db.select(
    db.offlineTickets,
  )..where((t) => t.userId.equals(userId))).get()).map((t) => t.ticketId).toList();

  // ---- offline exams -------------------------------------------------------

  Future<void> saveTickets(
    String userId,
    String packId,
    List<
      ({
        String ticketId,
        String token,
        String questionsJson,
        DateTime expiresAt,
      })
    >
    tickets,
  ) => db.batch((batch) {
    for (final t in tickets) {
      batch.insert(
        db.offlineTickets,
        OfflineTicketsCompanion.insert(
          ticketId: t.ticketId,
          userId: userId,
          packId: packId,
          token: t.token,
          questionsJson: t.questionsJson,
          expiresAt: t.expiresAt,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
  });

  Stream<List<OfflineTicket>> watchTickets(String userId) =>
      (db.select(db.offlineTickets)
            ..where((t) => t.userId.equals(userId))
            ..orderBy([(t) => OrderingTerm.asc(t.expiresAt)]))
          .watch();

  Future<List<OfflineTicket>> tickets(String userId) =>
      (db.select(db.offlineTickets)..where((t) => t.userId.equals(userId))).get();

  Future<OfflineTicket?> ticket(String userId, String ticketId) =>
      (db.select(db.offlineTickets)..where(
            (t) => t.ticketId.equals(ticketId) & t.userId.equals(userId),
          ))
          .getSingleOrNull();

  /// Records when the exam was opened, once. Opening it again continues the
  /// same clock: leaving and returning does not buy more time.
  Future<OfflineTicket?> startTicket(String userId, String ticketId) async {
    final t = await ticket(userId, ticketId);
    if (t == null || (t.status != 'ready' && t.status != 'started')) return t;
    if (t.status == 'ready') {
      await (db.update(db.offlineTickets)
            ..where((x) => x.ticketId.equals(ticketId)))
          .write(
        OfflineTicketsCompanion(
          status: const Value('started'),
          startedAt: Value(_now()),
        ),
      );
    }
    return ticket(userId, ticketId);
  }

  /// Saves the finished offline exam AND queues it for sending, in one
  /// transaction: there is never an answered exam that is not queued.
  Future<String> finishTicket({
    required String userId,
    required String ticketId,
    required Map<String, String> answers,
    // Not known for a chat, which has no clock.
    int? durationSec,
  }) => db.transaction(() async {
    final t = await ticket(userId, ticketId);
    if (t == null) throw StateError('unknown ticket');
    if (t.status != 'ready' && t.status != 'started') {
      throw StateError('ticket already finished');
    }
    final operationId = newOperationId();
    await (db.update(db.offlineTickets)
          ..where((x) => x.ticketId.equals(ticketId)))
        .write(
      OfflineTicketsCompanion(
        status: const Value('answered'),
        answersJson: Value(jsonEncode(answers)),
        durationSec: Value(durationSec),
      ),
    );
    await enqueue(
      userId: userId,
      operationId: operationId,
      type: 'EXAM_SUBMIT',
      payload: {
        'ticketId': ticketId,
        'ticketToken': t.token,
        'answers': answers,
        'durationSec': ?durationSec,
      },
    );
    await clearDraft(userId, ticketId);
    return operationId;
  });

  Future<void> markTicketSynced(String ticketId, String resultJson) =>
      (db.update(db.offlineTickets)..where((x) => x.ticketId.equals(ticketId)))
          .write(
        OfflineTicketsCompanion(
          status: const Value('synced'),
          resultJson: Value(resultJson),
        ),
      );

  Future<void> markTicketRejected(String ticketId, String reason) =>
      (db.update(db.offlineTickets)..where((x) => x.ticketId.equals(ticketId)))
          .write(
        OfflineTicketsCompanion(
          status: const Value('rejected'),
          rejectReason: Value(reason),
        ),
      );

  Future<void> deleteTicket(String ticketId) =>
      (db.delete(db.offlineTickets)..where((x) => x.ticketId.equals(ticketId))).go();

  // ---- the queue of things to send ----------------------------------------

  Future<void> enqueue({
    required String userId,
    required String operationId,
    required String type,
    required Map<String, Object?> payload,
  }) => db
      .into(db.pendingOperations)
      .insert(
        PendingOperationsCompanion.insert(
          operationId: operationId,
          userId: userId,
          type: type,
          payloadJson: jsonEncode(payload),
          createdAt: _now(),
        ),
      );

  Future<List<PendingOperation>> pending(String userId, {int limit = 50}) =>
      (db.select(db.pendingOperations)
            ..where((t) => t.userId.equals(userId) & t.status.equals('pending'))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
            ..limit(limit))
          .get();

  Future<int> pendingCount(String userId) async {
    final count = db.pendingOperations.operationId.count();
    final row =
        await (db.selectOnly(db.pendingOperations)
              ..addColumns([count])
              ..where(
                db.pendingOperations.userId.equals(userId) &
                    db.pendingOperations.status.equals('pending'),
              ))
            .getSingle();
    return row.read(count) ?? 0;
  }

  Future<List<PendingOperation>> rejected(String userId) =>
      (db.select(db.pendingOperations)
            ..where((t) => t.userId.equals(userId) & t.status.equals('rejected')))
          .get();

  Stream<int> watchPendingCount(String userId) {
    final count = db.pendingOperations.operationId.count();
    return (db.selectOnly(db.pendingOperations)
          ..addColumns([count])
          ..where(
            db.pendingOperations.userId.equals(userId) &
                db.pendingOperations.status.equals('pending'),
          ))
        .watchSingle()
        .map((row) => row.read(count) ?? 0);
  }

  Stream<List<PendingOperation>> watchRejected(String userId) =>
      (db.select(db.pendingOperations)
            ..where((t) => t.userId.equals(userId) & t.status.equals('rejected')))
          .watch();

  Future<void> noteAttempt(Iterable<String> operationIds) async {
    for (final id in operationIds) {
      await db.customUpdate(
        'UPDATE pending_operations SET attempts = attempts + 1 WHERE operation_id = ?',
        variables: [Variable.withString(id)],
        updates: {db.pendingOperations},
      );
    }
  }

  Future<void> removeOperation(String operationId) => (db.delete(
    db.pendingOperations,
  )..where((t) => t.operationId.equals(operationId))).go();

  Future<void> rejectOperation(String operationId, String error) =>
      (db.update(db.pendingOperations)
            ..where((t) => t.operationId.equals(operationId)))
          .write(
        PendingOperationsCompanion(
          status: const Value('rejected'),
          lastError: Value(error),
        ),
      );

  // ---- downloaded lesson files --------------------------------------------

  Future<void> saveFile({
    required String userId,
    required String resourceId,
    required String title,
    required String localPath,
    required int bytes,
  }) => db
      .into(db.downloadedFiles)
      .insertOnConflictUpdate(
        DownloadedFilesCompanion.insert(
          resourceId: resourceId,
          userId: userId,
          title: title,
          localPath: localPath,
          bytes: bytes,
          downloadedAt: _now(),
        ),
      );

  Stream<List<DownloadedFile>> watchFiles(String userId) => (db.select(
    db.downloadedFiles,
  )..where((t) => t.userId.equals(userId))).watch();

  Future<DownloadedFile?> file(String userId, String resourceId) =>
      (db.select(db.downloadedFiles)..where(
            (t) => t.resourceId.equals(resourceId) & t.userId.equals(userId),
          ))
          .getSingleOrNull();

  Future<void> deleteFile(String userId, String resourceId) =>
      (db.delete(db.downloadedFiles)..where(
            (t) => t.resourceId.equals(resourceId) & t.userId.equals(userId),
          ))
          .go();
}

final localStoreProvider = Provider<LocalStore>(
  (ref) => LocalStore(ref.watch(appDatabaseProvider)),
);
