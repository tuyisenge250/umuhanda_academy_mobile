import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:umuhanda_academy/core/widgets/boxes.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

Future<TestApp> _signedIn(
  WidgetTester tester, {
  FakeBackend? backend,
  DateTime Function()? now,
}) => pumpApp(
  tester,
  saved: _english,
  token: fakeToken(),
  backend: backend,
  now: now,
);

Future<void> _openExams(WidgetTester tester) => openTab(tester, 'Exams');

/// A phone with no network: the signal says so AND requests fail, as they do
/// for real. (Changing only the signal would leave the server reachable.)
Future<void> _goOffline(WidgetTester tester, TestApp app) async {
  app.backend.offline = true;
  app.online.add(false);
  await settle(tester);
}

Future<void> _logOut(WidgetTester tester) async {
  await openTab(tester, 'Account');
  await scrollAndTap(tester, find.widgetWithText(OutlinedButton, 'Log out'));
}

Future<void> _logIn(WidgetTester tester) async {
  // Logging out leaves them on the account tab, which offers logging in. A message
  // left from before (such as "2 exams ready") can still cover the button.
  await tester.pump(const Duration(seconds: 6));
  await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
  await settle(tester);
  await tester.enterText(find.byKey(const Key('phoneField')), '0780000000');
  await tester.enterText(find.byKey(const Key('passwordField')), 'A1B2C3');
  await scrollAndTap(tester, find.widgetWithText(FilledButton, 'Log in'));
}

Future<void> _goOnline(WidgetTester tester, TestApp app) async {
  app.backend.offline = false;
  app.online.add(true);
  await settle(tester);
}

/// The phone's back gesture. The exam screen has no back arrow of its own: leaving
/// has to go through the "Leave the exam?" question.
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

/// Picks how to take the exam, then accepts its conditions.
Future<void> _choose(WidgetTester tester, String style) async {
  await tester.tap(find.byKey(Key('style-$style')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('rulesStart')));
  await settle(tester);
}

/// Starts an exam, taken 'atEnd' or as a 'chat'.
Future<void> _startExam(WidgetTester tester, {String style = 'atEnd'}) async {
  await scrollAndTap(tester, find.byKey(const Key('examStart')));
  await _choose(tester, style);
}

/// Opens a saved exam. One already begun is not asked about again.
Future<void> _openSaved(WidgetTester tester, {String style = 'atEnd'}) async {
  await scrollAndTap(tester, find.byKey(const Key('offlineTake')));
  if (find.byKey(Key('style-$style')).evaluate().isNotEmpty) {
    await _choose(tester, style);
  }
}

/// Answers in a chat, where the options may be below the edge of the screen.
Future<void> _pick(WidgetTester tester, String option) async {
  final finder = find.byKey(Key('option-$option'));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

Future<void> _chatNext(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('examNext')));
  await tester.pumpAndSettle();
  await _next(tester);
}

Future<void> _leaveExam(WidgetTester tester) async {
  await _systemBack(tester);
  await tester.tap(find.widgetWithText(TextButton, 'Leave'));
  await settle(tester);
}

Future<void> _answer(WidgetTester tester, String option) async {
  await tester.tap(find.byKey(Key('option-$option')));
  await tester.pump();
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('examNext')));
  await settle(tester);
}

/// Answers all three questions (first two with the right option "a").
Future<void> _takeExam(WidgetTester tester, {List<String> picks = const ['o1a', 'o2a', 'o3b']}) async {
  await _answer(tester, picks[0]);
  await _next(tester);
  await _answer(tester, picks[1]);
  await _next(tester);
  await _answer(tester, picks[2]);
}

Future<void> _finishAndSubmit(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('examFinish')));
  await settle(tester);
  await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
  await settle(tester);
}

