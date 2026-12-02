import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/state_view.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'lessons_repository.dart';

class LessonsScreen extends ConsumerStatefulWidget {
  const LessonsScreen({super.key});

  @override
  ConsumerState<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends ConsumerState<LessonsScreen> {
  /// Null means every category.
  String? _categoryId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Wait for the saved session, or the list would first load as a guest.
    final restoring = !ref.watch(authControllerProvider).hasValue;
    final userId = ref.watch(currentUserIdProvider);
    final LessonsKey key = (
      userId: userId,
      languageCode: ref.watch(localeControllerProvider).languageCode,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navLessons)),
      body: restoring
          ? const LoadingPlaceholder()
          : AsyncContent<List<Lesson>>(
              value: ref.watch(lessonsProvider(key)),
              onRetry: () => ref.invalidate(lessonsProvider(key)),
              builder: (lessons) => RefreshIndicator(
                // A failure is shown by AsyncContent, not thrown here.
                onRefresh: () => ref
                    .refresh(lessonsProvider(key).future)
                    .then<void>((_) {}, onError: (Object _) {}),
                child: _list(context, lessons, signedIn: userId != null),
              ),
            ),
    );
  }

  Widget _list(
    BuildContext context,
    List<Lesson> lessons, {
    required bool signedIn,
  }) {
    final l10n = AppLocalizations.of(context);
    if (lessons.isEmpty) {
      return StateView(
        icon: Icons.menu_book_outlined,
        title: l10n.noLessonsTitle,
      );
    }

    final categories = <String, String>{
      for (final lesson in lessons)
        if (lesson.categoryId != null) lesson.categoryId!: lesson.categoryName!,
    };
    // A saved filter may not exist in another language.
    final selected = categories.containsKey(_categoryId) ? _categoryId : null;
    final visible = selected == null
        ? lessons
        : lessons.where((l) => l.categoryId == selected).toList();
    final completed = lessons.where((l) => l.quizPassed).length;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: signedIn
                  ? Text(l10n.lessonsCompleted(completed, lessons.length))
                  : _GuestNotice(),
            ),
            const SizedBox(height: AppSpacing.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Row(
                children: [
                  _chip(l10n.allCategories, null, selected),
                  for (final MapEntry(:key, :value) in categories.entries)
                    _chip(value, key, selected),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final lesson in visible)
              _LessonTile(
                lesson: lesson,
                onTap: () => lesson.accessible
                    ? context.push(AppRoutes.lesson(lesson.id))
                    : _explain(context, lesson, signedIn: signedIn),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, String? id, String? selected) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.sm),
    child: ChoiceChip(
      label: Text(label),
      selected: selected == id,
      showCheckmark: false,
      backgroundColor: AppColors.white,
      selectedColor: AppColors.blueFill,
      side: BorderSide(
        color: selected == id ? AppColors.blue : AppColors.divider,
      ),
      labelStyle: const TextStyle(
        color: AppColors.black,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => setState(() => _categoryId = id),
    ),
  );

  /// Why a lesson is locked, and what to do about it.
  void _explain(BuildContext context, Lesson lesson, {required bool signedIn}) {
    final l10n = AppLocalizations.of(context);
    // Only locked lessons come here: an unlocked one opens in its own screen.
    const locked = true;
    final router = GoRouter.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxl,
            0,
            AppSpacing.xxl,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.lockedTitle,
                style: Theme.of(sheet).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                signedIn ? l10n.lockedMessage : l10n.lockedGuestMessage,
              ),
              const SizedBox(height: AppSpacing.xl),
              if (locked && !signedIn) ...[
                FilledButton(
                  onPressed: () {
                    Navigator.of(sheet).pop();
                    router.push(AppRoutes.signIn);
                  },
                  child: Text(l10n.logIn),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (locked) ...[
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(sheet).pop();
                    router.push(AppRoutes.plans);
                  },
                  child: Text(l10n.viewPlans),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              TextButton(
                onPressed: () => Navigator.of(sheet).pop(),
                child: Text(l10n.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.logInForLessons),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => context.push(AppRoutes.signIn),
              child: Text(l10n.logIn),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson, required this.onTap});

  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = switch (lesson.status) {
      LessonStatus.locked => l10n.statusLocked,
      LessonStatus.notStarted => l10n.statusNotStarted,
      LessonStatus.inProgress => l10n.statusInProgress,
      LessonStatus.completed => l10n.statusCompleted,
    };
    final tier = switch (lesson.tier) {
      'FREE' => l10n.tierFree,
      'BASIC' => 'Basic',
      'PRO' => 'Pro',
      'PREMIER' => 'Premier',
      final other => other,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.md,
      ),
      child: SurfaceBox(
        padding: EdgeInsets.zero,
        child: ListTile(
          contentPadding: const EdgeInsets.all(AppSpacing.md),
          leading: _Thumbnail(lesson),
          title: Text(
            lesson.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text([?lesson.categoryName, tier, status].join(' · ')),
          trailing: const Icon(Icons.chevron_right, color: AppColors.blue),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail(this.lesson);

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final icon = Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.blueSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Icon(switch (lesson.status) {
        LessonStatus.locked => Icons.lock_outline,
        LessonStatus.completed => Icons.check,
        _ => Icons.play_arrow,
      }, color: AppColors.blue),
    );

    final url = lesson.thumbnailUrl;
    // A locked lesson keeps its lock icon.
    if (!lesson.accessible || url == null || !url.startsWith('https://')) {
      return icon;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Image.network(
        url,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => icon,
      ),
    );
  }
}
