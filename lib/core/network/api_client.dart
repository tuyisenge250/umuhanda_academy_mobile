import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../exceptions/app_failure.dart';
import '../logging/app_logger.dart';
import '../storage/session_store.dart';
import '../utils/clock.dart';
import 'auth_interceptor.dart';
import 'json_reader.dart';
import 'session_refresher.dart';
import 'session_events.dart';

export 'json_reader.dart';

/// Talks to the existing Next.js API and unwraps its
/// `{ "success": true, "data": {...} }` envelope.
///
/// Requests are never retried automatically: submitting an exam or consuming
/// an attempt twice has real consequences.
///
/// A few routes do not use the envelope (`users/me`, `users/logout`, `video`).
/// This client rejects those on purpose.
class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  Future<Json> get(String path, {Json? query, bool auth = true}) => _send(
    () => _dio.get<Object?>(
      path,
      queryParameters: query,
      options: auth ? null : noAuth(),
    ),
  );

  /// [headers] is for per-request headers such as `Idempotency-Key`.
  Future<Json> post(
    String path, {
    Object? body,
    Json? query,
    Map<String, String>? headers,
    bool auth = true,
  }) => _send(
    () => _dio.post<Object?>(
      path,
      data: body,
      queryParameters: query,
      options: auth
          ? Options(headers: headers)
          : noAuth(Options(headers: headers)),
    ),
  );

  /// Changes something that already exists, such as the student's language.
  Future<Json> patch(String path, {Object? body}) =>
      _send(() => _dio.patch<Object?>(path, data: body));

  Future<Json> delete(String path) =>
      _send(() => _dio.delete<Object?>(path));

  /// Downloads a file to [savePath]. Not wrapped in the JSON envelope.
  Future<void> download(String url, String savePath) async {
    try {
      await _dio.download(url, savePath);
    } on DioException catch (error) {
      throw failureFrom(error);
    }
  }

  Future<Json> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      final body = response.data;
      if (body is Json && body['success'] == true) {
        final data = body['data'];
        if (data is Json) return data;
      }
      throw UnexpectedResponseFailure(statusCode: response.statusCode);
    } on DioException catch (error) {
      throw failureFrom(error);
    }
  }

  static AppFailure failureFrom(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return const NetworkFailure(mayHaveReachedServer: false);
      case DioExceptionType.connectionError:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        // A "connection error" can also happen after the request was sent.
        return const NetworkFailure();
      case DioExceptionType.cancel:
        return const CancelledFailure();
      case DioExceptionType.badCertificate:
        return const NetworkFailure(mayHaveReachedServer: false);
      case DioExceptionType.badResponse:
        break;
      default:
        return error.response == null
            ? const NetworkFailure()
            : const UnexpectedResponseFailure();
    }

    final status = error.response?.statusCode;
    final body = error.response?.data;
    final code = body is Map && body['code'] is String
        ? body['code'] as String
        : null;
    final details = body is Map ? body['details'] : null;

    return switch (status) {
      401 => UnauthorizedFailure(
        code: code,
        statusCode: status,
        details: details,
      ),
      403 => ForbiddenFailure(code: code, statusCode: status, details: details),
      404 => NotFoundFailure(code: code, statusCode: status, details: details),
      400 || 409 || 410 || 422 => RejectedFailure(
        code: code,
        statusCode: status,
        details: details,
      ),
      429 => RateLimitedFailure(
        code: code,
        statusCode: status,
        details: details,
      ),
      final int s when s >= 500 => ServerFailure(code: code, statusCode: s),
      _ => UnexpectedResponseFailure(code: code, statusCode: status),
    };
  }
}

/// Logs method, path and status only.
class _LogInterceptor extends Interceptor {
  _LogInterceptor(this.logger);

  final AppLogger logger;

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler h) {
    final request = response.requestOptions;
    logger.debug(
      '${request.method} ${request.uri.path} ${response.statusCode}',
    );
    h.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final request = err.requestOptions;
    logger.debug(
      '${request.method} ${request.uri.path} '
      '${err.response?.statusCode ?? err.type.name}',
    );
    handler.next(err);
  }
}

Dio buildDio({
  required AppConfig config,
  required SessionStore sessionStore,
  required AppLogger logger,
  Future<void> Function()? onSessionExpired,
  HttpClientAdapter? adapter,
  Clock now = DateTime.now,
}) {
  BaseOptions options() => BaseOptions(
    baseUrl: config.apiBaseUrl.toString(),
    // Generous because many students are on slow mobile data.
    connectTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {Headers.acceptHeader: Headers.jsonContentType},
    contentType: Headers.jsonContentType,
  );

  // The refresher uses its own client so refreshing never triggers refreshing.
  final refreshClient = Dio(options())
    ..interceptors.add(_AppHeadersInterceptor(config.appVersion));
  final dio = Dio(options());
  if (adapter != null) {
    refreshClient.httpClientAdapter = adapter;
    dio.httpClientAdapter = adapter;
  }
  final refresher = SessionRefresher(
    client: refreshClient,
    store: sessionStore,
    appVersion: config.appVersion,
    now: now,
  );
  dio.interceptors.addAll([
    AuthInterceptor(
      apiBaseUrl: config.apiBaseUrl,
      store: sessionStore,
      refresher: refresher,
      dio: dio,
      appVersion: config.appVersion,
      onSessionExpired: onSessionExpired,
      now: now,
    ),
    _LogInterceptor(logger),
  ]);
  return dio;
}

class _AppHeadersInterceptor extends Interceptor {
  _AppHeadersInterceptor(this.appVersion);

  final String appVersion;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['x-app-platform'] = 'ANDROID';
    options.headers['x-app-version'] = appVersion;
    handler.next(options);
  }
}

/// Tests replace this to answer requests without a network.
final httpClientAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

final apiClientProvider = Provider<ApiClient>((ref) {
  final sessionExpired = ref.watch(sessionExpiredEventsProvider);
  final dio = buildDio(
    config: ref.watch(appConfigProvider),
    sessionStore: ref.watch(sessionStoreProvider),
    logger: ref.watch(appLoggerProvider),
    now: ref.watch(clockProvider),
    adapter: ref.watch(httpClientAdapterProvider),
    onSessionExpired: () async {
      if (!sessionExpired.isClosed) sessionExpired.add(null);
    },
  );
  ref.onDispose(dio.close);
  return ApiClient(dio);
});
