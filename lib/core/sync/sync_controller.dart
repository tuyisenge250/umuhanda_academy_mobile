import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/auth_controller.dart';
import '../connectivity/connectivity_provider.dart';
import '../database/app_database.dart';
import '../database/local_store.dart';
import 'sync_service.dart';

/// Sends the queue when it is likely to work: at start-up once signed in, and
/// whenever the phone comes back online. Also on demand ("Send now").
class SyncController extends Notifier<bool> {
  @override
  bool build() {
    ref.listen<bool?>(
      isOnlineProvider.select((v) => v.valueOrNull),
      (previous, online) {
        if (online == true && previous != true) unawaited(flush());
      },
    );
    ref.listen<String?>(currentUserIdProvider, (previous, userId) {
      if (userId != null && userId != previous) unawaited(flush());
    });
    final userId = ref.read(currentUserIdProvider);
    if (userId != null) scheduleMicrotask(flush);
    return false;
  }

  /// True while a send is in progress.
  Future<SyncReport> flush() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || state) return const SyncReport();
    state = true;
    try {
      return await ref.read(syncServiceProvider).flush(userId);
    } finally {
      state = false;
      ref.read(localChangesProvider.notifier).state++;
    }
  }
}

final syncControllerProvider = NotifierProvider<SyncController, bool>(
  SyncController.new,
);

/// Goes up whenever the app changes what is stored on the phone (a sent queue,
/// new offline exams, a finished exam), so the screens that show it read again.
/// Plain reads plus this counter, rather than live database streams, keep the
/// screens simple and leave no background timers behind.
final localChangesProvider = StateProvider<int>((ref) => 0);

void notifyLocalChange(WidgetRef ref) =>
    ref.read(localChangesProvider.notifier).state++;

/// How many operations are waiting to be sent for the signed-in student.
final pendingCountProvider = FutureProvider.autoDispose<int>((ref) async {
  ref.watch(localChangesProvider);
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return 0;
  return ref.watch(localStoreProvider).pendingCount(userId);
});

/// Operations the server refused for good, for the student to see.
final rejectedOperationsProvider =
    FutureProvider.autoDispose<List<PendingOperation>>((ref) async {
      ref.watch(localChangesProvider);
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) return const [];
      return ref.watch(localStoreProvider).rejected(userId);
    });

final ticketsProvider = FutureProvider.autoDispose<List<OfflineTicket>>((
  ref,
) async {
  ref.watch(localChangesProvider);
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final tickets = await ref.watch(localStoreProvider).tickets(userId);
  return tickets..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
});
