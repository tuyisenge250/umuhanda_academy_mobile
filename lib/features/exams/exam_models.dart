import '../../core/network/api_client.dart';

class ExamOption {
  const ExamOption({required this.id, required this.text, required this.order});

  factory ExamOption.fromJson(Json json) => ExamOption(
    id: json.require<String>('id'),
    text: json.require<String>('text'),
    order: json.optional<int>('order') ?? 0,
  );

  final String id;
  final String text;
  final int order;

  Json toJson() => {'id': id, 'text': text, 'order': order};
}

/// A question as shown during an exam: it carries no answer key.
class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.text,
    required this.options,
    this.imagePath,
  });

  factory ExamQuestion.fromJson(Json json) => ExamQuestion(
    id: json.require<String>('id'),
    text: json.require<String>('question'),
    imagePath: json.optional<String>('imagePath'),
    options: json.requireObjects('options').map(ExamOption.fromJson).toList()
      ..sort((a, b) => a.order.compareTo(b.order)),
  );

  final String id;
  final String text;
  final String? imagePath;
  final List<ExamOption> options;

  Json toJson() => {
    'id': id,
    'question': text,
    'imagePath': imagePath,
    'options': options.map((o) => o.toJson()).toList(),
  };
}

/// What the server shows once an answer is final: which option is right and why.
class RevealedAnswer {
  const RevealedAnswer({
    required this.questionId,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.description,
  });

  factory RevealedAnswer.fromJson(Json json) => RevealedAnswer(
    questionId: json.require<String>('questionId'),
    selectedOptionId: json.require<String>('selectedOptionId'),
    correctOptionId: json.optional<String>('correctOptionId'),
    description: json.require<String>('description'),
  );

  final String questionId;
  final String selectedOptionId;
  final String? correctOptionId;
  final String description;
}

enum ExamMode { online, offline }

/// An exam that is open. Online, [deadline] is the server's deadline; offline
/// the phone counts [durationSec] from [startedAt].
class ExamSession {
  const ExamSession({
    required this.mode,
    required this.id,
    required this.questions,
    required this.durationSec,
    this.deadline,
    this.startedAt,
    this.described = const {},
    this.revealed = const [],
  });

  factory ExamSession.fromAttempt(Json json) => ExamSession(
    mode: ExamMode.online,
    id: json.require<String>('attemptId'),
    durationSec: json.optional<int>('durationSec') ?? 1200,
    deadline: json.optionalDate('deadlineAt'),
    questions: json.requireObjects('questions').map(ExamQuestion.fromJson).toList(),
    described: {...?json.optional<List<dynamic>>('describedQuestionIds')?.whereType<String>()},
    revealed: json['revealed'] == null
        ? const []
        : json.requireObjects('revealed').map(RevealedAnswer.fromJson).toList(),
  );

  final ExamMode mode;

  /// The attempt id (online) or the ticket id (offline).
  final String id;
  final List<ExamQuestion> questions;
  final int durationSec;
  final DateTime? deadline;
  final DateTime? startedAt;

  /// Questions this student can see an explanation for as soon as they answer.
  /// Empty offline, and when their plan does not include explanations.
  final Set<String> described;

  /// Answers already final because their explanation was shown.
  final List<RevealedAnswer> revealed;

  /// Time left at [now], never negative. Offline this uses the phone's clock,
  /// which the server cannot check: see docs/offline-exams.md.
  Duration remaining(DateTime now) {
    final end =
        deadline ?? (startedAt ?? now).add(Duration(seconds: durationSec));
    final left = end.difference(now);
    final cap = Duration(seconds: durationSec);
    if (left.isNegative) return Duration.zero;
    return left > cap ? cap : left;
  }
}

class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.text,
    required this.options,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.isCorrect,
    this.imagePath,
    this.description,
  });

  factory ReviewItem.fromJson(Json json) => ReviewItem(
    id: json.require<String>('id'),
    text: json.require<String>('question'),
    imagePath: json.optional<String>('imagePath'),
    options: json.requireObjects('options').map(ExamOption.fromJson).toList(),
    selectedOptionId: json.optional<String>('selectedOptionId') ?? '',
    correctOptionId: json.optional<String>('correctOptionId'),
    isCorrect: json.require<bool>('isCorrect'),
    description: json.optional<String>('description'),
  );

  final String id;
  final String text;
  final String? imagePath;

  /// The explanation, when the student's plan includes it.
  final String? description;
  final List<ExamOption> options;
  final String selectedOptionId;
  final String? correctOptionId;
  final bool isCorrect;

  String? textOf(String? optionId) {
    for (final option in options) {
      if (option.id == optionId) return option.text;
    }
    return null;
  }
}

/// A graded exam. The score always comes from the server.
class ExamResult {
  const ExamResult({
    required this.resultId,
    required this.score,
    required this.total,
    required this.percent,
    required this.passed,
    required this.review,
  });

  factory ExamResult.fromJson(Json json) => ExamResult(
    resultId: json.require<String>('resultId'),
    score: json.require<int>('score'),
    total: json.require<int>('total'),
    percent: json.require<num>('percent').toDouble(),
    passed: json.require<bool>('passed'),
    review: json.requireObjects('review').map(ReviewItem.fromJson).toList(),
  );

  final String resultId;
  final int score;
  final int total;
  final double percent;
  final bool passed;
  final List<ReviewItem> review;
}

class ResultSummary {
  const ResultSummary({
    required this.id,
    required this.score,
    required this.total,
    required this.passed,
    required this.takenAt,
  });

  factory ResultSummary.fromJson(Json json) => ResultSummary(
    id: json.require<String>('id'),
    score: json.require<int>('score'),
    total: json.require<int>('total'),
    passed: json.require<bool>('passed'),
    takenAt: json.requireDate('taken_at'),
  );

  final String id;
  final int score;
  final int total;
  final bool passed;
  final DateTime takenAt;
}
