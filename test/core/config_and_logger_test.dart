import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/config/app_config.dart';
import 'package:umuhanda_academy/core/logging/app_logger.dart';

void main() {
  group('AppConfig', () {
    test('adds the trailing slash that relative paths need', () {
      final config = AppConfig.parse('https://example.test/api');

      expect(config.apiBaseUrl.toString(), 'https://example.test/api/');
      expect(
        config.apiBaseUrl.resolve('plans').toString(),
        'https://example.test/api/plans',
      );
    });

    test('a release build defaults to the production www host over HTTPS', () {
      expect(
        AppConfig.fromEnvironment().apiBaseUrl.toString(),
        '${AppConfig.productionApiBaseUrl}/',
      );
    });

    test('a debug build defaults to the server on this computer', () {
      expect(
        AppConfig.fromEnvironment(allowLocalHttp: true).apiBaseUrl.toString(),
        '${AppConfig.localApiBaseUrl}/',
      );
    });

    test('allows local HTTP only when asked to', () {
      const url = 'http://10.0.2.2:3000/api';

      expect(() => AppConfig.parse(url), throwsArgumentError);
      expect(AppConfig.parse(url, allowLocalHttp: true).apiBaseUrl.port, 3000);
    });

    for (final url in [
      'http://example.test/api',
      'example.test/api',
      '',
      'https://user:pass@example.test/api',
      'https://example.test/api?x=1',
    ]) {
      test('rejects "$url" even in debug', () {
        expect(
          () => AppConfig.parse(url, allowLocalHttp: true),
          throwsArgumentError,
        );
      });
    }
  });

  group('AppLogger.redact', () {
    test('removes tokens, passwords and phone numbers', () {
      final output = AppLogger.redact(
        'Authorization: Bearer abc123 password=A1B2C3 '
        '"token":"zzz999" jwt eyJa.eyJb.c2ln phone 0781234567 +250791234567',
      );

      for (final secret in [
        'abc123',
        'A1B2C3',
        'zzz999',
        'eyJa.eyJb.c2ln',
        '0781234567',
        '250791234567',
      ]) {
        expect(output, isNot(contains(secret)));
      }
    });

    test('leaves ordinary messages alone', () {
      expect(AppLogger.redact('GET /api/plans 200'), 'GET /api/plans 200');
    });
  });
}
