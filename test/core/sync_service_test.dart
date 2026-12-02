import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/config/app_config.dart';
import 'package:umuhanda_academy/core/database/app_database.dart';
import 'package:umuhanda_academy/core/database/local_store.dart';
import 'package:umuhanda_academy/core/logging/app_logger.dart';
import 'package:umuhanda_academy/core/network/api_client.dart';
import 'package:umuhanda_academy/core/sync/sync_service.dart';

import '../support/backend.dart';
import '../support/fakes.dart';

void main() {
  late AppDatabase db;
  late LocalStore store;
  late FakeAdapter adapter;
  late SyncService sync;
  late Future<ResponseBody> Function(RequestOptions) respond;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = LocalStore(db, now: () => DateTime.utc(2026, 12, 1, 10));
    adapter = FakeAdapter((o) => respond(o));
    final dio = buildDio(
      config: AppConfig.parse('https://api.example.test/api'),
      sessionStore: MemorySessionStore(fakeSession()),
      logger: const AppLogger(verbose: false),
      adapter: adapter,
      now: () => DateTime.utc(2026, 12, 1, 10),
    );
    sync = SyncService(api: ApiClient(dio), store: store);
  });
  tearDown(() => db.close());

  /// A finished offline exam waiting to be sent. Returns its operation id.
  Future<String> queueExam(String user, String ticket) async {
    await store.saveTickets(user, 'pack', [
      (ticketId: ticket, token: 'tok-$ticket', questionsJson: '[]', expiresAt: DateTime.utc(2026, 12, 5)),
    ]);
    return store.finishTicket(userId: user, ticketId: ticket, answers: {'q': 'o'}, durationSec: 600);
  }

  ResponseBody serverSays(List<Map<String, Object?>> results) => success({'results': results});

  Map<String, Object?> applied(String id, {bool duplicate = false}) => {
    'operationId': id,
    'status': 'APPLIED',
    if (duplicate) 'duplicate': true,
    'result': {'resultId': 'r-$id', 'score': 15, 'total': 20, 'percent': 75, 'passed': true, 'review': <Object>[]},
  };

  Map<String, Object?> refused(String id, String code) => {
    'operationId': id,
    'status': 'REJECTED',
    'error': {'code': code, 'message': 'x'},
  };

  group('sending', () {
    test('sends the stored answers with the operation id and nothing else', () async {
      final op = await queueExam('u1', 't1');
      respond = (_) async => serverSays([applied(op)]);

      await sync.flush('u1');

      final sent = (adapter.requests.single.data as Map)['operations'] as List;
      expect(sent.single, {
        'operationId': op,
        'type': 'EXAM_SUBMIT',
        'ticketId': 't1',
        'ticketToken': 'tok-t1',
        'answers': {'q': 'o'},
        'durationSec': 600,
      });
    });

    test('a result from the server completes the ticket and empties the queue', () async {
      final op = await queueExam('u1', 't1');
      respond = (_) async => serverSays([applied(op)]);

      final report = await sync.flush('u1');

      expect(report.applied, 1);
      expect(await store.pending('u1'), isEmpty);
      final ticket = (await store.ticket('u1', 't1'))!;
      expect(ticket.status, 'synced');
      expect(jsonDecode(ticket.resultJson!)['score'], 15, reason: 'the server\'s score, not the phone\'s');
    });

    test('with nothing queued it makes no request', () async {
      respond = (_) async => throw StateError('should not be called');

      final report = await sync.flush('u1');

      expect(report.applied, 0);
      expect(adapter.requests, isEmpty);
    });

    test('only the signed-in student\'s work is sent', () async {
      final mine = await queueExam('u1', 't1');
      await queueExam('u2', 't2');
      respond = (_) async => serverSays([applied(mine)]);

      await sync.flush('u1');

      expect(((adapter.requests.single.data as Map)['operations'] as List), hasLength(1));
      expect(await store.pending('u2'), hasLength(1), reason: 'u2\'s exam waits for u2');
    });

    test('at most 50 operations go in one request; the rest follow', () async {
      final ids = [for (var i = 0; i < 60; i++) 'op-$i'];
      for (final id in ids) {
        await store.enqueue(userId: 'u1', operationId: id, type: 'LESSON_PROGRESS', payload: {'lessonId': 'l'});
      }
      respond = (o) async => serverSays([
        for (final op in (o.data as Map)['operations'] as List) applied((op as Map)['operationId'] as String),
      ]);

      await sync.flush('u1');
      expect(((adapter.requests.first.data as Map)['operations'] as List), hasLength(50));
      expect(await store.pending('u1'), hasLength(10));
      await sync.flush('u1');
      expect(await store.pending('u1'), isEmpty);
    });

    test('two sends at once make one request', () async {
      final op = await queueExam('u1', 't1');
      respond = (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
        return serverSays([applied(op)]);
      };

      await Future.wait([sync.flush('u1'), sync.flush('u1')]);

      expect(adapter.requests, hasLength(1));
    });
  });

  group('when sending fails, nothing is lost', () {
    test('offline: the queue is untouched and the attempt is counted', () async {
      final op = await queueExam('u1', 't1');
      respond = (o) async => throw DioException.connectionError(requestOptions: o, reason: 'offline');

      final report = await sync.flush('u1');

      expect(report.offline, isTrue);
      expect(report.stillPending, 1);
      final queued = (await store.pending('u1')).single;
      expect(queued.operationId, op);
      expect(queued.attempts, 1);
      expect((await store.ticket('u1', 't1'))!.status, 'answered');
    });

    for (final status in [500, 503, 429, 401]) {
      test('HTTP $status keeps everything queued', () async {
        await queueExam('u1', 't1');
        respond = (_) async => failure(status);

        final report = await sync.flush('u1');

        expect(report.stillPending, 1);
        expect(await store.pending('u1'), hasLength(1));
      });
    }

    test('the server applied it but the answer was lost: sending again is safe', () async {
      final op = await queueExam('u1', 't1');
      respond = (o) async => throw DioException.connectionError(requestOptions: o, reason: 'dropped');
      await sync.flush('u1');
      expect(await store.pending('u1'), hasLength(1));

      // The server recognises the operation id and returns the first outcome.
      respond = (_) async => serverSays([applied(op, duplicate: true)]);
      final report = await sync.flush('u1');

      expect(report.applied, 1);
      expect(await store.pending('u1'), isEmpty);
      expect(
        (adapter.requests.first.data as Map)['operations'][0]['operationId'],
        (adapter.requests.last.data as Map)['operations'][0]['operationId'],
        reason: 'the same operation id both times',
      );
    });

    test('an operation the server did not mention stays queued', () async {
      final a = await queueExam('u1', 't1');
      await queueExam('u1', 't2');
      respond = (_) async => serverSays([applied(a)]);

      final report = await sync.flush('u1');

      expect(report.applied, 1);
      expect(report.stillPending, 1);
    });
  });

  group('when the server refuses', () {
    test('the refusal is kept for the student, the ticket is marked, and it is not sent again', () async {
      final op = await queueExam('u1', 't1');
      respond = (_) async => serverSays([refused(op, 'TICKET_EXPIRED')]);

      final report = await sync.flush('u1');

      expect(report.rejected, 1);
      expect(await store.pending('u1'), isEmpty, reason: 'no longer retried');
      final ticket = (await store.ticket('u1', 't1'))!;
      expect(ticket.status, 'rejected');
      expect(ticket.rejectReason, 'TICKET_EXPIRED');
      final rejected = await (db.select(db.pendingOperations)..where((t) => t.status.equals('rejected'))).get();
      expect(rejected.single.lastError, 'TICKET_EXPIRED');

      await sync.flush('u1');
      expect(adapter.requests, hasLength(1), reason: 'not resent');
    });

    test('one refusal does not hold up the others', () async {
      final a = await queueExam('u1', 't1');
      final b = await queueExam('u1', 't2');
      respond = (_) async => serverSays([refused(a, 'TICKET_ALREADY_USED'), applied(b)]);

      final report = await sync.flush('u1');

      expect((report.applied, report.rejected), (1, 1));
      expect((await store.ticket('u1', 't2'))!.status, 'synced');
    });

    test('a refused lesson update is recorded without touching exams', () async {
      await store.enqueue(userId: 'u1', operationId: 'p1', type: 'LESSON_PROGRESS', payload: {'lessonId': 'x'});
      respond = (_) async => serverSays([refused('p1', 'LESSON_LOCKED')]);

      final report = await sync.flush('u1');

      expect(report.rejected, 1);
    });
  });
}
