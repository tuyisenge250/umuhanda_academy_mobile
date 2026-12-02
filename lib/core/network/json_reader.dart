import '../exceptions/app_failure.dart';

typedef Json = Map<String, dynamic>;

/// Reads fields of an API response and fails with
/// [UnexpectedResponseFailure] when the shape is not the documented one.
extension JsonReader on Json {
  T require<T extends Object>(String key) {
    final value = this[key];
    if (value is T) return value;
    throw const UnexpectedResponseFailure();
  }

  T? optional<T extends Object>(String key) =>
      this[key] == null ? null : require<T>(key);

  DateTime requireDate(String key) =>
      DateTime.tryParse(require<String>(key)) ??
      (throw const UnexpectedResponseFailure());

  DateTime? optionalDate(String key) =>
      this[key] == null ? null : requireDate(key);

  List<Json> requireObjects(String key) {
    final items = require<List<dynamic>>(key);
    if (items.any((item) => item is! Json)) {
      throw const UnexpectedResponseFailure();
    }
    return items.cast<Json>();
  }
}
