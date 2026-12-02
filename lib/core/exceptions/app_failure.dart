/// Every way a request can fail, as the UI needs to know it.
///
/// The server's messages are Kinyarwanda only, so screens choose their own
/// localised text from the failure type and [code].
sealed class AppFailure implements Exception {
  const AppFailure({this.code, this.statusCode, this.details});

  /// The server's machine-readable code, for example `INVALID_PASSWORD`.
  final String? code;
  final int? statusCode;

  /// Extra facts the server attached, for example the devices to choose from
  /// when the device limit is reached. Never contains secrets.
  final Object? details;

  @override
  String toString() => '$runtimeType(status: $statusCode, code: $code)';
}

/// No usable connection. The request may or may not have reached the server.
final class NetworkFailure extends AppFailure {
  const NetworkFailure({this.mayHaveReachedServer = true});

  /// False only when the connection was never established. When true, do not
  /// blindly repeat a request that creates something, such as an exam result.
  final bool mayHaveReachedServer;
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({super.code, super.statusCode, super.details});
}

final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure({super.code, super.statusCode, super.details});
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({super.code, super.statusCode, super.details});
}

/// The server rejected the input (400, 409, 410 or 422).
final class RejectedFailure extends AppFailure {
  const RejectedFailure({super.code, super.statusCode, super.details});
}

final class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure({super.code, super.statusCode, super.details});
}

final class ServerFailure extends AppFailure {
  const ServerFailure({super.code, super.statusCode, super.details});
}

/// The response did not have the documented shape.
final class UnexpectedResponseFailure extends AppFailure {
  const UnexpectedResponseFailure({
    super.code,
    super.statusCode,
    super.details,
  });
}

final class CancelledFailure extends AppFailure {
  const CancelledFailure();
}
