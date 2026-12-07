import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/widgets/boxes.dart';
import '../../l10n/app_localizations.dart';
import 'answer_widgets.dart';
import 'exam_image.dart';
import 'exam_models.dart';

/// A chat exam: each question arrives as a message, the student's choice is
/// their reply, and the right answer comes straight back.
///
/// It only draws the conversation up to [current]; the exam screen keeps the
/// answers, the clock and the sending.
class ExamChatView extends StatefulWidget {
  const ExamChatView({
    required this.questions,
    required this.current,
    required this.answers,
    required this.revealed,
    required this.checking,
    required this.submitting,
    required this.onChoose,
    required this.onNext,
    required this.onFinish,
    this.checkError,
    this.submitError,
    super.key,
  });

  final List<ExamQuestion> questions;

  /// The question being asked, or just answered.
  final int current;
  final Map<String, String> answers;
  final Map<String, RevealedAnswer> revealed;

  /// The answer to the current question is on its way to be checked.
  final bool checking;
  final bool submitting;

  /// Why the current answer could not be checked, or the exam not sent.
  final String? checkError;
  final String? submitError;

  final void Function(ExamQuestion question, ExamOption option) onChoose;
  final VoidCallback onNext;
  final VoidCallback onFinish;

  @override
  State<ExamChatView> createState() => _ExamChatViewState();
}

class _ExamChatViewState extends State<ExamChatView> {
  // One fixed key per message, so that a message keeps its state (an opened
  // "See more") as the chat grows, and can be scrolled to.
  final Map<String, GlobalKey> _questions = {};
  final Map<String, GlobalKey> _replies = {};
  final _end = GlobalKey();

  String get _currentId => widget.questions[widget.current].id;
  GlobalKey _questionKey(String id) => _questions.putIfAbsent(id, GlobalKey.new);
  GlobalKey _replyKey(String id) => _replies.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    // A reopened exam starts where it was left, not at the first message.
    if (widget.current > 0) _show(_questionKey(_currentId));
  }

  @override
  void didUpdateWidget(ExamChatView old) {
    super.didUpdateWidget(old);
    final id = _currentId;
    final replied = widget.revealed.containsKey(id) && !old.revealed.containsKey(id);
    if (widget.submitError != null && old.submitError != widget.submitError) {
      _show(_end);
    } else if (old.current != widget.current) {
      _show(_questionKey(id));
    } else if (replied || (widget.checking && !old.checking)) {
      _show(_replyKey(id));
    } else if (old.checkError != widget.checkError) {
      _show(_questionKey(id));
    }
  }

  /// Brings a message to the top, or as near as the length of the chat allows.
  void _show(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (target == null || !target.mounted) return;
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 250));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final last = widget.current == widget.questions.length - 1;
    final answered = widget.revealed.containsKey(_currentId);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        // Not a lazy list: the newest message must exist to be scrolled to.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i <= widget.current; i++)
                ..._exchange(context, widget.questions[i], newest: i == widget.current),
              if (answered) ...[
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  key: Key(last ? 'examFinish' : 'examNext'),
                  onPressed: widget.submitting
                      ? null
                      : last
                      ? widget.onFinish
                      : widget.onNext,
                  child: widget.submitting
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(last ? l10n.examFinish : l10n.examNext),
                ),
              ],
              if (widget.submitError != null) ...[
                const SizedBox(height: AppSpacing.md),
                NoticeBox(widget.submitError!, key: _end, icon: Icons.error_outline),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// One question and what followed it.
  List<Widget> _exchange(BuildContext context, ExamQuestion question, {required bool newest}) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final shown = widget.revealed[question.id];
    final chosen = shown?.selectedOptionId ?? widget.answers[question.id];
    final waiting = newest && shown == null && widget.checking;

    String? textOf(String? id) {
      for (final option in question.options) {
        if (option.id == id) return option.text;
      }
      return null;
    }

    return [
      _Bubble(
        key: _questionKey(question.id),
        wide: question.imagePath != null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(question.text, style: text.titleMedium),
            if (question.imagePath != null) ...[
              const SizedBox(height: AppSpacing.sm),
              SizedBox(height: 180, width: double.infinity, child: ExamImage(question.imagePath!)),
            ],
          ],
        ),
      ),
      if (shown != null || waiting)
        _Bubble(
          key: _replyKey(question.id),
          mine: true,
          child: Text(textOf(chosen) ?? '', style: text.bodyLarge),
        ),
      if (waiting)
        _Bubble(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(l10n.chatChecking)),
            ],
          ),
        ),
      if (shown != null)
        KeyedSubtree(
          key: ValueKey('answer-${question.id}'),
          child: _answer(context, shown, textOf(shown.correctOptionId)),
        ),
      if (shown == null && newest && !widget.checking) ...[
        if (widget.checkError != null) ...[
          NoticeBox('${widget.checkError} ${l10n.chatTryAgain}', icon: Icons.error_outline),
          const SizedBox(height: AppSpacing.sm),
        ],
        for (final option in question.options)
          Padding(
            padding: const EdgeInsets.only(left: 48, bottom: AppSpacing.sm),
            child: OutlinedButton(
              key: Key('option-${option.id}'),
              style: OutlinedButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                padding: const EdgeInsets.all(AppSpacing.md),
              ),
              onPressed: widget.submitting ? null : () => widget.onChoose(question, option),
              child: Text(option.text),
            ),
          ),
      ],
    ];
  }

  Widget _answer(BuildContext context, RevealedAnswer shown, String? rightText) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final right = shown.isCorrect;
    return Semantics(
      liveRegion: true,
      child: _Bubble(
        colour: right ? AppColors.blueSurface : AppColors.orangeFill,
        wide: shown.description.isNotEmpty,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The word beside it says the same thing.
                ExcludeSemantics(
                  child: Icon(
                    right ? Icons.check_circle : Icons.cancel,
                    color: right ? AppColors.blue : AppColors.orange,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    right ? l10n.chatCorrect : l10n.chatWrong,
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            if (!right && rightText != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.chatRightAnswer(rightText), style: text.bodyLarge),
            ],
            if (shown.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              ExplanationBox(shown.description),
            ],
          ],
        ),
      ),
    );
  }
}

/// One message: the app's on the left, the student's own on the right.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.child,
    this.mine = false,
    this.wide = false,
    this.colour,
    super.key,
  });

  final Widget child;
  final bool mine;

  /// Takes the whole of its side, for a picture or an explanation.
  final bool wide;
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    const round = Radius.circular(AppRadius.card);
    const tail = Radius.circular(AppSpacing.xs);
    return Padding(
      padding: EdgeInsets.only(
        left: mine ? 48 : 0,
        right: mine ? 0 : 24,
        bottom: AppSpacing.md,
      ),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colour ?? (mine ? AppColors.blueFill : AppColors.surface),
            borderRadius: BorderRadius.only(
              topLeft: round,
              topRight: round,
              bottomLeft: mine ? round : tail,
              bottomRight: mine ? tail : round,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: wide ? SizedBox(width: double.infinity, child: child) : child,
          ),
        ),
      ),
    );
  }
}
