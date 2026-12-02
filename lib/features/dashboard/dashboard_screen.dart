import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/brand_logo.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import '../landing/landing_screen.dart';
import 'student_repository.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).valueOrNull;
    return switch (auth) {
      null => const Scaffold(body: SafeArea(child: LoadingPlaceholder())),
      // Visitors get the website's home page: plans first.
      SignedOut(:final sessionExpired) => LandingScreen(
        sessionExpired: sessionExpired,
      ),
      SignedIn(:final session) => Scaffold(
        body: SafeArea(
          child: AsyncContent<Dashboard>(
            value: ref.watch(dashboardProvider(session.userId)),
            onRetry: () => ref.invalidate(dashboardProvider(session.userId)),
            builder: (dashboard) => RefreshIndicator(
              onRefresh: () => ref
                  .refresh(dashboardProvider(session.userId).future)
                  .then<void>((_) {}, onError: (Object _) {}),
              child: _DashboardView(dashboard),
            ),
          ),
        ),
      ),
    };
  }
}

class _DashboardView extends ConsumerWidget {
  const _DashboardView(this.dashboard);

  final Dashboard dashboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final streak = dashboard.plan.streakAt(now);
    final results = dashboard.results;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            const Align(alignment: Alignment.centerLeft, child: BrandLogo()),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.greeting,
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            Text(dashboard.profile.displayName, style: text.headlineMedium),
            if (streak > 0) ...[
              const SizedBox(height: AppSpacing.sm),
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
            ],
            const SizedBox(height: AppSpacing.xl),
            _AccessCard(dashboard: dashboard, now: now),
            if (ref.watch(appConfigProvider).purchasesEnabled) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => context.push(AppRoutes.plans),
                icon: const Icon(Icons.sell_outlined),
                label: Text(l10n.buyOrRenew),
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
            if (results.total > 0) ...[
              _Stats(results),
              const SizedBox(height: AppSpacing.xxl),
            ],
            Text(l10n.recentExams, style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (results.recent.isEmpty) ...[
              Text(l10n.noExamsTitle),
              Text(
                l10n.noExamsMessage,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ] else
              for (final result in results.recent.take(5)) _ResultRow(result),
          ],
        ),
      ),
    );
  }
}

class _AccessCard extends StatelessWidget {
  const _AccessCard({required this.dashboard, required this.now});

  final Dashboard dashboard;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final access = dashboard.profile.examAccess;
    final usable = access != null && access.isUsableAt(now);
    final plan = dashboard.plan;
    const body = TextStyle(fontSize: 14);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.blueSurface,
        border: Border.all(color: AppColors.blue, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.attemptsLeft, style: body),
            Text(
              '${usable ? access.remainingAttempts : 0}',
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700),
            ),
            Text(
              usable
                  ? l10n.accessEnds(formatDateTime(access.expiresAt))
                  : l10n.noExamAccess,
              style: body,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(switch ((plan.planName, plan.planExpiresAt)) {
              (null, _) => l10n.noLessonPlan,
              (final name?, null) => name,
              (final name?, final end?) => l10n.planUntil(
                name,
                formatDateTime(end),
              ),
            }, style: body),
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
