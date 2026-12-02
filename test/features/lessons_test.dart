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
    expect(find.text('Signs · Basic · Locked'), findsOneWidget);
    expect(find.text('Log in to open your lessons.'), findsOneWidget);
    final request = app.backend.requestsTo('lessons').single;
    expect(request.uri.queryParameters, {'locale': 'en'});
    expect(request.headers.containsKey('cookie'), isFalse);

    await tester.tap(find.text('First lesson'));
    await settle(tester);

    expect(find.text('This lesson is locked'), findsOneWidget);
    expect(find.textContaining('Log in to see whether'), findsOneWidget);
  });

  testWidgets('a student sees progress and can filter by category', (
    tester,
  ) async {
    final app = await pumpApp(tester, saved: _english, token: fakeToken());
    await openTab(tester, 'Lessons');

    expect(find.text('1 of 2 lessons completed'), findsOneWidget);
    expect(find.text('Signs · Basic · Completed'), findsOneWidget);
    expect(find.text('Rules · Basic · Not started'), findsOneWidget);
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
