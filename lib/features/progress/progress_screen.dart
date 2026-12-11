import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/boxes.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import '../dashboard/student_repository.dart';
import '../lessons/lesson_path.dart';
import '../lessons/lessons_repository.dart';

/// How the student is doing: exam results and lessons finished. All of it comes
/// from the server; nothing here is made up. A visitor has no progress yet, so
/// they are asked to log in.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProgress)),
      body: switch (auth) {
        // The saved sign-in is still being read.
        null => const LoadingPlaceholder(),
        SignedOut(:final sessionExpired) => PageBody(
          children: [
            NoticeBox(
              sessionExpired ? l10n.sessionEnded : l10n.progressNeedsSignIn,
              icon: Icons.lock_outline,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () => context.push(AppRoutes.signIn),
              child: Text(l10n.logIn),
            ),
          ],
        ),
        SignedIn(:final session) => AsyncContent<Dashboard>(
          value: ref.watch(dashboardProvider(session.userId)),
          onRetry: () => ref.invalidate(dashboardProvider(session.userId)),
          builder: (dashboard) => RefreshIndicator(
            onRefresh: () => ref
                .refresh(dashboardProvider(session.userId).future)
                .then<void>((_) {}, onError: (Object _) {}),
            child: _ProgressView(userId: session.userId, dashboard: dashboard),
          ),
        ),
      },
    );
  }
}

class _ProgressView extends ConsumerWidget {
  const _ProgressView({required this.userId, required this.dashboard});

  final String userId;
  final Dashboard dashboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final streak = dashboard.plan.streakAt(now);
    final results = dashboard.results;

    return PageBody(
      alwaysScrollable: true,
      children: [
        if (streak > 0) ...[
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_outlined,
                color: AppColors.orange,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(l10n.streakDays(streak))),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        if (results.total > 0) ...[
          _Stats(results),
          const SizedBox(height: AppSpacing.xl),
        ],
        _LessonsDone(userId),
        Text(l10n.recentExams, style: text.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (results.recent.isEmpty) ...[
          Text(l10n.noExamsTitle),
          Text(
            l10n.noExamsMessage,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ] else
          for (final result in results.recent.take(5)) _ResultRow(result),
        const SizedBox(height: AppSpacing.md),
        // Only exams a student can open again are listed there.
        TextButton(
          key: const Key('progressAllResults'),
          onPressed: () => context.push(AppRoutes.examHistory),
          child: Text(l10n.examPastResults),
        ),
      ],
    );
  }
}

/// Lessons finished out of the lessons the student's plan opens. Shown only when
/// there are lessons to count, so a failed or empty list leaves no gap.
class _LessonsDone extends ConsumerWidget {
  const _LessonsDone(this.userId);

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The same key as the lessons tab, so one load serves both.
    final LessonsKey key = (
      userId: userId,
      languageCode: ref.watch(localeControllerProvider).languageCode,
    );
    final mine = ref
        .watch(lessonsProvider(key))
        .valueOrNull
        ?.where((lesson) => lesson.accessible)
        .toList();
    if (mine == null || mine.isEmpty) return const SizedBox.shrink();

    // A lesson watched a moment ago counts before the server has been asked again.
    final watchedHere = ref.watch(watchedHereProvider(userId));
    final done = mine
        .where((lesson) => lesson.done || watchedHere.contains(lesson.id))
        .length;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.progressLessons,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(l10n.progressLessonsCount(done, mine.length)),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: LinearProgressIndicator(
                value: done / mine.length,
                minHeight: 10,
                color: AppColors.blue,
                backgroundColor: AppColors.blueFill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.results);

  final ResultsSummary results;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final caption = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);

    Widget stat(String label, String value) => Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            FittedBox(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(label, style: caption, textAlign: TextAlign.center),
          ],
        ),
      ),
    );

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            stat(l10n.statExams, '${results.total}'),
            stat(l10n.statPassed, '${results.passed}'),
            stat(l10n.statAverage, '${results.averagePercent.round()}%'),
            stat(l10n.statBest, '${results.bestPercent.round()}%'),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.statsCaption, style: caption),
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow(this.result);

  final ExamResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      // Icon and word, so the outcome never depends on colour alone.
      leading: Icon(
        result.passed ? Icons.check_circle_outline : Icons.cancel_outlined,
        color: result.passed ? AppColors.blue : AppColors.orange,
      ),
      title: Text(
        '${result.score} / ${result.total} · '
        '${result.passed ? l10n.passed : l10n.notPassed}',
      ),
      subtitle: Text(formatDateTime(result.takenAt)),
    );
  }
}
