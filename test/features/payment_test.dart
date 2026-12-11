import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/config/app_config.dart';
import 'package:umuhanda_academy/core/utils/formatters.dart';
import 'package:umuhanda_academy/features/payments/payment_repository.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};
const _code = '*182*8*1*912026*1000#';

Future<void> _tapText(WidgetTester tester, String text) =>
    scrollAndTap(tester, find.text(text));

Future<void> _buyFirstPlan(WidgetTester tester) =>
    scrollAndTap(tester, find.byKey(const Key('buy-p1')));

/// A visitor picks "exams only" on the first screen, then the first plan.
Future<void> _visitorBuysFirstPlan(WidgetTester tester) async {
  await scrollAndTap(tester, find.byKey(const Key('landingExams')));
  await _buyFirstPlan(tester);
}

Future<void> _fillDetails(
  WidgetTester tester, {
  String phone = '0780000000',
  String name = 'Test Name',
}) async {
  await tester.enterText(find.byKey(const Key('payPhoneField')), phone);
  await tester.enterText(find.byKey(const Key('payNameField')), name);
  await _tapText(tester, 'Continue');
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).hitTestable().first,
  );
  await settle(tester);
}

/// None of the unsafe routes may ever be called.
void _expectOnlySafeRequests(FakeBackend backend) {
  for (final request in backend.adapter.requests) {
    expect(request.uri.path, isNot(contains('payment-status')));
    expect(request.uri.path, isNot(contains('accessexam')));
  }
}

