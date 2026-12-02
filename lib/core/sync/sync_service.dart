import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/local_store.dart';
import '../exceptions/app_failure.dart';
import '../network/api_client.dart';

/// What one attempt to send the queue achieved.
class SyncReport {
  const SyncReport({
    this.applied = 0,
    this.rejected = 0,
    this.stillPending = 0,
    this.offline = false,
  });

  final int applied;
  final int rejected;
  final int stillPending;

  /// The attempt could not reach the server. Nothing was lost; it will be
  /// tried again.
  final bool offline;
}

/// Sends what the student did offline.
///
/// The rules that keep it safe:
/// - An operation leaves the queue only when the server says it was applied or
///   refused. A dropped connection, a crash or a server error leaves it queued.
/// - Every operation has its own id, so sending it again (because the answer
///   was lost) cannot apply it twice: the server returns the first outcome.
/// - A refusal is kept and shown to the student, not dropped.
/// - The phone never works out a score. The server grades and answers.
class SyncService {
  SyncService({required this.api, required this.store});

  final ApiClient api;
  final LocalStore store;

  bool _running = false;

  Future<SyncReport> flush(String userId) async {
    if (_running) return const SyncReport(); // one send at a time
    _running = true;
    try {
      final ops = await store.pending(userId);
      if (ops.isEmpty) return const SyncReport();

      final Json data;
      try {
        data = await api.post(
          'v1/sync',
          body: {'operations': ops.map(_body).toList()},
        );
      } on NetworkFailure {
        await store.noteAttempt(ops.map((o) => o.operationId));
        return SyncReport(stillPending: ops.length, offline: true);
      } on AppFailure {
        // Signed out, busy server, rate limit: keep everything for later.
        await store.noteAttempt(ops.map((o) => o.operationId));
        return SyncReport(stillPending: ops.length);
      }

      final results = {
        for (final r in data.requireObjects('results'))
          r.require<String>('operationId'): r,
      };
      var applied = 0, rejected = 0;
      for (final op in ops) {
        final r = results[op.operationId];
        if (r == null) continue; // no answer for it: stays queued
        switch (r.require<String>('status')) {
          case 'APPLIED':
            await _applied(op, r);
            applied++;
          case _:
            await _refused(op, r);
            rejected++;
        }
      }
      final left = await store.pending(userId);
      return SyncReport(
        applied: applied,
        rejected: rejected,
        stillPending: left.length,
      );
    } finally {
      _running = false;
    }
  }

  Map<String, Object?> _body(PendingOperation op) => {
    ...(jsonDecode(op.payloadJson) as Map).cast<String, Object?>(),
    'operationId': op.operationId,
    'type': op.type,
  };

  Future<void> _applied(PendingOperation op, Json result) async {
    if (op.type == 'EXAM_SUBMIT') {
      final ticketId = (jsonDecode(op.payloadJson) as Map)['ticketId'] as String;
      await store.markTicketSynced(ticketId, jsonEncode(result['result']));
    }
    await store.removeOperation(op.operationId);
  }

  Future<void> _refused(PendingOperation op, Json result) async {
    final error = result.optional<Json>('error');
    final code = error?.optional<String>('code') ?? 'REJECTED';
    if (op.type == 'EXAM_SUBMIT') {
      final ticketId = (jsonDecode(op.payloadJson) as Map)['ticketId'] as String;
      await store.markTicketRejected(ticketId, code);
    }
    await store.rejectOperation(op.operationId, code);
  }
}

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(
    api: ref.watch(apiClientProvider),
    store: ref.watch(localStoreProvider),
  ),
);
