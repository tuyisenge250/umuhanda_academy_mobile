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

/// A question as shown during an exam. Online it carries no answer key. Offline,
/// it brings its right option, and its explanation if it has one.
class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.text,
    required this.options,
    this.imagePath,
    this.explanation,
  });

  factory ExamQuestion.fromJson(Json json) => ExamQuestion(
    id: json.require<String>('id'),
    text: json.require<String>('question'),
    imagePath: json.optional<String>('imagePath'),
    options: json.requireObjects('options').map(ExamOption.fromJson).toList()
      ..sort((a, b) => a.order.compareTo(b.order)),
    explanation: switch (json['explanation']) {
      final Json e => (
        correctOptionId: e.optional<String>('correctOptionId'),
        description: e.require<String>('description'),
      ),
      _ => null,
    },
  );

  final String id;
  final String text;
  final String? imagePath;
  final List<ExamOption> options;

  /// Only in an offline exam. Never shown before the student has answered, and
  /// only in a chat exam. The description is empty when the question has none.
  final ({String? correctOptionId, String description})? explanation;

  /// What to show once [optionId] is chosen, when this phone already holds it.
  RevealedAnswer? shownFor(String optionId) => switch (explanation) {
    final e? => RevealedAnswer(
      questionId: id,
      selectedOptionId: optionId,
      correctOptionId: e.correctOptionId,
      description: e.description,
    ),
    null => null,
  };

  Json toJson() => {
    'id': id,
    'question': text,
    'imagePath': imagePath,
    'options': options.map((o) => o.toJson()).toList(),
    if (explanation case final e?)
      'explanation': {'correctOptionId': e.correctOptionId, 'description': e.description},
  };
}

/// Shown in a chat exam once an answer is final: which option is right, and why
/// when the question has an explanation ([description] is empty otherwise).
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

  bool get isCorrect => selectedOptionId == correctOptionId;
}

enum ExamMode { online, offline }

/// How the student takes an exam. [chat] asks one question at a time, replies
/// with the right answer at once and has no time limit; [atEnd] is timed and shows
/// the answers only after the whole exam has been submitted. Both are graded by
/// the server in the same way.
enum ExamStyle { chat, atEnd }

/// An exam that is open. Online, [deadline] is the server's deadline, and there
/// is none for a chat; offline the phone counts [durationSec] from [startedAt].
class ExamSession {
  const ExamSession({
    required this.mode,
    required this.id,
    required this.questions,
    required this.durationSec,
    this.deadline,
    this.startedAt,
    this.revealed = const [],
    this.style = ExamStyle.atEnd,
  });

  factory ExamSession.fromAttempt(Json json) => ExamSession(
    mode: ExamMode.online,
    id: json.require<String>('attemptId'),
    durationSec: json.optional<int>('durationSec') ?? 1200,
    deadline: json.optionalDate('deadlineAt'),
    questions: json.requireObjects('questions').map(ExamQuestion.fromJson).toList(),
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

  /// Answers already final because the right answer was shown.
  final List<RevealedAnswer> revealed;
  final ExamStyle style;

  /// A chat exam replies to every answer. Offline the phone must hold all the
  /// right answers for that; exams saved by an earlier version do not.
  bool get canChat => mode == ExamMode.online || questions.every((q) => q.explanation != null);

  ExamSession inStyle(ExamStyle style) => ExamSession(
    mode: mode,
    id: id,
    questions: questions,
    durationSec: durationSec,
    deadline: deadline,
    startedAt: startedAt,
    revealed: revealed,
    style: style,
  );

  /// Whether the exam has a clock. Online the server decides, so that a student
  /// is never cut off by a limit the screen did not show.
  bool get timed => mode == ExamMode.online ? deadline != null : style != ExamStyle.chat;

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

  /// The explanation, when the question has one.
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