void main() {
  const reveal = 'v1/examinations/attempts/a1/reveal';
  const submit = 'v1/examinations/attempts/a1/submit';

  group('choosing how to take it', () {
    testWidgets('both ways are offered, and closing the choice spends nothing', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await scrollAndTap(tester, find.byKey(const Key('examStart')));

      expect(find.text('20 minutes. Answers at the end.'), findsOneWidget);
      expect(find.text('No time limit. Instant answers.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('style-atEnd'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('style-chat'))).dy),
        reason: 'the chat is the second option',
      );

      await _systemBack(tester);

      expect(find.text('Chat'), findsNothing);
      expect(app.backend.requestsTo('v1/examinations/attempts'), isEmpty);
      expect(app.backend.attemptsStarted, 0);
    });
  });

  group('exam conditions', () {
    Future<TestApp> chooseOnline(WidgetTester tester, String style) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await scrollAndTap(tester, find.byKey(const Key('examStart')));
      await tester.tap(find.byKey(Key('style-$style')));
      await settle(tester);
      return app;
    }

    testWidgets('are listed before an exam, as on the website', (tester) async {
      final app = await chooseOnline(tester, 'atEnd');

      expect(find.text('Ready for the exam?'), findsOneWidget);
      for (final rule in [
        '1. 20 questions, 20 minutes',
        '2. Pass: 12 of 20',
        '3. One correct answer each',
        '4. Change answers before submitting',
        '5. No changes after submitting',
        'Keep your internet on.',
      ]) {
        expect(find.text(rule), findsOneWidget, reason: rule);
      }
      expect(app.backend.attemptsStarted, 0, reason: 'nothing is spent before Start');
    });

    testWidgets('a chat has its own', (tester) async {
      await chooseOnline(tester, 'chat');

      expect(find.text('1. 20 questions, no time limit'), findsOneWidget);
      expect(find.text('4. Each answer is checked at once'), findsOneWidget);
      expect(find.text('5. No changes after answering'), findsOneWidget);
    });

    testWidgets('"Not ready" starts nothing', (tester) async {
      final app = await chooseOnline(tester, 'atEnd');

      await tester.tap(find.byKey(const Key('rulesNotReady')));
      await settle(tester);

      expect(find.byKey(const Key('examStart')), findsOneWidget);
      expect(app.backend.requestsTo('v1/examinations/attempts'), isEmpty);
    });

    testWidgets('for a saved exam: no internet needed, and "Not ready" keeps the clock stopped', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await scrollAndTap(tester, find.byKey(const Key('offlinePrepare')));
      await scrollAndTap(tester, find.byKey(const Key('offlineTake')));
      await tester.tap(find.byKey(const Key('style-atEnd')));
      await settle(tester);
      expect(find.text('Keep your internet on.'), findsNothing);

      await tester.tap(find.byKey(const Key('rulesNotReady')));
      await settle(tester);

      expect((await app.store.ticket('u1', 'ticket-1-1'))!.startedAt, isNull);
    });
  });

  group('chat exam', () {
    Future<TestApp> startChat(WidgetTester tester, {Set<String> described = const {}}) async {
      final backend = FakeBackend()..described = described;
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await _startExam(tester, style: 'chat');
      return app;
    }

    testWidgets('it has no clock, nothing ends it, and it can be resumed much later', (tester) async {
      var clock = DateTime.utc(2026, 12, 1, 10);
      final app = await _signedIn(tester, now: () => clock);
      await _openExams(tester);
      await _startExam(tester, style: 'chat');

      expect(app.backend.requestsTo('v1/examinations/attempts').single.data, {'untimed': true});
      expect(find.textContaining(RegExp(r'^\d\d:\d\d$')), findsNothing);

      clock = clock.add(const Duration(hours: 3));
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(find.text('Question 1 of 3'), findsOneWidget);
      expect(app.backend.requestsTo(submit), isEmpty);

      await _systemBack(tester);
      expect(find.text('Saved. Continue later.'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Leave'));
      await settle(tester);

      // Opened again from a fresh page, hours later.
      await openTab(tester, 'Account');
      await _openExams(tester);
      await scrollAndTap(tester, find.byKey(const Key('examResume')));
      expect(find.byKey(const Key('chatEnd')), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d\d:\d\d$')), findsNothing);

      await _pick(tester, 'o1a');
      await tester.tap(find.byKey(const Key('chatEnd')));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
      await settle(tester);
      expect(app.backend.requestsTo(submit).single.data, {'answers': {'q1': 'o1a'}});
    });

    testWidgets('one question at a time, and the right answer comes straight back', (tester) async {
      final app = await startChat(tester);
      expect(find.text('Question 1 of 3'), findsOneWidget);
      expect(find.byKey(const Key('examNext')), findsNothing);
      expect(app.backend.requestsTo(reveal), isEmpty);

      await _pick(tester, 'o1b');

      expect(app.backend.requestsTo(reveal).single.data, {'questionId': 'q1', 'optionId': 'o1b'});
      expect(find.text('Answer 1b'), findsOneWidget, reason: 'the student\'s own message');
      expect(find.text('Not correct'), findsOneWidget);
      expect(find.text('The right answer: Answer 1a'), findsOneWidget);
      expect(find.text('Explanation'), findsNothing, reason: 'this question has none');
      expect(find.byKey(const Key('option-o1a')), findsNothing, reason: 'the answer is final');

      await _chatNext(tester);
      expect(find.text('Question 2 of 3'), findsOneWidget);
      expect(find.text('Not correct'), findsOneWidget, reason: 'the chat keeps what was said');

      await _pick(tester, 'o2a');
      expect(find.text('Correct'), findsOneWidget);
      expect(find.textContaining('The right answer'), findsOneWidget, reason: 'only for the wrong one');
    });

    testWidgets('the explanation is short at first, and stays open as the chat goes on', (tester) async {
      final app = await startChat(tester, described: {'q1'});
      app.backend.overrides[reveal] = () => success({
        'questionId': 'q1',
        'selectedOptionId': 'o1a',
        'correctOptionId': 'o1a',
        'isCorrect': true,
        'description': '✅ Answer: A driver.\n📘 The long article text.\n💡 Remember: a short tip.',
      });

      await _pick(tester, 'o1a');

      expect(find.text('Answer: A driver.\nRemember: a short tip.'), findsOneWidget, reason: 'no emoji');
      expect(find.textContaining('long article'), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('explanationMore')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('explanationMore')));
      await settle(tester);
      expect(find.text('The long article text.'), findsOneWidget);

      await _chatNext(tester);
      expect(find.text('The long article text.'), findsOneWidget);
    });

    testWidgets('after the last reply, Finish sends it without asking again', (tester) async {
      final app = await startChat(tester, described: {'q1'});
      await _pick(tester, 'o1a');
      await _chatNext(tester);
      await _pick(tester, 'o2a');
      await _chatNext(tester);
      await _pick(tester, 'o3b');
      expect(find.byKey(const Key('chatEnd')), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('examFinish')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('examFinish')));
      await settle(tester);

      expect(find.text('Submit your answers?'), findsNothing);
      final body = app.backend.requestsTo(submit).single.data as Map;
      expect(body['answers'], {'q1': 'o1a', 'q2': 'o2a', 'q3': 'o3b'});
      expect(find.text('You passed'), findsOneWidget);
    });

    testWidgets('finishing early asks first', (tester) async {
      final app = await startChat(tester);
      await _pick(tester, 'o1a');

      await tester.tap(find.byKey(const Key('chatEnd')));
      await settle(tester);
      expect(find.textContaining('1 of 3 answered'), findsOneWidget);
      expect(app.backend.requestsTo(submit), isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
      await settle(tester);
      expect((app.backend.requestsTo(submit).single.data as Map)['answers'], {'q1': 'o1a'});
    });

    testWidgets('an answer that could not be checked can be sent again', (tester) async {
      final app = await startChat(tester);
      app.backend.overrides[reveal] = () => failure(500);

      await _pick(tester, 'o1b');
      expect(find.textContaining('Tap to retry.'), findsOneWidget);
      expect(find.byKey(const Key('examNext')), findsNothing);

      app.backend.overrides.remove(reveal);
      await _pick(tester, 'o1b');

      expect(find.text('Not correct'), findsOneWidget);
      expect(find.textContaining('try again'), findsNothing);
      expect(app.backend.revealed, {'q1': 'o1b'});
    });

    testWidgets('reopened, it is still a chat and carries on at the next question', (tester) async {
      await startChat(tester);
      await _pick(tester, 'o1c');
      await _leaveExam(tester);

      await scrollAndTap(tester, find.byKey(const Key('examResume')));

      expect(find.byKey(const Key('style-chat')), findsNothing, reason: 'not asked twice');
      expect(find.text('Question 2 of 3'), findsOneWidget);
      expect(find.text('Not correct'), findsOneWidget);
      expect(find.byKey(const Key('option-o2a')), findsOneWidget);
    });
  });

  group('answers at the end', () {
    testWidgets('nothing is told during the exam, and an answer can change', (tester) async {
      final backend = FakeBackend()..described = {'q1', 'q2', 'q3'};
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await _startExam(tester);
      expect(app.backend.requestsTo('v1/examinations/attempts').single.data, isNull);
      expect(find.text('20:00'), findsOneWidget);

      await _answer(tester, 'o1b');
      await _answer(tester, 'o1c');
      await settle(tester);

      expect(find.text('Explanation'), findsNothing);
      expect(find.textContaining('Correct'), findsNothing);
      expect(find.byKey(const Key('option-o1a')), findsOneWidget);
      expect(app.backend.requestsTo(reveal), isEmpty);

      await _leaveExam(tester);
      await scrollAndTap(tester, find.byKey(const Key('examResume')));
      expect(find.byType(RadioGroup<String>), findsOneWidget, reason: 'still the same way');
    });

    testWidgets('the answers and explanations come after submitting', (tester) async {
      final backend = FakeBackend()..described = {'q1'};
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await _startExam(tester);

      await _takeExam(tester);
      await _finishAndSubmit(tester);

      expect((app.backend.requestsTo(submit).single.data as Map)['answers'], {'q1': 'o1a', 'q2': 'o2a', 'q3': 'o3b'});
      await tester.scrollUntilVisible(find.text('Why q1'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
      expect(find.text('Explanation'), findsOneWidget);
      expect(app.backend.requestsTo(reveal), isEmpty);
    });
  });

  group('the exams page', () {
    testWidgets('a guest is asked to log in, and nothing private is requested', (tester) async {
      final app = await pumpApp(tester, saved: _english);

      await _openExams(tester);

      expect(find.text('Log in to take an exam.'), findsOneWidget);
      expect(find.byKey(const Key('examStart')), findsNothing);
      expect(app.backend.requestsTo('v1/entitlements'), isEmpty);
    });

    testWidgets('shows the attempts left and can start an exam', (tester) async {
      await _signedIn(tester);

      await _openExams(tester);

      expect(find.text('7 attempts left'), findsOneWidget);
      final start = tester.widget<FilledButton>(find.byKey(const Key('examStart')));
      expect(start.onPressed, isNotNull);
    });

    testWidgets('with no attempts left the button is off and says why', (tester) async {
      final backend = FakeBackend();
      backend.overrides['v1/entitlements'] = () => success({
        'current': {
          'exam': {'remaining': 0, 'expiresAt': '2026-12-20T00:00:00.000Z', 'active': false},
          'learning': null,
        },
        'history': [],
      });
      await _signedIn(tester, backend: backend);

      await _openExams(tester);

      final start = tester.widget<FilledButton>(find.byKey(const Key('examStart')));
      expect(start.onPressed, isNull);
      expect(find.textContaining('No attempts left'), findsWidgets);
    });

    testWidgets('offline: shows a banner, and starting needs internet', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);

      await _goOffline(tester, app);

      expect(find.textContaining('Offline. Saved items'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('examStart'))).onPressed,
        isNull,
      );
      expect(find.text('Needs internet.'), findsOneWidget);
    });

    testWidgets('past results open a result with the review', (tester) async {
      await _signedIn(tester);
      await _openExams(tester);

      await scrollAndTap(tester, find.text('Past results'));
      expect(find.text('2 out of 3'), findsOneWidget);
      await tester.tap(find.text('2 out of 3'));
      await settle(tester);

      expect(find.text('You passed'), findsOneWidget);
      expect(find.textContaining('1. Question 1?'), findsOneWidget);
    });
  });

  group('taking an exam online', () {
    testWidgets('starts, shows the questions, and grades on the server', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);

      await _startExam(tester);
      expect(find.text('Question 1 of 3'), findsOneWidget);
      expect(find.text('Question 1?'), findsOneWidget);
      await _takeExam(tester);
      await _finishAndSubmit(tester);

      // The server's grading is what is shown.
      expect(find.text('You passed'), findsOneWidget);
      expect(find.text('2 out of 3'), findsOneWidget);
      final submit = app.backend.requestsTo('v1/examinations/attempts/a1/submit').single;
      final body = submit.data as Map;
      expect(body['answers'], {'q1': 'o1a', 'q2': 'o2a', 'q3': 'o3b'});
      for (final key in ['score', 'passed', 'percent']) {
        expect(body.containsKey(key), isFalse, reason: 'the phone sends answers, not a result');
      }
    });

    /// The card of one question in the review, found by its question text.
    Finder reviewCard(String question) => find.ancestor(
      of: find.textContaining(question),
      matching: find.byType(SurfaceBox),
    );

    /// The row of one option, as a finder for the words in it.
    Finder inRow(String option, String words) => find.descendant(
      of: find.ancestor(of: find.text(option), matching: find.byType(Row)).first,
      matching: find.text(words),
    );

    testWidgets('the review lists every option and marks the right one and the pick', (tester) async {
      await _signedIn(tester);
      await _openExams(tester);
      await _startExam(tester);
      await _takeExam(tester); // question 3: picks 3b, the right one is 3a
      await _finishAndSubmit(tester);

      await scrollAndTap(tester, find.textContaining('3. Question 3?'));
      final card = reviewCard('3. Question 3?');
      for (final option in ['Answer 3a', 'Answer 3b', 'Answer 3c']) {
        expect(
          find.descendant(of: card, matching: find.text(option)),
          findsOneWidget,
          reason: '$option is shown, not only the pick and the right one',
        );
      }
      expect(inRow('Answer 3a', 'Correct answer'), findsOneWidget);
      expect(inRow('Answer 3b', 'Your answer'), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Correct answer')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Your answer')), findsOneWidget);
      expect(inRow('Answer 3c', 'Your answer'), findsNothing);
    });

    testWidgets('when the pick was right, one row says both', (tester) async {
      await _signedIn(tester);
      await _openExams(tester);
      await _startExam(tester);
      await _takeExam(tester); // question 1: picks 1a, which is right
      await _finishAndSubmit(tester);

      await scrollAndTap(tester, find.textContaining('1. Question 1?'));
      expect(inRow('Answer 1a', 'Your answer · Correct answer'), findsOneWidget);
      expect(inRow('Answer 1b', 'Your answer · Correct answer'), findsNothing);
    });

    testWidgets('a question left unanswered says so, and still shows its options', (tester) async {
      await _signedIn(tester);
      await _openExams(tester);
      await _startExam(tester);
      await _answer(tester, 'o1a');
      await _next(tester);
      await _next(tester); // question 2 skipped
      await _answer(tester, 'o3a');
      await _finishAndSubmit(tester);

      await scrollAndTap(tester, find.textContaining('2. Question 2?'));
      final card = reviewCard('2. Question 2?');
      expect(find.descendant(of: card, matching: find.text('No answer')), findsOneWidget);
      for (final option in ['Answer 2a', 'Answer 2b', 'Answer 2c']) {
        expect(find.descendant(of: card, matching: find.text(option)), findsOneWidget);
      }
      expect(inRow('Answer 2a', 'Correct answer'), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Your answer')), findsNothing);
    });

    testWidgets('the review fits a small phone with larger text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _signedIn(tester);
      await _openExams(tester);
      await _startExam(tester);
      await _takeExam(tester);
      await _finishAndSubmit(tester);

      await scrollAndTap(tester, find.textContaining('3. Question 3?'));
      await scrollAndTap(tester, find.text('Answer 3c'));
      expect(tester.takeException(), isNull, reason: 'nothing overflows');
    });

    testWidgets('asks before submitting and says how many were answered', (tester) async {
      await _signedIn(tester);
      await _openExams(tester);
      await _startExam(tester);
      await _answer(tester, 'o1a');
      await _next(tester);
      await _next(tester);

      await tester.tap(find.byKey(const Key('examFinish')));
      await settle(tester);

      expect(find.text('1 of 3 answered. Final.'), findsOneWidget);
      await tester.tap(find.text('Keep going'));
      await settle(tester);
      expect(find.text('Question 3 of 3'), findsOneWidget);
    });

    testWidgets('a dropped start can be retried without spending a second attempt', (tester) async {
      final backend = FakeBackend();
      var calls = 0;
      backend.overrides['v1/examinations/attempts'] = () {
        calls++;
        if (calls == 1) throw DioException.connectionError(requestOptions: RequestOptions(), reason: 'dropped');
        return success(backend.attemptJson());
      };
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);

      await _startExam(tester); // fails
      await tester.pump(const Duration(seconds: 5));
      await _startExam(tester); // retried

      final keys = app.backend
          .requestsTo('v1/examinations/attempts')
          .map((r) => r.headers['Idempotency-Key'])
          .toList();
      expect(keys, hasLength(2));
      expect(keys.first, isNotNull);
      expect(keys.last, keys.first, reason: 'same key, so the server returns the same exam');
      expect(find.text('Question 1 of 3'), findsOneWidget);
    });

    testWidgets('a fresh start after success uses a new key', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await _startExam(tester);
      await _systemBack(tester);
      await tester.tap(find.text('Leave'));
      await settle(tester);

      await _startExam(tester);

      final keys = app.backend.requestsTo('v1/examinations/attempts').map((r) => r.headers['Idempotency-Key']).toSet();
      expect(keys, hasLength(2));
    });

    testWidgets('an answer given is kept if the student leaves and resumes', (tester) async {
      await _signedIn(tester);
      await _openExams(tester);
      await _startExam(tester);
      await _answer(tester, 'o1b');
      await _systemBack(tester);
      expect(find.text('Leave the exam?'), findsOneWidget);
      await tester.tap(find.text('Leave'));
      await settle(tester);

      await scrollAndTap(tester, find.byKey(const Key('examResume')));

      expect(find.text('Question 1 of 3'), findsOneWidget);
      // The chosen option is held by the group the tiles sit in.
      final group = tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>));
      expect(group.groupValue, 'o1b');
    });

    testWidgets('a failed submit can be tried again, and nothing is lost', (tester) async {
      final backend = FakeBackend();
      backend.submitOverride = () => throw DioException.connectionError(requestOptions: RequestOptions(), reason: 'offline');
      await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await _startExam(tester);
      await _takeExam(tester);

      await _finishAndSubmit(tester);
      expect(find.text('Check your internet.'), findsOneWidget);
      expect(find.byKey(const Key('examFinish')), findsOneWidget, reason: 'still on the exam');

      backend.submitOverride = null;
      await _finishAndSubmit(tester);

      expect(find.text('You passed'), findsOneWidget);
    });

    testWidgets('an exam whose time ran out says so', (tester) async {
      final backend = FakeBackend();
      backend.submitOverride = () => failure(410, 'ATTEMPT_EXPIRED');
      await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await _startExam(tester);
      await _takeExam(tester);

      await _finishAndSubmit(tester);

      expect(find.text('Time ran out.'), findsOneWidget);
    });

    testWidgets('the countdown runs, and submits by itself at zero', (tester) async {
      var clock = DateTime.utc(2026, 12, 1, 10, 19, 50); // 10 seconds before the server's deadline
      final app = await _signedIn(tester, now: () => clock);
      await _openExams(tester);
      await _startExam(tester);
      expect(find.text('00:10'), findsOneWidget);
      await _answer(tester, 'o1a');

      for (var i = 0; i < 11; i++) {
        clock = clock.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      await settle(tester);

      expect(app.backend.requestsTo('v1/examinations/attempts/a1/submit'), hasLength(1));
      expect(find.text('Your result'), findsOneWidget);
    });

    testWidgets('a result opened without the exam goes back to the exams page', (tester) async {
      await _signedIn(tester);

      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/exam/run');
      await settle(tester);

      expect(find.byKey(const Key('examStart')), findsOneWidget);
    });
  });

  group('exams without internet', () {
    Future<void> prepare(WidgetTester tester) async {
      await scrollAndTap(tester, find.byKey(const Key('offlinePrepare')));
    }

    testWidgets('the server issues them and the phone stores them', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);

      await prepare(tester);

      expect(app.backend.requestsTo('v1/offline/exam-packs'), hasLength(1));
      expect(find.textContaining('2 exams ready'), findsWidgets);
      final stored = await app.store.tickets('u1');
      expect(stored, hasLength(2));
      expect(stored.first.token, startsWith('signed.ticket'));
      // The right answers come along for the chat exam; the options stay unmarked.
      expect(stored.first.questionsJson, isNot(contains('isCorrect')));
      expect(stored.first.questionsJson, contains('correctOptionId'));
    });

    testWidgets('offline chat replies from the phone, and stays answered when reopened', (tester) async {
      final backend = FakeBackend()..described = {'q1'};
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);
      await _openSaved(tester, style: 'chat');
      expect(find.text('Why q1'), findsNothing, reason: 'not before the answer');

      await _pick(tester, 'o1b');

      expect(find.text('Not correct'), findsOneWidget);
      expect(find.text('The right answer: Answer 1a'), findsOneWidget);
      expect(find.text('Why q1'), findsOneWidget);
      expect(find.byKey(const Key('option-o1a')), findsNothing);
      expect(app.backend.requestsTo('v1/examinations/attempts/a1/reveal'), isEmpty);

      await _leaveExam(tester);
      await scrollAndTap(tester, find.byKey(const Key('offlineTake')));

      expect(find.byKey(const Key('style-chat')), findsNothing, reason: 'not asked twice');
      expect(find.text('Why q1'), findsOneWidget);
      expect(find.text('Question 2 of 3'), findsOneWidget);
    });

    testWidgets('offline, a chat has no clock and is sent without a duration', (tester) async {
      var clock = DateTime.utc(2026, 12, 1, 10);
      final app = await _signedIn(tester, now: () => clock);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);
      await _openSaved(tester, style: 'chat');

      expect(find.textContaining(RegExp(r'^\d\d:\d\d$')), findsNothing);
      clock = clock.add(const Duration(hours: 3));
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(await app.store.pending('u1'), isEmpty, reason: 'time does not finish it');

      await _pick(tester, 'o1a');
      await tester.tap(find.byKey(const Key('chatEnd')));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
      await settle(tester);

      final payload = (await app.store.pending('u1')).single.payloadJson;
      expect(payload, contains('o1a'));
      expect(payload, isNot(contains('durationSec')));
    });

    testWidgets('offline with answers at the end, nothing is told during the exam', (tester) async {
      final backend = FakeBackend()..described = {'q1'};
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);
      await _openSaved(tester);

      await tester.tap(find.byKey(const Key('option-o1b')));
      await settle(tester);

      expect(find.text('Why q1'), findsNothing);
      expect(find.textContaining('correct'), findsNothing);
      expect(find.byKey(const Key('option-o1a')), findsOneWidget);
    });

    testWidgets('closing the choice does not start the clock', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await prepare(tester);

      await scrollAndTap(tester, find.byKey(const Key('offlineTake')));
      await _systemBack(tester);

      final ticket = (await app.store.ticket('u1', 'ticket-1-1'))!;
      expect(ticket.status, 'ready');
      expect(ticket.startedAt, isNull);
    });

    testWidgets('an exam saved without its answers cannot be a chat', (tester) async {
      final backend = FakeBackend()..packsWithoutAnswers = true;
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await prepare(tester);

      await scrollAndTap(tester, find.byKey(const Key('offlineTake')));
      expect(find.text('Not for this saved exam.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('style-chat')));
      await settle(tester);
      expect((await app.store.ticket('u1', 'ticket-1-1'))!.status, 'ready');

      await _choose(tester, 'atEnd');
      expect(find.byKey(const Key('option-o1a')), findsOneWidget);
    });

    testWidgets('pictures are fetched ahead so the exam has its signs', (tester) async {
      final backend = FakeBackend()..examImage = 'https://img.example.test/sign.png';
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);

      await prepare(tester);

      expect(app.images.prefetched, ['https://img.example.test/sign.png']);
    });

    testWidgets('taking one offline saves it and queues it, with no result shown', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);

      await _openSaved(tester);
      await _takeExam(tester);
      await _finishAndSubmit(tester);
      expect(find.text('Saved. Result when online.'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await settle(tester);

      expect(find.text('You passed'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('1 waiting to be sent'),
        -200,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );
      expect(find.text('1 waiting to be sent'), findsOneWidget);
      final queued = await app.store.pending('u1');
      expect(queued, hasLength(1));
      expect(queued.single.type, 'EXAM_SUBMIT');
      // It tried once, could not reach the server, and kept the exam.
      expect(queued.single.attempts, 1);
    });

    testWidgets('it is sent when the connection returns, and the server\'s result appears', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);
      await _openSaved(tester);
      await _takeExam(tester);
      await _finishAndSubmit(tester);
      await tester.tap(find.text('Close'));
      await settle(tester);

      await _goOnline(tester, app);

      final sync = app.backend.requestsTo('v1/sync');
      // The first attempt, made while offline, failed; this is the one that got through.
      final op = ((sync.last.data as Map)['operations'] as List).single as Map;
      expect(op['type'], 'EXAM_SUBMIT');
      expect(op['answers'], {'q1': 'o1a', 'q2': 'o2a', 'q3': 'o3b'});
      expect(op['ticketToken'], startsWith('signed.ticket'));
      expect(await app.store.pending('u1'), isEmpty);
      expect(find.text('2 out of 3'), findsOneWidget);
      expect(find.text('You passed'), findsOneWidget);
    });

    testWidgets('the result card stays readable on a small phone with larger text', (tester) async {
      // A 360-wide phone and 1.3x text. The review link is long, and used to leave the
      // score a sliver of width, so it wrapped one letter to a line.
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final app = await _signedIn(tester);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);
      await _openSaved(tester);
      await _takeExam(tester);
      await _finishAndSubmit(tester);
      await tester.tap(find.text('Close'));
      await settle(tester);
      await _goOnline(tester, app);

      for (final label in ['2 out of 3', 'You passed']) {
        final finder = find.text(label);
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find.byType(Scrollable).hitTestable().first,
        );
        // On one line, the text is as tall as the same text laid out without a width limit.
        final paragraph = tester.renderObject<RenderParagraph>(finder);
        final oneLine = TextPainter(
          text: paragraph.text,
          textDirection: TextDirection.ltr,
          textScaler: paragraph.textScaler,
        )..layout();
        expect(
          paragraph.size.height,
          lessThanOrEqualTo(oneLine.height + 1),
          reason: '"$label" must be on one line, not wrapped',
        );
      }
      final review = find.text('Review your answers');
      expect(tester.getRect(review).right, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Send now" sends the queue on request', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);
      await _openSaved(tester);
      await _takeExam(tester);
      await _finishAndSubmit(tester);
      await tester.tap(find.text('Close'));
      await settle(tester);
      app.online.add(true); // the signal says online, but the server cannot be reached
      await settle(tester);
      expect(await app.store.pending('u1'), hasLength(1));

      app.backend.offline = false;
      await scrollAndTap(tester, find.byKey(const Key('syncNow')));

      expect(await app.store.pending('u1'), isEmpty);
    });

    testWidgets('a refusal is shown to the student in plain words', (tester) async {
      final backend = FakeBackend()..syncRefusal = 'TICKET_EXPIRED';
      final app = await _signedIn(tester, backend: backend);
      await _openExams(tester);
      await prepare(tester);
      await _openSaved(tester);
      await _takeExam(tester);
      await _finishAndSubmit(tester);
      await tester.tap(find.text('Close'));
      await settle(tester);

      expect(find.textContaining('Offline exam refused'), findsOneWidget);
      expect(find.textContaining('it was not sent in time'), findsOneWidget);
      expect(await app.store.pending('u1'), isEmpty);
    });

    testWidgets('another student on the same phone does not see them, and the first gets them back', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await prepare(tester);
      expect(find.byKey(const Key('offlineTake')), findsOneWidget);

      await _logOut(tester);
      app.backend.userId = 'u2';
      await _logIn(tester);
      await _openExams(tester);

      expect(find.byKey(const Key('offlineTake')), findsNothing, reason: 'u2 has none');
      expect(await app.store.tickets('u2'), isEmpty);
      expect(await app.store.tickets('u1'), hasLength(2), reason: 'u1\'s are kept for u1');

      await _logOut(tester);
      app.backend.userId = 'u1';
      await _logIn(tester);
      await _openExams(tester);

      expect(find.byKey(const Key('offlineTake')), findsOneWidget);
    });

    testWidgets('logging out warns that an exam has not been sent yet, and keeps it', (tester) async {
      final app = await _signedIn(tester);
      await _openExams(tester);
      await prepare(tester);
      await _goOffline(tester, app);
      await _openSaved(tester);
      await _takeExam(tester);
      await _finishAndSubmit(tester);
      await tester.tap(find.text('Close'));
      await settle(tester);

      await openTab(tester, 'Account');
      final warning = find.text(
        '1 exams not sent. Log in later.',
      );
      await tester.scrollUntilVisible(
        warning,
        300,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );

      expect(warning, findsOneWidget);
      await scrollAndTap(tester, find.widgetWithText(OutlinedButton, 'Log out'));
      expect(await app.store.pending('u1'), hasLength(1), reason: 'signing out does not throw it away');
    });

    testWidgets('an exam that was started keeps its clock if the student leaves and returns', (tester) async {
      var clock = DateTime.utc(2026, 12, 1, 10);
      final app = await _signedIn(tester, now: () => clock);
      await _openExams(tester);
      await prepare(tester);
      await _openSaved(tester);
      await _systemBack(tester);
      await tester.tap(find.text('Leave'));
      await settle(tester);

      final started = (await app.store.ticket('u1', 'ticket-1-1'))!.startedAt;
      clock = clock.add(const Duration(minutes: 5));
      await _openSaved(tester);

      final again = (await app.store.ticket('u1', 'ticket-1-1'))!.startedAt;
      expect(again!.isAtSameMomentAs(started!), isTrue);
      expect(find.text('15:00'), findsOneWidget, reason: '20 minutes minus the 5 already used');
    });
  });
}
