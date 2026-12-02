import 'package:dio/dio.dart';

import '../exceptions/app_failure.dart';
import '../security/jwt_claims.dart';
import '../storage/session_store.dart';
import '../utils/clock.dart';
import 'api_client.dart';

/// Whether a failed refresh means the sign-in is over for good (as opposed to
/// a bad connection or a busy server, where the session must be kept: the
/// student may be offline and still studying).
bool endsSession(AppFailure failure) =>
    failure is UnauthorizedFailure || failure is ForbiddenFailure;

/// Exchanges the refresh token for a new pair.
///
/// One refresh runs at a time. A screen that fires five requests as the access
/// token runs out causes one network call, not five: the refresh token works
/// once, so a second call with the same token would look like theft to the
/// server and end the sign-in.
class SessionRefresher {
  SessionRefresher({
    required Dio client,
    required this.store,
    required this.appVersion,
    this.now = DateTime.now,
  }) : _client = client;

  /// Has no auth interceptor: it must not try to refresh while refreshing.
  final Dio _client;
  final SessionStore store;
  final String appVersion;
  final Clock now;

  Future<StoredSession>? _inFlight;

  /// Returns the new session, already saved. Throws an [AppFailure]; check
  /// [endsSession] to decide whether to sign the student out.
  Future<StoredSession> refresh(StoredSession stale) {
    return _inFlight ??= _run(stale).whenComplete(() => _inFlight = null);
  }

  Future<StoredSession> _run(StoredSession stale) async {
    // Someone else may have refreshed since the caller read its copy.
    final current = await store.read();
    if (current != null && current.refreshToken != stale.refreshToken) {
      return current;
    }
    try {
      final response = await _client.post<Object?>(
        'v1/auth/refresh',
        data: {
          'refreshToken': stale.refreshToken,
          'device': {'appVersion': appVersion},
        },
      );
      final body = response.data;
      final data = body is Json && body['success'] == true ? body['data'] : null;
      if (data is! Json) throw const UnexpectedResponseFailure();
      final session = sessionFromTokens(data, deviceId: stale.deviceId);
      await store.write(session);
      return session;
    } on DioException catch (error) {
      throw ApiClient.failureFrom(error);
    }
  }

  /// Builds a [StoredSession] from a sign-in or refresh answer.
  static StoredSession sessionFromTokens(Json data, {String? deviceId}) {
    final access = data.require<String>('accessToken');
    final claims = JwtClaims.tryParse(access);
    if (claims == null) throw const UnexpectedResponseFailure();
    return StoredSession(
      accessToken: access,
      refreshToken: data.require<String>('refreshToken'),
      userId: claims.userId,
      deviceId: deviceId ?? data.optional<Json>('device')?.optional<String>('id'),
      accessExpiresAt: claims.expiresAt,
      refreshExpiresAt: data.requireDate('refreshTokenExpiresAt'),
    );
  }
}