void main() {
  group('rules', () {
    test('the code matches the website', () {
      expect(momoUssdCode(merchantCode: '912026', amount: 1000), _code);
      expect(
        dialerLink(_code).toString(),
        'tel:*182*8*1*912026*1000%23',
        reason: 'an unescaped # would cut the code short',
      );
    });

    test('prices are grouped in thousands', () {
      expect(formatAmount(500), '500');
      expect(formatAmount(7000), '7,000');
      expect(formatAmount(1250000), '1,250,000');
    });

    test('a merchant code must be digits', () {
      for (final bad in ['', '12*3', '912026#', 'abc']) {
        expect(
          () => AppConfig.parse(
            'https://example.test/api',
            momoMerchantCode: bad,
          ),
          throwsArgumentError,
          reason: bad,
        );
      }
    });

    test('only new access counts as a processed payment', () {
      final end = DateTime(2026, 12, 3);
      final before = Entitlement(examAttempts: 5, examExpiresAt: end);
      Entitlement after(int attempts, DateTime when, {String? plan}) =>
          Entitlement(
            examAttempts: attempts,
            examExpiresAt: when,
            planName: plan,
          );

      expect(before.isIncreasedBy(after(5, end)), isFalse);
      expect(before.isIncreasedBy(after(4, end)), isFalse);
      expect(before.isIncreasedBy(after(55, end)), isTrue);
      expect(
        before.isIncreasedBy(after(2, end.add(const Duration(days: 1)))),
        isTrue,
      );
      expect(before.isIncreasedBy(after(5, end, plan: 'NEW')), isTrue);
    });
  });

  testWidgets('a visitor buys a plan and gets the password by SMS', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final app = await pumpApp(tester, purchases: true, saved: _english);

    await _visitorBuysFirstPlan(tester);
    // Exams and lessons are in the app now: no "not in the app yet" warning.
    expect(find.textContaining('not in the app yet'), findsNothing);
    expect(find.textContaining('umuhandawacu.com'), findsNothing);
    await _fillDetails(tester);

    final created = app.backend.requestsTo('payments/checkout').single;
    // The plan is named, never a price: the server holds the price.
    expect(created.data, {
      'phone_number': '0780000000',
      'planId': 'p1',
      'name': 'Test Name',
      'language': 'en',
    });
    expect(find.text('Dial this code from 0780000000'), findsOneWidget);
    expect(find.text(_code), findsOneWidget);

    await _tapText(tester, 'Open phone dialer');
    expect(app.opened.single, dialerLink(_code));
    await _tapText(tester, 'Copy code');
    expect(copied, _code);
    await _reveal(tester, find.text('Check that the name shown is Samuelson.'));

    // Not paid yet: the server says no, and the app does not claim otherwise.
    await _tapText(tester, 'I have paid');
    expect(find.textContaining('Not received yet'), findsOneWidget);
    expect(find.text('Payment received'), findsNothing);
    expect(app.tokens.session, isNull);
    final asked = app.backend.requestsTo('v1/payments/claim').single;
    final body = asked.data as Map;
    expect(body['phone_number'], '0780000000');
    expect(
      body['claimSecret'],
      'claim-secret-0123456789abcdef0123456789abcdef',
    );
    expect((body['device'] as Map)['installationId'], app.tokens.install);
    expect(body.containsKey('password'), isFalse);
    expect(asked.headers.containsKey('authorization'), isFalse);

    // The forwarded SMS arrives and the server confirms this very purchase. As on
    // the website, paying signs the new student in, and they see what they bought.
    app.backend.checkoutPaid = true;
    await _tapText(tester, 'I have paid');
    expect(find.text('Payment received'), findsOneWidget);
    expect(find.text('Exam attempts left: 42'), findsOneWidget);
    expect(app.tokens.session, isNotNull);
    expect(app.tokens.session!.refreshToken, 'refresh-1');
    // They are told where their password is, for next time.
    expect(find.textContaining('Password sent to 0780000000'), findsOneWidget);

    await _tapText(tester, 'Go to exams');
    expect(selectedTab(tester), examsTab);
    await openTab(tester, 'Account');
    expect(find.textContaining('TEST STUDENT'), findsOneWidget);
    _expectOnlySafeRequests(app.backend);
  });

  testWidgets('a number that already has a password is told to log in', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..checkoutPaid = true
      ..claimHasPassword = true;
    final app = await pumpApp(
      tester,
      purchases: true,
      saved: _english,
      backend: backend,
    );
    await _visitorBuysFirstPlan(tester);
    await _fillDetails(tester);

    await _tapText(tester, 'I have paid');

    expect(find.text('Payment received'), findsOneWidget);
    expect(
      find.text(
        'New password sent by SMS. Log in.',
      ),
      findsOneWidget,
    );
    expect(
      app.tokens.session,
      isNull,
      reason: 'paying does not sign in an existing account',
    );
    await _tapText(tester, 'Log in');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('0780000000'), findsOneWidget);
  });

  testWidgets('if the check fails the code stays on screen to try again', (
    tester,
  ) async {
    final backend = FakeBackend();
    backend.overrides['v1/payments/claim'] = () => failure(500);
    await pumpApp(tester, purchases: true, saved: _english, backend: backend);
    await _visitorBuysFirstPlan(tester);
    await _fillDetails(tester);

    await _tapText(tester, 'I have paid');

    expect(
      find.text('Server problem. Try later.'),
      findsOneWidget,
    );
    expect(find.text(_code), findsOneWidget);
  });

  testWidgets('a number that cannot use MoMo is refused', (tester) async {
    final app = await pumpApp(tester, purchases: true, saved: _english);
    await _visitorBuysFirstPlan(tester);

    await _fillDetails(tester, phone: '0730000000', name: '');

    expect(find.textContaining('MTN: 10 digits'), findsOneWidget);
    expect(find.textContaining('Enter your MoMo name'), findsOneWidget);
    expect(app.backend.requestsTo('payments/checkout'), isEmpty);
  });

  testWidgets('no code is shown if the account step fails', (tester) async {
    final backend = FakeBackend()
      ..overrides['payments/checkout'] = () => failure(500);
    await pumpApp(tester, purchases: true, saved: _english, backend: backend);
    await _visitorBuysFirstPlan(tester);

    await _fillDetails(tester);

    expect(
      find.text('Server problem. Try later.'),
      findsOneWidget,
    );
    expect(find.text(_code), findsNothing);
  });

  testWidgets('a server without the payment route says so plainly', (
    tester,
  ) async {
    // A plain 404 with no code: the route itself is missing (an older server).
    final backend = FakeBackend();
    backend.overrides['payments/checkout'] = () => failure(404);
    await pumpApp(tester, purchases: true, saved: _english, backend: backend);
    await _visitorBuysFirstPlan(tester);

    await _fillDetails(tester);

    expect(
      find.text(
        'Not available yet. Try later.',
      ),
      findsOneWidget,
    );
    expect(find.text('Something went wrong. Please try again.'), findsNothing);
    expect(find.text(_code), findsNothing);
  });

  testWidgets('back returns to the details first', (tester) async {
    await pumpApp(tester, purchases: true, saved: _english);
    await _visitorBuysFirstPlan(tester);
    await _fillDetails(tester);

    await tester.binding.handlePopRoute();
    await settle(tester);

    expect(find.byKey(const Key('payPhoneField')), findsOneWidget);
  });

  testWidgets('success is shown only when the server reports new access', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      purchases: true,
      saved: _english,
      token: fakeToken(),
    );
    await openMyPlan(tester);
    await _tapText(tester, 'Buy or renew a plan');
    await _buyFirstPlan(tester);

    expect(find.text('Paying for your account'), findsOneWidget);
    expect(find.byKey(const Key('payPhoneField')), findsNothing);
    await _tapText(tester, 'Continue');
    await _tapText(tester, 'I have paid');

    expect(find.textContaining('Not received yet'), findsOneWidget);
    expect(find.text('Payment received'), findsNothing);

    final balancesBefore = app.backend.requestsTo('v1/entitlements').length;
    final figuresBefore = app.backend.requestsTo('users/u1').length;
    app.backend.attempts = 92;
    await _tapText(tester, 'I have paid');

    expect(find.text('Payment received'), findsOneWidget);
    expect(find.text('Exam attempts left: 92'), findsOneWidget);
    // The purchase is started for the signed-in student's own number and the plan
    // they chose; no name is sent, so their account is not rewritten.
    final started = app.backend.requestsTo('payments/checkout').single;
    expect(started.data, {
      'phone_number': '0780000000',
      'planId': 'p1',
      'language': 'en',
    });

    await _tapText(tester, 'Go to exams');
    expect(selectedTab(tester), examsTab);
    // The exams tab was already open before paying: it must ask for the balance again.
    expect(app.backend.requestsTo('v1/entitlements').length, greaterThan(balancesBefore));
    // What is shown about the student (the account tab's name, the progress figures)
    // is asked for again too, not left as it was before paying.
    expect(app.backend.requestsTo('users/u1').length, greaterThan(figuresBefore));
    _expectOnlySafeRequests(app.backend);
  });

  testWidgets('a failed check does not claim anything', (tester) async {
    final app = await pumpApp(
      tester,
      purchases: true,
      saved: _english,
      token: fakeToken(),
    );
    await openMyPlan(tester);
    await _tapText(tester, 'Buy or renew a plan');
    await _buyFirstPlan(tester);
    await _tapText(tester, 'Continue');

    app.backend.offline = true;
    await _tapText(tester, 'I have paid');

    expect(
      find.text('Check your internet.'),
      findsOneWidget,
    );
    expect(find.text('Payment received'), findsNothing);
    expect(find.text(_code), findsOneWidget);
  });

  testWidgets('an account without an MTN number cannot pay', (tester) async {
    final backend = FakeBackend()..phone = '0730000000';
    await pumpApp(
      tester,
      purchases: true,
      saved: _english,
      token: fakeToken(),
      backend: backend,
    );
    await openMyPlan(tester);
    await _tapText(tester, 'Buy or renew a plan');
    await _buyFirstPlan(tester);

    expect(find.textContaining('MoMo needs 078 or 079'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('payment screens fit a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // The step after paying appears once the server confirms the payment.
    final backend = FakeBackend()
      ..checkoutPaid = true
      ..accountLanguage = 'FR';
    await pumpApp(
      tester,
      purchases: true,
      saved: {'locale': 'fr'},
      backend: backend,
    );

    await _visitorBuysFirstPlan(tester);
    await _reveal(tester, find.byKey(const Key('payPhoneField')));
    await tester.enterText(
      find.byKey(const Key('payPhoneField')),
      '0780000000',
    );
    await _reveal(tester, find.byKey(const Key('payNameField')));
    await tester.enterText(find.byKey(const Key('payNameField')), 'Nom');
    await _tapText(tester, 'Continuer');
    await _tapText(tester, "J'ai payé");

    // The page is still scrolled from the button: bring the title back into view.
    await tester.scrollUntilVisible(
      find.text('Paiement reçu'),
      -300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(find.text('Paiement reçu'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Mot de passe envoyé au'),
      300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(find.textContaining('Mot de passe envoyé au'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
