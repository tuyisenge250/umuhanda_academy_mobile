import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

Finder _tile(String name) => find.widgetWithText(RadioListTile<Locale>, name);

bool _enabled(WidgetTester tester, String name) =>
    tester.widget<RadioListTile<Locale>>(_tile(name)).enabled == true;

Finder _plansLanguage(String name) => find.descendant(
  of: find.byKey(const Key('plansLanguage')),
  matching: find.text(name),
);

void main() {
  group('a student only gets the languages their plans cover', () {
    testWidgets('a Kinyarwanda student sees English and French locked', (
      tester,
    ) async {
      final backend = FakeBackend()
        ..accountLanguage = 'RW'
        ..allowedLanguages = ['RW'];
      final app = await pumpApp(
        tester,
        saved: {'locale': 'rw'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Konti');

      expect(_enabled(tester, 'Ikinyarwanda'), isTrue);
      expect(_enabled(tester, 'English'), isFalse);
      expect(_enabled(tester, 'Français'), isFalse);
      expect(find.text('Ntiruri muri gahunda yawe'), findsNWidgets(2));

      await tester.tap(_tile('English'));
      await settle(tester);
      expect(backend.requestsTo('v1/me/language'), isEmpty);
      expect(app.preferences.getString('locale'), 'rw');
      expect(find.text('Konti'), findsWidgets);
    });

    testWidgets('a student who paid for English too can switch, and the server '
        'keeps it', (tester) async {
      final backend = FakeBackend()
        ..accountLanguage = 'RW'
        ..allowedLanguages = ['RW', 'EN'];
      final app = await pumpApp(
        tester,
        saved: {'locale': 'rw'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Konti');
      expect(_enabled(tester, 'English'), isTrue);
      expect(_enabled(tester, 'Français'), isFalse);

      await tester.tap(_tile('English'));
      await settle(tester);

      final sent = backend.requestsTo('v1/me/language');
      expect(sent, hasLength(1));
      expect((sent.single.data as Map)['language'], 'en');
      expect(backend.accountLanguage, 'EN');
      expect(app.preferences.getString('locale'), 'en');
      expect(find.text('Account'), findsWidgets);
      expect(
        tester.widget<RadioGroup<Locale>>(find.byType(RadioGroup<Locale>)).groupValue,
        const Locale('en'),
      );
    });

    testWidgets('when the server refuses, nothing changes and a short note '
        'says why', (tester) async {
      final backend = FakeBackend()
        ..accountLanguage = 'RW'
        ..allowedLanguages = ['RW', 'FR'];
      backend.overrides['v1/me/language'] = () =>
          failure(403, 'LANGUAGE_NOT_IN_PLAN');
      final app = await pumpApp(
        tester,
        saved: {'locale': 'rw'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Konti');

      await tester.tap(_tile('Français'));
      await settle(tester);

      expect(find.text('Ntiruri muri gahunda yawe'), findsWidgets);
      expect(app.preferences.getString('locale'), 'rw');
      expect(backend.accountLanguage, 'RW');
    });

    testWidgets('a student with an English plan can go to Kinyarwanda and '
        'back to English', (tester) async {
      final backend = FakeBackend()
        ..accountLanguage = 'EN'
        ..allowedLanguages = ['RW', 'EN'];
      final app = await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Account');

      await tester.tap(_tile('Ikinyarwanda'));
      await settle(tester);
      expect(app.preferences.getString('locale'), 'rw');
      expect(backend.accountLanguage, 'RW');
      expect(find.text('Konti'), findsWidgets);

      await tester.tap(_tile('English'));
      await settle(tester);
      expect(app.preferences.getString('locale'), 'en');
      expect(backend.accountLanguage, 'EN');
      expect(find.text('Account'), findsWidgets);
    });

    testWidgets('the app speaks the language of the account, whatever this '
        'phone had before', (tester) async {
      final backend = FakeBackend()
        ..accountLanguage = 'RW'
        ..allowedLanguages = ['RW'];
      final app = await pumpApp(
        tester,
        saved: {'locale': 'fr'},
        token: fakeToken(),
        backend: backend,
      );

      expect(find.text('Konti'), findsWidgets);
      expect(app.preferences.getString('locale'), 'rw');
    });

    testWidgets('signing in follows the account too', (tester) async {
      final backend = FakeBackend()..accountLanguage = 'FR';
      final app = await pumpApp(tester, saved: {'locale': 'en'}, backend: backend);
      await tester.tap(landingLogIn);
      await settle(tester);
      await tester.enterText(find.byKey(const Key('phoneField')), '0780000000');
      await tester.enterText(find.byKey(const Key('passwordField')), 'A1B2C3');
      await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));

      expect(app.preferences.getString('locale'), 'fr');
    });

    testWidgets('with no connection the last list is used, and a change waits '
        'for the internet', (tester) async {
      final backend = FakeBackend()..offline = true;
      final app = await pumpApp(
        tester,
        saved: {
          'locale': 'en',
          'languageAccess.u1': jsonEncode({
            'current': 'en',
            'allowed': ['rw', 'en'],
          }),
        },
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Account');

      expect(_enabled(tester, 'Ikinyarwanda'), isTrue);
      expect(_enabled(tester, 'English'), isTrue);
      expect(_enabled(tester, 'Français'), isFalse);

      await tester.tap(_tile('Ikinyarwanda'));
      await settle(tester);
      expect(find.text('Check your internet.'), findsWidgets);
      expect(app.preferences.getString('locale'), 'en');
    });

    testWidgets('until the server has answered, a student has Kinyarwanda and '
        'the language they have', (tester) async {
      final backend = FakeBackend()..offline = true;
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Account');

      expect(_enabled(tester, 'English'), isTrue);
      expect(_enabled(tester, 'Ikinyarwanda'), isTrue);
      expect(_enabled(tester, 'Français'), isFalse);
    });

    testWidgets('a server that does not manage languages yet locks nothing', (
      tester,
    ) async {
      final backend = FakeBackend()..serverWithoutLanguages = true;
      final app = await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend,
      );
      await openTab(tester, 'Account');
      expect(_enabled(tester, 'Ikinyarwanda'), isTrue);
      expect(_enabled(tester, 'Français'), isTrue);

      await tester.tap(_tile('Français'));
      await settle(tester);
      expect(app.preferences.getString('locale'), 'fr');
      expect(backend.requestsTo('v1/me/language'), isEmpty);
    });

    testWidgets('a visitor picks any language and nothing is sent', (
      tester,
    ) async {
      final backend = FakeBackend();
      final app = await pumpApp(tester, saved: {'locale': 'en'}, backend: backend);
      await openTab(tester, 'Account');
      expect(_enabled(tester, 'Ikinyarwanda'), isTrue);
      expect(_enabled(tester, 'English'), isTrue);
      expect(_enabled(tester, 'Français'), isTrue);

      await tester.tap(_tile('Français'));
      await settle(tester);

      expect(app.preferences.getString('locale'), 'fr');
      expect(backend.requestsTo('v1/me'), isEmpty);
      expect(backend.requestsTo('v1/me/language'), isEmpty);
    });
  });

  group('plans in another language', () {
    FakeBackend backend() => FakeBackend()
      ..accountLanguage = 'EN'
      ..allowedLanguages = ['RW', 'EN']
      ..plansByLanguage = {
        'en': [FakeBackend.plan('e1', 'ENGLISH DAY', 'EXAM', 1000, language: 'EN')],
        'rw': [FakeBackend.plan('r1', 'KINYARWANDA DAY', 'EXAM', 1000)],
        // French has no plans yet: the server then sends the Kinyarwanda ones.
        'fr': [FakeBackend.plan('r1', 'KINYARWANDA DAY', 'EXAM', 1000)],
      };

    testWidgets('a signed-in student finds and sees the plans of each '
        'language, and only those really in it', (tester) async {
      await pumpApp(
        tester,
        saved: {'locale': 'en'},
        token: fakeToken(),
        backend: backend(),
      );
      await openTab(tester, 'Account');
      await scrollAndTap(tester, find.text('Plans'));

      expect(find.text('ENGLISH DAY'), findsOneWidget);
      expect(find.byKey(const Key('plansLanguage')), findsOneWidget);

      await tester.tap(_plansLanguage('Ikinyarwanda'));
      await settle(tester);
      expect(find.text('KINYARWANDA DAY'), findsOneWidget);
      expect(find.text('ENGLISH DAY'), findsNothing);

      await tester.tap(_plansLanguage('Français'));
      await settle(tester);
      expect(find.text('KINYARWANDA DAY'), findsNothing);
      expect(find.text('No plans available right now.'), findsOneWidget);

      await tester.tap(_plansLanguage('English'));
      await settle(tester);
      expect(find.text('ENGLISH DAY'), findsOneWidget);
    });

    testWidgets('a visitor has the app language for that, so there is no '
        'extra row', (tester) async {
      await pumpApp(tester, saved: {'locale': 'en'}, backend: backend());
      await scrollAndTap(tester, find.byKey(const Key('landingExams')));

      expect(find.text('ENGLISH DAY'), findsOneWidget);
      expect(find.byKey(const Key('plansLanguage')), findsNothing);
    });
  });
}
