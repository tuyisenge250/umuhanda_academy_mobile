import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/pump_app.dart';
import '../support/backend.dart';

const _english = {'locale': 'en'};

void main() {
  group('sign-in-only release (the default)', () {
    testWidgets('plans are listed with no way to buy them', (tester) async {
      await pumpApp(tester, saved: _english);
      await scrollAndTap(tester, find.byKey(const Key('landingExams')));

      expect(find.text('TEST DAY'), findsOneWidget);
      expect(find.byKey(const Key('buy-p1')), findsNothing);
      expect(find.text('Buy now'), findsNothing);
      expect(find.textContaining('managed on our website'), findsOneWidget);
    });

    testWidgets('a signed-in student sees no "buy or renew" button', (
      tester,
    ) async {
      await pumpApp(tester, saved: _english, token: fakeToken());

      expect(find.text('TEST STUDENT'), findsOneWidget);
      expect(find.text('Buy or renew a plan'), findsNothing);
    });

    testWidgets('the checkout address leads back to the plans, not a payment', (
      tester,
    ) async {
      final app = await pumpApp(tester, saved: _english, token: fakeToken());

      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/pay/p1');
      await settle(tester);

      expect(find.text('Buy a plan'), findsNothing);
      expect(find.text('TEST DAY'), findsOneWidget);
      expect(app.backend.requestsTo('users/create_with_phone'), isEmpty);
    });
  });

  testWidgets('with purchasing switched on, plans can be bought', (
    tester,
  ) async {
    await pumpApp(tester, saved: _english, purchases: true);
    await scrollAndTap(tester, find.byKey(const Key('landingExams')));

    expect(find.byKey(const Key('buy-p1')), findsOneWidget);
    expect(find.textContaining('managed on our website'), findsNothing);
  });
}
