import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/config/app_config.dart';
import 'package:umuhanda_academy/core/database/app_database.dart';
import 'package:umuhanda_academy/core/database/local_store.dart';
import 'package:umuhanda_academy/core/logging/app_logger.dart';
import 'package:umuhanda_academy/core/network/api_client.dart';
import 'package:umuhanda_academy/features/lessons/lesson_detail_repository.dart';
import 'package:umuhanda_academy/features/lessons/lesson_files_service.dart';

import '../support/backend.dart';
import '../support/fakes.dart';

void main() {
  late AppDatabase db;
  late LocalStore store;
  late Directory dir;
  late FakeAdapter adapter;
  late LessonFilesService service;

  const file = LessonFile(id: 'f1', title: 'Signs.pdf', url: 'https://files.example.test/signs.pdf', sizeKb: 1);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = LocalStore(db);
    dir = Directory.systemTemp.createTempSync('umuhanda_files');
    adapter = FakeAdapter((o) async => ResponseBody.fromBytes([37, 80, 68, 70], 200));
    final dio = buildDio(
      config: AppConfig.parse('https://api.example.test/api'),
      sessionStore: MemorySessionStore(fakeSession()),
      logger: const AppLogger(verbose: false),
      adapter: adapter,
    );
    service = LessonFilesService(api: ApiClient(dio), store: store, directory: () async => dir);
  });
  tearDown(() async {
    await db.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('saves the file under the student and remembers it', () async {
    await service.download('u1', file);

    final row = await service.saved('u1', 'f1');
    expect(row, isNotNull);
    expect(row!.localPath, contains('/u1/'));
    expect(await File(row.localPath).readAsBytes(), [37, 80, 68, 70]);
    expect(row.bytes, 4);
  });

  test('no login token goes to the file host', () async {
    await service.download('u1', file);

    expect(adapter.requests.single.headers.containsKey('authorization'), isFalse);
    expect(adapter.requests.single.headers.containsKey('cookie'), isFalse);
  });

  test('another student does not get the first student\'s copy', () async {
    await service.download('u1', file);

    expect(await service.saved('u2', 'f1'), isNull);
  });

  test('removing deletes the file itself, not just the entry', () async {
    await service.download('u1', file);
    final path = (await service.saved('u1', 'f1'))!.localPath;

    await service.remove('u1', 'f1');

    expect(File(path).existsSync(), isFalse);
    expect(await service.saved('u1', 'f1'), isNull);
  });

  test('a file that went missing is forgotten, not offered', () async {
    await service.download('u1', file);
    File((await service.saved('u1', 'f1'))!.localPath).deleteSync();

    expect(await service.saved('u1', 'f1'), isNull);
    expect(await store.file('u1', 'f1'), isNull);
  });

  test('an awkward id cannot write outside the student\'s folder', () async {
    const sneaky = LessonFile(id: '../../evil', title: 'x', url: 'https://files.example.test/x.pdf');

    await service.download('../u1', sneaky);

    final row = (await store.file('../u1', '../../evil'))!;
    expect(row.localPath.startsWith(dir.path), isTrue);
    expect(row.localPath, isNot(contains('..')));
  });

  test('a failed download leaves nothing behind', () async {
    adapter = FakeAdapter((o) async => ResponseBody.fromString('no', 404));
    final dio = buildDio(
      config: AppConfig.parse('https://api.example.test/api'),
      sessionStore: MemorySessionStore(fakeSession()),
      logger: const AppLogger(verbose: false),
      adapter: adapter,
    );
    service = LessonFilesService(api: ApiClient(dio), store: store, directory: () async => dir);

    await expectLater(service.download('u1', file), throwsA(anything));

    expect(await store.file('u1', 'f1'), isNull);
  });
}
