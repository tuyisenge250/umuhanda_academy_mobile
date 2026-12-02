import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/localization/locale_controller.dart';
import '../core/logging/app_logger.dart';
import 'app.dart';

/// Prepares everything the widget tree needs, then starts the app.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  const logger = AppLogger(verbose: kDebugMode);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    logger.error('flutter_error', details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logger.error('platform_error', error, stack);
    return true;
  };

  // Throws on an unsafe API URL, so a bad build fails immediately instead of
  // sending credentials over plain HTTP.
  final config = AppConfig.fromEnvironment(allowLocalHttp: kDebugMode);
  final preferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        appLoggerProvider.overrideWithValue(logger),
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
      child: const UmuhandaApp(),
    ),
  );
}
