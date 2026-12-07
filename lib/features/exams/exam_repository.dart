import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import 'exam_models.dart';

/// Online exams. The server picks the questions, keeps the deadline and does
/// the grading; the app only shows questions and sends answers.
class ExamRepository {
  const ExamRepository(this._api);

  final ApiClient _api;

  /// Spends one attempt. Sending the same [idempotencyKey] again returns the
  /// same exam without spending another, so a retry after a dropped connection
  /// is safe. An [untimed] exam (the chat) has no deadline.
  Future<ExamSession> start({required String idempotencyKey, bool untimed = false}) async {
    final data = await _api.post(
      'v1/examinations/attempts',
      headers: {'Idempotency-Key': idempotencyKey},
      body: untimed ? {'untimed': true} : null,
    );
    return ExamSession.fromAttempt(data);
  }

  Future<ExamSession> resume(String attemptId) async => ExamSession.fromAttempt(
    await _api.get('v1/examinations/attempts/${Uri.encodeComponent(attemptId)}'),
  );

  /// For a chat exam: shows one question's right answer, which makes the
  /// student's answer final. Asking again returns the first choice.
  Future<RevealedAnswer> reveal({
    required String attemptId,
    required String questionId,
    required String optionId,
  }) async => RevealedAnswer.fromJson(
    await _api.post(
      'v1/examinations/attempts/${Uri.encodeComponent(attemptId)}/reveal',
      body: {'questionId': questionId, 'optionId': optionId},
    ),
  );

  /// Sending it twice returns the same result.
  Future<ExamResult> submit({
    required String attemptId,
    required Map<String, String> answers,
    int? durationSec,
  }) async => ExamResult.fromJson(
    await _api.post(
      'v1/examinations/attempts/${Uri.encodeComponent(attemptId)}/submit',
      body: {'answers': answers, 'durationSec': ?durationSec},
    ),
  );

  Future<ExamResult> result(String id) async => ExamResult.fromJson(
    await _api.get('v1/examinations/results/${Uri.encodeComponent(id)}'),
  );

  Future<List<ResultSummary>> history() async {
    final data = await _api.get('v1/examinations/results');
    return data.requireObjects('results').map(ResultSummary.fromJson).toList();
  }
}

final examRepositoryProvider = Provider<ExamRepository>(
  (ref) => ExamRepository(ref.watch(apiClientProvider)),
);

final examHistoryProvider = FutureProvider.autoDispose
    .family<List<ResultSummary>, String>(
      (ref, userId) => ref.watch(examRepositoryProvider).history(),
    );
