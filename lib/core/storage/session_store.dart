import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The two tokens of a sign-in. The short-lived access token is sent with
/// requests; the long-lived refresh token only ever goes to the refresh and
/// sign-out routes. The password is never stored.
class StoredSession {
  const StoredSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.accessExpiresAt,
    required this.refreshExpiresAt,
    this.deviceId,
  });

  final String accessToken;
  final String refreshToken;
  final String userId;
  final String? deviceId;
  final DateTime accessExpiresAt;
  final DateTime refreshExpiresAt;

  Map<String, Object?> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'userId': userId,
    'deviceId': deviceId,
    'accessExpiresAt': accessExpiresAt.toIso8601String(),
    'refreshExpiresAt': refreshExpiresAt.toIso8601String(),
  };

  static StoredSession? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final access = json['accessToken'];
    final refresh = json['refreshToken'];
    final user = json['userId'];
    final accessExp = DateTime.tryParse('${json['accessExpiresAt']}');
    final refreshExp = DateTime.tryParse('${json['refreshExpiresAt']}');
    if (access is! String ||
        refresh is! String ||
        user is! String ||
        accessExp == null ||
        refreshExp == null) {
      return null;
    }
    return StoredSession(
      accessToken: access,
      refreshToken: refresh,
      userId: user,
      deviceId: json['deviceId'] as String?,
      accessExpiresAt: accessExp,
      refreshExpiresAt: refreshExp,
    );
  }
}

/// Where the sign-in lives, and the random id that identifies this install.
abstract interface class SessionStore {
  Future<StoredSession?> read();
  Future<void> write(StoredSession session);
  Future<void> clear();

  /// Created once on first use and kept across sign-outs, so the server can
  /// tell this phone from the student's other devices. It is random: not
  /// derived from the phone's hardware or any account.
  Future<String> installationId();
}

/// Backed by Android Keystore encryption.
class SecureSessionStore implements SessionStore {
  const SecureSessionStore([this._storage = const FlutterSecureStorage()]);

  static const _sessionKey = 'session_v2';
  static const _installKey = 'installation_id';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredSession?> read() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null) return null;
    try {
      return StoredSession.tryFromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(StoredSession session) =>
      _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _storage.delete(key: _sessionKey);

  @override
  Future<String> installationId() async {
    final existing = await _storage.read(key: _installKey);
    if (existing != null && existing.length >= 16) return existing;
    final random = Random.secure();
    final id = List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    await _storage.write(key: _installKey, value: id);
    return id;
  }
}

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => const SecureSessionStore(),
);
