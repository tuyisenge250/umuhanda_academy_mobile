import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Small wrapper so that nothing sensitive reaches the device log.
///
/// Never pass request or response bodies, headers, or full URLs (the login
/// endpoint also accepts credentials in the query string).
class AppLogger {
  const AppLogger({required this.verbose});

  /// True in debug builds only.
  final bool verbose;

  static final RegExp _jwt = RegExp(
    r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+',
  );
  static final RegExp _rwandaPhone = RegExp(r'(\+?250|0)7\d{8}');
  static final RegExp _secretPair = RegExp(
    r'''(password|token|authorization|cookie)(["']?\s*[:=]\s*["']?)(Bearer\s+)?[^\s,;&}"']+''',
    caseSensitive: false,
  );

  static String redact(String message) => message
      .replaceAll(_jwt, '[token]')
      .replaceAllMapped(
        _secretPair,
        (match) => '${match[1]}${match[2]}[redacted]',
      )
      .replaceAll(_rwandaPhone, '[phone]');

  void debug(String message) {
    if (!verbose) return;
    developer.log(redact(message), name: 'umuhanda');
  }

  /// Release builds record the error type only; messages and stack traces can
  /// quote user data.
  void error(String event, Object error, [StackTrace? stack]) {
    developer.log(
      verbose
          ? '$event: ${redact(error.toString())}'
          : '$event: ${error.runtimeType}',
      name: 'umuhanda',
      level: 1000,
      stackTrace: verbose ? stack : null,
    );
  }
}

final appLoggerProvider = Provider<AppLogger>(
  (ref) => const AppLogger(verbose: false),
);
