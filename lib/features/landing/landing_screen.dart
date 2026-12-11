import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/brand_logo.dart';
import '../../l10n/app_localizations.dart';
import '../plans/plans_repository.dart';
import 'hero_illustration.dart';

/// The first screen for a visitor: one screen, with nothing to scroll. It is
/// not a tab, so there is no bar below it; the last link leads into the tabs.
///
/// The picture takes whatever height the rest leaves, so the headline, the
/// picture and the buttons always fit together. Only when the phone's text
/// size is so large that they cannot does the page scroll, rather than cut
/// anything off.
class LandingScreen extends ConsumerWidget {
  const LandingScreen({this.sessionExpired = false, super.key});

  final bool sessionExpired;

  /// Windows shorter than this get a tighter layout, so that older phones
  /// still show everything without scrolling.
  static const double _shortWindow = 700;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final short = MediaQuery.sizeOf(context).height < _shortWindow;
    final hero = text.headlineMedium?.copyWith(
      fontSize: short ? 24 : 28,
      fontWeight: FontWeight.w800,
      height: short ? 1.2 : 1.25,
    );
    // The picture never shrinks below this, even when the page has to scroll.
    final smallestPicture = short ? 96.0 : 140.0;
    final button = short
        ? const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(64, 48)))
        : null;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.maxContentWidth,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.md,
                      AppSpacing.xl,
                      short ? AppSpacing.md : AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Header(),
                        if (sessionExpired) ...[
                          const SizedBox(height: AppSpacing.md),
                          NoticeBox(l10n.sessionEnded, icon: Icons.lock_clock),
                        ],
                        SizedBox(height: short ? AppSpacing.sm : AppSpacing.lg),
                        Text(l10n.heroTitle, style: hero),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.heroDesc,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: short ? 13 : null,
                            height: short ? 1.35 : 1.5,
                          ),
                        ),
                        Expanded(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: smallestPicture,
                            ),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: short ? AppSpacing.xs : AppSpacing.md,
                              ),
                              child: const HeroIllustration(),
                            ),
                          ),
                        ),
                        // The student picks the kind first; prices come next.
                        FilledButton.icon(
                          key: const Key('landingLearn'),
                          style: button,
                          onPressed: () => context.push(
                            AppRoutes.plansOfKind(
                              PlanGroup.lessonsAndExams.name,
                            ),
                          ),
                          icon: const Icon(Icons.menu_book_outlined),
                          label: Text(l10n.planBundles),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          key: const Key('landingExams'),
                          style: button,
                          onPressed: () => context.push(
                            AppRoutes.plansOfKind(PlanGroup.examsOnly.name),
                          ),
                          icon: const Icon(Icons.assignment_outlined),
                          label: Text(l10n.planExams),
                        ),
                        TextButton(
                          key: const Key('landingBrowse'),
                          onPressed: () => context.go(AppRoutes.lessons),
                          child: Text(l10n.landingBrowse),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeControllerProvider);

    // Wraps onto a second line when large text leaves no room.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        const BrandLogo(),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          children: [
            PopupMenuButton<Locale>(
              tooltip: l10n.language,
              initialValue: locale,
              onSelected: (choice) =>
                  ref.read(localeControllerProvider.notifier).select(choice),
              itemBuilder: (_) => [
                for (final choice in supportedAppLocales)
                  PopupMenuItem(
                    value: choice,
                    child: Text(choice.languageCode.toUpperCase()),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      locale.languageCode.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Icon(Icons.arrow_drop_down, color: AppColors.blue),
                  ],
                ),
              ),
            ),
            OutlinedButton(
              key: const Key('landingLogIn'),
              // Compact, so the header fits one line on common phones.
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, AppSizes.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              ),
              onPressed: () => context.push(AppRoutes.signIn),
              child: Text(l10n.logIn),
            ),
          ],
        ),
      ],
    );
  }
}
