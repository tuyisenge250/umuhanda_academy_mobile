import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/widgets/brand_logo.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

void main() {
  testWidgets('starts in Kinyarwanda without localisation errors', (
    tester,
  ) async {
    await pumpApp(tester);

    for (final label in ['Ahabanza', 'Amasomo', 'Ibizamini', 'Konti']) {
      expect(tab(label), findsOneWidget);
    }
    final context = tester.element(find.byType(NavigationBar));
    expect(MaterialLocalizations.of(context), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changes language and remembers it', (tester) async {
    final app = await pumpApp(tester);

    await openTab(tester, 'Konti');
    await tester.tap(find.text('Français'));
    await settle(tester);

    expect(tab('Accueil'), findsOneWidget);
    expect(app.preferences.getString('locale'), 'fr');
    expect(tester.takeException(), isNull);
  });

  testWidgets('restores the saved language', (tester) async {
    await pumpApp(tester, saved: {'locale': 'en'});

    expect(tab('Home'), findsOneWidget);
  });

  testWidgets('every tab opens', (tester) async {
    await pumpApp(tester, saved: {'locale': 'en'});

    for (final label in ['Lessons', 'Exams', 'Account']) {
      await openTab(tester, label);
      expect(find.widgetWithText(AppBar, label), findsOneWidget);
    }
    await openTab(tester, 'Home');
    expect(landingLogIn, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpApp(tester);
    for (final label in ['Amasomo', 'Ibizamini', 'Konti']) {
      await openTab(tester, label);
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('the logo is at the top of the first screens', (tester) async {
    await pumpApp(tester, saved: {'locale': 'en'});

    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.bySemanticsLabel('Umuhanda Academy'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(BrandLogo)).dy, lessThan(60));
    await tester.runAsync(() => rootBundle.load(BrandLogo.asset));

    await tester.tap(landingLogIn);
    await settle(tester);
    expect(find.byType(BrandLogo), findsOneWidget);
  });

  testWidgets('a student sees the logo on the home page', (tester) async {
    await pumpApp(tester, saved: {'locale': 'en'}, token: fakeToken());

    await openTab(tester, 'Home');

    expect(find.byType(BrandLogo), findsOneWidget);
  });

  test('all three languages define the same strings', () {
    Set<String> keys(String code) =>
        (jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
                as Map<String, dynamic>)
            .keys
            .where((key) => !key.startsWith('@'))
            .toSet();

    expect(keys('rw'), keys('en'));
    expect(keys('fr'), keys('en'));
  });
}
