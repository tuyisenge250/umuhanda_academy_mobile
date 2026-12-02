import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/local_store.dart';
import '../../core/utils/random_id.dart';

/// Records that a lesson was watched. It goes through the same queue as
/// everything done offline: saved on the phone first, then sent, and sent again
/// if the connection drops. The server merges it, so watching twice, or on two
/// phones, is harmless.
class LessonProgressService {
  const LessonProgressService(this._store);

  final LocalStore _store;

  Future<void> markWatched(String userId, String lessonId) => _store.enqueue(
    userId: userId,
    operationId: newOperationId(),
    type: 'LESSON_PROGRESS',
    payload: {'lessonId': lessonId, 'videoWatched': true},
  );
}

final lessonProgressServiceProvider = Provider<LessonProgressService>(
  (ref) => LessonProgressService(ref.watch(localStoreProvider)),
);
