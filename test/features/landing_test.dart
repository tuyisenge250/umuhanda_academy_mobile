import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:umuhanda_academy/features/landing/hero_illustration.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    250,
    scrollable: find.byType(Scrollable).hitTestable().first,
  );
  await settle(tester);
}

/// Sets the screen size in logical pixels, with a status bar on top.
void _phone(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 28);
  tester.view.viewPadding = const FakeViewPadding(top: 28);
  addTearDown(tester.view.reset);
}

/// How far the page could still scroll.
double _scrollRange(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .maxScrollExtent;

void main() {
  testWidgets('the first screen offers two choices, not prices', (
    tester,
  ) async {
    final app = await pumpApp(tester, saved: _english);

    expect(
      find.text('Get ready to take your provisional driving exam.'),
      findsOneWidget,
    );
    expect(find.text('Lessons and exams'), findsOneWidget);
    expect(find.text('Exams only'), findsOneWidget);
    expect(find.textContaining('RWF'), findsNothing);
    // No content is loaded for this screen, so it opens at once, even offline.
    // The only request is the check that this app version is still supported,
    // and the screen does not wait for it.
    expect(app.backend.adapter.requests.map((r) => r.uri.path), [
      '/api/v1/app/version-policy',
    ]);
  });

  group('the first screen is one screen', () {
    // Small, common and large phones, and a tablet.
    for (final (width, height) in [
      (360.0, 640.0),
      (360.0, 760.0),
      (393.0, 852.0),
      (412.0, 915.0),
      (800.0, 1280.0),
    ]) {
      for (final language in ['rw', 'en', 'fr']) {
        testWidgets('${width.toInt()}x${height.toInt()} in $language', (
          tester,
        ) async {
          _phone(tester, width, height);
          await pumpApp(tester, saved: {'locale': language});

          expect(_scrollRange(tester), 0, reason: 'nothing to scroll to');
          for (final key in [
            'landingLearn',
            'landingExams',
            'landingBrowse',
            'landingLogIn',
          ]) {
            final box = tester.getRect(find.byKey(Key(key)));
            expect(box.top, greaterThanOrEqualTo(0), reason: key);
            expect(
              box.bottom,
              lessThanOrEqualTo(height),
              reason: '$key must be on the screen',
            );
          }
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('the picture gets the space that is left', (tester) async {
      _phone(tester, 393, 852);
      await pumpApp(tester, saved: _english);
      final picture = find.descendant(
        of: find.byType(HeroIllustration),
        matching: find.byType(CustomPaint),
      );
      final tall = tester.getSize(picture.first).height;

      _phone(tester, 360, 640);
      await tester.pump();
      final short = tester.getSize(picture.first).height;

      expect(tall, greaterThan(short));
      expect(short, greaterThanOrEqualTo(96));
    });

    for (final language in ['rw', 'fr']) {
      testWidgets(
        'very large text scrolls instead of cutting things off ($language)',
        (tester) async {
          _phone(tester, 320, 568);
          tester.platformDispatcher.textScaleFactorTestValue = 1.8;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpApp(tester, saved: {'locale': language});

          expect(_scrollRange(tester), greaterThan(0));
          await scrollAndTap(tester, find.byKey(const Key('landingExams')));
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  testWidgets('"exams only" lists just the exam plans', (tester) async {
    final app = await pumpApp(tester, saved: _english);
    await scrollAndTap(tester, find.byKey(const Key('landingExams')));

    expect(find.widgetWithText(AppBar, 'Exams only'), findsOneWidget);
    expect(find.text('TEST DAY'), findsOneWidget);
    expect(find.text('1,000 RWF'), findsOneWidget);
    expect(find.text('TEST BUNDLE'), findsNothing);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(app.backend.requestsTo('plans').single.uri.queryParameters, {
      'locale': 'en',
    });

    await tester.pageBack();
    await settle(tester);
    expect(find.byKey(const Key('landingExams')), findsOneWidget);
  });

  testWidgets('"lessons and exams" lists just the bundles', (tester) async {
    await pumpApp(tester, saved: _english);
    await scrollAndTap(tester, find.byKey(const Key('landingLearn')));

    expect(find.widgetWithText(AppBar, 'Lessons and exams'), findsOneWidget);
    expect(find.text('TEST BUNDLE'), findsOneWidget);
    expect(find.text('7,000 RWF'), findsOneWidget);
    expect(find.text('TEST DAY'), findsNothing);
  });

  testWidgets('a kind with no plans says so', (tester) async {
    final backend = FakeBackend()
      ..overrides['plans'] = () => success({
        'plans': [FakeBackend.plan('p1', 'TEST DAY', 'EXAM', 1000)],
      });
    await pumpApp(tester, saved: _english, backend: backend);
    await scrollAndTap(tester, find.byKey(const Key('landingLearn')));

    expect(find.text('No plans available right now.'), findsOneWidget);
    expect(find.text('TEST DAY'), findsNothing);
  });

  testWidgets('a plan shows two features until asked for the rest', (
    tester,
  ) async {
    await pumpApp(tester, saved: _english);
    await scrollAndTap(tester, find.byKey(const Key('landingExams')));
    await _reveal(tester, find.text('+3 more'));

    expect(find.text('TEST DAY feature 2'), findsOneWidget);
    expect(find.text('TEST DAY feature 3'), findsNothing);
    // Only the page title: the line repeating it on each card is left out.
    expect(find.text('Exams only'), findsOneWidget);

    await tester.tap(find.text('+3 more'));
    await settle(tester);
    expect(find.text('TEST DAY feature 5'), findsOneWidget);

    await _reveal(tester, find.text('Show less'));
    await tester.tap(find.text('Show less'));
    await settle(tester);
    expect(find.text('TEST DAY feature 5'), findsNothing);
  });

  testWidgets('the plans screen keeps every detail', (tester) async {
    await pumpApp(
      tester,
      saved: _english,
      token: fakeToken(),
      purchases: true,
    );
    await openMyPlan(tester);
    await scrollAndTap(tester, find.text('Buy or renew a plan'));
    await _reveal(tester, find.text('TEST DAY feature 5'));

    expect(find.text('+3 more'), findsNothing);
  });

  testWidgets('plans that fail to load can be retried', (tester) async {
    final backend = FakeBackend()..overrides['plans'] = () => failure(500);
    await pumpApp(tester, saved: _english, backend: backend);
    await scrollAndTap(tester, find.byKey(const Key('landingExams')));

    await _reveal(tester, find.text('Try again'));
    backend.overrides.remove('plans');
    await tester.tap(find.text('Try again'));
    await settle(tester);

    expect(find.text('TEST DAY'), findsOneWidget);
  });

  group('help is on the account screen', () {
    testWidgets('WhatsApp and the phone open other apps', (tester) async {
      final app = await pumpApp(tester, saved: _english);
      await openTab(tester, 'Account');

      await scrollAndTap(tester, find.text('WhatsApp'));
      await scrollAndTap(tester, find.text('Support: 0786105077'));

      expect(app.opened.map((uri) => uri.toString()), [
        'https://wa.me/250786105077',
        'tel:0786105077',
      ]);
    });

    testWidgets('a link the phone cannot open is reported', (tester) async {
      await pumpApp(tester, saved: _english, linksOpen: false);
      await openTab(tester, 'Account');

      await scrollAndTap(tester, find.text('WhatsApp'));
      await tester.pump();

      expect(find.text('Your phone could not open this.'), findsOneWidget);
    });

    testWidgets('the questions open on tap', (tester) async {
      await pumpApp(tester, saved: _english);
      await openTab(tester, 'Account');

      await scrollAndTap(tester, find.text('Can I get a refund?'));
      expect(find.textContaining('within 2 hours'), findsOneWidget);

      await scrollAndTap(tester, find.text('When can I take the exams?'));
      expect(find.textContaining('available 24/7'), findsOneWidget);
    });
  });
}
