import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/router/app_routes.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/state_view.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'account_repository.dart';

/// What the student has and what they paid. Read only: the first Android
/// release has no purchasing, and the server decides what each payment grants.
class MyPlanScreen extends ConsumerWidget {
  const MyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.myPlanTitle)),
      body: userId == null
          ? StateView(icon: Icons.lock_outline, title: l10n.sessionEnded)
          : AsyncContent<MyPlan>(
              value: ref.watch(myPlanProvider(userId)),
              onRetry: () => ref.invalidate(myPlanProvider(userId)),
              builder: (plan) => RefreshIndicator(
                onRefresh: () => ref.refresh(myPlanProvider(userId).future),
                child: PageBody(
                  children: [
                    _ExamCard(plan.balances.exam),
                    const SizedBox(height: AppSpacing.md),
                    _LearningCard(plan.balances.learning),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      l10n.paymentHistoryTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (plan.payments.isEmpty)
                      Text(l10n.paymentsEmpty)
                    else
                      SurfaceBox(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final p in plan.payments) _PaymentRow(p),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    if (ref.watch(appConfigProvider).purchasesEnabled)
                      OutlinedButton.icon(
                        key: const Key('myPlanBuy'),
                        onPressed: () => context.push(AppRoutes.plans),
                        icon: const Icon(Icons.sell_outlined),
                        label: Text(l10n.buyOrRenew),
                      )
                    else
                      NoticeBox(l10n.manageOnWebsite, icon: Icons.info_outline),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard(this.exam);

  final ExamBalance? exam;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final active = exam?.active ?? false;
    return SurfaceBox(
      child: Row(
        children: [
          const Icon(Icons.quiz_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.examCreditsTitle, style: text.titleMedium),
                Text(
                  active
                      ? l10n.attemptsLeftCount(exam!.remaining)
                      : l10n.noExamAttempts,
                ),
                if (exam != null)
                  Text(
                    l10n.validUntil(formatDateTime(exam!.expiresAt)),
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LearningCard extends StatelessWidget {
  const _LearningCard(this.learning);

  final LearningBalance? learning;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return SurfaceBox(
      child: Row(
        children: [
          const Icon(Icons.school_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.learningPlanTitle, style: text.titleMedium),
                Text(learning?.planName ?? l10n.noLearningPlan),
                if (learning?.expiresAt != null)
                  Text(
                    l10n.validUntil(formatDateTime(learning!.expiresAt!)),
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow(this.payment);

  final PaymentRecord payment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = switch (payment.status) {
      PaymentStatus.confirmed => l10n.paymentConfirmed,
      PaymentStatus.underReview => l10n.paymentUnderReview,
      PaymentStatus.rejected => l10n.paymentRejected,
    };
    return ListTile(
      title: Text(payment.planName ?? l10n.paymentHistoryTitle),
      subtitle: Text(
        [
          formatDateTime(payment.paidAt),
          if (payment.invoiceNumber != null)
            l10n.invoiceNumber(payment.invoiceNumber!),
        ].join(' · '),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${formatAmount(payment.amountRwf)} RWF',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(status, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
