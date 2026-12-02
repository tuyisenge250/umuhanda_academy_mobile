import 'dart:convert';

/// Claims read from a session token without verifying it. Only the server can
/// verify a token; the app reads it to know who is signed in and when to stop.
class JwtClaims {
  const JwtClaims({required this.userId, required this.expiresAt});

  final String userId;
  final DateTime expiresAt;

  /// A token about to expire is treated as expired, so it does not run out
  /// in the middle of a request.
  static const Duration _leeway = Duration(seconds: 30);

  static JwtClaims? tryParse(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map) return null;
      final id = payload['id'];
      final exp = payload['exp'];
      if (id is! String || id.isEmpty || exp is! int) return null;
      return JwtClaims(
        userId: id,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(exp * 1000, isUtc: true),
      );
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  bool isExpiredAt(DateTime now) => !now.add(_leeway).isBefore(expiresAt);
}
