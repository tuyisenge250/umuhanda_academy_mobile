import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/failure_text.dart';
import '../../core/widgets/state_view.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'account_repository.dart';

/// The phones signed in to the student's account. Removing one logs it out at
/// once, which is also the answer to a lost or stolen phone.
class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.devicesTitle)),
      body: userId == null
          ? StateView(icon: Icons.lock_outline, title: l10n.sessionEnded)
          : AsyncContent<List<Device>>(
              value: ref.watch(devicesProvider(userId)),
              onRetry: () => ref.invalidate(devicesProvider(userId)),
              builder: (devices) => RefreshIndicator(
                onRefresh: () => ref.refresh(devicesProvider(userId).future),
                child: PageBody(
                  children: [
                    Text(l10n.devicesIntro),
                    const SizedBox(height: AppSpacing.lg),
                    if (devices.isEmpty)
                      StateView(
                        icon: Icons.phone_android,
                        title: l10n.devicesEmpty,
                      ),
                    for (final device in devices)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _DeviceTile(device: device, userId: userId),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _DeviceTile extends ConsumerWidget {
  const _DeviceTile({required this.device, required this.userId});

  final Device device;
  final String userId;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.deviceRemoveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deviceRemove),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(accountRepositoryProvider).revokeDevice(device.id);
      if (device.isCurrent) {
        // Removing this very phone ends its own sign-in.
        await ref.read(authControllerProvider.notifier).signOut();
        return;
      }
      ref.invalidate(devicesProvider(userId));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failureMessage(l10n, error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final seen = device.lastSeenAt;
    return SurfaceBox(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.phone_android),
        title: Text(device.name ?? l10n.deviceUnnamed),
        subtitle: Text(
          [
            if (device.isCurrent) l10n.deviceThisPhone,
            if (seen != null) l10n.deviceLastSeen(formatDateTime(seen)),
          ].join(' · '),
        ),
        trailing: TextButton(
          onPressed: () => _remove(context, ref),
          child: Text(l10n.deviceRemove),
        ),
      ),
    );
  }
}
