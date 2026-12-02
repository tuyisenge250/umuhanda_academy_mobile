import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/locale_controller.dart';
import '../../core/network/session_events.dart';
import 'auth_repository.dart';

sealed class AuthState {
  const AuthState();
}

final class SignedOut extends AuthState {
  const SignedOut({this.sessionExpired = false});

  /// True when the student was signed in and the session ran out.
  final bool sessionExpired;
}

final class SignedIn extends AuthState {
  const SignedIn(this.session);

  final Session session;
}

class AuthController extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = ref.watch(sessionExpiredEventsProvider).stream.listen((
      _,
    ) {
      state = const AsyncData(SignedOut(sessionExpired: true));
    });
    ref.onDispose(subscription.cancel);

    final restored = await repository.restore();
    final session = restored.session;
    return session == null
        ? SignedOut(sessionExpired: restored.expired)
        : SignedIn(session);
  }

  /// Throws an `AppFailure` and stays signed out when sign-in fails.
  Future<void> signIn({
    required String phoneNumber,
    required String password,
    String? revokeDeviceId,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .signIn(
          phoneNumber: phoneNumber,
          password: password,
          revokeDeviceId: revokeDeviceId,
        );
    await ref
        .read(localeControllerProvider.notifier)
        .adoptAccountLanguage(result.accountLanguage);
    state = AsyncData(SignedIn(result.session));
  }

  /// "I have paid", for someone who is not signed in. If the server signs this phone in,
  /// the app becomes signed in with it.
  Future<PurchaseClaim> claimPurchase({
    required String phoneNumber,
    required String claimSecret,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .claimPurchase(phoneNumber: phoneNumber, claimSecret: claimSecret);
    final session = result.session;
    if (session != null) {
      await ref
          .read(localeControllerProvider.notifier)
          .adoptAccountLanguage(result.accountLanguage);
      state = AsyncData(SignedIn(session));
    }
    return result;
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(SignedOut());
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// The signed-in student's id, or null. Screens key their data by it, so one
/// student's information can never be shown to another.
final currentUserIdProvider = Provider<String?>(
  (ref) => switch (ref.watch(authControllerProvider).valueOrNull) {
    SignedIn(:final session) => session.userId,
    _ => null,
  },
);
