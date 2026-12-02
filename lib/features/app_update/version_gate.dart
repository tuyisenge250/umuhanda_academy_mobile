import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/state_view.dart';
import '../../l10n/app_localizations.dart';

class VersionPolicy {
  const VersionPolicy({required this.updateRequired, this.message});

  /// This build is below the server's minimum supported version.
  final bool updateRequired;
  final String? message;

  static const allowed = VersionPolicy(updateRequired: false);
}

/// Asks the server whether this version may still run. Any failure means
/// "allowed": a student on a poor connection must never be locked out by this
/// check, and the server refuses unsupported requests on its own anyway.
final versionPolicyProvider = FutureProvider<VersionPolicy>((ref) async {
  try {
    final data = await ref
        .watch(apiClientProvider)
        .get(
          'v1/app/version-policy',
          query: {'version': ref.watch(appConfigProvider).appVersion},
          auth: false,
        );
    return VersionPolicy(
      updateRequired: data.optional<bool>('updateRequired') ?? false,
      message: data.optional<String>('message'),
    );
  } catch (_) {
    return VersionPolicy.allowed;
  }
});

/// Shows the app, or a screen that only asks for an update.
class VersionGate extends ConsumerWidget {
  const VersionGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy = ref.watch(versionPolicyProvider).valueOrNull;
    if (policy == null || !policy.updateRequired) return child;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: StateView(
          icon: Icons.system_update,
          title: l10n.updateRequiredTitle,
          message: policy.message ?? l10n.updateRequiredBody,
        ),
      ),
    );
  }
}
