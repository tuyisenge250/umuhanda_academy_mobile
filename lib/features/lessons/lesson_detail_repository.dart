import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

/// A PDF belonging to a lesson.
class LessonFile {
  const LessonFile({
    required this.id,
    required this.title,
    required this.url,
    this.sizeKb,
  });

  factory LessonFile.fromJson(Json json) => LessonFile(
    id: json.require<String>('id'),
    title: json.require<String>('title'),
    url: json.require<String>('fileUrl'),
    sizeKb: json.optional<int>('fileSizeKb'),
  );

  final String id;
  final String title;
  final String url;
  final int? sizeKb;
}

/// One lesson with its content. Only an unlocked lesson has a video and files:
/// the server leaves them out of a locked one.
class LessonDetail {
  const LessonDetail({
    required this.id,
    required this.title,
    required this.accessible,
    required this.files,
    required this.videoWatched,
    this.description,
    this.youtubeId,
  });

  factory LessonDetail.fromJson(Json json) {
    final video = json.optional<Json>('video');
    final progress = json.optional<Json>('progress');
    return LessonDetail(
      id: json.require<String>('id'),
      title: json.require<String>('title'),
      description: json.optional<String>('description'),
      accessible: json.require<bool>('accessible'),
      youtubeId: video?.optional<String>('youtube_id'),
      files: json.requireObjects('resources').map(LessonFile.fromJson).toList(),
      videoWatched: progress?.optional<bool>('videoWatched') ?? false,
    );
  }

  final String id;
  final String title;
  final String? description;
  final bool accessible;
  final String? youtubeId;
  final List<LessonFile> files;
  final bool videoWatched;
}

class LessonDetailRepository {
  const LessonDetailRepository(this._api);

  final ApiClient _api;

  Future<LessonDetail> fetch(String lessonId) async {
    final data = await _api.get('lessons/${Uri.encodeComponent(lessonId)}');
    return LessonDetail.fromJson(data.require<Json>('lesson'));
  }
}

final lessonDetailRepositoryProvider = Provider<LessonDetailRepository>(
  (ref) => LessonDetailRepository(ref.watch(apiClientProvider)),
);

/// Whose lesson: locks and progress are per student.
typedef LessonDetailKey = ({String? userId, String lessonId});

final lessonDetailProvider = FutureProvider.autoDispose
    .family<LessonDetail, LessonDetailKey>(
      (ref, key) =>
          ref.watch(lessonDetailRepositoryProvider).fetch(key.lessonId),
    );
