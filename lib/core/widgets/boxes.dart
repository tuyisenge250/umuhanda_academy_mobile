import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Keeps a screen readable on tablets by centring a column of limited width.
class PageBody extends StatelessWidget {
  const PageBody({
    required this.children,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.alwaysScrollable = false,
    super.key,
  });

  final List<Widget> children;
  final EdgeInsets padding;

  /// Needed for pull-to-refresh when the content is short.
  final bool alwaysScrollable;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: ListView(
          padding: padding,
          physics: alwaysScrollable
              ? const AlwaysScrollableScrollPhysics()
              : null,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: children,
        ),
      ),
    );
  }
}

/// A bordered block. [filled] uses the pale blue background.
class SurfaceBox extends StatelessWidget {
  const SurfaceBox({
    required this.child,
    this.filled = false,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final Widget child;
  final bool filled;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.surface : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: filled ? BorderSide.none : BorderSide(color: AppColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Something the student should notice: an orange border and icon, blue text.
class NoticeBox extends StatelessWidget {
  const NoticeBox(this.message, {this.icon = Icons.info_outline, super.key});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.orange, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: AppColors.orange),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A numbered point in a list of instructions.
class NumberedStep extends StatelessWidget {
  const NumberedStep({
    required this.number,
    required this.title,
    this.description,
    super.key,
  });

  final int number;
  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: description == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.blueFill,
              foregroundColor: AppColors.black,
              child: Text(
                '$number',
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    // Bold only when it is a heading above a description.
                    style: text.bodyLarge?.copyWith(
                      fontWeight: description == null
                          ? FontWeight.w400
                          : FontWeight.w700,
                    ),
                  ),
                  if (description != null)
                    Text(
                      description!,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
