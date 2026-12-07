import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/sync/sync_controller.dart';
import '../../core/utils/external_links.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/failure_text.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'lesson_detail_repository.dart';
import 'lesson_files_service.dart';
import 'lesson_path.dart';
import 'lesson_progress_service.dart';
import 'lesson_video.dart';
import 'lessons_repository.dart';

class LessonDetailScreen extends ConsumerWidget {
  const LessonDetailScreen({required this.lessonId, super.key});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    final key = (userId: userId, lessonId: lessonId);
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(lessonDetailProvider(key));
    return Scaffold(
      appBar: AppBar(title: Text(detail.valueOrNull?.title ?? l10n.navLessons)),
      body: AsyncContent<LessonDetail>(
        value: detail,
        onRetry: () => ref.invalidate(lessonDetailProvider(key)),
        builder: (lesson) => _Body(lesson: lesson, userId: userId),
      ),
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.lesson, required this.userId});

  final LessonDetail lesson;
  final String? userId;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  late bool _watched = widget.lesson.videoWatched;

  Future<void> _markWatched() async {
    final userId = widget.userId;
    if (_watched || userId == null) return;
    setState(() => _watched = true);
    // Opens the next lesson on the path straight away.
    ref.read(watchedHereProvider(userId).notifier).update((seen) => {...seen, widget.lesson.id});
    await ref.read(lessonProgressServiceProvider).markWatched(userId, widget.lesson.id);
    notifyLocalChange(ref);
    // Send it now if there is a connection; otherwise it waits in the queue.
    await ref.read(syncControllerProvider.notifier).flush();
    ref.invalidate(lessonsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lesson = widget.lesson;
    final online = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final text = Theme.of(context).textTheme;

    return PageBody(
      children: [
        if (lesson.youtubeId == null)
          NoticeBox(l10n.lessonVideoUnavailable, icon: Icons.videocam_off_outlined)
        else if (!online)
          NoticeBox(l10n.lessonVideoNeedsInternet, icon: Icons.wifi_off)
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: ref.watch(lessonVideoBuilderProvider)(
              context,
              lesson.youtubeId!,
              _markWatched,
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        // Only watching to the end counts: that is what opens the next lesson.
        if (widget.userId != null && lesson.youtubeId != null) ...[
          Row(
            children: [
              Icon(_watched ? Icons.check_circle : Icons.radio_button_unchecked),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(_watched ? l10n.lessonWatchedLabel : l10n.lessonWatchToEnd)),
            ],
          ),
          if (_watched) ...[
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              key: const Key('lessonContinue'),
              onPressed: () => context.pop(),
              child: Text(l10n.continueLabel),
            ),
          ],
        ],
        if (lesson.description != null && lesson.description!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(lesson.description!, style: text.bodyLarge),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.lessonFilesTitle, style: text.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (lesson.files.isEmpty)
          Text(l10n.lessonNoFiles)
        else
          for (final file in lesson.files)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _FileTile(file: file, userId: widget.userId, online: online),
            ),
      ],
    );
  }
}

class _FileTile extends ConsumerStatefulWidget {
  const _FileTile({required this.file, required this.userId, required this.online});

  final LessonFile file;
  final String? userId;
  final bool online;

  @override
  ConsumerState<_FileTile> createState() => _FileTileState();
}

class _FileTileState extends ConsumerState<_FileTile> {
  DownloadedFile? _saved;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = widget.userId;
    if (userId == null) return;
    final saved = await ref.read(lessonFilesServiceProvider).saved(userId, widget.file.id);
    if (mounted) setState(() => _saved = saved);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failureMessage(AppLocalizations.of(context), error))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() async {
    final l10n = AppLocalizations.of(context);
    final saved = _saved;
    if (saved != null) {
      final opened = await ref.read(lessonFilesServiceProvider).open(saved.localPath);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.errorFileOpen)));
      }
      return;
    }
    // Not saved: read it from the website.
    await openLink(context, ref, Uri.parse(widget.file.url));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final file = widget.file;
    final userId = widget.userId;
    final saved = _saved != null;
    return SurfaceBox(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.picture_as_pdf_outlined),
        title: Text(file.title),
        subtitle: Text(
          [
            if (file.sizeKb != null) l10n.fileSizeKb('${file.sizeKb}'),
            if (saved) l10n.fileSaved,
            if (!saved && !widget.online) l10n.fileNeedsInternet,
          ].join(' · '),
        ),
        trailing: _busy
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : PopupMenuButton<String>(
                key: Key('file-menu-${file.id}'),
                onSelected: (choice) {
                  switch (choice) {
                    case 'open':
                      _open();
                    case 'save':
                      _run(() => ref.read(lessonFilesServiceProvider).download(userId!, file));
                    case 'remove':
                      _run(() => ref.read(lessonFilesServiceProvider).remove(userId!, file.id));
                  }
                },
                itemBuilder: (context) => [
                  if (saved || widget.online)
                    PopupMenuItem(value: 'open', child: Text(l10n.fileOpen)),
                  if (!saved && widget.online && userId != null)
                    PopupMenuItem(value: 'save', child: Text(l10n.fileDownload)),
                  if (saved)
                    PopupMenuItem(value: 'remove', child: Text(l10n.fileRemove)),
                ],
              ),
      ),
    );
  }
}
