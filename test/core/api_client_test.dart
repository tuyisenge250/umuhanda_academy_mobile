import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/config/app_config.dart';
import 'package:umuhanda_academy/core/exceptions/app_failure.dart';
import 'package:umuhanda_academy/core/logging/app_logger.dart';
import 'package:umuhanda_academy/core/network/api_client.dart';

import '../support/backend.dart';
import '../support/fakes.dart';

void main() {
  final config = AppConfig.parse('https://api.example.test/api');

  final now = DateTime.utc(2026, 12, 1, 10);

  ({ApiClient client, FakeAdapter adapter, List<String> expired}) setUpClient(
    Future<ResponseBody> Function(RequestOptions) respond, {
    MemorySessionStore? store,
  }) {
    final expired = <String>[];
    final adapter = FakeAdapter(respond);
    final dio = buildDio(
      config: config,
      sessionStore: store ?? MemorySessionStore(),
      logger: const AppLogger(verbose: false),
      adapter: adapter,
      now: () => now,
      onSessionExpired: () async => expired.add('expired'),
    );
    return (client: ApiClient(dio), adapter: adapter, expired: expired);
  }

  group('response envelope', () {
    test('returns the data object', () async {
      final t = setUpClient(
        (_) async => jsonResponse({
          'success': true,
          'data': {'plans': <Object>[]},
        }),
      );

      expect(await t.client.get('plans'), {'plans': <Object>[]});
      expect(
        t.adapter.requests.single.uri.toString(),
        'https://api.example.test/api/plans',
      );
    });

    for (final body in <Object?>[
      {'videoPlan': 'free'},
      {'success': true},
      {'success': false, 'data': <String, Object>{}},
      ['a list'],
    ]) {
      test('rejects an undocumented shape: $body', () async {
        final t = setUpClient((_) async => jsonResponse(body));

        await expectLater(
          t.client.get('plans'),
          throwsA(isA<UnexpectedResponseFailure>()),
        );
      });
    }
  });

  group('failures', () {
    final cases = <int, Matcher>{
      400: isA<RejectedFailure>(),
      401: isA<UnauthorizedFailure>(),
      403: isA<ForbiddenFailure>(),
      404: isA<NotFoundFailure>(),
      409: isA<RejectedFailure>(),
      429: isA<RateLimitedFailure>(),
      503: isA<ServerFailure>(),
      308: isA<UnexpectedResponseFailure>(),
    };
    cases.forEach((status, matcher) {
      test('maps HTTP $status and keeps the server code', () async {
        final t = setUpClient(
          (_) async => jsonResponse({
            'success': false,
            'error': 'x',
            'code': 'SOME_CODE',
          }, status),
        );

        await expectLater(
          t.client.post('v1/auth/login', body: {'a': 1}, auth: false),
          throwsA(
            allOf(
              matcher,
              isA<AppFailure>().having((f) => f.code, 'code', 'SOME_CODE'),
            ),
          ),
        );
        expect(t.adapter.requests, hasLength(1), reason: 'no automatic retry');
      });
    });

    test('a receive timeout may have reached the server', () {
      final failure = ApiClient.failureFrom(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.receiveTimeout,
        ),
      );

      expect(
        failure,
        isA<NetworkFailure>().having(
          (f) => f.mayHaveReachedServer,
          'mayHaveReachedServer',
          isTrue,
        ),
      );
    });
  });

  group('session', () {
    // A new body every time: a response stream can only be read once.
    ResponseBody ok() =>
        jsonResponse({'success': true, 'data': <String, Object>{}});

    /// Answers `v1/auth/refresh` with a new pair, and everything else with [other].
    Future<ResponseBody> Function(RequestOptions) answer({
      required Future<ResponseBody> Function(RequestOptions) other,
      Future<ResponseBody> Function(RequestOptions)? refresh,
    }) =>
        (o) => o.path.endsWith('v1/auth/refresh')
            ? (refresh ?? (_) async => success(tokenPair(refreshToken: 'refresh-new')))(o)
            : other(o);

    List<RequestOptions> refreshes(FakeAdapter a) =>
        a.requests.where((r) => r.path.endsWith('v1/auth/refresh')).toList();

    test('is sent as both a Bearer header and a cookie', () async {
      final session = fakeSession();
      final t = setUpClient(
        (_) async => ok(),
        store: MemorySessionStore(session),
      );

      await t.client.get('lessons');

      final request = t.adapter.requests.single;
      expect(request.headers['authorization'], 'Bearer ${session.accessToken}');
      expect(request.headers['cookie'], 'token=${session.accessToken}');
      expect(request.headers['x-app-platform'], 'ANDROID');
      expect(request.followRedirects, isFalse);
    });

    test('the refresh token is never sent with ordinary requests', () async {
      final session = fakeSession(refreshToken: 'secret-refresh-token');
      final t = setUpClient(
        (_) async => ok(),
        store: MemorySessionStore(session),
      );

      await t.client.get('lessons');
      await t.client.post('v1/sync', body: {'operations': <Object>[]});

      for (final r in t.adapter.requests) {
        expect('${r.headers} ${r.data}', isNot(contains('secret-refresh-token')));
      }
    });

    for (final url in [
      'https://other.example.test/api/lessons',
      'https://api.example.test.evil.test/api/lessons',
      'http://api.example.test/api/lessons',
      'https://api.example.test:8443/api/lessons',
      'https://api.example.test/files/a.pdf',
    ]) {
      test('is never sent to $url', () async {
        final t = setUpClient(
          (_) async => ok(),
          store: MemorySessionStore(fakeSession()),
        );

        await t.client.get(url);

        final headers = t.adapter.requests.single.headers;
        expect(headers.containsKey('authorization'), isFalse);
        expect(headers.containsKey('cookie'), isFalse);
        expect(headers.containsKey('x-app-platform'), isFalse);
      });
    }

    test('a request that asks for no session carries none', () async {
      final t = setUpClient(
        (_) async => ok(),
        store: MemorySessionStore(fakeSession()),
      );

      await t.client.get('v1/app/version-policy', auth: false);

      expect(t.adapter.requests.single.headers.containsKey('authorization'), isFalse);
    });

    test('an access token about to expire is renewed before the request', () async {
      final store = MemorySessionStore(
        fakeSession(accessExpiresAt: now.add(const Duration(seconds: 10))),
      );
      final t = setUpClient(answer(other: (_) async => ok()), store: store);

      await t.client.get('lessons');

      expect(refreshes(t.adapter), hasLength(1));
      final sent = t.adapter.requests.last.headers['authorization'] as String;
      expect(sent, 'Bearer ${store.token}');
      expect(store.session!.refreshToken, 'refresh-new');
      expect(t.expired, isEmpty);
    });

    test('five requests at once cause one refresh, not five', () async {
      final store = MemorySessionStore(
        fakeSession(accessExpiresAt: DateTime.utc(2026, 12, 1, 9)),
      );
      final t = setUpClient(
        answer(
          other: (_) async => ok(),
          refresh: (_) async {
            await Future<void>.delayed(const Duration(milliseconds: 30));
            return success(tokenPair(refreshToken: 'refresh-new'));
          },
        ),
        store: store,
      );

      await Future.wait([for (var i = 0; i < 5; i++) t.client.get('lessons')]);

      expect(refreshes(t.adapter), hasLength(1));
      final tokens = t.adapter.requests
          .where((r) => !r.path.endsWith('refresh'))
          .map((r) => r.headers['authorization'])
          .toSet();
      expect(tokens, hasLength(1), reason: 'every request used the new token');
    });

    test('a 401 triggers one refresh and one retry, and the caller sees success', () async {
      final store = MemorySessionStore(fakeSession());
      var calls = 0;
      final t = setUpClient(
        answer(
          other: (_) async =>
              ++calls == 1 ? jsonResponse({'success': false}, 401) : ok(),
        ),
        store: store,
      );

      await t.client.get('results');

      expect(calls, 2);
      expect(refreshes(t.adapter), hasLength(1));
      expect(store.session!.refreshToken, 'refresh-new');
      expect(t.expired, isEmpty);
    });

    test('a second 401 after refreshing is reported, never retried again', () async {
      final store = MemorySessionStore(fakeSession());
      final t = setUpClient(
        answer(other: (_) async => jsonResponse({'success': false}, 401)),
        store: store,
      );

      await expectLater(
        t.client.get('results'),
        throwsA(isA<UnauthorizedFailure>()),
      );

      expect(t.adapter.requests, hasLength(3), reason: 'request, refresh, one retry');
    });

    for (final c in [
      (401, 'SESSION_REVOKED'),
      (401, 'INVALID_REFRESH_TOKEN'),
      (401, 'SESSION_EXPIRED'),
      (401, 'DEVICE_REVOKED'),
      (403, 'ACCOUNT_DISABLED'),
    ]) {
      test('${c.$2} on refresh ends the sign-in', () async {
        final store = MemorySessionStore(fakeSession());
        final t = setUpClient(
          answer(
            other: (_) async => jsonResponse({'success': false}, 401),
            refresh: (_) async => failure(c.$1, c.$2),
          ),
          store: store,
        );

        await expectLater(t.client.get('results'), throwsA(isA<UnauthorizedFailure>()));

        expect(store.session, isNull);
        expect(t.expired, ['expired']);
      });
    }

    test('offline during a refresh keeps the sign-in (a student on a bus is not logged out)', () async {
      final store = MemorySessionStore(
        fakeSession(accessExpiresAt: DateTime.utc(2026, 12, 1, 9)),
      );
      final t = setUpClient(
        (o) async => throw DioException.connectionError(requestOptions: o, reason: 'offline'),
        store: store,
      );

      await expectLater(t.client.get('lessons'), throwsA(isA<NetworkFailure>()));

      expect(store.session, isNotNull);
      expect(store.session!.refreshToken, 'refresh-0');
      expect(t.expired, isEmpty);
    });

    for (final c in [(409, 'REFRESH_CONFLICT'), (503, null), (429, 'RATE_LIMITED')]) {
      test('${c.$2 ?? c.$1} on refresh does not end the sign-in', () async {
        final store = MemorySessionStore(
          fakeSession(accessExpiresAt: DateTime.utc(2026, 12, 1, 9)),
        );
        final t = setUpClient(
          answer(
            other: (_) async => jsonResponse({'success': false}, 401),
            refresh: (_) async => failure(c.$1, c.$2),
          ),
          store: store,
        );

        await expectLater(t.client.get('lessons'), throwsA(isA<AppFailure>()));

        expect(store.session, isNotNull);
        expect(t.expired, isEmpty);
      });
    }

    test('survives a late 401 that belongs to an older session', () async {
      final store = MemorySessionStore(fakeSession());
      final newer = fakeSession(refreshToken: 'refresh-newer');
      final t = setUpClient(answer(other: (_) async {
        store.session = newer; // someone signed in again while this was in flight
        return jsonResponse({'success': false}, 401);
      }), store: store);

      await expectLater(t.client.get('results'), throwsA(isA<UnauthorizedFailure>()));

      expect(store.session, isNotNull);
      expect(t.expired, isEmpty);
    });

    test('a 401 without a session does not report an expired session', () async {
      final t = setUpClient((_) async => jsonResponse({'success': false}, 401));

      await expectLater(t.client.get('results'), throwsA(isA<UnauthorizedFailure>()));

      expect(t.expired, isEmpty);
      expect(refreshes(t.adapter), isEmpty);
    });

    test('an expired token on a request that asks for no session is not refreshed', () async {
      final store = MemorySessionStore(
        fakeSession(accessExpiresAt: DateTime.utc(2000)),
      );
      final t = setUpClient(answer(other: (_) async => ok()), store: store);

      await t.client.post('v1/auth/login', body: {'x': 1}, auth: false);

      expect(refreshes(t.adapter), isEmpty);
    });
  });
}
