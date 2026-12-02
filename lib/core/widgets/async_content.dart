import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../l10n/app_localizations.dart';
import '../exceptions/app_failure.dart';
import 'failure_text.dart';
import 'state_view.dart';

/// Shows loading, failure or content for data from the server. When a refresh
/// fails, the earlier content stays and is clearly marked as old.
class AsyncContent<T> extends StatelessWidget {
  const AsyncContent({
    required this.value,
    required this.onRetry,
    required this.builder,
    super.key,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (value.hasValue && !value.isReloading) {
      return Column(
        children: [
          if (value.hasError && !value.isLoading) const _StaleBanner(),
          Expanded(child: builder(value.requireValue)),
        ],
      );
    }
    if (value.hasError && !value.isLoading) {
      final offline = value.error is NetworkFailure;
      return StateView(
        icon: offline ? Icons.wifi_off : Icons.error_outline,
        title: offline ? l10n.offlineTitle : l10n.loadFailedTitle,
        message: failureMessage(l10n, value.error!),
        actionLabel: l10n.tryAgain,
        onAction: onRetry,
        isProblem: true,
      );
    }
    return const LoadingPlaceholder();
  }
}

class _StaleBanner extends StatelessWidget {
  const _StaleBanner();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.orangeFill,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, color: AppColors.orange),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(AppLocalizations.of(context).refreshFailed)),
          ],
        ),
      ),
    );
  }
}

/// Still blocks, so nothing animates while the student waits.
class LoadingPlaceholder extends StatelessWidget {
  const LoadingPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).loading,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < 5; i++)
            Container(
              height: 68,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
            ),
        ],
      ),
    );
  }
}
