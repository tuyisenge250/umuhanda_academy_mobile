import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/local_store.dart';
import '../../core/network/api_client.dart';
import 'exam_models.dart';

/// Exams the server has authorised this phone to take without internet.
///
/// The server reserves the attempts, picks the questions and signs a ticket for
/// each exam. The phone stores them and, later, sends the answers. The phone
/// never grants itself an exam and never scores one; in a chat exam it shows the
/// right answer a question came with, once that question is answered.
class OfflineExamService {
  const OfflineExamService({required this.api, required this.store});

  final ApiClient api;
  final LocalStore store;

  /// Asks for exams to take offline. Needs a connection. Uses the student's
  /// attempts right away.
  Future<int> prepare(String userId) async {
    final data = await api.post(
      'v1/offline/exam-packs',
      body: <String, Object?>{},
    );
    final packId = data.require<String>('packId');
    final tickets = data.requireObjects('tickets');
    await store.saveTickets(userId, packId, [
      for (final t in tickets)
        (
          ticketId: t.require<String>('ticketId'),
          token: t.require<String>('token'),
          questionsJson: jsonEncode(t.requireObjects('questions')),
          expiresAt: t.requireDate('expiresAt'),
        ),
    ]);
    return tickets.length;
  }

  /// Opens an offline exam. The clock starts the first time only.
  Future<ExamSession?> open(String userId, String ticketId) async {
    final t = await store.startTicket(userId, ticketId);
    if (t == null || (t.status != 'ready' && t.status != 'started')) return null;
    return sessionOf(t);
  }

  static ExamSession sessionOf(OfflineTicket t) => ExamSession(
    mode: ExamMode.offline,
    id: t.ticketId,
    durationSec: 1200,
    startedAt: t.startedAt,
    questions: (jsonDecode(t.questionsJson) as List)
        .cast<Map<String, dynamic>>()
        .map(ExamQuestion.fromJson)
        .toList(),
  );

  /// Saves the finished exam and queues it. The answer is not known yet.
  Future<void> finish({
    required String userId,
    required String ticketId,
    required Map<String, String> answers,
    int? durationSec,
  }) => store.finishTicket(
    userId: userId,
    ticketId: ticketId,
    answers: answers,
    durationSec: durationSec,
  );
}

final offlineExamServiceProvider = Provider<OfflineExamService>(
  (ref) => OfflineExamService(
    api: ref.watch(apiClientProvider),
    store: ref.watch(localStoreProvider),
  ),
);
