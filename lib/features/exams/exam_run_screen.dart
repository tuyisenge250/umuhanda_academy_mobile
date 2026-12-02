import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/database/local_store.dart';
import '../../core/exceptions/app_failure.dart';
import '../../core/sync/sync_controller.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/failure_text.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'exam_image.dart';
import 'exam_models.dart';
import 'exam_repository.dart';
import 'offline_exam_service.dart';

/// An open exam, online or offline. Answers are saved on the phone as they are
/// given, so closing the app loses nothing. The clock is shown for the student;
/// online, the server enforces its own deadline.
class ExamRunScreen extends ConsumerStatefulWidget {
  const ExamRunScreen({required this.session, super.key});

  final ExamSession session;

  @override
  ConsumerState<ExamRunScreen> createState() => _ExamRunScreenState();
}

class _ExamRunScreenState extends ConsumerState<ExamRunScreen> {
  final Map<String, String> _answers = {};
  int _index = 0;
  late Duration _remaining;
  Timer? _ticker;
  bool _submitting = false;
  bool _finished = false;
  Object? _error;

  ExamSession get _session => widget.session;
  String? get _userId => ref.read(currentUserIdProvider);

  @override
  void initState() {
    super.initState();
    _remaining = _session.remaining(ref.read(clockProvider)());
    _restoreAnswers();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _restoreAnswers() async {
    final userId = _userId;
    if (userId == null) return;
    final saved = await ref.read(localStoreProvider).loadDraft(userId, _session.id);
    if (saved != null && mounted && _answers.isEmpty) {
      setState(() => _answers.addAll(saved));
    }
  }

  void _tick() {
    if (!mounted || _finished) return;
    final left = _session.remaining(ref.read(clockProvider)());
    setState(() => _remaining = left);
    if (left == Duration.zero && !_submitting) _submit(timeUp: true);
  }

  void _choose(ExamQuestion question, ExamOption option) {
    setState(() => _answers[question.id] = option.id);
    final userId = _userId;
    if (userId != null) {
      unawaited(ref.read(localStoreProvider).saveDraft(userId, _session.id, _answers));
    }
  }

  int get _elapsedSeconds =>
      (_session.durationSec - _remaining.inSeconds).clamp(0, _session.durationSec);

  Future<void> _confirmFinish() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.examSubmitTitle),
        content: Text(l10n.examSubmitBody(_answers.length, _session.questions.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.examKeepGoing)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.examSubmit)),
        ],
      ),
    );
    if (ok == true) await _submit();
  }

  Future<void> _submit({bool timeUp = false}) async {
    final userId = _userId;
    if (_submitting || userId == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      if (_session.mode == ExamMode.online) {
        final result = await ref.read(examRepositoryProvider).submit(
          attemptId: _session.id,
          answers: _answers,
          durationSec: _elapsedSeconds,
        );
        _finished = true;
        await ref.read(localStoreProvider).clearDraft(userId, _session.id);
        ref.invalidate(examHistoryProvider(userId));
        if (!mounted) return;
        context.pushReplacement(AppRoutes.examResult(result.resultId), extra: result);
      } else {
        await ref.read(offlineExamServiceProvider).finish(
          userId: userId,
          ticketId: _session.id,
          answers: _answers,
          durationSec: _elapsedSeconds,
        );
        _finished = true;
        notifyLocalChange(ref);
        // If there happens to be a connection, send it now.
        unawaited(ref.read(syncControllerProvider.notifier).flush());
        if (!mounted) return;
        // Saved: stop the spinner before the confirmation, not after.
        setState(() => _submitting = false);
        await _showSaved();
        if (mounted) context.pop();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _submitting = false;
      });
    }
  }

  Future<void> _showSaved() {
    final l10n = AppLocalizations.of(context);
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.check_circle_outline),
        content: Text(l10n.offlineSaved),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(l10n.close)),
        ],
      ),
    );
  }

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.examLeaveTitle),
        content: Text(l10n.examLeaveBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.examKeepGoing)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.examLeave)),
        ],
      ),
    );
    if (leave == true && mounted) context.pop();
  }

  void _showQuestionList() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.examQuestionList, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (var i = 0; i < _session.questions.length; i++)
                    Semantics(
                      label: '${i + 1}',
                      selected: i == _index,
                      child: ChoiceChip(
                        label: Text('${i + 1}'),
                        selected: _answers.containsKey(_session.questions[i].id),
                        onSelected: (_) {
                          setState(() => _index = i);
                          Navigator.pop(context);
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final questions = _session.questions;
    final question = questions[_index];
    final last = _index == questions.length - 1;
    final low = _remaining.inSeconds <= 60;

    return PopScope(
      canPop: _finished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(l10n.examQuestionOf(_index + 1, questions.length)),
          actions: [
            IconButton(
              tooltip: l10n.examQuestionList,
              onPressed: _showQuestionList,
              icon: const Icon(Icons.grid_view_rounded),
            ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.lg),
              child: Center(
                child: Semantics(
                  label: l10n.examTimeLeft(formatCountdown(_remaining)),
                  child: Text(
                    formatCountdown(_remaining),
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      decoration: low ? TextDecoration.underline : null,
                      decorationColor: AppColors.orange,
                      decorationThickness: 3,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(value: (_index + 1) / questions.length),
              Expanded(
                child: PageBody(
                  children: [
                    Text(question.text, style: text.titleLarge),
                    if (question.imagePath != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(height: 180, child: ExamImage(question.imagePath!)),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    RadioGroup<String>(
                      groupValue: _answers[question.id],
                      onChanged: (id) {
                        if (id == null || _submitting) return;
                        _choose(question, question.options.firstWhere((o) => o.id == id));
                      },
                      child: Column(
                        children: [
                          for (final option in question.options)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.md),
                              child: SurfaceBox(
                                padding: EdgeInsets.zero,
                                child: RadioListTile<String>(
                                  key: Key('option-${option.id}'),
                                  value: option.id,
                                  title: Text(option.text),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      NoticeBox(_message(l10n, _error!), icon: Icons.error_outline),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _index == 0 || _submitting ? null : () => setState(() => _index--),
                        child: Text(l10n.examPrevious),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton(
                        key: Key(last ? 'examFinish' : 'examNext'),
                        onPressed: _submitting
                            ? null
                            : last
                            ? _confirmFinish
                            : () => setState(() => _index++),
                        child: _submitting
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5),
                              )
                            : Text(last ? l10n.examFinish : l10n.examNext),
                      ),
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

  String _message(AppLocalizations l10n, Object error) {
    if (error is AppFailure) {
      switch (error.code) {
        case 'ATTEMPT_EXPIRED':
          return l10n.errorExamExpired;
        case 'ATTEMPT_CLOSED':
          return l10n.errorExamClosed;
        case 'ACCESS_DENIED':
          return l10n.errorExamAccessDenied;
      }
    }
    return failureMessage(l10n, error);
  }
}
