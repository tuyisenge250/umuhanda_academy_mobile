import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backend.dart';
import '../support/pump_app.dart';

const _english = {'locale': 'en'};

Future<TestApp> _signedIn(WidgetTester tester, {FakeBackend? backend}) =>
    pumpApp(tester, saved: _english, token: fakeToken(), backend: backend);

Future<void> _openFirstLesson(WidgetTester tester) async {
  await openTab(tester, 'Lessons');
  await tester.tap(find.text('First lesson'));
  await settle(tester);
}

Future<void> _menu(WidgetTester tester, String fileId, String item) async {
  await tester.tap(find.byKey(Key('file-menu-$fileId')));
  await settle(tester);
  await tester.tap(find.text(item).last);
  await settle(tester);
}

Future<void> _offline(WidgetTester tester, TestApp app) async {
  app.backend.offline = true;
  app.online.add(false);
  await settle(tester);
}

void main() {
  group('opening a lesson', () {
    testWidgets('shows the video, the description and the study files', (tester) async {
      await _signedIn(tester);

      await _openFirstLesson(tester);

      expect(find.byKey(const Key('video-yt1')), findsOneWidget);
      expect(find.text('All about road signs.'), findsOneWidget);
      expect(find.text('Signs 1.pdf'), findsOneWidget);
      expect(find.textContaining('120 KB'), findsOneWidget);
    });

    testWidgets('a locked lesson still explains why, and does not open', (tester) async {
      final backend = FakeBackend();
      backend.overrides['lessons'] = () => success({
        'lessons': [
          FakeBackend.lesson('1', 'First lesson', 'Signs', open: true),
          FakeBackend.lesson('2', 'Second lesson', 'Rules', open: false),
        ],
      });
      await _signedIn(tester, backend: backend);
      await openTab(tester, 'Lessons');

      // The second category is further down the path.
      await scrollAndTap(tester, find.text('Second lesson'));

      expect(find.byKey(const Key('video-yt2')), findsNothing);
      expect(find.text('Close'), findsOneWidget);
    });

    testWidgets('a guest can open a free lesson but nothing is recorded', (tester) async {
      final backend = FakeBackend();
      // A free lesson is open to everyone, signed in or not.
      backend.overrides['lessons'] = () => success({
        'lessons': [FakeBackend.lesson('1', 'First lesson', 'Signs', open: true)],
      });
      final app = await pumpApp(tester, saved: _english, backend: backend);
      await openTab(tester, 'Lessons');
      await tester.tap(find.text('First lesson'));
      await settle(tester);

      expect(find.byKey(const Key('video-yt1')), findsOneWidget);
      expect(find.byKey(const Key('markWatched')), findsNothing);
      await tester.tap(find.byKey(const Key('video-yt1')));
      await settle(tester);

      expect(app.backend.requestsTo('v1/sync'), isEmpty);
      expect(await app.store.pending('u1'), isEmpty);
    });

    testWidgets('a lesson that cannot load can be retried', (tester) async {
      final backend = FakeBackend();
      backend.overrides['lessons/1'] = () => failure(500);
      await _signedIn(tester, backend: backend);
      await _openFirstLesson(tester);
      expect(find.text('Try again'), findsOneWidget);

      backend.overrides.remove('lessons/1');
      await tester.tap(find.text('Try again'));
      await settle(tester);

      expect(find.byKey(const Key('video-yt1')), findsOneWidget);
    });
  });

  group('progress', () {
    testWidgets('watching to the end records it and sends it', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);

      await tester.tap(find.byKey(const Key('video-yt1')));
      await settle(tester);

      final sent = app.backend.requestsTo('v1/sync').last;
      final op = ((sent.data as Map)['operations'] as List).single as Map;
      expect(op['type'], 'LESSON_PROGRESS');
      expect(op['lessonId'], '1');
      expect(op['videoWatched'], isTrue);
      expect(op['operationId'], isNotEmpty);
      expect(await app.store.pending('u1'), isEmpty, reason: 'the server accepted it');
      expect(find.text('Watched'), findsOneWidget);
    });

    testWidgets('watching twice records it once', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);

      await tester.tap(find.byKey(const Key('video-yt1')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('video-yt1')));
      await settle(tester);

      expect(app.backend.requestsTo('v1/sync'), hasLength(1));
    });

    testWidgets('there is no way to mark it watched without watching', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);

      expect(find.byKey(const Key('markWatched')), findsNothing);
      expect(find.text('Mark as watched'), findsNothing);
      expect(app.backend.requestsTo('v1/sync'), isEmpty);
    });

    testWidgets('finishing as the connection drops keeps it and sends it later', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);
      app.backend.offline = true;
      await tester.tap(find.byKey(const Key('video-yt1')));
      await settle(tester);

      final queued = await app.store.pending('u1');
      expect(queued, hasLength(1));
      expect(queued.single.type, 'LESSON_PROGRESS');

      app.online.add(false);
      await settle(tester);
      app.backend.offline = false;
      app.online.add(true);
      await settle(tester);

      expect(await app.store.pending('u1'), isEmpty);
    });
  });

  group('study files', () {
    testWidgets('can be saved on the phone, opened from there, and removed', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);
      expect(find.text('Saved on this phone'), findsNothing);

      await _menu(tester, 'f1', 'Save on this phone');
      expect(app.files.downloads, ['f1']);
      expect(find.textContaining('Saved on this phone'), findsOneWidget);
      expect(await app.store.file('u1', 'f1'), isNotNull);

      await _menu(tester, 'f1', 'Open');
      expect(app.files.opened, ['/saved/f1.pdf']);

      await _menu(tester, 'f1', 'Remove from this phone');
      expect(await app.store.file('u1', 'f1'), isNull);
      expect(find.textContaining('Saved on this phone'), findsNothing);
    });

    testWidgets('an unsaved file opens from the website', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);

      await _menu(tester, 'f1', 'Open');

      expect(app.opened.single.toString(), 'https://files.example.test/signs1.pdf');
    });

    testWidgets('a file no app can open says so', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);
      await _menu(tester, 'f1', 'Save on this phone');
      app.files.canOpen = false;

      await _menu(tester, 'f1', 'Open');

      expect(find.text('No app can open this file.'), findsOneWidget);
    });

    testWidgets('offline: the video gives way to a message, and saved files still open', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);
      await _menu(tester, 'f1', 'Save on this phone');

      await _offline(tester, app);

      expect(find.byKey(const Key('video-yt1')), findsNothing);
      expect(find.textContaining('Video needs internet'), findsOneWidget);
      await _menu(tester, 'f1', 'Open');
      expect(app.files.opened, ['/saved/f1.pdf']);
    });

    testWidgets('offline: an unsaved file cannot be saved, and says why', (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);

      await _offline(tester, app);

      expect(find.textContaining('Saving needs internet.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('file-menu-f1')));
      await settle(tester);
      expect(find.text('Save on this phone'), findsNothing);
    });

    testWidgets("one student's saved files are not offered to the next", (tester) async {
      final app = await _signedIn(tester);
      await _openFirstLesson(tester);
      await _menu(tester, 'f1', 'Save on this phone');
      expect(await app.store.file('u1', 'f1'), isNotNull);

      expect(await app.store.file('u2', 'f1'), isNull);
    });
  });
}
