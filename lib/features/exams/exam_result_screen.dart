import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/boxes.dart';
import '../../l10n/app_localizations.dart';
import 'answer_widgets.dart';
import 'exam_image.dart';
import 'exam_models.dart';
import 'exam_repository.dart';

final _resultProvider = FutureProvider.autoDispose.family<ExamResult, String>(
  (ref, id) => ref.watch(examRepositoryProvider).result(id),
);

/// A graded exam. [preloaded] is used when the result is already in hand (just
/// submitted, or saved after an offline exam); otherwise it is fetched.
class ExamResultScreen extends ConsumerWidget {
  const ExamResultScreen({required this.resultId, this.preloaded, super.key});

  final String resultId;
  final ExamResult? preloaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.resultTitle),
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.exams),
        ),
      ),
      body: preloaded != null
          ? _Body(preloaded!)
          : AsyncContent<ExamResult>(
              value: ref.watch(_resultProvider(resultId)),
              onRetry: () => ref.invalidate(_resultProvider(resultId)),
              builder: (result) => _Body(result),
            ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.result);

  final ExamResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return PageBody(
      children: [
        SurfaceBox(
          filled: true,
          child: Column(
            children: [
              Icon(
                result.passed ? Icons.check_circle : Icons.cancel_outlined,
                size: 56,
                color: result.passed ? AppColors.blue : AppColors.orange,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                result.passed ? l10n.resultPassed : l10n.resultFailed,
                style: text.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.resultScore(result.score, result.total),
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.resultPassMark, style: text.bodyMedium),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.resultReview, style: text.titleMedium),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < result.review.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _ReviewTile(number: i + 1, item: result.review[i]),
          ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.number, required this.item});

  final int number;
  final ReviewItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final chosen = item.textOf(item.selectedOptionId);
    return SurfaceBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Right or wrong is said in words and an icon, not colour alone.
              Icon(
                item.isCorrect ? Icons.check : Icons.close,
                semanticLabel: item.isCorrect ? l10n.resultCorrect : l10n.resultWrong,
                color: item.isCorrect ? AppColors.blue : AppColors.orange,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('$number. ${item.text}', style: text.titleSmall)),
            ],
          ),
          if (item.imagePath != null) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(height: 140, child: ExamImage(item.imagePath!)),
          ],
          const SizedBox(height: AppSpacing.md),
          // Every option, in the order the exam showed them, with the right one and the
          // student's own pick marked. Each mark is an icon, a tint AND words.
          for (final option in item.options)
            AnswerOptionRow(
              text: option.text,
              isCorrect: option.id == item.correctOptionId,
              isChosen: chosen != null && option.id == item.selectedOptionId,
            ),
          if (chosen == null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(l10n.resultNoAnswer, style: text.bodyMedium),
            ),
          if (item.description case final description?) ...[
            const SizedBox(height: AppSpacing.md),
            ExplanationBox(description),
          ],
        ],
      ),
    );
  }
}
