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

/// Emoji and pictorial symbols. Plain arrows and signs such as → ≤ are not these.
final _pictures = RegExp(
  r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{23E9}-\u{23FA}\u{3030}\u{FE0F}\u{200D}\u{20E3}]',
  unicode: true,
);

String _plain(String line) => line.replaceAll(_pictures, '').replaceAll(RegExp(' {2,}'), ' ').trim();

/// Splits a description into what is shown at once (the answer and the tip) and
/// the longer detail: the part starting with 📘, up to the next ✅ or 💡 line.
/// Text without those markers is shown whole. The markers and any other emoji
/// are read but never shown. The website does the same (lib/explanation.ts).
({String summary, String? detail}) splitExplanation(String text) {
  final summary = <String>[];
  final detail = <String>[];
  var inDetail = false;
  for (final line in text.split('\n')) {
    final start = line.trimLeft();
    if (start.startsWith('📘')) {
      inDetail = true;
    } else if (start.startsWith('✅') || start.startsWith('💡')) {
      inDetail = false;
    }
    (inDetail ? detail : summary).add(_plain(line));
  }
  final short = summary.join('\n').trim();
  final long = detail.join('\n').trim();
  // Nothing would be left to show first: show the detail instead.
  if (short.isEmpty) return (summary: long, detail: null);
  return (summary: short, detail: long.isEmpty ? null : long);
}

/// A question's description, short at first: the answer and the tip, with the
/// detail behind "See more".
class ExplanationBox extends StatefulWidget {
  const ExplanationBox(this.text, {super.key});

  final String text;

  @override
  State<ExplanationBox> createState() => _ExplanationBoxState();
}

class _ExplanationBoxState extends State<ExplanationBox> {
  bool _open = false;

  @override
  void didUpdateWidget(ExplanationBox old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _open = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme;
    final (:summary, :detail) = splitExplanation(widget.text);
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
            Text(
              l10n.explanationTitle,
              style: style.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(summary, style: style.bodyMedium?.copyWith(color: AppColors.black)),
            if (detail != null) ...[
              if (_open) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(detail, style: style.bodyMedium?.copyWith(color: AppColors.black)),
              ],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('explanationMore'),
                  onPressed: () => setState(() => _open = !_open),
                  child: Text(_open ? l10n.explanationLess : l10n.explanationMore),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
