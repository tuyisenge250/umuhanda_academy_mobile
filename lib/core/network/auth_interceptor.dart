import 'dart:io';

import 'package:dio/dio.dart';

import '../exceptions/app_failure.dart';
import '../storage/session_store.dart';
import '../utils/clock.dart';
import 'session_refresher.dart';

/// Attaches the access token to API requests, and only to API requests, and keeps
/// the sign-in alive.
///
/// - Before a request, an access token that is about to run out is refreshed.
/// - A 401 triggers one refresh and one retry of the request that was refused.
///   A 401 means the server did nothing with it, so the retry is safe.
/// - If the refresh fails because there is no connection, the sign-in is kept:
///   a student on a bus without data must not be signed out.
/// - Only an answer that says the sign-in is over (revoked, expired, account or
///   device closed) signs the student out.
///
/// The token is sent as both `Authorization: Bearer` and the `token` cookie,
/// because the website's lesson routes read only the cookie.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.apiBaseUrl,
    required this.store,
    required this.refresher,
    required this.dio,
    required this.appVersion,
    this.onSessionExpired,
    this.now = DateTime.now,
  });

  final Uri apiBaseUrl;
  final SessionStore store;
  final SessionRefresher refresher;
  final Dio dio;
  final String appVersion;
  final Clock now;

  /// Called when the sign-in is over and the student must sign in again.
  final Future<void> Function()? onSessionExpired;

  /// Set on requests that must not carry a session (sign-in, recovery).
  static const noAuthKey = 'umuhanda.noAuth';
  static const _sentTokenKey = 'umuhanda.sentToken';
  static const _retriedKey = 'umuhanda.retried';
  static const _leeway = Duration(seconds: 30);

  bool _isApiRequest(Uri uri) =>
      uri.scheme == apiBaseUrl.scheme &&
      uri.host == apiBaseUrl.host &&
      uri.port == apiBaseUrl.port &&
      uri.path.startsWith(apiBaseUrl.path);

  Future<void> _endSession() async {
    await store.clear();
    await onSessionExpired?.call();
  }

  void _attach(RequestOptions options, StoredSession session) {
    options.headers[HttpHeaders.authorizationHeader] =
        'Bearer ${session.accessToken}';
    options.headers[HttpHeaders.cookieHeader] = 'token=${session.accessToken}';
    options.extra[_sentTokenKey] = session.accessToken;
    // A redirect could forward these headers to another host.
    options.followRedirects = false;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      if (_isApiRequest(options.uri)) {
        options.headers['x-app-platform'] = 'ANDROID';
        options.headers['x-app-version'] = appVersion;
        if (options.extra[noAuthKey] != true) {
          var session = await store.read();
          if (session != null &&
              !now().add(_leeway).isBefore(session.accessExpiresAt)) {
            try {
              session = await refresher.refresh(session);
            } on AppFailure catch (failure) {
              if (endsSession(failure)) {
                await _endSession();
                session = null;
              }
              // Otherwise (offline, busy server) carry on; the request will
              // fail or be refused and is handled below.
            }
          }
          if (session != null) _attach(options, session);
        }
      }
      handler.next(options);
    } catch (error, stack) {
      handler.reject(
        DioException(requestOptions: options, error: error, stackTrace: stack),
        true,
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final sentToken = options.extra[_sentTokenKey];
    final refused =
        err.response?.statusCode == HttpStatus.unauthorized &&
        sentToken is String &&
        options.extra[_retriedKey] != true;
    if (!refused) return handler.next(err);

    try {
      final current = await store.read();
      if (current == null) return handler.next(err); // already signed out
      // Another request may already have refreshed: use its token.
      final fresh = current.accessToken != sentToken
          ? current
          : await refresher.refresh(current);

      options.extra[_retriedKey] = true;
      _attach(options, fresh);
      final response = await dio.fetch<Object?>(options);
      return handler.resolve(response);
    } on AppFailure catch (failure) {
      if (endsSession(failure)) await _endSession();
      return handler.next(err);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    } catch (_) {
      return handler.next(err);
    }
  }
}

/// Convenience so callers can mark a request as session-free.
Options noAuth([Options? base]) => (base ?? Options()).copyWith(
  extra: {...?base?.extra, AuthInterceptor.noAuthKey: true},
);
