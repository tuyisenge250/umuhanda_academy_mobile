import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

enum LessonStatus { locked, notStarted, inProgress, completed }

/// One entry of `GET lessons`.
class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.tier,
    required this.accessible,
    required this.videoWatched,
    required this.quizPassed,
    this.categoryId,
    this.categoryName,
    this.thumbnailUrl,
  });

  factory Lesson.fromJson(Json json) {
    final category = json.optional<Json>('category');
    final video = json.require<Json>('video');
    final progress = json.optional<Json>('progress');
    return Lesson(
      id: json.require<String>('id'),
      title: json.require<String>('title'),
      tier: json.require<String>('tier'),
      accessible: json.require<bool>('accessible'),
      categoryId: category?.require<String>('id'),
      categoryName: category?.require<String>('name'),
      thumbnailUrl: video.optional<String>('imagePath'),
      videoWatched: progress?.optional<bool>('videoWatched') ?? false,
      quizPassed: progress?.optional<bool>('quizPassed') ?? false,
    );
  }

  final String id;
  final String title;

  /// `FREE`, `BASIC`, `PRO` or `PREMIER`.
  final String tier;

  /// Decided by the server from the student's subscription.
  final bool accessible;
  final bool videoWatched;
  final bool quizPassed;
  final String? categoryId;
  final String? categoryName;
  final String? thumbnailUrl;

  LessonStatus get status {
    if (!accessible) return LessonStatus.locked;
    if (quizPassed) return LessonStatus.completed;
    return videoWatched ? LessonStatus.inProgress : LessonStatus.notStarted;
  }
}

class LessonsRepository {
  const LessonsRepository(this._api);

  final ApiClient _api;

  /// The catalogue in the server's order. The server falls back to Kinyarwanda
  /// when a language has no lessons.
  Future<List<Lesson>> fetch({required String languageCode}) async {
    final data = await _api.get('lessons', query: {'locale': languageCode});
    return data.requireObjects('lessons').map(Lesson.fromJson).toList();
  }
}

final lessonsRepositoryProvider = Provider<LessonsRepository>(
  (ref) => LessonsRepository(ref.watch(apiClientProvider)),
);

/// Whose lessons, in which language. Locks and progress differ per student.
typedef LessonsKey = ({String? userId, String languageCode});

final lessonsProvider = FutureProvider.autoDispose
    .family<List<Lesson>, LessonsKey>(
      (ref, key) => ref
          .watch(lessonsRepositoryProvider)
          .fetch(languageCode: key.languageCode),
    );
