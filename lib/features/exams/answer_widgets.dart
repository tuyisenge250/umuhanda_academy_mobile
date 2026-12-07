import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../l10n/app_localizations.dart';

/// One option once the answer is known: the right one and the student's own
/// pick are marked with an icon, a tint AND words.
class AnswerOptionRow extends StatelessWidget {
  const AnswerOptionRow({
    required this.text,
    required this.isCorrect,
    required this.isChosen,
    super.key,
  });

  final String text;
  final bool isCorrect;
  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme;
    final tags = [
      if (isChosen) l10n.resultYourAnswer,
      if (isCorrect) l10n.resultCorrectAnswer,
    ];
    final (icon, colour) = isCorrect
        ? (Icons.check_circle, AppColors.blue)
        : isChosen
        ? (Icons.cancel, AppColors.orange)
        : (Icons.radio_button_unchecked, AppColors.outline);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isCorrect
              ? AppColors.blueSurface
              : isChosen
              ? AppColors.orangeFill
              : null,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The words next to it say the same thing, so the icon adds nothing to a screen reader.
              ExcludeSemantics(child: Icon(icon, size: 20, color: colour)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: isCorrect
                          ? style.bodyLarge?.copyWith(fontWeight: FontWeight.w700)
                          : style.bodyLarge,
                    ),
                    if (tags.isNotEmpty)
                      Text(
                        tags.join(' · '),
                        style: style.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A question's description: why the right answer is right. It comes from the
/// server only for students whose plan allows it.
class ExplanationBox extends StatelessWidget {
  const ExplanationBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.blueSurface,
        border: Border.all(color: AppColors.blueFill, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const ExcludeSemantics(child: Icon(Icons.lightbulb_outline, color: AppColors.blue)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.explanationTitle,
                    style: style.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(text, style: style.bodyLarge),
          ],
        ),
      ),
    );
  }
}
