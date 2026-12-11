import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umuhanda_academy/app/app.dart';
import 'package:umuhanda_academy/core/config/app_config.dart';
import 'package:umuhanda_academy/core/connectivity/connectivity_provider.dart';
import 'package:umuhanda_academy/core/database/app_database.dart';
import 'package:umuhanda_academy/core/database/local_store.dart';
import 'package:umuhanda_academy/core/localization/locale_controller.dart';
import 'package:umuhanda_academy/core/network/api_client.dart';
import 'package:umuhanda_academy/core/security/jwt_claims.dart';
import 'package:umuhanda_academy/core/storage/session_store.dart';
import 'package:umuhanda_academy/core/utils/clock.dart';
import 'package:umuhanda_academy/core/utils/external_links.dart';
import 'package:umuhanda_academy/features/exams/exam_image.dart';
import 'package:umuhanda_academy/features/lessons/lesson_detail_repository.dart';
import 'package:umuhanda_academy/features/lessons/lesson_files_service.dart';
import 'package:umuhanda_academy/features/lessons/lesson_video.dart';
import 'package:umuhanda_academy/features/profile/account_refresh.dart';

import 'backend.dart';
import 'fakes.dart';

final testNow = DateTime.utc(2026, 12, 1, 10);

/// Stands in for [LessonFilesService]: keeps the list in the local store and
/// never touches the file system.
class FakeLessonFiles implements LessonFilesService {
  FakeLessonFiles(this._store);

  final LocalStore _store;
  final List<String> downloads = [];
  final List<String> opened = [];
  bool canOpen = true;

  @override
  Future<void> download(String userId, LessonFile file) async {
    downloads.add(file.id);
    await _store.saveFile(
      userId: userId,
      resourceId: file.id,
      title: file.title,
      localPath: '/saved/${file.id}.pdf',
      bytes: 100,
    );
  }

  @override
  Future<DownloadedFile?> saved(String userId, String fileId) =>
      _store.file(userId, fileId);

  @override
  Future<void> remove(String userId, String fileId) =>
      _store.deleteFile(userId, fileId);

