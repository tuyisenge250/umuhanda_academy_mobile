import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../l10n/app_localizations.dart';

/// Flutter ships no Kinyarwanda strings for its own widgets (back button
/// tooltips, text selection menu and so on). Without these fallbacks the app
/// breaks when the language is `rw`. Our own text is fully Kinyarwanda; only
/// Flutter's built-in widget labels appear in English.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  // The first supporting delegate of each type wins, so these come first.
  _FallbackDelegate<MaterialLocalizations>(
    GlobalMaterialLocalizations.delegate,
  ),
  _FallbackDelegate<CupertinoLocalizations>(
    GlobalCupertinoLocalizations.delegate,
  ),
  _FallbackDelegate<WidgetsLocalizations>(GlobalWidgetsLocalizations.delegate),
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

class _FallbackDelegate<T> extends LocalizationsDelegate<T> {
  const _FallbackDelegate(this._source);

  final LocalizationsDelegate<T> _source;

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'rw';

  @override
  Future<T> load(Locale locale) => _source.load(const Locale('en'));

  @override
  bool shouldReload(_FallbackDelegate<T> old) => false;
}
