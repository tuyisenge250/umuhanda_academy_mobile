import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/config/app_config.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/widgets/boxes.dart';
import '../../l10n/app_localizations.dart';
import 'plan_list.dart';
import 'plans_repository.dart';

class PlansScreen extends ConsumerWidget {
  const PlansScreen({this.group, super.key});

  /// The kind chosen on the first screen, or null for every plan.
  final PlanGroup? group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(localeControllerProvider).languageCode;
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
            PlanList(group: group),
          ],
        ),
      ),
    );
  }
}
