import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/config/app_config.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/widgets/boxes.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import 'plan_list.dart';
import 'plans_repository.dart';

class PlansScreen extends ConsumerWidget {
  const PlansScreen({this.group, super.key});

  /// The kind chosen on the first screen, or null for every plan.
  final PlanGroup? group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final appLanguage = ref.watch(localeControllerProvider).languageCode;
    final language = ref.watch(plansLanguageProvider) ?? appLanguage;
    final signedIn = ref.watch(currentUserIdProvider) != null;
    final title = switch (group) {
      PlanGroup.lessonsAndExams => l10n.planBundles,
      PlanGroup.examsOnly => l10n.planExams,
      null => l10n.plansTitle,
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: RefreshIndicator(
        onRefresh: () => ref
            .refresh(plansProvider(language).future)
            .then<void>((_) {}, onError: (Object _) {}),
        child: PageBody(
          alwaysScrollable: true,
          children: [
            if (!ref.watch(appConfigProvider).purchasesEnabled) ...[
              NoticeBox(l10n.manageOnWebsite, icon: Icons.info_outline),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (signedIn) ...[
              _PlanLanguages(appLanguage: appLanguage, shown: language),
              const SizedBox(height: AppSpacing.md),
            ],
            PlanList(group: group),
          ],
        ),
      ),
    );
  }
}

/// A signed-in student's own language is fixed by their plans, so the language
/// of the plans on show is chosen here instead.
class _PlanLanguages extends ConsumerWidget {
  const _PlanLanguages({required this.appLanguage, required this.shown});

  final String appLanguage;
  final String shown;

  static const _names = {'rw': 'Ikinyarwanda', 'en': 'English', 'fr': 'Français'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<String>(
      key: const Key('plansLanguage'),
      showSelectedIcon: false,
      segments: [
        for (final locale in supportedAppLocales)
          ButtonSegment(
            value: locale.languageCode,
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_names[locale.languageCode]!, maxLines: 1),
            ),
          ),
      ],
      selected: {shown},
      onSelectionChanged: (chosen) {
        final code = chosen.first;
        ref.read(plansLanguageProvider.notifier).state =
            code == appLanguage ? null : code;
      },
    );
  }
}