  @override
  Future<bool> open(String path) async {
    opened.add(path);
    return canOpen;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for [ExamImageStore] in widget tests: remembers which pictures
/// were asked for and never touches the file system.
class RecordingImageStore implements ExamImageStore {
  final List<String> prefetched = [];

  @override
  Future<void> prefetch(String userId, Iterable<String> urls) async =>
      prefetched.addAll(urls.toSet().where((u) => !prefetched.contains(u)));

  @override
  Future<File?> localFile(String userId, String url) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

typedef TestApp = ({
  SharedPreferences preferences,
  MemorySessionStore tokens,
  FakeBackend backend,
  List<Uri> opened,
  AppDatabase db,
  LocalStore store,
  StreamController<bool> online,
  RecordingImageStore images,
  FakeLessonFiles files,
});

/// Starts the whole app with a fake server, storage and clock.
Future<TestApp> pumpApp(
  WidgetTester tester, {
  Map<String, Object> saved = const {},
  String? token,
  StoredSession? session,
  FakeBackend? backend,
  bool linksOpen = true,
  bool animations = false,
  bool purchases = true,
  DateTime Function()? now,
  Duration? accountRefresh,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: !animations);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  SharedPreferences.setMockInitialValues(saved);
  final preferences = await SharedPreferences.getInstance();
  // `token` is the common case: someone signed in with this access token.
  final claims = token == null ? null : JwtClaims.tryParse(token);
  final tokens = MemorySessionStore(
    session ??
        (token == null
            ? null
            : StoredSession(
                accessToken: token,
                refreshToken: 'refresh-0',
                userId: claims?.userId ?? 'u1',
                accessExpiresAt: claims?.expiresAt ?? DateTime.utc(2027),
                refreshExpiresAt: DateTime.utc(2027, 3),
              )),
  );
  final server = backend ?? FakeBackend();
  final opened = <Uri>[];
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase(NativeDatabase.memory());
  final localStore = LocalStore(db, now: () => testNow);
  final online = StreamController<bool>.broadcast();
  final images = RecordingImageStore();
  final lessonFiles = FakeLessonFiles(localStore);
  addTearDown(() async {
    // Drift's live queries schedule a timer when they are cancelled. Remove the
    // app first and let those timers run, or closing the database waits on
    // them for ever under the test clock.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await online.close();
    await tester.runAsync(db.close);
  });

  await tester.pumpWidget(
    ProviderScope(
      // A new key forces a fresh scope when a test restarts the app.
      key: UniqueKey(),
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig.parse(
            'https://api.example.test/api',
            purchasesEnabled: purchases,
          ),
        ),
        sharedPreferencesProvider.overrideWithValue(preferences),
        sessionStoreProvider.overrideWithValue(tokens),
        appDatabaseProvider.overrideWithValue(db),
        localStoreProvider.overrideWithValue(localStore),
        isOnlineProvider.overrideWith((ref) async* {
          yield true;
          yield* online.stream;
        }),
        // Real file access never completes under the test clock, so pictures
        // are recorded, not saved. ExamImageStore has its own plain test.
        examImageStoreProvider.overrideWithValue(images),
        lessonFilesServiceProvider.overrideWithValue(lessonFiles),
        // A web view cannot run in a widget test: the video is a button that
        // plays "to the end" when pressed.
        lessonVideoBuilderProvider.overrideWithValue(
          (context, youtubeId, onEnded) => ElevatedButton(
            key: Key('video-$youtubeId'),
            onPressed: onEnded,
            child: Text('Video $youtubeId'),
          ),
        ),
        httpClientAdapterProvider.overrideWithValue(server.adapter),
        clockProvider.overrideWithValue(now ?? () => testNow),
        // Off unless a test is about the app keeping up with the plans.
        accountRefreshIntervalProvider.overrideWithValue(accountRefresh),
        linkOpenerProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return linksOpen;
        }),
      ],
      child: const UmuhandaApp(),
    ),
  );
  if (animations) {
    // A moving picture never settles.
    await pumpFrames(tester);
  } else {
    await settle(tester);
  }
  return (
    preferences: preferences,
    tokens: tokens,
    backend: server,
    opened: opened,
    db: db,
    store: localStore,
    online: online,
    images: images,
    files: lessonFiles,
  );
}

/// Lets responses arrive and short transitions finish, without waiting for
/// endless animations.
Future<void> pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The loading placeholder does not animate, so `pumpAndSettle` alone can
/// return before a response has arrived.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
}

Finder tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// The tab that is showing: 0 lessons, 1 exams, 2 progress, 3 account.
int selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

const lessonsTab = 0;
const examsTab = 1;
const progressTab = 2;

/// Opens a tab. A visitor starts on the welcome page, which has no tab bar, so
/// they first press "Browse lessons", as a person would.
Future<void> openTab(WidgetTester tester, String label) async {
  if (find.byType(NavigationBar).evaluate().isEmpty) {
    await scrollAndTap(tester, landingBrowse);
  }
  await tester.tap(tab(label));
  await settle(tester);
}

/// A student's way to buying: Account, then My plan and payments.
Future<void> openMyPlan(WidgetTester tester) async {
  await openTab(tester, 'Account');
  await scrollAndTap(tester, find.text('My plan and payments'));
}

/// The log-in button at the top of the visitor's welcome page.
final landingLogIn = find.byKey(const Key('landingLogIn'));

/// The link on the welcome page that leads into the tabs.
final landingBrowse = find.byKey(const Key('landingBrowse'));

/// Requests that need a signed-in student.
List<String> privateRequests(FakeBackend backend) => [
  for (final request in backend.adapter.requests)
    if (RegExp(
      r'/api/(users/u|subscriptions|results)',
    ).hasMatch(request.uri.path))
      request.uri.path,
];

/// Scrolls a lazy list until [finder] is built and visible, then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).hitTestable().first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}
