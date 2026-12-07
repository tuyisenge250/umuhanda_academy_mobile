import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Build-time configuration. Pass values with
/// `--dart-define-from-file=config/<environment>.json`.
class AppConfig {
  const AppConfig._({
    required this.apiBaseUrl,
    required this.momoMerchantCode,
    required this.momoRecipientName,
    required this.purchasesEnabled,
    required this.appVersion,
  });

  /// Always ends with a slash, so relative request paths such as `plans`
  /// resolve under `/api/`.
  final Uri apiBaseUrl;

  /// Where students' money goes. The API does not provide these, so they must
  /// match the website's payment page.
  final String momoMerchantCode;
  final String momoRecipientName;

  /// Buying from inside the app, the same way as on the website: dial the MoMo
  /// code, and the forwarded payment SMS confirms it. On by default. A build for
  /// a store that does not allow this can be made sign-in only with
  /// `--dart-define=PURCHASES_ENABLED=false`.
  final bool purchasesEnabled;

  /// Sent to the server so it can tell whether this build is still supported.
  final String appVersion;

  /// Checked against the live payment page on 1 December 2026.
  static const String _defaultMerchantCode = '912026';
  static const String _defaultRecipientName = 'Samuelson';

  /// Keep in step with `version:` in pubspec.yaml.
  static const String defaultAppVersion = '1.0.0';

  /// The `www` host matters: the bare domain answers with a 308 redirect,
  /// which is not safe to rely on for requests that carry a body.
  static const String productionApiBaseUrl = 'https://www.umuhandawacu.com/api';

  /// What a debug build uses without a config file: the web server on this
  /// computer. A phone reaches it after `adb reverse tcp:3000 tcp:3000`.
  static const String localApiBaseUrl = 'http://localhost:3000/api';

  /// Hosts that mean "this computer" from a debug build: the Android emulator
  /// alias and loopback.
  static const Set<String> _localHosts = {'10.0.2.2', 'localhost', '127.0.0.1'};

  /// [allowLocalHttp] is true only in debug builds. Those default to the local
  /// server, so a plain `flutter run` never touches the live site by accident.
  factory AppConfig.fromEnvironment({bool allowLocalHttp = false}) {
    const url = String.fromEnvironment('API_BASE_URL');
    final defaultUrl = allowLocalHttp ? localApiBaseUrl : productionApiBaseUrl;
    const merchantCode = String.fromEnvironment(
      'MOMO_MERCHANT_CODE',
      defaultValue: _defaultMerchantCode,
    );
    const recipientName = String.fromEnvironment(
      'MOMO_RECIPIENT_NAME',
      defaultValue: _defaultRecipientName,
    );
    const purchases = bool.fromEnvironment(
      'PURCHASES_ENABLED',
      defaultValue: true,
    );
    const version = String.fromEnvironment(
      'APP_VERSION',
      defaultValue: defaultAppVersion,
    );
    return AppConfig.parse(
      url.isEmpty ? defaultUrl : url,
      allowLocalHttp: allowLocalHttp,
      momoMerchantCode: merchantCode,
      momoRecipientName: recipientName,
      purchasesEnabled: purchases,
      appVersion: version,
    );
  }

  factory AppConfig.parse(
    String url, {
    bool allowLocalHttp = false,
    String momoMerchantCode = _defaultMerchantCode,
    String momoRecipientName = _defaultRecipientName,
    bool purchasesEnabled = true,
    String appVersion = defaultAppVersion,
  }) {
    // Anything but digits would change what the USSD code does.
    if (!RegExp(r'^\d{4,10}$').hasMatch(momoMerchantCode)) {
      throw ArgumentError.value(
        momoMerchantCode,
        'MOMO_MERCHANT_CODE',
        'Must be 4 to 10 digits',
      );
    }
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) {
      throw ArgumentError.value(url, 'API_BASE_URL', 'Not an absolute URL');
    }
    final isAllowedLocalHttp =
        allowLocalHttp &&
        uri.scheme == 'http' &&
        _localHosts.contains(uri.host);
    if (uri.scheme != 'https' && !isAllowedLocalHttp) {
      throw ArgumentError.value(url, 'API_BASE_URL', 'Must use HTTPS');
    }
    if (uri.hasQuery || uri.hasFragment || uri.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        url,
        'API_BASE_URL',
        'Must not contain a query, fragment or credentials',
      );
    }
    final path = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
    return AppConfig._(
      apiBaseUrl: uri.replace(path: path),
      momoMerchantCode: momoMerchantCode,
      momoRecipientName: momoRecipientName,
      purchasesEnabled: purchasesEnabled,
      appVersion: appVersion,
    );
  }
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('Overridden in bootstrap()'),
);
