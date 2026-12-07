import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/widgets/boxes.dart';
import '../../l10n/app_localizations.dart';
import 'exam_models.dart';

/// Asks how to take the exam about to open, then shows its conditions. Null
/// unless the student presses Start, so that nothing is started and no attempt is
/// spent. An [offline] exam needs no internet, so it does not ask for it.
Future<ExamStyle?> askExamStyle(
  BuildContext context, {
  bool canChat = true,
  bool offline = false,
}) async {
  final style = await _chooseStyle(context, canChat);
  if (style == null || !context.mounted) return null;
  final ready = await _showRules(context, style, offline: offline);
  return ready == true ? style : null;
}

Future<ExamStyle?> _chooseStyle(BuildContext context, bool canChat) {
  final l10n = AppLocalizations.of(context);

  Widget choice(
    BuildContext context, {
    required ExamStyle style,
    required String title,
    required String hint,
    bool enabled = true,
  }) => SurfaceBox(
    padding: EdgeInsets.zero,
    child: ListTile(
      key: Key('style-${style.name}'),
      enabled: enabled,
      title: Text(title),
      subtitle: Text(hint),
      onTap: () => Navigator.pop(context, style),
    ),
  );

  return showModalBottomSheet<ExamStyle>(
    context: context,
    // Long text at a large font size must be able to scroll, not be cut off.
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.styleTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            choice(
              context,
              style: ExamStyle.atEnd,
              title: l10n.styleAtEnd,
              hint: l10n.styleAtEndHint,
            ),
            const SizedBox(height: AppSpacing.md),
            choice(
              context,
              style: ExamStyle.chat,
              title: l10n.styleChat,
              hint: canChat ? l10n.styleChatHint : l10n.styleChatUnavailable,
              enabled: canChat,
            ),
          ],
        ),
      ),
    ),
  );
}

/// The conditions, the same as the website lists before an exam. A chat has its
/// own: no time limit, and each answer is final.
Future<bool?> _showRules(BuildContext context, ExamStyle style, {required bool offline}) {
  final l10n = AppLocalizations.of(context);
  final rules = style == ExamStyle.chat
      ? [l10n.ruleUntimed, l10n.rulePass, l10n.examRuleOneAnswer, l10n.ruleChecked, l10n.ruleFinal]
      : [l10n.ruleTimed, l10n.rulePass, l10n.examRuleOneAnswer, l10n.examRuleChange, l10n.examRuleSubmit];

  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Only the list scrolls: Start stays in reach on a small phone.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.examReady, style: text.titleMedium),
                      const SizedBox(height: AppSpacing.md),
                      for (final (i, rule) in rules.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text('${i + 1}. $rule', style: text.bodyLarge),
                        ),
                      if (!offline) ...[
                        const SizedBox(height: AppSpacing.xs),
                        NoticeBox(l10n.ruleInternet),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const Key('rulesStart'),
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.rulesStart),
              ),
              TextButton(
                key: const Key('rulesNotReady'),
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.rulesNotReady),
              ),
            ],
          ),
        ),
      );
    },
  );
}
