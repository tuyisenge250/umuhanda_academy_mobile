import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../l10n/app_localizations.dart';
import 'lessons_repository.dart';

/// Where a lesson stands on the path.
enum PathState {
  /// Watched. It can be watched again.
  done,

  /// The one to watch now.
  open,

  /// Waits for the lesson before it.
  waiting,

  /// Not in the student's plan.
  planLocked,
}

typedef PathStep = ({Lesson lesson, PathState state});

/// One category's lessons, in the server's order.
typedef PathUnit = ({String? categoryId, String? name, List<PathStep> steps});

/// Lessons watched since the app started, per student. The path opens the next
/// one at once, even before the server has been told.
final watchedHereProvider = StateProvider.family<Set<String>, String>((ref, userId) => const {});

/// Groups the lessons by category and decides which are open. Within a category
/// each one waits for those before it, the same grouping as the website. A
/// lesson outside the plan is never waited for, as it cannot be watched.
///
/// [sequential] is false for visitors, whose progress is not recorded: they
/// would never get past the first lesson.
List<PathUnit> buildPath(
  List<Lesson> lessons, {
  required bool sequential,
  Set<String> watchedHere = const {},
}) {
  final groups = <String?, List<Lesson>>{};
  for (final lesson in lessons) {
    (groups[lesson.categoryId] ??= []).add(lesson);
  }
  return [
    for (final MapEntry(key: id, value: group) in groups.entries)
      (categoryId: id, name: group.first.categoryName, steps: _steps(group, sequential, watchedHere)),
  ];
}

List<PathStep> _steps(List<Lesson> group, bool sequential, Set<String> watchedHere) {
  final steps = <PathStep>[];
  var blocked = false;
  for (final lesson in group) {
    final PathState state;
    if (!lesson.accessible) {
      state = PathState.planLocked;
    } else if (lesson.done || watchedHere.contains(lesson.id)) {
      state = PathState.done;
    } else if (blocked) {
      state = PathState.waiting;
    } else {
      state = PathState.open;
      blocked = sequential;
    }
    steps.add((lesson: lesson, state: state));
  }
  return steps;
}

/// A category: its name, how far the student is, and its lessons as round
/// buttons winding down the page.
class LessonPathUnit extends StatelessWidget {
  const LessonPathUnit({
    required this.unit,
    required this.showProgress,
    required this.onTap,
    super.key,
  });

  final PathUnit unit;
  final bool showProgress;
  final void Function(PathStep step) onTap;

  /// How far each step sits from the middle: -1 is the left edge, 1 the right.
  static const _wind = [0.0, 0.45, 0.7, 0.45, 0.0, -0.45, -0.7, -0.45];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final done = unit.steps.where((s) => s.state == PathState.done).length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          if (unit.name != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.lg),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.blueFill,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(unit.name!, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  if (showProgress) Text('$done/${unit.steps.length}', style: text.titleMedium),
                ],
              ),
            ),
          for (final (i, step) in unit.steps.indexed)
            Align(
              alignment: Alignment(_wind[i % _wind.length], 0),
              child: _Step(step: step, onTap: () => onTap(step)),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.step, required this.onTap});

  final PathStep step;
  final VoidCallback onTap;

  static const double _size = 72;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final (:lesson, :state) = step;
    final lit = state == PathState.done || state == PathState.open;
    final status = switch (state) {
      PathState.done => l10n.statusCompleted,
      PathState.open => l10n.statusNotStarted,
      PathState.waiting || PathState.planLocked => l10n.statusLocked,
    };
    // Which plan would open it, shown only where the plan is what is in the way.
    final tier = switch (lesson.tier) {
      'BASIC' => 'Basic',
      'PRO' => 'Pro',
      'PREMIER' => 'Premier',
      _ => null,
    };

    final circle = Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: lit ? AppColors.blue : AppColors.surface,
        border: state == PathState.planLocked ? Border.all(color: AppColors.orange, width: 2) : null,
        // A solid lower edge, so that it looks pressable.
        boxShadow: [
          BoxShadow(
            color: lit ? AppColors.blueFill : AppColors.divider,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(
        switch (state) {
          PathState.done => Icons.check,
          PathState.open => Icons.play_arrow,
          PathState.waiting || PathState.planLocked => Icons.lock_outline,
        },
        size: 34,
        color: lit ? AppColors.white : AppColors.outline,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Semantics(
        button: true,
        label: '${lesson.title}, $status',
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          key: Key('lesson-${lesson.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: SizedBox(
            width: 150,
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.xs),
                // The ring marks where the student is.
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: state == PathState.open ? AppColors.orange : AppColors.white,
                      width: 4,
                    ),
                  ),
                  child: circle,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  lesson.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.black,
                    fontWeight: state == PathState.open ? FontWeight.w800 : null,
                  ),
                ),
                if (state == PathState.planLocked && tier != null)
                  Text(tier, style: text.bodySmall?.copyWith(color: AppColors.black)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
