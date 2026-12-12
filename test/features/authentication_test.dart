import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/security/jwt_claims.dart';
import 'package:umuhanda_academy/features/authentication/phone_number.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

/// The link the server puts in an SMS.
String _smsLink({String phone = '0780000000', String password = 'A1B2C3'}) =>
    'https://www.umuhandawacu.com/login?phone_number=$phone&password=$password';

/// What Android tells the app when a link is tapped while it is running.
Future<void> _tapLink(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': link, 'state': null}),
    ),
    (_) {},
  );
  await settle(tester);
}

Future<void> _openSignIn(WidgetTester tester) async {
  await tester.tap(landingLogIn);
  await settle(tester);
}

Future<void> _submit(
  WidgetTester tester, {
  String phone = '+250 780 000 000',
  String password = 'A1B2C3',
}) async {
  await tester.enterText(find.byKey(const Key('phoneField')), phone);
  await tester.enterText(find.byKey(const Key('passwordField')), password);
  await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
}

void main() {
  group('phone number', () {
    test('accepts the formats students type', () {
      for (final input in [
        '0780000000',
        '078 000-0000',
        '+250780000000',
        '250780000000',
      ]) {
        expect(normalizeRwandanPhone(input), '0780000000', reason: input);
      }
      expect(normalizeRwandanPhone('0730000000'), '0730000000');
      expect(normalizeRwandanPhone('0790000000'), '0790000000');
    });

    test('rejects what the server would reject', () {
      for (final input in [
        '0720000000',
        '078000000',
        '07800000000',
        'abc',
        '',
      ]) {
        expect(normalizeRwandanPhone(input), isNull, reason: input);
      }
    });
  });

  group('token claims', () {
    test('reads the user and expiry', () {
      final claims = JwtClaims.tryParse(
        fakeToken(userId: 'abc', expiresAt: DateTime.utc(2027)),
      )!;

      expect(claims.userId, 'abc');
      expect(claims.isExpiredAt(DateTime.utc(2026, 12, 31)), isFalse);
      expect(claims.isExpiredAt(DateTime.utc(2027)), isTrue);
    });

    test('returns null for anything else', () {
      for (final token in ['', 'abc', 'a.b.c', 'a.!!.c', 'a.e30.c']) {
        expect(JwtClaims.tryParse(token), isNull, reason: token);
      }
    });
  });

  testWidgets('a guest can log in and nothing private is requested', (
    tester,
  ) async {
    final app = await pumpApp(tester, saved: _english);

    expect(landingLogIn, findsOneWidget);
    expect(privateRequests(app.backend), isEmpty);
  });

  testWidgets('signing in shows the student their own information', (
    tester,
  ) async {
    final app = await pumpApp(tester, saved: _english);

    await _openSignIn(tester);
    await _submit(tester);

    expect(selectedTab(tester), examsTab, reason: 'logging in opens the exams');
    await openTab(tester, 'Progress');
    expect(find.text('4-day streak'), findsOneWidget);
    expect(find.text('63%'), findsOneWidget);
    await openTab(tester, 'Account');
    expect(find.text('TEST STUDENT'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    final login = app.backend.requestsTo('v1/auth/login').single;
    final body = login.data as Map;
    expect(body['phone_number'], '0780000000');
    expect(body['password'], 'A1B2C3');
    // The phone is identified by a random install id and a generic name only.
    final device = body['device'] as Map;
    expect(device['installationId'], app.tokens.install);
    expect(device['deviceName'], 'Android phone');
    expect(device['appVersion'], '1.0.0');
    expect(login.uri.query, isEmpty);
    expect(
      login.headers.containsKey('authorization'),
      isFalse,
      reason: 'signing in must not carry an old session',
    );
    expect(app.tokens.token, isNotNull);
    expect(app.tokens.session!.refreshToken, 'refresh-1');
    expect(
      app.preferences.getKeys().map(app.preferences.get),
      isNot(contains('A1B2C3')),
    );
  });

  group('the link in the SMS', () {
    testWidgets('opens the app and signs the student in', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = _smsLink();
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final app = await pumpApp(tester, saved: _english);

      final login = app.backend.requestsTo('v1/auth/login').single;
      final body = login.data as Map;
      expect(body['phone_number'], '0780000000');
      expect(body['password'], 'A1B2C3');
      expect(login.uri.query, isEmpty);
      expect(selectedTab(tester), examsTab);
      expect(app.tokens.token, isNotNull);
    });

    testWidgets('signs in when the app is already open', (tester) async {
      final app = await pumpApp(tester, saved: _english);

      await _tapLink(tester, _smsLink());

      expect(app.backend.requestsTo('v1/auth/login'), hasLength(1));
      expect(selectedTab(tester), examsTab);
    });

    testWidgets('does not swap the account that is signed in', (tester) async {
      final app = await pumpApp(tester, saved: _english, token: fakeToken());

      await _tapLink(tester, _smsLink(phone: '0788888888'));

      expect(app.backend.requestsTo('v1/auth/login'), isEmpty);
      expect(selectedTab(tester), examsTab);
    });

    testWidgets('keeps the details when they are refused', (tester) async {
      final backend = FakeBackend()
        ..overrides['v1/auth/login'] = () =>
            failure(401, 'INVALID_CREDENTIALS');
      await pumpApp(tester, saved: _english, backend: backend);

      await _tapLink(tester, _smsLink(password: 'OLD123'));

      expect(find.text('Wrong phone number or password.'), findsOneWidget);
      expect(find.text('0780000000'), findsOneWidget);
      expect(backend.requestsTo('v1/auth/login'), hasLength(1));
    });

    testWidgets('without a password only opens the sign-in page', (
      tester,
    ) async {
      final app = await pumpApp(tester, saved: _english);

      await _tapLink(tester, 'https://www.umuhandawacu.com/login');

      expect(find.byKey(const Key('phoneField')), findsOneWidget);
      expect(app.backend.requestsTo('v1/auth/login'), isEmpty);
    });
  });

  testWidgets('invalid input is caught before any request', (tester) async {
    final app = await pumpApp(tester, saved: _english);
    await _openSignIn(tester);

    await _submit(tester, phone: '0720000000', password: '');

    expect(find.textContaining('10 digits: 073'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(app.backend.requestsTo('v1/auth/login'), isEmpty);
  });

  for (final (status, code, message) in [
    (401, 'INVALID_CREDENTIALS', 'Wrong phone number or password.'),
    (429, 'TOO_MANY_ATTEMPTS', 'Too many tries. Wait a minute.'),
    (
      403,
      'ACCOUNT_DISABLED',
      'Account not active. Contact support.',
    ),
    (
      403,
      'DEVICE_BLOCKED',
      'Phone blocked. Contact support.',
    ),
    (429, null, 'Too many tries. Wait a minute.'),
    (500, null, 'Server problem. Try later.'),
  ]) {
    testWidgets('a failed sign-in explains HTTP $status $code', (tester) async {
      final backend = FakeBackend()
        ..overrides['v1/auth/login'] = () => failure(status, code);
      final app = await pumpApp(tester, saved: _english, backend: backend);
      await _openSignIn(tester);

      await _submit(tester);

      expect(find.text(message), findsOneWidget);
      // Still on the sign-in page (the heading may have scrolled out of view).
      await tester.scrollUntilVisible(
        find.text('Welcome back'),
        -300,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );
      expect(find.text('Welcome back'), findsOneWidget);
      expect(app.tokens.token, isNull);
    });
  }

  testWidgets('a token the phone thinks is expired points at the clock', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..overrides['v1/auth/login'] = () =>
          success(tokenPair(accessExpiresAt: DateTime.utc(2020)));
    final app = await pumpApp(tester, saved: _english, backend: backend);
    await _openSignIn(tester);

    await _submit(tester);

    expect(find.textContaining('date and time'), findsOneWidget);
    expect(app.tokens.token, isNull);
  });

  testWidgets('the account language applies when none was chosen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(landingLogIn);
    await settle(tester);

    await tester.enterText(find.byKey(const Key('phoneField')), '0780000000');
    await tester.enterText(find.byKey(const Key('passwordField')), 'x');
    await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Injira'));

    expect(tab('Lessons'), findsOneWidget);
  });

  testWidgets('a saved session opens straight to the exams', (tester) async {
    final app = await pumpApp(tester, saved: _english, token: fakeToken());

    expect(selectedTab(tester), examsTab);
    expect(find.widgetWithText(AppBar, 'Exams'), findsOneWidget);
    expect(app.backend.requestsTo('results'), isEmpty, reason: 'progress was not loaded first');
    expect(find.byKey(const Key('landingLogIn')), findsNothing, reason: 'a student never sees the welcome page');

    await openTab(tester, 'Progress');
    expect(selectedTab(tester), progressTab);
    expect(find.text('63%'), findsOneWidget);
  });

  testWidgets('a visitor starts on the welcome page and can go on to the tabs', (tester) async {
    await pumpApp(tester, saved: _english);

    expect(find.byType(NavigationBar), findsNothing);
    expect(landingLogIn, findsOneWidget);

    await tester.tap(landingBrowse);
    await settle(tester);
    expect(selectedTab(tester), lessonsTab);
  });

  testWidgets('logging in from the lesson list also opens the exams', (tester) async {
    await pumpApp(tester, saved: _english);
    await openTab(tester, 'Lessons');
    await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in').first);

    await _submit(tester);

    expect(selectedTab(tester), examsTab);
  });

  testWidgets('a sign-in that has run out is reported and removed', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      saved: _english,
      session: fakeSession(refreshExpiresAt: DateTime.utc(2026, 11)),
    );

    expect(find.text('Your session ended. Log in again.'), findsOneWidget);
    expect(app.tokens.token, isNull);
    expect(privateRequests(app.backend), isEmpty);
  });

  testWidgets('an expired access token alone does not sign anyone out', (
    tester,
  ) async {
    // The short-lived token ran out while the app was closed. The refresh
    // token is still good, so the app renews it and carries on.
    final app = await pumpApp(
      tester,
      saved: _english,
      session: fakeSession(accessExpiresAt: DateTime.utc(2026, 11, 30)),
    );

    await openTab(tester, 'Progress');
    expect(find.text('63%'), findsOneWidget);
    expect(find.text('Your session ended. Log in again.'), findsNothing);
    expect(app.backend.requestsTo('v1/auth/refresh'), hasLength(1));
    expect(app.tokens.session!.refreshToken, 'refresh-1');
  });

  testWidgets('being offline with an expired access token keeps the student '
      'signed in', (tester) async {
    final backend = FakeBackend()..offline = true;
    final app = await pumpApp(
      tester,
      saved: _english,
      session: fakeSession(accessExpiresAt: DateTime.utc(2026, 11, 30)),
      backend: backend,
    );

    expect(find.text('Your session ended. Log in again.'), findsNothing);
    expect(app.tokens.session, isNotNull);
  });

  testWidgets('a session the server revokes ends', (tester) async {
    final backend = FakeBackend();
    backend.overrides['results'] = () => failure(401, 'SESSION_REVOKED');
    backend.overrides['v1/auth/refresh'] = () =>
        failure(401, 'SESSION_REVOKED');
    final app = await pumpApp(
      tester,
      saved: _english,
      token: fakeToken(),
      backend: backend,
    );

    await openTab(tester, 'Progress');

    expect(find.text('Your session ended. Log in again.'), findsOneWidget);
    expect(find.text('63%'), findsNothing);
    expect(app.tokens.token, isNull);
  });

  testWidgets('after logout the next student sees only their own data', (
    tester,
  ) async {
    final app = await pumpApp(tester, saved: _english, token: fakeToken());

    await openTab(tester, 'Account');
    expect(find.text('TEST STUDENT'), findsOneWidget);
    await scrollAndTap(tester, find.widgetWithText(OutlinedButton, 'Log out'));

    expect(app.tokens.token, isNull);
    expect(find.text('TEST STUDENT'), findsNothing);

    // Logging out leaves them on the account tab, which now offers logging in.
    app.backend.userId = 'u2';
    await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
    await _submit(tester);

    expect(selectedTab(tester), examsTab);
    await openTab(tester, 'Account');
    // The list keeps its place from before logging out; the name is at the top.
    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await settle(tester);
    expect(find.text('SECOND STUDENT'), findsOneWidget);
    expect(find.text('TEST STUDENT'), findsNothing);
  });

  testWidgets('the progress page that cannot load can be retried', (tester) async {
    final backend = FakeBackend()..offline = true;
    await pumpApp(
      tester,
      saved: _english,
      token: fakeToken(),
      backend: backend,
    );

    await openTab(tester, 'Progress');

    expect(find.text('No internet connection'), findsOneWidget);

    backend.offline = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);

    expect(find.text('63%'), findsOneWidget);
  });

  testWidgets('an unexpected response shows a failure, not wrong figures', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..overrides['subscriptions'] = () => success({'streak': 'four'});
    await pumpApp(
      tester,
      saved: _english,
      token: fakeToken(),
      backend: backend,
    );

    await openTab(tester, 'Progress');

    expect(find.text('Could not load'), findsOneWidget);
  });

  testWidgets('screens fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpApp(
      tester,
      saved: {'locale': 'fr'},
      token: fakeToken(),
      backend: FakeBackend()..accountLanguage = 'FR',
    );
    await openTab(tester, 'Progrès');
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await settle(tester);
    await openTab(tester, 'Compte');
    await scrollAndTap(
      tester,
      find.widgetWithText(OutlinedButton, 'Se déconnecter'),
    );
    await scrollAndTap(
      tester,
      find.widgetWithText(FilledButton, 'Se connecter'),
    );
    await scrollAndTap(
      tester,
      find.widgetWithText(FilledButton, 'Se connecter'),
    );

    expect(tester.takeException(), isNull);
  });
}
