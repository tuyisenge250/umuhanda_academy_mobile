import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/core/database/app_database.dart';
import 'package:umuhanda_academy/core/database/local_store.dart';

void main() {
  late AppDatabase db;
  late LocalStore store;
  var now = DateTime.utc(2026, 12, 1, 10);

  setUp(() {
    now = DateTime.utc(2026, 12, 1, 10);
    db = AppDatabase(NativeDatabase.memory());
    store = LocalStore(db, now: () => now);
  });
  tearDown(() => db.close());

  Future<void> giveTicket(String user, String id, {String token = 'signed.ticket'}) =>
      store.saveTickets(user, 'pack-1', [
        (
          ticketId: id,
          token: token,
          questionsJson: jsonEncode([
            {'id': 'q1', 'question': 'Q?', 'options': <Object>[]},
          ]),
          expiresAt: now.add(const Duration(hours: 72)),
        ),
      ]);

  test('updating the app adds the exam style and keeps what was saved', () async {
    // The drafts table as the first version created it.
    final old = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE exam_drafts (attempt_id TEXT NOT NULL PRIMARY KEY, '
            'user_id TEXT NOT NULL, answers_json TEXT NOT NULL, updated_at INTEGER NOT NULL)',
          );
          raw.execute("INSERT INTO exam_drafts VALUES ('a1', 'u1', '{\"q1\":\"o1\"}', 0)");
          raw.userVersion = 1;
        },
      ),
    );
    addTearDown(old.close);
    final store = LocalStore(old, now: () => now);

    expect(await store.loadDraft('u1', 'a1'), {'q1': 'o1'});
    expect(await store.draftStyle('u1', 'a1'), isNull);

    await store.saveDraft('u1', 'a1', {'q1': 'o2'}, style: 'chat');
    await store.saveDraft('u1', 'a1', {'q1': 'o3'});
    expect(await store.draftStyle('u1', 'a1'), 'chat', reason: 'saving an answer keeps it');
    expect(await store.loadDraft('u1', 'a1'), {'q1': 'o3'});
  });

  test('after 25 minutes a timed exam is no longer offered, but a chat is', () async {
    await store.saveDraft('u1', 'chat-1', {}, style: 'chat');
    now = now.add(const Duration(minutes: 1));
    await store.saveDraft('u1', 'timed-1', {}, style: 'atEnd');
    expect(await store.openOnlineDraft('u1'), 'timed-1');

    now = now.add(const Duration(days: 2));
    expect(await store.openOnlineDraft('u1'), 'chat-1');
    expect(await store.openOnlineDraft('u2'), isNull);
  });

  group('finishing an offline exam', () {
    test('saves the answers and queues them in one step', () async {
      await giveTicket('u1', 't1');
      await store.startTicket('u1', 't1');

      final opId = await store.finishTicket(
        userId: 'u1',
        ticketId: 't1',
        answers: {'q1': 'o1'},
        durationSec: 700,
      );

      final ticket = (await store.ticket('u1', 't1'))!;
      expect(ticket.status, 'answered');
      expect(jsonDecode(ticket.answersJson!), {'q1': 'o1'});
      final queued = await store.pending('u1');
      expect(queued.single.operationId, opId);
      expect(queued.single.type, 'EXAM_SUBMIT');
      final payload = jsonDecode(queued.single.payloadJson) as Map;
      expect(payload['ticketId'], 't1');
      expect(payload['ticketToken'], 'signed.ticket');
      expect(payload['answers'], {'q1': 'o1'});
      // The phone sends answers, never a result.
      for (final key in ['score', 'passed', 'percent']) {
        expect(payload.containsKey(key), isFalse, reason: key);
      }
    });

    test('an exam can only be finished once, and queues only once', () async {
      await giveTicket('u1', 't1');
      await store.finishTicket(userId: 'u1', ticketId: 't1', answers: {'q1': 'o1'}, durationSec: 1);

      await expectLater(
        store.finishTicket(userId: 'u1', ticketId: 't1', answers: {'q1': 'o2'}, durationSec: 1),
        throwsStateError,
      );

      expect(await store.pending('u1'), hasLength(1));
      expect(jsonDecode((await store.ticket('u1', 't1'))!.answersJson!), {'q1': 'o1'});
    });

    test('a failure leaves nothing half done', () async {
      await expectLater(
        store.finishTicket(userId: 'u1', ticketId: 'missing', answers: {}, durationSec: 1),
        throwsStateError,
      );

      expect(await store.pending('u1'), isEmpty);
    });

    test('another student cannot finish this ticket', () async {
      await giveTicket('u1', 't1');

      await expectLater(
        store.finishTicket(userId: 'u2', ticketId: 't1', answers: {}, durationSec: 1),
        throwsStateError,
      );

      expect((await store.ticket('u1', 't1'))!.status, 'ready');
      expect(await store.pending('u1'), isEmpty);
    });
  });

  group('the exam clock', () {
    test('starts the first time the exam is opened and never restarts', () async {
      await giveTicket('u1', 't1');

      final first = (await store.startTicket('u1', 't1'))!;
      now = now.add(const Duration(minutes: 7));
      final second = (await store.startTicket('u1', 't1'))!;

      // Compared as instants: the database hands the time back in local time.
      expect(
        first.startedAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 1, 10)),
        isTrue,
      );
      expect(
        second.startedAt!.isAtSameMomentAs(first.startedAt!),
        isTrue,
        reason: 'leaving does not buy time',
      );
      expect(second.status, 'started');
    });

    test('an exam that was already answered cannot be reopened', () async {
      await giveTicket('u1', 't1');
      await store.finishTicket(userId: 'u1', ticketId: 't1', answers: {}, durationSec: 1);

      final t = (await store.startTicket('u1', 't1'))!;

      expect(t.status, 'answered');
    });
  });

  group('one student never sees another student\'s data', () {
    test('tickets, queue and drafts are separate', () async {
      await giveTicket('u1', 't1');
      await giveTicket('u2', 't2');
      await store.enqueue(userId: 'u1', operationId: 'op1', type: 'LESSON_PROGRESS', payload: {'a': 1});
      await store.saveDraft('u1', 'attempt-1', {'q': 'o'});

      expect((await store.tickets('u2')).map((t) => t.ticketId), ['t2']);
      expect(await store.pending('u2'), isEmpty);
      expect(await store.loadDraft('u2', 'attempt-1'), isNull);
      expect(await store.ticket('u2', 't1'), isNull);
    });

    test('queued work survives a sign-out and belongs to its student', () async {
      await store.enqueue(userId: 'u1', operationId: 'op1', type: 'LESSON_PROGRESS', payload: {});

      expect(await store.pending('u1'), hasLength(1), reason: 'still there when u1 returns');
      expect(await store.pending('u2'), isEmpty);
    });
  });

  group('answers given so far', () {
    test('are saved and restored', () async {
      await store.saveDraft('u1', 'a1', {'q1': 'o1'});
      await store.saveDraft('u1', 'a1', {'q1': 'o2', 'q2': 'o3'});

      expect(await store.loadDraft('u1', 'a1'), {'q1': 'o2', 'q2': 'o3'});
    });

    test('an open online exam is found, an old or offline one is not', () async {
      await giveTicket('u1', 'offline-ticket');
      await store.saveDraft('u1', 'offline-ticket', {});
      expect(await store.openOnlineDraft('u1'), isNull, reason: 'offline drafts belong to tickets');

      await store.saveDraft('u1', 'online-attempt', {});
      expect(await store.openOnlineDraft('u1'), 'online-attempt');

      now = now.add(const Duration(minutes: 30));
      expect(await store.openOnlineDraft('u1'), isNull, reason: 'the exam is over by now');
    });

    test('can be cleared', () async {
      await store.saveDraft('u1', 'a1', {'q1': 'o1'});
      await store.clearDraft('u1', 'a1');

      expect(await store.loadDraft('u1', 'a1'), isNull);
    });
  });

  test('the pending count follows the queue', () async {
    final counts = <int>[];
    final sub = store.watchPendingCount('u1').listen(counts.add);
    await Future<void>.delayed(Duration.zero);
    await store.enqueue(userId: 'u1', operationId: 'a', type: 'X', payload: {});
    await store.enqueue(userId: 'u1', operationId: 'b', type: 'X', payload: {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await store.removeOperation('a');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await sub.cancel();

    expect(counts.last, 1);
    expect(counts, contains(2));
  });

  test('downloaded files are per student and can be removed', () async {
    await store.saveFile(userId: 'u1', resourceId: 'r1', title: 'Signs', localPath: '/p/r1.pdf', bytes: 10);

    expect(await store.file('u1', 'r1'), isNotNull);
    expect(await store.file('u2', 'r1'), isNull);
    await store.deleteFile('u1', 'r1');
    expect(await store.file('u1', 'r1'), isNull);
  });
}
