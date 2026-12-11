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

    // A visitor starts on the welcome page; its link leads into the tabs.
    await tester.tap(landingBrowse);
    await settle(tester);
    for (final label in ['Amasomo', 'Ibizamini', 'Iterambere', 'Konti']) {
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

    expect(tab('Cours'), findsOneWidget);
    expect(app.preferences.getString('locale'), 'fr');
    expect(tester.takeException(), isNull);
  });

  testWidgets('restores the saved language', (tester) async {
    await pumpApp(tester, saved: {'locale': 'en'});

    expect(find.text('Lessons and exams'), findsOneWidget);
    await tester.tap(landingBrowse);
    await settle(tester);
    expect(tab('Lessons'), findsOneWidget);
  });

  testWidgets('every tab opens', (tester) async {
    await pumpApp(tester, saved: {'locale': 'en'});

    for (final label in ['Lessons', 'Exams', 'Progress', 'Account']) {
      await openTab(tester, label);
      expect(find.widgetWithText(AppBar, label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpApp(tester);
    for (final label in ['Amasomo', 'Ibizamini', 'Iterambere', 'Konti']) {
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

  testWidgets('the tabs are in this order', (tester) async {
    await pumpApp(tester, saved: {'locale': 'en'}, token: fakeToken());

    final labels = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .map((d) => d.label);
    expect(labels, ['Lessons', 'Exams', 'Progress', 'Account']);
    expect(selectedTab(tester), examsTab, reason: 'a student starts on the exams');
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
