import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/state_view.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'account_repository.dart';

/// The sentence for a notification, written here so it follows the student's
/// language. An unknown type (a newer server) still shows something sensible.
String notificationText(AppLocalizations l10n, AppNotification n) {
  final data = n.data;
  return switch (n.type) {
    'payment_confirmed' => l10n.notifPaymentConfirmed('${data['plan'] ?? ''}'),
    'new_device_signed_in' => l10n.notifNewDevice(
      '${data['deviceName'] ?? l10n.deviceUnnamed}',
    ),
    'password_changed' => l10n.notifPasswordChanged,
    'exam_result' =>
      data['passed'] == true
          ? l10n.notifExamPassed(
              (data['score'] as num?)?.toInt() ?? 0,
              (data['total'] as num?)?.toInt() ?? 0,
            )
          : l10n.notifExamFailed(
              (data['score'] as num?)?.toInt() ?? 0,
              (data['total'] as num?)?.toInt() ?? 0,
            ),
    _ => l10n.notifUnknown,
  };
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          if (userId != null)
            TextButton(
              onPressed: () async {
                await ref.read(accountRepositoryProvider).markAllRead();
                ref.invalidate(notificationsProvider(userId));
              },
              child: Text(l10n.markAllRead),
            ),
        ],
      ),
      body: userId == null
          ? StateView(icon: Icons.lock_outline, title: l10n.sessionEnded)
          : AsyncContent<NotificationsView>(
              value: ref.watch(notificationsProvider(userId)),
              onRetry: () => ref.invalidate(notificationsProvider(userId)),
              builder: (view) => view.items.isEmpty
                  ? StateView(
                      icon: Icons.notifications_none,
                      title: l10n.notificationsEmpty,
                    )
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.refresh(notificationsProvider(userId).future),
                      child: ListView.separated(
                        itemCount: view.items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final n = view.items[i];
                          return ListTile(
                            leading: Icon(
                              n.read
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                              color: n.read ? null : AppColors.blue,
                            ),
                            title: Text(
                              notificationText(l10n, n),
                              style: TextStyle(
                                fontWeight: n.read
                                    ? FontWeight.w400
                                    : FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(formatDateTime(n.createdAt)),
                          );
                        },
                      ),
                    ),
            ),
    );
  }
}
