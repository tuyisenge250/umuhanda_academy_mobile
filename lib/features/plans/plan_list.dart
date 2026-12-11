import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/failure_text.dart';
import '../../l10n/app_localizations.dart';
import 'plans_repository.dart';

/// The price list, with its own loading and failure states so that it can sit
/// inside a longer page.
class PlanList extends ConsumerStatefulWidget {
  const PlanList({this.group, super.key});

  /// Shows one kind of plan, with fewer words: the student has already chosen
  /// it on the first screen. When null, every plan is shown in full, with a
  /// switch between the two kinds.
  final PlanGroup? group;

  @override
  ConsumerState<PlanList> createState() => _PlanListState();
}

class _PlanListState extends ConsumerState<PlanList> {
  bool _showBundles = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chosen = ref.watch(plansLanguageProvider);
    final language = chosen ?? ref.watch(localeControllerProvider).languageCode;
    final plans = ref.watch(plansProvider(language));

    return plans.when(
      loading: () => Semantics(
        label: l10n.loading,
        child: Container(
          height: 220,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
        ),
      ),
      error: (error, _) => Column(
        children: [
          Text(failureMessage(l10n, error), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () => ref.invalidate(plansProvider(language)),
            child: Text(l10n.tryAgain),
          ),
        ],
      ),
      data: (fetched) {
        // The server shows Kinyarwanda plans when a language has none yet. A
        // language picked on purpose shows only the plans that are really in it.
        final all = chosen == null
            ? fetched
            : fetched.where((plan) => plan.language == chosen).toList();
        final group = widget.group;
        final exams = all.where(PlanGroup.examsOnly.contains).toList();
        final bundles = all.where(PlanGroup.lessonsAndExams.contains).toList();
        final hasBoth = group == null && exams.isNotEmpty && bundles.isNotEmpty;
        final visible = switch (group) {
          PlanGroup.examsOnly => exams,
          PlanGroup.lessonsAndExams => bundles,
          null => !hasBoth ? all : (_showBundles ? bundles : exams),
        };
        if (visible.isEmpty) {
          return Text(l10n.plansEmpty, textAlign: TextAlign.center);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasBoth) ...[
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(l10n.planExams)),
                  ButtonSegment(value: true, label: Text(l10n.planBundles)),
                ],
                selected: {_showBundles},
                onSelectionChanged: (selection) =>
                    setState(() => _showBundles = selection.single),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            for (final plan in visible) ...[
              PlanCard(plan, compact: group != null, key: ValueKey(plan.id)),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}

class PlanCard extends ConsumerStatefulWidget {
  const PlanCard(this.plan, {this.compact = false, super.key});

  final Plan plan;
  final bool compact;

  /// How many features a compact card shows before "more".
  static const int compactFeatures = 2;

  @override
  ConsumerState<PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends ConsumerState<PlanCard> {
  bool _allFeatures = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plan = widget.plan;
    // One hidden line would save nothing, because "more" takes its place.
    final canFold =
        widget.compact && plan.features.length > PlanCard.compactFeatures + 1;
    final features = canFold && !_allFeatures
        ? plan.features.take(PlanCard.compactFeatures).toList()
        : plan.features;
    // The popular plan stands out with a blue tint and a heavier blue border.
    final popular = plan.isPopular;
    final tagline = switch (plan.type) {
      PlanType.exam => l10n.taglineExam,
      PlanType.learning => l10n.taglineLearning,
      PlanType.bundle => l10n.taglineBundle,
    };

    Widget badge(String label) => Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.orange, width: 2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.black,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Material(
      color: popular ? AppColors.blueSurface : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: popular ? AppColors.blue : AppColors.divider,
          width: popular ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                Text(
                  plan.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (plan.isPopular) badge(l10n.mostPopular),
                if (plan.isPromotion) badge(l10n.promotion),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.priceRwf(formatAmount(plan.price)),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            if (!widget.compact) Text(tagline),
            const SizedBox(height: AppSpacing.md),
            for (final feature in features)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check, size: 18, color: AppColors.blue),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(feature)),
                  ],
                ),
              ),
            if (canFold)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _allFeatures = !_allFeatures),
                  icon: Icon(
                    _allFeatures ? Icons.expand_less : Icons.expand_more,
                  ),
                  label: Text(
                    _allFeatures
                        ? l10n.showLess
                        : l10n.moreFeatures(
                            plan.features.length - features.length,
                          ),
                  ),
                ),
              ),
            // The first Android release is sign-in only: plans are shown, and
            // bought on the website.
            if (ref.watch(appConfigProvider).purchasesEnabled) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                key: Key('buy-${plan.id}'),
                onPressed: () => context.push(AppRoutes.checkout(plan.id)),
                child: Text(l10n.buyNow),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
