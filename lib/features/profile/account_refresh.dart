import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/connectivity_provider.dart';
import '../account/account_repository.dart';
import '../authentication/auth_controller.dart';
import '../dashboard/student_repository.dart';
import '../lessons/lessons_repository.dart';
import 'language_access.dart';

/// How often an open app asks the server what the student's plans are. A plan
/// can change without the student doing anything: an administrator gives one,
/// a payment is confirmed on another phone, a plan runs out. `null` turns the
/// timer off, which the tests do unless they are about it.
final accountRefreshIntervalProvider = Provider<Duration?>(
  (ref) => const Duration(seconds: 30),
);

/// Keeps what the app shows in step with the student's plans, with nothing for
/// the student to do. While a student is signed in, the server is asked again
///
/// - every [accountRefreshIntervalProvider] while the app is in front,
/// - when the app comes back to the front, and
/// - when the phone gets its connection back.
///
/// Languages follow at once (`accountLanguageSyncProvider` and the language
/// list read the same answer). When the answer is different from the last one,
/// the screens that depend on the plan load again: lessons, exams left, progress
/// and my plan. An answer that did not change costs one small request and
/// nothing else. Watched once, at the top of the app.
final accountRefreshProvider = Provider<void>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return;

  void refresh() => ref.invalidate(languageAccessProvider(userId));

  final front = _Front(onReturn: refresh);
  WidgetsBinding.instance.addObserver(front);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(front));

  final every = ref.watch(accountRefreshIntervalProvider);
  if (every != null) {
    final timer = Timer.periodic(every, (_) {
      if (front.inFront) refresh();
    });
    ref.onDispose(timer.cancel);
  }

  ref.listen<AsyncValue<bool>>(isOnlineProvider, (before, now) {
    if (before?.valueOrNull == false && now.valueOrNull == true) refresh();
  });

  ref.listen<AsyncValue<LanguageAccess>>(languageAccessProvider(userId), (
    before,
    now,
  ) {
    // Only a finished answer is compared, against the last one that finished
    // (the old answer stays on `before` while a new one loads). A first answer,
    // or one without a stamp, changes nothing.
    final was = before?.valueOrNull?.stamp;
    final stamp = now is AsyncData<LanguageAccess> ? now.value.stamp : null;
    if (was == null || stamp == null || was == stamp) return;
    ref
      ..invalidate(lessonsProvider)
      ..invalidate(dashboardProvider)
      ..invalidate(balancesProvider)
      ..invalidate(myPlanProvider);
  });
});

/// Whether the app is in front of the phone, and what to do when it returns.
class _Front with WidgetsBindingObserver {
  _Front({required this.onReturn})
    : inFront = switch (WidgetsBinding.instance.lifecycleState) {
        null || AppLifecycleState.resumed => true,
        _ => false,
      };

  final VoidCallback onReturn;
  bool inFront;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasInFront = inFront;
    inFront = state == AppLifecycleState.resumed;
    if (inFront && !wasInFront) onReturn();
  }
}
