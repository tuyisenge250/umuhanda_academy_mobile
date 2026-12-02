import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/device/device_description.dart';
import '../../core/exceptions/app_failure.dart';
import '../../core/network/api_client.dart';
import '../../core/network/session_refresher.dart';
import '../../core/storage/session_store.dart';
import '../../core/utils/clock.dart';

class Session {
  const Session({required this.userId, required this.expiresAt});

  final String userId;

  /// When the whole sign-in ends if the app is not used. The access token is
  /// renewed behind the scenes well before that.
  final DateTime expiresAt;
}

/// The server issued a token that this phone considers already expired.
const String deviceClockCode = 'DEVICE_CLOCK';

/// One of the student's other phones, as the server describes it.
class KnownDevice {
  const KnownDevice({
    required this.id,
    required this.name,
    required this.lastSeenAt,
  });

  final String id;
  final String? name;
  final DateTime? lastSeenAt;

  static KnownDevice? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String) return null;
    return KnownDevice(
      id: id,
      name: json['deviceName'] as String?,
      lastSeenAt: DateTime.tryParse('${json['lastSeenAt']}'),
    );
  }
}

/// Read from a `DEVICE_LIMIT_REACHED` answer: the phones the student may
/// replace with this one.
List<KnownDevice>? devicesToReplace(AppFailure failure) {
  if (failure is! RejectedFailure || failure.code != 'DEVICE_LIMIT_REACHED') {
    return null;
  }
  final details = failure.details;
  final list = details is Map ? details['devices'] : null;
  if (list is! List) return null;
  return list.map(KnownDevice.tryParse).whereType<KnownDevice>().toList();
}

/// What the server said about a purchase.
class PurchaseClaim {
  const PurchaseClaim({
    required this.paid,
    this.session,
    this.accountLanguage,
    this.reason,
  });

  final bool paid;

  /// Set when this phone was signed in by the payment.
  final Session? session;
  final String? accountLanguage;

  /// Why a paid purchase did not sign anyone in (for example `HAS_PASSWORD`).
  final String? reason;
}

class AuthRepository {
  const AuthRepository({
    required this.api,
    required this.store,
    required this.now,
    required this.config,
    required this.device,
  });

  final ApiClient api;
  final SessionStore store;
  final Clock now;
  final AppConfig config;
  final DeviceDescription device;

  Map<String, Object?> _deviceBody(String installationId) => {
    'installationId': installationId,
    'deviceName': device.name,
    'osVersion': device.osVersion,
    'appVersion': config.appVersion,
  };

  /// Reads a sign-in answer, keeps its tokens, and says who is signed in.
  Future<({Session session, String? accountLanguage})> _adopt(Json data) async {
    final session = SessionRefresher.sessionFromTokens(data);
    // A phone whose clock is far wrong would think every token is expired.
    if (!now().isBefore(session.accessExpiresAt)) {
      throw const RejectedFailure(code: deviceClockCode);
    }
    final language = data.require<Json>('user').optional<String>('language');
    await store.write(session);
    return (
      session: Session(
        userId: session.userId,
        expiresAt: session.refreshExpiresAt,
      ),
      accountLanguage: language,
    );
  }

  /// Signs in and stores the tokens. The password is not kept anywhere.
  ///
  /// When the student already has the maximum number of phones, this throws a
  /// failure for which [devicesToReplace] is non-null; call again with
  /// [revokeDeviceId] set to the phone they chose to replace.
  Future<({Session session, String? accountLanguage})> signIn({
    required String phoneNumber,
    required String password,
    String? revokeDeviceId,
  }) async {
    await store.clear();
    final data = await api.post(
      'v1/auth/login',
      auth: false,
      body: {
        'phone_number': phoneNumber,
        'password': password,
        'device': _deviceBody(await store.installationId()),
        'revokeDeviceId': ?revokeDeviceId,
      },
    );
    return _adopt(data);
  }

  /// After paying: asks the server whether the purchase this phone started was paid.
  /// For a new student (no password yet) the server signs this phone in at once, as the
  /// website does, so they can see what they bought. An account that already has a
  /// password is not signed in by a payment; they log in with it.
  Future<PurchaseClaim> claimPurchase({
    required String phoneNumber,
    required String claimSecret,
  }) async {
    final data = await api.post(
      'v1/payments/claim',
      auth: false,
      body: {
        'phone_number': phoneNumber,
        'claimSecret': claimSecret,
        'device': _deviceBody(await store.installationId()),
      },
    );
    if (data['paid'] != true) return const PurchaseClaim(paid: false);
    if (data['signedIn'] != true) {
      return PurchaseClaim(paid: true, reason: data.optional<String>('reason'));
    }
    final adopted = await _adopt(data);
    return PurchaseClaim(
      paid: true,
      session: adopted.session,
      accountLanguage: adopted.accountLanguage,
    );
  }

  /// The saved session if it can still be used. `expired` is true when there
  /// was one and it has run out. An access token that has expired is not a
  /// reason to sign out: it is renewed on the next request.
  Future<({Session? session, bool expired})> restore() async {
    try {
      final saved = await store.read();
      if (saved == null) return (session: null, expired: false);
      if (!now().isBefore(saved.refreshExpiresAt)) {
        await store.clear();
        return (session: null, expired: true);
      }
      return (
        session: Session(
          userId: saved.userId,
          expiresAt: saved.refreshExpiresAt,
        ),
        expired: false,
      );
    } catch (_) {
      // Unreadable secure storage, for example after a restored backup.
      try {
        await store.clear();
      } catch (_) {}
      return (session: null, expired: false);
    }
  }

  /// Ends the sign-in on this phone. Tells the server so the refresh token
  /// stops working, but never waits on or fails because of the network: the
  /// student is signed out locally either way.
  Future<void> signOut() async {
    try {
      final saved = await store.read();
      if (saved != null) {
        await api
            .post(
              'v1/auth/logout',
              auth: false,
              body: {'refreshToken': saved.refreshToken},
            )
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      // Offline or slow: the token expires on its own; local sign-out proceeds.
    } finally {
      await store.clear();
    }
  }

  /// Asks for a one-time code by SMS. The answer is the same whether or not
  /// the number is registered.
  Future<void> requestResetCode(String phoneNumber) async {
    await api.post(
      'auth/password/forgot',
      auth: false,
      body: {'phone_number': phoneNumber},
    );
  }

  Future<void> resetPassword({
    required String phoneNumber,
    required String code,
    required String newPassword,
  }) async {
    await api.post(
      'auth/password/reset',
      auth: false,
      body: {
        'phone_number': phoneNumber,
        'code': code,
        'newPassword': newPassword,
      },
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    api: ref.watch(apiClientProvider),
    store: ref.watch(sessionStoreProvider),
    now: ref.watch(clockProvider),
    config: ref.watch(appConfigProvider),
    device: ref.watch(deviceDescriptionProvider),
  ),
);
