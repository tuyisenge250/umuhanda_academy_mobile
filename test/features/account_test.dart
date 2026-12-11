import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backend.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

Future<void> _openSignIn(WidgetTester tester) async {
  await tester.tap(landingLogIn);
  await settle(tester);
}

Future<void> _fillAndSubmit(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('phoneField')), '0780000000');
  await tester.enterText(find.byKey(const Key('passwordField')), 'A1B2C3');
  await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
}

ResponseBody Function() _deviceLimit() => () => jsonResponse({
  'success': false,
  'error': 'x',
  'code': 'DEVICE_LIMIT_REACHED',
  'details': {
    'limit': 3,
    'devices': [
      FakeBackend.device('d7', 'Kitchen phone'),
      FakeBackend.device('d8', 'Old tablet'),
    ],
  },
}, 409);

Future<void> _openFromAccount(WidgetTester tester, String label) async {
  await openTab(tester, 'Account');
  await scrollAndTap(tester, find.text(label));
}

void main() {
  group('device limit at sign-in', () {
    testWidgets('the student can swap one of their phones for this one', (
      tester,
    ) async {
      final backend = FakeBackend();
      var calls = 0;
      backend.overrides['v1/auth/login'] = () =>
          ++calls == 1 ? _deviceLimit()() : success(tokenPair());
      final app = await pumpApp(tester, saved: _english, backend: backend);
      await _openSignIn(tester);

      await _fillAndSubmit(tester);

      expect(find.text('Too many phones'), findsOneWidget);
      expect(find.textContaining('Kitchen phone'), findsOneWidget);
      expect(find.textContaining('Old tablet'), findsOneWidget);

      await tester.tap(find.textContaining('Old tablet'));
      await settle(tester);

      final logins = app.backend.requestsTo('v1/auth/login');
      expect(logins, hasLength(2));
      expect((logins.last.data as Map)['revokeDeviceId'], 'd8');
      expect((logins.first.data as Map).containsKey('revokeDeviceId'), isFalse);
      expect(selectedTab(tester), examsTab);
      await openTab(tester, 'Account');
      expect(find.text('TEST STUDENT'), findsOneWidget);
      expect(app.tokens.session, isNotNull);
    });

    testWidgets('cancelling leaves the student signed out, with nothing removed', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.overrides['v1/auth/login'] = _deviceLimit();
      final app = await pumpApp(tester, saved: _english, backend: backend);
      await _openSignIn(tester);
      await _fillAndSubmit(tester);

      await tester.tap(find.text('Cancel'));
      await settle(tester);

      expect(app.backend.requestsTo('v1/auth/login'), hasLength(1));
      expect(app.tokens.session, isNull);
      expect(find.text('TEST STUDENT'), findsNothing);
    });
  });

  group('forgotten password', () {
    Future<void> openRecovery(WidgetTester tester) async {
      await _openSignIn(tester);
      await scrollAndTap(tester, find.byKey(const Key('forgotPasswordLink')));
    }

    testWidgets('asks for a code, then sets a new password', (tester) async {
      final backend = FakeBackend();
      backend.overrides['auth/password/forgot'] = () => success({'sent': true});
      backend.overrides['auth/password/reset'] = () => success({'reset': true});
      final app = await pumpApp(tester, saved: _english, backend: backend);
      await openRecovery(tester);

      await tester.enterText(
        find.byKey(const Key('recoverPhoneField')),
        '0780000000',
      );
      await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Send code'));

      expect(find.textContaining('Code sent to 0780000000'), findsOneWidget);
      expect(app.backend.requestsTo('auth/password/forgot').single.data, {
        'phone_number': '0780000000',
      });

      await tester.enterText(find.byKey(const Key('recoverCodeField')), '123456');
      await tester.enterText(
        find.byKey(const Key('recoverPasswordField')),
        'a-new-password',
      );
      await scrollAndTap(
        tester,
        find.widgetWithText(FilledButton, 'Save password'),
      );

      expect(
        app.backend.requestsTo('auth/password/reset').single.data,
        {
          'phone_number': '0780000000',
          'code': '123456',
          'newPassword': 'a-new-password',
        },
      );
      expect(find.textContaining('Password saved'), findsOneWidget);
      // No session and no token: the student still has to log in.
      expect(app.tokens.session, isNull);
      expect(
        app.backend.requestsTo('auth/password/reset').single.headers.containsKey('authorization'),
        isFalse,
      );
    });

    for (final (code, message) in [
      ('OTP_INVALID', 'That code is not right.'),
      ('OTP_EXPIRED', 'Code expired. Get a new one.'),
      ('OTP_LOCKED', 'Too many wrong codes. Get a new one.'),
    ]) {
      testWidgets('explains $code', (tester) async {
        final backend = FakeBackend();
        backend.overrides['auth/password/forgot'] = () => success({'sent': true});
        backend.overrides['auth/password/reset'] = () => failure(400, code);
        await pumpApp(tester, saved: _english, backend: backend);
        await openRecovery(tester);
        await tester.enterText(find.byKey(const Key('recoverPhoneField')), '0780000000');
        await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Send code'));
        await tester.enterText(find.byKey(const Key('recoverCodeField')), '000000');
        await tester.enterText(find.byKey(const Key('recoverPasswordField')), 'a-new-password');

        await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Save password'));

        expect(find.text(message), findsOneWidget);
      });
    }

    testWidgets('checks the code and password before asking the server', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.overrides['auth/password/forgot'] = () => success({'sent': true});
      final app = await pumpApp(tester, saved: _english, backend: backend);
      await openRecovery(tester);
      await tester.enterText(find.byKey(const Key('recoverPhoneField')), '0780000000');
      await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Send code'));

      await tester.enterText(find.byKey(const Key('recoverCodeField')), '12');
      await tester.enterText(find.byKey(const Key('recoverPasswordField')), 'short');
      await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Save password'));

      expect(find.text('Enter the 6-digit code.'), findsOneWidget);
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
      expect(app.backend.requestsTo('auth/password/reset'), isEmpty);
    });

    testWidgets('rejects a malformed phone number without a request', (tester) async {
      final app = await pumpApp(tester, saved: _english);
      await openRecovery(tester);

      await tester.enterText(find.byKey(const Key('recoverPhoneField')), '12');
      await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Send code'));

      expect(app.backend.requestsTo('auth/password/forgot'), isEmpty);
    });
  });

  group('signing out', () {
    testWidgets('tells the server so the refresh token stops working', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        saved: _english,
        session: fakeSession(refreshToken: 'refresh-abc'),
      );

      await openTab(tester, 'Account');
      await scrollAndTap(tester, find.widgetWithText(OutlinedButton, 'Log out'));

      final logout = app.backend.requestsTo('v1/auth/logout').single;
      expect(logout.data, {'refreshToken': 'refresh-abc'});
      expect(logout.headers.containsKey('authorization'), isFalse);
      expect(app.tokens.session, isNull);
    });

    testWidgets('works with no connection: the phone is still signed out', (
      tester,
    ) async {
      final backend = FakeBackend();
      final app = await pumpApp(tester, saved: _english, token: fakeToken(), backend: backend);
      await openTab(tester, 'Account');
      backend.offline = true;

      await scrollAndTap(tester, find.widgetWithText(OutlinedButton, 'Log out'));

      expect(app.tokens.session, isNull);
      expect(find.text('TEST STUDENT'), findsNothing);
    });
  });

  group('my phones', () {
    testWidgets('lists the phones and marks this one', (tester) async {
      await pumpApp(tester, saved: _english, token: fakeToken());

      await _openFromAccount(tester, 'My phones');

      expect(find.text('Android phone'), findsWidgets);
      expect(find.text('Old phone'), findsOneWidget);
      expect(find.textContaining('This phone'), findsOneWidget);
    });

    testWidgets('removing another phone asks first, then removes it', (
      tester,
    ) async {
      final app = await pumpApp(tester, saved: _english, token: fakeToken());
      await _openFromAccount(tester, 'My phones');

      await tester.tap(find.widgetWithText(TextButton, 'Remove').last);
      await settle(tester);
      expect(find.text('Remove and log out this phone?'), findsOneWidget);
      expect(app.backend.requestsTo('v1/auth/devices/d2'), isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await settle(tester);

      expect(app.backend.requestsTo('v1/auth/devices/d2').single.method, 'DELETE');
      expect(app.tokens.session, isNotNull, reason: 'this phone stays signed in');
    });

    testWidgets('declining the question removes nothing', (tester) async {
      final app = await pumpApp(tester, saved: _english, token: fakeToken());
      await _openFromAccount(tester, 'My phones');

      await tester.tap(find.widgetWithText(TextButton, 'Remove').last);
      await settle(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);

      expect(app.backend.requestsTo('v1/auth/devices/d2'), isEmpty);
    });

    testWidgets('removing this very phone signs it out', (tester) async {
      final app = await pumpApp(tester, saved: _english, token: fakeToken());
      await _openFromAccount(tester, 'My phones');

      await tester.tap(find.widgetWithText(TextButton, 'Remove').first);
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await settle(tester);

      expect(app.backend.requestsTo('v1/auth/devices/d1'), hasLength(1));
      expect(app.tokens.session, isNull);
    });

    testWidgets('a guest sees none of these entries', (tester) async {
      await pumpApp(tester, saved: _english);
      await openTab(tester, 'Account');

      expect(find.text('My phones'), findsNothing);
      expect(find.text('My plan and payments'), findsNothing);
      expect(find.text('Notifications'), findsNothing);
    });
  });

  group('my plan and payments', () {
    testWidgets('shows attempts, the lessons plan and the payment history', (
      tester,
    ) async {
      await pumpApp(tester, saved: _english, token: fakeToken());

      await _openFromAccount(tester, 'My plan and payments');

      expect(find.text('7 attempts left'), findsOneWidget);
      expect(find.text('TEST PLAN'), findsOneWidget);
      expect(find.text('TEST BUNDLE'), findsOneWidget);
      expect(find.textContaining('5,000 RWF'), findsOneWidget);
      expect(find.textContaining('Invoice UMU-2026-000007'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
    });

    testWidgets('offers to buy or renew, as the app can take payment', (
      tester,
    ) async {
      await pumpApp(tester, saved: _english, token: fakeToken());

      await _openFromAccount(tester, 'My plan and payments');

      expect(find.byKey(const Key('myPlanBuy')), findsOneWidget);
      expect(find.textContaining('Manage plans on our website'), findsNothing);
    });

    testWidgets('in a sign-in-only build it sends students to the website', (
      tester,
    ) async {
      await pumpApp(
        tester,
        saved: _english,
        token: fakeToken(),
        purchases: false,
      );

      await _openFromAccount(tester, 'My plan and payments');

      expect(find.textContaining('Manage plans on our website'), findsOneWidget);
      expect(find.byKey(const Key('myPlanBuy')), findsNothing);
    });

    testWidgets('a payment under review says so', (tester) async {
      final backend = FakeBackend();
      backend.overrides['v1/payments'] = () => success({
        'payments': [
          {
            'id': 'p1', 'invoiceNumber': null, 'amountRwf': 3000,
            'paidAt': '2026-12-01T08:00:00.000Z', 'plan': null,
            'status': 'UNDER_REVIEW', 'verifiedByProvider': false,
          },
        ],
        'nextCursor': null,
      });
      await pumpApp(tester, saved: _english, token: fakeToken(), backend: backend);

      await _openFromAccount(tester, 'My plan and payments');

      expect(find.text('Under review'), findsOneWidget);
    });

    testWidgets('can be retried when it cannot load', (tester) async {
      final backend = FakeBackend();
      backend.overrides['v1/entitlements'] = () => failure(500);
      final app = await pumpApp(tester, saved: _english, token: fakeToken(), backend: backend);
      await _openFromAccount(tester, 'My plan and payments');
      expect(find.text('Try again'), findsOneWidget);

      backend.overrides.remove('v1/entitlements');
      await tester.tap(find.text('Try again'));
      await settle(tester);

      expect(find.text('7 attempts left'), findsOneWidget);
      expect(app.backend.requestsTo('v1/entitlements').length, greaterThanOrEqualTo(2));
    });
  });

  group('notifications', () {
    testWidgets('are written in the student\'s language from type and data', (
      tester,
    ) async {
      await pumpApp(tester, saved: _english, token: fakeToken());

      await _openFromAccount(tester, 'Notifications');

      expect(find.text('Payment received: TEST BUNDLE'), findsOneWidget);
    });

    testWidgets('use the chosen language', (tester) async {
      await pumpApp(
        tester,
        saved: const {'locale': 'fr'},
        token: fakeToken(),
        backend: FakeBackend()..accountLanguage = 'FR',
      );

      await openTab(tester, 'Compte');
      await scrollAndTap(tester, find.text('Notifications'));

      expect(find.text('Paiement reçu : TEST BUNDLE'), findsOneWidget);
    });

    testWidgets('an unknown type from a newer server still shows something', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.overrides['v1/notifications'] = () => success({
        'unread': 1,
        'notifications': [
          {'id': 'n9', 'type': 'brand_new_kind', 'data': null, 'createdAt': '2026-12-01T08:00:00.000Z', 'readAt': null},
        ],
      });
      await pumpApp(tester, saved: _english, token: fakeToken(), backend: backend);

      await _openFromAccount(tester, 'Notifications');

      expect(find.text('New notification'), findsOneWidget);
    });

    testWidgets('can all be marked as read', (tester) async {
      final app = await pumpApp(tester, saved: _english, token: fakeToken());
      await _openFromAccount(tester, 'Notifications');

      await tester.tap(find.text('Mark all as read'));
      await settle(tester);

      expect(app.backend.requestsTo('v1/notifications/read'), hasLength(1));
    });
  });
}
