import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

/// The app asks again this often while it is open. The tests move the clock by
/// it, so the real length does not matter.
const _every = Duration(seconds: 30);

Finder _tile(String name) => find.widgetWithText(RadioListTile<Locale>, name);

bool _enabled(WidgetTester tester, String name) =>
    tester.widget<RadioListTile<Locale>>(_tile(name)).enabled == true;

/// An English plan: Kinyarwanda and English are open, French is not yet.
FakeBackend _englishStudent() => FakeBackend()
  ..accountLanguage = 'EN'
  ..allowedLanguages = ['RW', 'EN'];

/// An administrator gives the student a French plan.
void _adminGivesFrench(FakeBackend backend) =>
    backend.allowedLanguages = ['RW', 'EN', 'FR'];

void main() {
  group('the app keeps up with plans changed elsewhere', () {
    testWidgets('a plan given by an administrator opens a language by itself', (
      tester,
    ) async {
      final backend = _englishStudent();
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
        accountRefresh: _every,
      );
      await openTab(tester, 'Account');
      expect(_enabled(tester, 'Français'), isFalse);
      expect(find.text('Not in your plan'), findsOneWidget);
      expect(backend.requestsTo('v1/me'), hasLength(1));

      _adminGivesFrench(backend);
      await tester.pump(_every);
      await settle(tester);

      expect(_enabled(tester, 'Français'), isTrue);
      expect(find.text('Not in your plan'), findsNothing);
      expect(backend.requestsTo('v1/me'), hasLength(2));
    });

    testWidgets('a plan that ends closes the language again', (tester) async {
      final backend = FakeBackend()
        ..accountLanguage = 'EN'
        ..allowedLanguages = ['RW', 'EN', 'FR'];
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
        accountRefresh: _every,
      );
      await openTab(tester, 'Account');
      expect(_enabled(tester, 'Français'), isTrue);

      backend.allowedLanguages = ['RW', 'EN'];
      await tester.pump(_every);
      await settle(tester);

      expect(_enabled(tester, 'Français'), isFalse);
    });

    testWidgets('a language the server sets is followed without a restart', (
      tester,
    ) async {
      final backend = FakeBackend()
        ..accountLanguage = 'EN'
        ..allowedLanguages = ['RW', 'EN', 'FR'];
      final app = await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
        accountRefresh: _every,
      );
      await openTab(tester, 'Account');
      expect(find.text('Account'), findsWidgets);

      backend.accountLanguage = 'FR';
      await tester.pump(_every);
      await settle(tester);

      expect(find.text('Compte'), findsWidgets);
      expect(app.preferences.getString('locale'), 'fr');
    });

    testWidgets('coming back to the app asks at once, without waiting', (
      tester,
    ) async {
      final backend = _englishStudent();
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Account');
      expect(_enabled(tester, 'Français'), isFalse);

      _adminGivesFrench(backend);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);

      expect(_enabled(tester, 'Français'), isTrue);
      expect(backend.requestsTo('v1/me'), hasLength(2));
    });

    testWidgets('nothing is asked while the app is out of sight', (
      tester,
    ) async {
      final backend = _englishStudent();
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
        accountRefresh: _every,
      );
      expect(backend.requestsTo('v1/me'), hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(_every * 4);
      expect(backend.requestsTo('v1/me'), hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(backend.requestsTo('v1/me'), hasLength(2));
    });

    testWidgets('getting the connection back asks again', (tester) async {
      final backend = _englishStudent();
      final app = await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Account');

      app.online.add(false);
      await settle(tester);
      expect(backend.requestsTo('v1/me'), hasLength(1));

      _adminGivesFrench(backend);
      app.online.add(true);
      await settle(tester);

      expect(backend.requestsTo('v1/me'), hasLength(2));
      expect(_enabled(tester, 'Français'), isTrue);
    });

    testWidgets('a visitor is never asked about plans', (tester) async {
      final backend = FakeBackend();
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        backend: backend,
        accountRefresh: _every,
      );

      await tester.pump(_every * 3);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);

      expect(backend.requestsTo('v1/me'), isEmpty);
    });
  });

  group('screens that depend on the plan load again only when it changed', () {
    FakeBackend lessonsBackend({required bool Function() secondIsOpen}) =>
        FakeBackend()
          ..accountLanguage = 'EN'
          ..entitlements = {'learning': null}
          ..overrides['lessons'] = () => success({
            'lessons': [
              FakeBackend.lesson('1', 'First lesson', 'Signs', open: true),
              // Its own category, so only the plan can keep it locked: in a
              // category each lesson waits for the one before it.
              FakeBackend.lesson(
                '2',
                'Second lesson',
                'Rules',
                open: secondIsOpen(),
                tier: 'PRO',
              ),
            ],
          });

    Finder lockOf(String id) => find.descendant(
      of: find.byKey(Key('lesson-$id')),
      matching: find.byIcon(Icons.lock_outline),
    );

    Future<void> tall(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('a plan given by an administrator unlocks the lessons', (
      tester,
    ) async {
      await tall(tester);
      var open = false;
      final backend = lessonsBackend(secondIsOpen: () => open);
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
        accountRefresh: _every,
      );
      await openTab(tester, 'Lessons');
      expect(lockOf('2'), findsOneWidget);
      expect(backend.requestsTo('lessons'), hasLength(1));
      await openTab(tester, 'Account');

      // An administrator gives a Pro plan while the student is on another tab.
      open = true;
      backend.entitlements = {
        'learning': {'tier': 'PRO', 'planName': 'PRO PLAN', 'expiresAt': null},
      };
      await tester.pump(_every);
      await settle(tester);
      expect(backend.requestsTo('lessons'), hasLength(2));

      await openTab(tester, 'Lessons');
      expect(lockOf('2'), findsNothing);
    });

    testWidgets('when nothing changed, nothing is loaded again', (
      tester,
    ) async {
      await tall(tester);
      final backend = lessonsBackend(secondIsOpen: () => false);
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
        accountRefresh: _every,
      );
      await openTab(tester, 'Lessons');
      await openTab(tester, 'Account');

      for (var i = 0; i < 3; i++) {
        await tester.pump(_every);
        await settle(tester);
      }

      expect(backend.requestsTo('v1/me'), hasLength(4));
      expect(backend.requestsTo('lessons'), hasLength(1));
    });

    testWidgets('a failed check changes nothing and the next one works', (
      tester,
    ) async {
      await tall(tester);
      var open = false;
      final backend = lessonsBackend(secondIsOpen: () => open);
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
        accountRefresh: _every,
      );
      await openTab(tester, 'Lessons');
      await openTab(tester, 'Account');

      open = true;
      backend.entitlements = {
        'learning': {'tier': 'PRO', 'planName': 'PRO PLAN', 'expiresAt': null},
      };
      backend.overrides['v1/me'] = () => failure(500);
      await tester.pump(_every);
      await settle(tester);
      expect(backend.requestsTo('lessons'), hasLength(1));

      backend.overrides.remove('v1/me');
      await tester.pump(_every);
      await settle(tester);
      expect(backend.requestsTo('lessons'), hasLength(2));
    });
  });
}
