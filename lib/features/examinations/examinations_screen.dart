import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/local_store.dart';
import '../../core/exceptions/app_failure.dart';
import '../../core/sync/sync_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/random_id.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/failure_text.dart';
import '../../l10n/app_localizations.dart';
import '../account/account_repository.dart';
import '../authentication/auth_controller.dart';
import '../exams/exam_image.dart';
import '../exams/exam_models.dart';
import '../exams/exam_repository.dart';
import '../exams/exam_style_sheet.dart';
import '../exams/offline_exam_service.dart';

/// Exams: take one online, get some ready to take without internet, see what is
/// waiting to be sent, and look back at past results.
class ExaminationsScreen extends ConsumerStatefulWidget {
  const ExaminationsScreen({super.key});

  @override
  ConsumerState<ExaminationsScreen> createState() => _ExaminationsScreenState();
}

class _ExaminationsScreenState extends ConsumerState<ExaminationsScreen> {
  /// Kept after a failed start so that trying again cannot spend a second
  /// attempt: the server returns the same exam for the same key.
  String? _startKey;
  bool _busy = false;
  bool _opening = false;
  String? _openDraft;

  @override
  void initState() {
    super.initState();
    _findOpenDraft();
  }

  Future<void> _findOpenDraft() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final id = await ref.read(localStoreProvider).openOnlineDraft(userId);
    if (mounted) setState(() => _openDraft = id);
  }

  void _showError(Object error) {
    final l10n = AppLocalizations.of(context);
    final message = error is AppFailure && error.code == 'ACCESS_DENIED'
        ? l10n.errorExamAccessDenied
        : error is AppFailure && error.code == 'PACK_ALREADY_ISSUED'
        ? l10n.errorPackAlreadyIssued
        : failureMessage(l10n, error);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _start(String userId) async {
    if (_busy) return;
    // Asked first: closing the question must not spend an attempt.
    final style = await askExamStyle(context);
    if (style == null || !mounted || _busy) return;
    setState(() => _busy = true);
    final key = _startKey ??= newOperationId();
    try {
      final session = await ref
          .read(examRepositoryProvider)
          .start(idempotencyKey: key, untimed: style == ExamStyle.chat);
      _startKey = null;
      // A retry returns the exam first asked for: one without a deadline is a chat.
      final used = session.deadline == null ? ExamStyle.chat : style;
      await ref.read(localStoreProvider).saveDraft(userId, session.id, {}, style: used.name);
      ref.invalidate(balancesProvider(userId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      await context.push(AppRoutes.examRun, extra: session.inStyle(used));
    } catch (error) {
      // A dropped connection may have reached the server: keep the key.
      if (error is! NetworkFailure) _startKey = null;
      if (mounted) _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        ref.invalidate(balancesProvider(userId));
        _findOpenDraft();
      }
    }
  }

  Future<void> _resume() async {
    final id = _openDraft;
    if (id == null || _busy) return;
    final userId = ref.read(currentUserIdProvider)!;
    setState(() => _busy = true);
    try {
      final session = await ref.read(examRepositoryProvider).resume(id);
      // Continued the way it was started. With nothing saved, no deadline or
      // answers already shown can only mean a chat.
      final style =
          _styleNamed(await ref.read(localStoreProvider).draftStyle(userId, id)) ??
          (session.deadline != null && session.revealed.isEmpty ? ExamStyle.atEnd : ExamStyle.chat);
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      await context.push(AppRoutes.examRun, extra: session.inStyle(style));
    } catch (error) {
      // The exam is over (finished, expired) or unknown: forget the draft.
      if (error is AppFailure && error is! NetworkFailure) {
        await ref.read(localStoreProvider).clearDraft(userId, id);
      }
      if (mounted) _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _findOpenDraft();
      }
    }
  }

  Future<void> _prepareOffline(String userId) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final count = await ref.read(offlineExamServiceProvider).prepare(userId);
      final tickets = await ref.read(localStoreProvider).tickets(userId);
      final urls = [
        for (final t in tickets.where((t) => t.status == 'ready'))
          for (final q in (jsonDecode(t.questionsJson) as List).cast<Map<String, dynamic>>())
            if (q['imagePath'] is String) q['imagePath'] as String,
      ];
      await ref.read(examImageStoreProvider).prefetch(userId, urls);
      ref.invalidate(balancesProvider(userId));
      notifyLocalChange(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).offlineReady(count))),
        );
      }
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _takeOffline(String userId, OfflineTicket ticket) async {
    // A second tap while the first is still opening would ask twice.
    if (_opening) return;
    _opening = true;
    final ExamSession? session;
    try {
      session = await _openOffline(userId, ticket);
    } finally {
      _opening = false;
    }
    if (session == null || !mounted) return;
    // A message left over from the page behind must not cover the exam's buttons.
    ScaffoldMessenger.of(context).clearSnackBars();
    await context.push(AppRoutes.examRun, extra: session);
    if (mounted) notifyLocalChange(ref);
  }

  Future<ExamSession?> _openOffline(String userId, OfflineTicket ticket) async {
    final store = ref.read(localStoreProvider);
    // An exam already begun goes on as it was; otherwise ask, before the clock starts.
    var style = _styleNamed(await store.draftStyle(userId, ticket.ticketId));
    if (style == null) {
      if (!mounted) return null;
      style = await askExamStyle(
        context,
        canChat: OfflineExamService.sessionOf(ticket).canChat,
        offline: true,
      );
      if (style == null || !mounted) return null;
    }
    final session = await ref.read(offlineExamServiceProvider).open(userId, ticket.ticketId);
    if (session == null) return null;
    await store.saveDraft(
      userId,
      ticket.ticketId,
      await store.loadDraft(userId, ticket.ticketId) ?? {},
      style: style.name,
    );
    return session.inStyle(style);
  }

  ExamStyle? _styleNamed(String? name) => ExamStyle.values.asNameMap()[name];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider);
    final online = ref.watch(isOnlineProvider).valueOrNull ?? true;
    // This tab stays alive, so look again when someone else logs in or the saved sign-in loads.
    ref.listen(currentUserIdProvider, (_, _) {
      setState(() => _openDraft = null);
      _findOpenDraft();
    });

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navExams)),
      body: PageBody(
        children: [
          Text(l10n.examHubIntro),
          const SizedBox(height: AppSpacing.lg),
          if (userId == null) ...[
            NoticeBox(l10n.examStartNeedsSignIn, icon: Icons.lock_outline),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () => context.push(AppRoutes.signIn),
              child: Text(l10n.logIn),
            ),
          ] else
            ..._signedIn(context, userId, online),
        ],
      ),
    );
  }

  List<Widget> _signedIn(BuildContext context, String userId, bool online) {
    final l10n = AppLocalizations.of(context);
    final balance = ref.watch(balancesProvider(userId)).valueOrNull?.exam;
    final canUse = balance?.active ?? false;
    final tickets = ref.watch(ticketsProvider).valueOrNull ?? const [];
    final pending = ref.watch(pendingCountProvider).valueOrNull ?? 0;
    final rejected = ref.watch(rejectedOperationsProvider).valueOrNull ?? const [];
    final sending = ref.watch(syncControllerProvider);

    final startHint = !online
        ? l10n.examStartNeedsInternet
        : balance != null && !canUse
        ? l10n.examStartNeedsAttempts
        : null;

    return [
      SurfaceBox(
        child: Row(
          children: [
            const Icon(Icons.quiz_outlined),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                balance == null
                    ? l10n.noExamAccess
                    : canUse
                    ? l10n.attemptsLeftCount(balance.remaining)
                    : l10n.noExamAttempts,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      if (pending > 0) ...[
        NoticeBox(l10n.syncWaiting(pending), icon: Icons.cloud_upload_outlined),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          key: const Key('syncNow'),
          onPressed: sending ? null : () => ref.read(syncControllerProvider.notifier).flush(),
          child: Text(sending ? l10n.syncSending : l10n.syncNow),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      for (final op in rejected)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: NoticeBox(
            l10n.syncRejectedExam(_reason(l10n, op.lastError)),
            icon: Icons.error_outline,
          ),
        ),
      if (_openDraft != null) ...[
        FilledButton(
          key: const Key('examResume'),
          onPressed: _busy ? null : _resume,
          child: Text(l10n.examResume),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      FilledButton(
        key: const Key('examStart'),
        onPressed: _busy || !online || (balance != null && !canUse) ? null : () => _start(userId),
        child: _busy
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
            : Text(l10n.examStart),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(startHint ?? l10n.examAttemptsNote, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: AppSpacing.xl),
      Text(l10n.offlineSectionTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.offlineSectionIntro),
      const SizedBox(height: AppSpacing.md),
      ..._tickets(context, userId, tickets),
      OutlinedButton(
        key: const Key('offlinePrepare'),
        onPressed: _busy || !online || !canUse ? null : () => _prepareOffline(userId),
        child: Text(l10n.offlinePrepare),
      ),
      const SizedBox(height: AppSpacing.xl),
      TextButton(
        onPressed: () => context.push(AppRoutes.examHistory),
        child: Text(l10n.examPastResults),
      ),
    ];
  }

  List<Widget> _tickets(BuildContext context, String userId, List<OfflineTicket> tickets) {
    final l10n = AppLocalizations.of(context);
    final ready = tickets.where((t) => t.status == 'ready' || t.status == 'started').toList();
    final waiting = tickets.where((t) => t.status == 'answered').length;
    final done = tickets.where((t) => t.status == 'synced').toList();
    return [
      if (ready.isNotEmpty) ...[
        NoticeBox(
          '${l10n.offlineReady(ready.length)}. ${l10n.offlineUseBefore(formatDateTime(ready.first.expiresAt))}',
          icon: Icons.download_done_outlined,
        ),
        const SizedBox(height: AppSpacing.sm),
        FilledButton(
          key: const Key('offlineTake'),
          onPressed: () => _takeOffline(userId, ready.first),
          child: Text(l10n.offlineTake),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      if (waiting > 0) ...[
        NoticeBox(l10n.offlineWaitingResult, icon: Icons.hourglass_top),
        const SizedBox(height: AppSpacing.md),
      ],
      for (final t in done)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: _SyncedTicket(ticket: t),
        ),
    ];
  }

  String _reason(AppLocalizations l10n, String? code) => switch (code) {
    'TICKET_EXPIRED' => l10n.syncReasonExpired,
    'TICKET_ALREADY_USED' => l10n.syncReasonUsed,
    _ => l10n.syncReasonOther,
  };
}

class _SyncedTicket extends ConsumerWidget {
  const _SyncedTicket({required this.ticket});

  final OfflineTicket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final result = ExamResult.fromJson(
      (jsonDecode(ticket.resultJson!) as Map).cast<String, dynamic>(),
    );
    final text = Theme.of(context).textTheme;
    // Not a ListTile: its trailing widget takes as much width as it asks for, and the
    // review link is long in Kinyarwanda, which left the score a few pixels to wrap in.
    // The link sits under the result instead, so nothing competes for the score's width.
    return SurfaceBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(result.passed ? Icons.check_circle : Icons.cancel_outlined),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.resultScore(result.score, result.total),
                      style: text.titleMedium,
                    ),
                    Text(
                      result.passed ? l10n.resultPassed : l10n.resultFailed,
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              alignment: Alignment.centerLeft,
            ),
            onPressed: () => context.push(AppRoutes.examResult(result.resultId), extra: result),
            child: Text(l10n.resultReview),
          ),
        ],
      ),
    );
  }
}
