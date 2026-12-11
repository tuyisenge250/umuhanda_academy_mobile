import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kinyarwanda first: it is the platform's default, whatever the phone's
/// language is.
const List<Locale> supportedAppLocales = [
  Locale('rw'),
  Locale('en'),
  Locale('fr'),
];

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in bootstrap()'),
);

/// The student's chosen language, remembered on this phone.
class LocaleController extends Notifier<Locale> {
  static const _key = 'locale';

  @override
  Locale build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_key);
    return supportedAppLocales.firstWhere(
      (locale) => locale.languageCode == saved,
      orElse: () => supportedAppLocales.first,
    );
  }

  /// The account decides the language (`RW`, `EN` or `FR`): the server keeps it
  /// and only lets a student use the languages their plans cover. After sign-in
  /// and whenever the server says so, the app follows it, whatever this phone
  /// had before.
  Future<void> adoptAccountLanguage(String? accountLanguage) async {
    final code = accountLanguage?.toLowerCase();
    for (final locale in supportedAppLocales) {
      if (locale.languageCode == code && locale != state) await select(locale);
    }
  }

  Future<void> select(Locale locale) async {
    if (!supportedAppLocales.contains(locale)) return;
    state = locale;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, locale.languageCode);
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
