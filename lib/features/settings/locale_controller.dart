import 'package:material_ui/material_ui.dart';

import '../../core/store/preference_store.dart';
import '../../l10n/locale_resolution.dart';

/// The user's language choice. `null` means "follow the system language".
///
/// Device-local, so it is not part of the synced display settings.
class LocaleController extends ValueNotifier<Locale?> {
  LocaleController([super.value, PreferenceStore? store])
    : _store = store ?? MemoryPreferenceStore();

  static const String preferenceKey = 'display.language';

  final PreferenceStore _store;
  Future<void> _writeQueue = Future<void>.value();
  bool _disposed = false;

  /// Reads the saved choice. Never throws: unreadable data, or a language the
  /// app no longer ships, follows the system.
  Future<void> load() async {
    final Locale? saved = await readSaved(_store);
    if (!_disposed) {
      value = saved;
    }
  }

  /// The saved choice, for code that runs without a controller (background
  /// reminders).
  static Future<Locale?> readSaved(PreferenceStore store) async {
    try {
      final String? tag = await store.getString(preferenceKey);
      for (final Locale locale in appLocales) {
        if (locale.toLanguageTag() == tag) {
          return locale;
        }
      }
    } on Object catch (e) {
      debugPrint('Language preference not loaded: $e');
    }
    return null;
  }

  /// Switches to [locale], or back to the system language when `null`.
  Future<void> select(Locale? locale) {
    if (value == locale) {
      return _writeQueue;
    }
    value = locale;
    return _writeQueue = _writeQueue
        .then((_) => _store.setString(preferenceKey, locale?.toLanguageTag()))
        .catchError((Object e) {
          debugPrint('Language preference not saved: $e');
        });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Makes [LocaleController] available to pages below it.
class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    required LocaleController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static LocaleController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.notifier;
}
