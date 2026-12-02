import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Builds the video for a lesson. Tests replace it, because a web view cannot
/// run inside a widget test.
typedef LessonVideoBuilder =
    Widget Function(BuildContext context, String youtubeId, VoidCallback onEnded);

final lessonVideoBuilderProvider = Provider<LessonVideoBuilder>(
  (ref) =>
      (context, youtubeId, onEnded) =>
          YoutubeLessonVideo(youtubeId: youtubeId, onEnded: onEnded),
);

/// The lesson's YouTube video. It tells the screen when it has played to the
/// end, which is what counts as "watched".
class YoutubeLessonVideo extends StatefulWidget {
  const YoutubeLessonVideo({
    required this.youtubeId,
    required this.onEnded,
    super.key,
  });

  final String youtubeId;
  final VoidCallback onEnded;

  @override
  State<YoutubeLessonVideo> createState() => _YoutubeLessonVideoState();
}

class _YoutubeLessonVideoState extends State<YoutubeLessonVideo> {
  late final YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.youtubeId,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        strictRelatedVideos: true,
      ),
    );
    _controller.listen((value) {
      if (value.playerState == PlayerState.ended) widget.onEnded();
    });
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      YoutubePlayer(controller: _controller, aspectRatio: 16 / 9);
}
