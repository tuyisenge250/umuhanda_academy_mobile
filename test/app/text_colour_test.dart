import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

/// Black, or a grey made from black.
bool _isBlack(Color c) =>
    (c.r - c.g).abs() < 0.01 && (c.g - c.b).abs() < 0.01 && c.r < 0.35;

bool _onSolidButton(Element element) {
  var found = false;
  element.visitAncestorElements((ancestor) {
    found = ancestor.widget is FilledButton;
    return !found;
  });
  return found;
}

/// Checks all text now on screen: black everywhere, except the white label of a
/// solid blue button.
void expectBlackText(WidgetTester tester, String screen) {
  var checked = 0;
  for (final element in find.byType(RichText).evaluate()) {
    // Icons are drawn as text, but they are not words.
    if (element.findAncestorWidgetOfExactType<Icon>() != null) continue;

    void visit(InlineSpan span, TextStyle inherited) {
      if (span is! TextSpan) return;
      final style = inherited.merge(span.style);
      final words = span.text?.trim() ?? '';
      if (words.isNotEmpty) {
        final color = style.color;
        final allowed =
            color != null &&
            (_isBlack(color) ||
                (color == Colors.white && _onSolidButton(element)));
        expect(allowed, isTrue, reason: '$screen: "$words" is $color');
        checked++;
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }

    visit((element.widget as RichText).text, const TextStyle());
  }
  for (final field in tester.widgetList<EditableText>(
    find.byType(EditableText),
  )) {
    expect(_isBlack(field.style.color!), isTrue, reason: '$screen: input');
  }
  expect(checked, greaterThan(0), reason: '$screen showed no text');
}

/// Scrolls through a page, checking each part.
Future<void> _checkPage(WidgetTester tester, String screen) async {
  for (var i = 0; i < 14; i++) {
    expectBlackText(tester, screen);
    final list = find.byType(ListView).hitTestable();
    if (list.evaluate().isEmpty) return;
    await tester.drag(list.first, const Offset(0, -400));
    await settle(tester);
  }
}

void main() {
  testWidgets('every visitor screen uses black text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final backend = FakeBackend()
      ..overrides['v1/auth/login'] = () => failure(403, 'INVALID_PASSWORD');
    await pumpApp(
      tester,
      saved: {'locale': 'en'},
      backend: backend,
      purchases: true,
    );

    await scrollAndTap(tester, find.byKey(const Key('landingExams')));
    expectBlackText(tester, 'exam plans');
    await tester.pageBack();
    await settle(tester);

    await _checkPage(tester, 'first screen');

    await openTab(tester, 'Lessons');
    expectBlackText(tester, 'lessons');
    await tester.tap(find.text('First lesson'));
    await settle(tester);
    expectBlackText(tester, 'locked lesson sheet');
    await tester.tap(find.text('Close'));
    await settle(tester);

    await openTab(tester, 'Exams');
    await _checkPage(tester, 'exams');
    await openTab(tester, 'Account');
    await _checkPage(tester, 'account');

    await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
    expectBlackText(tester, 'sign in');
    await tester.enterText(find.byKey(const Key('phoneField')), '0780000000');
    await tester.enterText(find.byKey(const Key('passwordField')), 'wrong');
    await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
    expectBlackText(tester, 'sign in error');

    await scrollAndTap(tester, find.text('No account yet? See plans'));
    expectBlackText(tester, 'plans');
    await tester.tap(find.text('Lessons and exams'));
    await settle(tester);
    expectBlackText(tester, 'bundle plans');

    await scrollAndTap(tester, find.byKey(const Key('buy-p2')));
    await scrollAndTap(tester, find.text('Continue'));
    expectBlackText(tester, 'payment details with errors');
    await tester.enterText(
      find.byKey(const Key('payPhoneField')),
      '0780000000',
    );
    await tester.enterText(find.byKey(const Key('payNameField')), 'Name');
    await scrollAndTap(tester, find.text('Continue'));
    await scrollAndTap(tester, find.text('Copy code'));
    expectBlackText(tester, 'payment code and message');
    await scrollAndTap(tester, find.text('I have paid'));
    expectBlackText(tester, 'check SMS');
  });

  testWidgets('every student screen uses black text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await pumpApp(
      tester,
      saved: {'locale': 'en'},
      token: fakeToken(),
      purchases: true,
    );

    for (final tabName in ['Lessons', 'Exams', 'Progress', 'Account']) {
      await openTab(tester, tabName);
      await _checkPage(tester, tabName);
    }

    await scrollAndTap(tester, find.text('Log out'));
    expectBlackText(tester, 'after logout');

    // Sign in again to reach the payment confirmation.
    await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('phoneField')), '0780000000');
    await tester.enterText(find.byKey(const Key('passwordField')), 'x');
    await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
    await openMyPlan(tester);
    await scrollAndTap(tester, find.text('Buy or renew a plan'));
    await scrollAndTap(tester, find.byKey(const Key('buy-p1')));
    await scrollAndTap(tester, find.text('Continue'));
    app.backend.attempts = 92;
    await scrollAndTap(tester, find.text('I have paid'));
    expect(find.text('Payment received'), findsOneWidget);
    expectBlackText(tester, 'payment confirmed');
  });

  testWidgets('the exam choice and the chat use black text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final backend = FakeBackend()..described = {'q1'};
    await pumpApp(tester, saved: {'locale': 'en'}, token: fakeToken(), backend: backend);

    await openTab(tester, 'Exams');
    await scrollAndTap(tester, find.byKey(const Key('examStart')));
    expectBlackText(tester, 'exam choice');
    await tester.tap(find.byKey(const Key('style-chat')));
    await settle(tester);
    expectBlackText(tester, 'exam conditions');
    await tester.tap(find.byKey(const Key('rulesStart')));
    await settle(tester);
    expectBlackText(tester, 'chat question');
    await tester.ensureVisible(find.byKey(const Key('option-o1b')));
    await tester.tap(find.byKey(const Key('option-o1b')));
    await settle(tester);
    expectBlackText(tester, 'chat reply');
  });

  testWidgets('every sign-in-only screen uses black text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      saved: {'locale': 'en'},
      token: fakeToken(),
      purchases: false,
    );

    await openTab(tester, 'Account');
    for (final (entry, name) in [
      ('My plan and payments', 'my plan'),
      ('My phones', 'my phones'),
      ('Notifications', 'notifications'),
    ]) {
      await scrollAndTap(tester, find.text(entry));
      await _checkPage(tester, name);
      await tester.pageBack();
      await settle(tester);
    }
    await scrollAndTap(tester, find.text('Plans'));
    await _checkPage(tester, 'plans (read only)');
  });

  testWidgets('a closed language uses black text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // An English plan: Kinyarwanda and English are open, French is closed.
    final backend = FakeBackend()..allowedLanguages = ['RW', 'EN'];
    await pumpApp(
      tester,
      saved: {'locale': 'en'},
      token: fakeToken(),
      backend: backend,
    );

    await openTab(tester, 'Account');
    expect(find.text('Not in your plan'), findsOneWidget);
    expectBlackText(tester, 'account with a closed language');
  });

  testWidgets('the recovery screen uses black text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, saved: {'locale': 'en'});
    await tester.tap(landingLogIn);
    await settle(tester);
    await scrollAndTap(tester, find.byKey(const Key('forgotPasswordLink')));

    await _checkPage(tester, 'recovery');
  });

  testWidgets('failure screens use black text', (tester) async {
    final backend = FakeBackend()..offline = true;
    await pumpApp(
      tester,
      saved: {'locale': 'en'},
      token: fakeToken(),
      backend: backend,
    );

    expectBlackText(tester, 'offline');
  });
}
