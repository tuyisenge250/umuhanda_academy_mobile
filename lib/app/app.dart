import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/locale_controller.dart';
import '../core/localization/localization_delegates.dart';
import '../features/app_update/version_gate.dart';
import '../features/profile/account_refresh.dart';
import '../features/profile/language_access.dart';
import '../l10n/app_localizations.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class UmuhandaApp extends ConsumerWidget {
  const UmuhandaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A signed-in student's language is the one on their account, and the app
    // keeps up with plans changed elsewhere, such as by an administrator.
    ref.watch(accountLanguageSyncProvider);
    ref.watch(accountRefreshProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: ref.watch(localeControllerProvider),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: appLocalizationsDelegates,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => VersionGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
