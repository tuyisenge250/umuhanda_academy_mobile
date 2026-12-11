import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/exceptions/app_failure.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../authentication/auth_controller.dart';

/// The languages a student's plans open, as the server keeps them (`v1/me`).
/// A Kinyarwanda plan does not open English or French: those stay locked until
/// the student has a plan in them.
class LanguageAccess {
  const LanguageAccess({
    required this.allowed,
    this.current,
    this.serverDecides = true,
    this.stamp,
  });

  factory LanguageAccess.fromJson(Json json, {String? stamp}) => LanguageAccess(
    current: json.require<String>('current').toLowerCase(),
    allowed: json
        .require<List<dynamic>>('allowed')
        .whereType<String>()
        .map((code) => code.toLowerCase())
        .toList(),
    stamp: stamp ?? json.optional<String>('stamp'),
  );

  /// A server that does not manage languages yet: nothing is locked and the
  /// choice stays on this phone, as it was.
  factory LanguageAccess.unrestricted() => LanguageAccess(
    allowed: [for (final locale in supportedAppLocales) locale.languageCode],
    serverDecides: false,
  );

  /// The language saved on the account (`rw`, `en` or `fr`).
  final String? current;

  /// The languages the student may use.
  final List<String> allowed;

  /// False when the server did not say, so nothing is saved there.
  final bool serverDecides;

  /// Changes whenever the student's plans change: it is made from what the
  /// server says about their languages and balances. The app compares two of
  /// them to see that something changed elsewhere, such as an administrator
  /// giving a plan. Null when the answer did not carry the balances.
  final String? stamp;

  Map<String, Object?> toJson() => {
    'current': current,
    'allowed': allowed,
    'stamp': stamp,
  };
}

class LanguageRepository {
  const LanguageRepository(this._api, this._saved);

  final ApiClient _api;
  final SharedPreferences _saved;

  static String _key(String userId) => 'languageAccess.$userId';

  /// What the server says. The last answer is kept for this student, so the
  /// list also shows with no connection.
  Future<LanguageAccess> fetch(String userId) async {
    final Json data;
    try {
      data = await _api.get('v1/me');
    } on NetworkFailure {
      final saved = _recall(userId);
      if (saved != null) return saved;
      rethrow;
    }
    final languages = data.optional<Json>('languages');
    if (languages == null) return LanguageAccess.unrestricted();
    final access = LanguageAccess.fromJson(
      languages,
      stamp: jsonEncode({
        'languages': languages,
        'entitlements': data['entitlements'],
      }),
    );
    await _remember(userId, access);
    return access;
  }

  /// Saves the student's language on the account. The server refuses a
  /// language their plans do not cover (`LANGUAGE_NOT_IN_PLAN`).
  Future<LanguageAccess> change(String userId, String code) async {
    final data = await _api.patch('v1/me/language', body: {'language': code});
    final access = LanguageAccess.fromJson(data.require<Json>('languages'));
    await _remember(userId, access);
    return access;
  }

  Future<void> _remember(String userId, LanguageAccess access) =>
      _saved.setString(_key(userId), jsonEncode(access.toJson()));

  LanguageAccess? _recall(String userId) {
    final text = _saved.getString(_key(userId));
    if (text == null) return null;
    try {
      return LanguageAccess.fromJson(jsonDecode(text) as Json);
    } on Object {
      return null;
    }
  }
}

final languageRepositoryProvider = Provider<LanguageRepository>(
  (ref) => LanguageRepository(
    ref.watch(apiClientProvider),
    ref.watch(sharedPreferencesProvider),
  ),
);

/// Keyed by the student, so one student's languages are never shown to another.
final languageAccessProvider = FutureProvider.autoDispose
    .family<LanguageAccess, String>(
      (ref, userId) => ref.watch(languageRepositoryProvider).fetch(userId),
    );

/// While a student is signed in, the app speaks the language of their account.
/// The server decides it, so the app follows when the answer arrives. Watched
/// once, at the top of the app.
final accountLanguageSyncProvider = Provider<void>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return;
  ref.listen<AsyncValue<LanguageAccess>>(languageAccessProvider(userId), (
    _,
    next,
  ) {
    // Only a finished answer counts, not the old one shown while a new one loads.
    if (next is AsyncData<LanguageAccess>) {
      ref
          .read(localeControllerProvider.notifier)
          .adoptAccountLanguage(next.value.current);
    }
  }, fireImmediately: true);
});
