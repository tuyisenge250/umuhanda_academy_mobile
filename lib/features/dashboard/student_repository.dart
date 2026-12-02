import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

/// Exam attempts the student has paid for.
class ExamAccess {
  const ExamAccess({required this.remainingAttempts, required this.expiresAt});

  final int remainingAttempts;
  final DateTime expiresAt;

  /// For display only. The server decides again when an exam starts.
  bool isUsableAt(DateTime now) =>
      remainingAttempts > 0 && expiresAt.isAfter(now);
}

class ExamResult {
  const ExamResult({
    required this.score,
    required this.total,
    required this.passed,
    required this.takenAt,
  });

  factory ExamResult.fromJson(Json json) => ExamResult(
    score: json.require<int>('score'),
    total: json.require<int>('total'),
    passed: json.require<bool>('passed'),
    takenAt: json.requireDate('taken_at'),
  );

  final int score;
  final int total;
  final bool passed;
  final DateTime takenAt;
}

/// Figures cover the last ten real exams, which is all the server returns.
class ResultsSummary {
  const ResultsSummary({
    required this.total,
    required this.passed,
    required this.averagePercent,
    required this.bestPercent,
    required this.recent,
  });

  factory ResultsSummary.fromJson(Json data) {
    final stats = data.require<Json>('stats');
    return ResultsSummary(
      total: stats.require<int>('total'),
      passed: stats.require<int>('passed'),
      averagePercent: stats.require<num>('avgPercent').toDouble(),
      bestPercent: stats.require<num>('bestPercent').toDouble(),
      recent: data.requireObjects('recent').map(ExamResult.fromJson).toList(),
    );
  }

  final int total;
  final int passed;
  final double averagePercent;
  final double bestPercent;
  final List<ExamResult> recent;
}

class PlanStatus {
  const PlanStatus({
    required this.currentStreak,
    this.planName,
    this.planExpiresAt,
    this.lastActiveAt,
  });

  factory PlanStatus.fromJson(Json data) {
    final subscription = data.optional<Json>('subscription');
    final streak = data.require<Json>('streak');
    return PlanStatus(
      planName:
          subscription
              ?.optional<Json>('plan')
              ?.optional<String>('displayName') ??
          subscription?.optional<String>('tier'),
      planExpiresAt: subscription?.optionalDate('expiresAt'),
      currentStreak: streak.require<int>('currentStreak'),
      lastActiveAt: streak.optionalDate('lastActiveAt'),
    );
  }

  /// Null when there is no active lesson plan.
  final String? planName;
  final DateTime? planExpiresAt;
  final int currentStreak;
  final DateTime? lastActiveAt;

  /// The server only updates the streak when the student studies, so an old
  /// number is stale once a whole day has been missed.
  int streakAt(DateTime now) {
    final last = lastActiveAt?.toLocal();
    if (last == null) return 0;
    final today = DateTime.utc(now.year, now.month, now.day);
    final lastDay = DateTime.utc(last.year, last.month, last.day);
    return today.difference(lastDay).inDays <= 1 ? currentStreak : 0;
  }
}

class StudentProfile {
  const StudentProfile({required this.phoneNumber, this.name, this.examAccess});

  factory StudentProfile.fromJson(Json data) {
    final user = data.require<Json>('user');
    final access = user.requireObjects('access');
    final name = user.optional<String>('name')?.trim();
    return StudentProfile(
      phoneNumber: user.require<String>('phone_number'),
      name: name == null || name.isEmpty ? null : name,
      // The server also reads only the first access record.
      examAccess: access.isEmpty
          ? null
          : ExamAccess(
              remainingAttempts: access.first.require<int>('remaining_times'),
              expiresAt: access.first.requireDate('expires_exam'),
            ),
    );
  }

  final String phoneNumber;
  final String? name;
  final ExamAccess? examAccess;

  String get displayName => name ?? phoneNumber;
}

class Dashboard {
  const Dashboard({
    required this.profile,
    required this.plan,
    required this.results,
  });

  final StudentProfile profile;
  final PlanStatus plan;
  final ResultsSummary results;
}

class StudentRepository {
  const StudentRepository(this._api);

  final ApiClient _api;

  Future<Dashboard> dashboard(String userId) async {
    final accessRequest = access(userId);
    final results = _api.get('results');
    await Future.wait<Object>([accessRequest, results]);

    final (profile, plan) = await accessRequest;
    return Dashboard(
      profile: profile,
      plan: plan,
      results: ResultsSummary.fromJson(await results),
    );
  }

  /// Who the student is and what they have paid for.
  Future<(StudentProfile, PlanStatus)> access(String userId) async {
    final profile = _api.get('users/${Uri.encodeComponent(userId)}');
    final plan = _api.get('subscriptions');
    await Future.wait([profile, plan]);

    return (
      StudentProfile.fromJson(await profile),
      PlanStatus.fromJson(await plan),
    );
  }
}

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => StudentRepository(ref.watch(apiClientProvider)),
);

/// Keyed by student, so signing in as someone else never shows old data.
final dashboardProvider = FutureProvider.autoDispose.family<Dashboard, String>(
  (ref, userId) => ref.watch(studentRepositoryProvider).dashboard(userId),
);
