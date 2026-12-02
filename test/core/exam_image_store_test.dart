import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/config/app_config.dart';
import 'package:umuhanda_academy/core/database/app_database.dart';
import 'package:umuhanda_academy/core/database/local_store.dart';
import 'package:umuhanda_academy/core/logging/app_logger.dart';
import 'package:umuhanda_academy/core/network/api_client.dart';
import 'package:umuhanda_academy/features/exams/exam_image.dart';

import '../support/fakes.dart';
import '../support/backend.dart';

void main() {
  late AppDatabase db;
  late LocalStore store;
  late Directory dir;
  late FakeAdapter adapter;
  late ExamImageStore images;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = LocalStore(db);
    dir = Directory.systemTemp.createTempSync('umuhanda_img');
    adapter = FakeAdapter((o) async {
      if (o.uri.path.endsWith('missing.png')) return failure(404);
      return ResponseBody.fromBytes(
        [1, 2, 3, 4, 5],
        200,
        headers: {Headers.contentTypeHeader: ['image/png']},
      );
    });
    final dio = buildDio(
      config: AppConfig.parse('https://api.example.test/api'),
      sessionStore: MemorySessionStore(fakeSession()),
      logger: const AppLogger(verbose: false),
      adapter: adapter,
    );
    images = ExamImageStore(api: ApiClient(dio), store: store, directory: () async => dir);
  });
  tearDown(() async {
    await db.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  const url = 'https://img.example.test/signs/stop.png';

  test('the same address always gets the same id', () {
    expect(ExamImageStore.idFor(url), ExamImageStore.idFor(url));
    expect(ExamImageStore.idFor(url), isNot(ExamImageStore.idFor('$url?x=1')));
  });

  test('a picture is saved once and found again', () async {
    await images.prefetch('u1', [url, url]);

    final file = await images.localFile('u1', url);
    expect(file, isNotNull);
    expect(await file!.readAsBytes(), [1, 2, 3, 4, 5]);
    expect(adapter.requests, hasLength(1), reason: 'duplicates are fetched once');

    await images.prefetch('u1', [url]);
    expect(adapter.requests, hasLength(1), reason: 'already saved');
  });

  test('no login token is sent to the picture host', () async {
    await images.prefetch('u1', [url]);

    final headers = adapter.requests.single.headers;
    expect(headers.containsKey('authorization'), isFalse);
    expect(headers.containsKey('cookie'), isFalse);
  });

  test('one picture failing does not stop the others', () async {
    await images.prefetch('u1', ['https://img.example.test/missing.png', url]);

    expect(await images.localFile('u1', url), isNotNull);
    expect(await images.localFile('u1', 'https://img.example.test/missing.png'), isNull);
  });

  test('a saved picture belongs to one student', () async {
    await images.prefetch('u1', [url]);

    expect(await images.localFile('u2', url), isNull);
  });

  test('a record whose file was removed is treated as not saved', () async {
    await images.prefetch('u1', [url]);
    (await images.localFile('u1', url))!.deleteSync();

    expect(await images.localFile('u1', url), isNull);
  });
}
