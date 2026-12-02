import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/state_view.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'exam_models.dart';
import 'exam_repository.dart';

class ExamHistoryScreen extends ConsumerWidget {
  const ExamHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.examPastResults)),
      body: userId == null
          ? StateView(icon: Icons.lock_outline, title: l10n.sessionEnded)
          : AsyncContent<List<ResultSummary>>(
              value: ref.watch(examHistoryProvider(userId)),
              onRetry: () => ref.invalidate(examHistoryProvider(userId)),
              builder: (items) => items.isEmpty
                  ? StateView(icon: Icons.assignment_outlined, title: l10n.examHistoryEmpty)
                  : RefreshIndicator(
                      onRefresh: () => ref.refresh(examHistoryProvider(userId).future),
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final r = items[i];
                          return ListTile(
                            leading: Icon(r.passed ? Icons.check_circle : Icons.cancel_outlined),
                            title: Text(l10n.resultScore(r.score, r.total)),
                            subtitle: Text(
                              '${r.passed ? l10n.resultPassed : l10n.resultFailed} · ${formatDateTime(r.takenAt)}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(AppRoutes.examResult(r.id)),
                          );
                        },
                      ),
                    ),
            ),
    );
  }
}
