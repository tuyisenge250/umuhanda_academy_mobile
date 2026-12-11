import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/features/lessons/lesson_path.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

Map<String, Object?> _noResults() => {
  'stats': {
    'total': 0,
    'passed': 0,
    'failed': 0,
    'avgPercent': 0,
    'bestPercent': 0,
    'passRate': 0,
  },
  'recent': <Object?>[],
};

void main() {
  group('a visitor', () {
    testWidgets('is asked to log in, and nothing private is requested', (
      tester,
    ) async {
      final app = await pumpApp(tester, saved: _english);

      await openTab(tester, 'Progress');

      expect(find.text('Log in to see your progress.'), findsOneWidget);
      expect(find.text('63%'), findsNothing);
      expect(privateRequests(app.backend), isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await settle(tester);
      expect(find.byKey(const Key('phoneField')), findsOneWidget);
    });
  });

  group('a student', () {
    testWidgets('sees how the exams went', (tester) async {
      await pumpApp(tester, saved: _english, token: fakeToken());

      await openTab(tester, 'Progress');

      expect(find.text('4-day streak'), findsOneWidget);
      // Two exams, one passed; the average is rounded and the best is whole.
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('63%'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('From your last 10 exams'), findsOneWidget);
      expect(find.text('15 / 20 · Passed'), findsOneWidget);
      expect(find.text('10 / 20 · Not passed'), findsOneWidget);
    });

    testWidgets('sees how many lessons are done', (tester) async {
      await pumpApp(tester, saved: _english, token: fakeToken());

      await openTab(tester, 'Progress');

      expect(find.text('Lessons done'), findsOneWidget);
      expect(find.text('1 of 2'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0.5);
    });

    testWidgets('does not count lessons their plan does not open', (
      tester,
    ) async {
      final backend = FakeBackend()
        ..overrides['lessons'] = () => success({
          'lessons': [
            FakeBackend.lesson('1', 'One', 'Signs', open: true, passed: true),
            FakeBackend.lesson('2', 'Two', 'Signs', open: true),
            FakeBackend.lesson('3', 'Three', 'Signs', open: false),
            FakeBackend.lesson('4', 'Four', 'Signs', open: false),
          ],
        });
      await pumpApp(
        tester,
        saved: _english,
        token: fakeToken(),
        backend: backend,
      );

      await openTab(tester, 'Progress');

      expect(find.text('1 of 2'), findsOneWidget);
    });

    testWidgets('has a lesson counted as soon as it is watched', (
      tester,
    ) async {
      await pumpApp(tester, saved: _english, token: fakeToken());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(NavigationBar)),
      );

      // Watched a moment ago: the server has not been asked again yet.
      container.read(watchedHereProvider('u1').notifier).state = {'2'};
      await openTab(tester, 'Progress');

      expect(find.text('2 of 2'), findsOneWidget);
    });

    testWidgets('still sees the exams when the lessons cannot be loaded', (
      tester,
    ) async {
      final backend = FakeBackend()..overrides['lessons'] = () => failure(500);
      await pumpApp(
        tester,
        saved: _english,
        token: fakeToken(),
        backend: backend,
      );

      await openTab(tester, 'Progress');

      expect(find.text('63%'), findsOneWidget);
      expect(find.text('Lessons done'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with no exams yet is told so, and sees no figures', (
      tester,
    ) async {
      final backend = FakeBackend()
        ..overrides['results'] = () => success(_noResults());
      await pumpApp(
        tester,
        saved: _english,
        token: fakeToken(),
        backend: backend,
      );

      await openTab(tester, 'Progress');

      expect(find.text('No exams yet'), findsOneWidget);
      expect(find.text('From your last 10 exams'), findsNothing);
      expect(find.text('Average'), findsNothing);
    });

    testWidgets('can open all their past results', (tester) async {
      await pumpApp(tester, saved: _english, token: fakeToken());
      await openTab(tester, 'Progress');

      await scrollAndTap(tester, find.byKey(const Key('progressAllResults')));

      expect(find.widgetWithText(AppBar, 'Past results'), findsOneWidget);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(
        tester,
        saved: {'locale': 'rw'},
        token: fakeToken(),
        backend: FakeBackend()..accountLanguage = 'RW',
      );

      await openTab(tester, 'Iterambere');
      await scrollAndTap(tester, find.byKey(const Key('progressAllResults')));

      expect(tester.takeException(), isNull);
    });
  });
}
