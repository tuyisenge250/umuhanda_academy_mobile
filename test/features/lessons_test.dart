import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/features/dashboard/student_repository.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

void main() {
  testWidgets('a guest sees the catalogue, locked', (tester) async {
    final app = await pumpApp(tester, saved: _english);
    await openTab(tester, 'Lessons');

    expect(find.text('First lesson'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(2));
    expect(find.text('Basic'), findsNWidgets(2), reason: 'the plan that would open them');
    expect(find.text('Log in to open your lessons.'), findsOneWidget);
    final request = app.backend.requestsTo('lessons').single;
    expect(request.uri.queryParameters, {'locale': 'en'});
    expect(request.headers.containsKey('cookie'), isFalse);

    await tester.tap(find.text('First lesson'));
    await settle(tester);

    expect(find.text('This lesson is locked'), findsOneWidget);
    expect(find.textContaining('Log in to check your plan'), findsOneWidget);
  });

  testWidgets('a student sees progress and can filter by category', (
    tester,
  ) async {
    final app = await pumpApp(tester, saved: _english, token: fakeToken());
    await openTab(tester, 'Lessons');

    expect(find.text('1 of 2 lessons completed'), findsOneWidget);
    // One unit per category; each starts with its own first lesson open.
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('0/1'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    // The lesson route only reads the cookie.
    expect(
      app.backend.requestsTo('lessons').single.headers['cookie'],
      startsWith('token='),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Rules'));
    await settle(tester);

    expect(find.text('First lesson'), findsNothing);
    expect(find.text('Second lesson'), findsOneWidget);

    await tester.tap(find.text('Second lesson'));
    await settle(tester);
    // An unlocked lesson opens in its own screen, with its video.
    expect(find.byKey(const Key('video-yt2')), findsOneWidget);
    expect(find.text('Second lesson'), findsWidgets);
  });

  testWidgets('changing language reloads the lessons', (tester) async {
    final app = await pumpApp(tester, saved: _english);
    await openTab(tester, 'Lessons');
    await openTab(tester, 'Account');
    await tester.tap(find.text('Français'));
    await settle(tester);
    await openTab(tester, 'Cours');

    expect(app.backend.requestsTo('lessons').last.uri.queryParameters, {
      'locale': 'fr',
    });
  });

  testWidgets('offline shows a retry', (tester) async {
    final backend = FakeBackend()..offline = true;
    await pumpApp(tester, saved: _english, backend: backend);
    await openTab(tester, 'Lessons');

    expect(find.text('No internet connection'), findsOneWidget);

    backend.offline = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);

    expect(find.text('First lesson'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the list and says it is old', (
    tester,
  ) async {
    final app = await pumpApp(tester, saved: _english);
    await openTab(tester, 'Lessons');

    app.backend.offline = true;
    await tester.fling(find.text('First lesson'), const Offset(0, 400), 1200);
    await settle(tester);

    expect(app.backend.requestsTo('lessons'), hasLength(2));
    expect(find.text('First lesson'), findsOneWidget);
    expect(find.textContaining('Showing earlier information'), findsOneWidget);
  });

  testWidgets('an empty catalogue says so', (tester) async {
    final backend = FakeBackend()
      ..overrides['lessons'] = () => success({'lessons': <Object>[]});
    await pumpApp(tester, saved: _english, backend: backend);
    await openTab(tester, 'Lessons');

    expect(find.text('No lessons found'), findsOneWidget);
  });

  group('the path', () {
    /// Three lessons in one category, then one in another.
    FakeBackend path({bool planLocksSecond = false}) => FakeBackend()
      ..overrides['lessons'] = () => success({
        'lessons': [
          FakeBackend.lesson('1', 'First lesson', 'Signs', open: true),
          FakeBackend.lesson('2', 'Second lesson', 'Signs', open: !planLocksSecond, tier: 'PRO'),
          FakeBackend.lesson('3', 'Third lesson', 'Signs', open: true),
          FakeBackend.lesson('4', 'Other lesson', 'Rules', open: true),
        ],
      });

    /// Tall enough to show the whole path at once.
    Future<TestApp> open(WidgetTester tester, FakeBackend backend, {bool signedIn = true}) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await pumpApp(tester, saved: _english, token: signedIn ? fakeToken() : null, backend: backend);
      await openTab(tester, 'Lessons');
      return app;
    }

    Finder iconOf(String id, IconData icon) =>
        find.descendant(of: find.byKey(Key('lesson-$id')), matching: find.byIcon(icon));

    Future<void> tapLesson(WidgetTester tester, String id) async {
      await tester.tap(find.byKey(Key('lesson-$id')));
      await settle(tester);
    }

    /// Plays the video to the end, then goes back to the path.
    Future<void> watch(WidgetTester tester, String id) async {
      await tapLesson(tester, id);
      await tester.tap(find.byKey(Key('video-yt$id')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('lessonContinue')));
      await settle(tester);
    }

    testWidgets('only the next lesson of each category is open', (tester) async {
      await open(tester, path());

      expect(iconOf('1', Icons.play_arrow), findsOneWidget);
      expect(iconOf('2', Icons.lock_outline), findsOneWidget);
      expect(iconOf('4', Icons.play_arrow), findsOneWidget, reason: 'another category');

      await tapLesson(tester, '2');

      expect(find.text('Finish the one before.'), findsOneWidget);
      expect(find.byKey(const Key('video-yt2')), findsNothing);
    });

    testWidgets('watching a video to the end opens the next one', (tester) async {
      await open(tester, path());
      await tapLesson(tester, '1');
      expect(find.text('Watch to the end.'), findsOneWidget);
      expect(find.byKey(const Key('lessonContinue')), findsNothing);

      await tester.tap(find.byKey(const Key('video-yt1')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('lessonContinue')));
      await settle(tester);

      // Open at once, although this server still answers with the old progress.
      expect(iconOf('1', Icons.check), findsOneWidget);
      expect(iconOf('2', Icons.play_arrow), findsOneWidget);
      expect(iconOf('3', Icons.lock_outline), findsOneWidget);
      expect(find.text('1 of 4 lessons completed'), findsOneWidget);
    });

    testWidgets('a lesson outside the plan does not hold the others back', (tester) async {
      await open(tester, path(planLocksSecond: true));
      expect(iconOf('3', Icons.lock_outline), findsOneWidget, reason: 'waits for the first');
      await watch(tester, '1');

      expect(iconOf('2', Icons.lock_outline), findsOneWidget);
      expect(find.text('Pro'), findsOneWidget);
      expect(iconOf('3', Icons.play_arrow), findsOneWidget);

      await tapLesson(tester, '2');
      expect(find.text('This lesson is locked'), findsOneWidget);
    });

    testWidgets('a visitor is not held in line, having no progress to save', (tester) async {
      await open(tester, path(), signedIn: false);

      expect(iconOf('1', Icons.play_arrow), findsOneWidget);
      expect(iconOf('2', Icons.play_arrow), findsOneWidget);
    });
  });

  test('a streak is shown only while it is still alive', () {
    PlanStatus status(DateTime? last) =>
        PlanStatus(currentStreak: 4, lastActiveAt: last);
    final now = DateTime(2026, 12, 3, 9);

    expect(status(DateTime(2026, 12, 3, 1)).streakAt(now), 4);
    expect(status(DateTime(2026, 12, 2, 23)).streakAt(now), 4);
    expect(status(DateTime(2026, 12, 1, 23)).streakAt(now), 0);
    expect(status(null).streakAt(now), 0);
  });
}
