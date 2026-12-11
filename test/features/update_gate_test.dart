import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backend.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

ResponseBody Function() _policy({required bool required, String? message}) =>
    () => success({
      'platform': 'ANDROID',
      'version': '1.0.0',
      'minimumSupported': '9.0.0',
      'recommended': null,
      'updateRequired': required,
      'updateRecommended': required,
      'message': message,
    });

void main() {
  testWidgets('an unsupported version sees only the update screen', (tester) async {
    final backend = FakeBackend();
    backend.overrides['v1/app/version-policy'] = _policy(required: true);
    await pumpApp(tester, saved: _english, token: fakeToken(), backend: backend);

    expect(find.text('Please update the app'), findsOneWidget);
    expect(find.textContaining('Update the app on Google Play'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing, reason: 'nothing behind it is reachable');
    expect(find.text('TEST STUDENT'), findsNothing);
  });

  testWidgets('the server\'s own message is shown when it has one', (tester) async {
    final backend = FakeBackend();
    backend.overrides['v1/app/version-policy'] = _policy(required: true, message: 'Version 2 is out.');
    await pumpApp(tester, saved: _english, backend: backend);

    expect(find.text('Version 2 is out.'), findsOneWidget);
  });

  testWidgets('a supported version runs normally', (tester) async {
    final app = await pumpApp(tester, saved: _english, token: fakeToken());

    await openTab(tester, 'Account');
    expect(find.text('TEST STUDENT'), findsOneWidget);
    final request = app.backend.requestsTo('v1/app/version-policy').single;
    expect(request.uri.queryParameters['version'], '1.0.0');
    expect(request.headers.containsKey('authorization'), isFalse, reason: 'asked before anyone signs in');
  });

  for (final (name, make) in <(String, ResponseBody Function())>[
    ('a server error', () => failure(500)),
    ('an unexpected answer', () => jsonResponse({'nonsense': true})),
  ]) {
    testWidgets('$name does not lock the student out', (tester) async {
      final backend = FakeBackend();
      backend.overrides['v1/app/version-policy'] = make;
      await pumpApp(tester, saved: _english, token: fakeToken(), backend: backend);

      await openTab(tester, 'Account');
      expect(find.text('TEST STUDENT'), findsOneWidget);
    });
  }

  testWidgets('no connection does not lock the student out', (tester) async {
    final backend = FakeBackend()..offline = true;
    await pumpApp(tester, saved: _english, backend: backend);

    expect(find.text('Please update the app'), findsNothing);
  });
}
