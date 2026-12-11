import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/pump_app.dart';
import '../support/backend.dart';

const _english = {'locale': 'en'};

void main() {
  group('a sign-in-only build (PURCHASES_ENABLED=false)', () {
    testWidgets('plans are listed with no way to buy them', (tester) async {
      await pumpApp(tester, saved: _english, purchases: false);
      await scrollAndTap(tester, find.byKey(const Key('landingExams')));

      expect(find.text('TEST DAY'), findsOneWidget);
      expect(find.byKey(const Key('buy-p1')), findsNothing);
      expect(find.text('Buy now'), findsNothing);
      expect(find.textContaining('Manage plans on our website'), findsOneWidget);
    });

    testWidgets('a signed-in student sees no "buy or renew" button', (
      tester,
    ) async {
      await pumpApp(
        tester,
        saved: _english,
        token: fakeToken(),
        purchases: false,
      );

      await openMyPlan(tester);
      expect(find.text('Manage plans on our website.'), findsOneWidget);
      expect(find.text('Buy or renew a plan'), findsNothing);
    });

    testWidgets('the checkout address leads back to the plans, not a payment', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        saved: _english,
        token: fakeToken(),
        purchases: false,
      );

      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/pay/p1');
      await settle(tester);

      expect(find.text('Buy a plan'), findsNothing);
      expect(find.text('TEST DAY'), findsOneWidget);
      expect(app.backend.requestsTo('payments/checkout'), isEmpty);
    });
  });

  testWidgets('by default, plans can be bought in the app', (
    tester,
  ) async {
    await pumpApp(tester, saved: _english);
    await scrollAndTap(tester, find.byKey(const Key('landingExams')));

    expect(find.byKey(const Key('buy-p1')), findsOneWidget);
    expect(find.textContaining('Manage plans on our website'), findsNothing);
  });
}
