import 'dart:ui' show Locale;

/// Locales the app ships translations for, in order of preference.
const List<Locale> appLocales = <Locale>[Locale('zh', 'TW'), Locale('en')];

/// Maps any system locale onto one of [appLocales].
///
/// Every Chinese variant (zh, zh_TW, zh_HK, zh_Hant, zh_CN…) resolves to
/// Traditional Chinese, because it is the only Chinese translation we ship and
/// is far more readable for a Simplified reader than English. Everything else
/// falls back to English.
Locale resolveAppLocale(Iterable<Locale>? preferred) {
  for (final Locale locale in preferred ?? const <Locale>[]) {
    if (locale.languageCode == 'zh') {
      return const Locale('zh', 'TW');
    }
    if (locale.languageCode == 'en') {
      return const Locale('en');
    }
  }
  return const Locale('en');
}
