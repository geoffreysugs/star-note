import 'package:material_ui/material_ui.dart';

/// The user's language choice. `null` means "follow the system language".
///
/// Persistence is added with the settings store; until then the choice lives
/// for the session only.
class LocaleController extends ValueNotifier<Locale?> {
  LocaleController([super.value]);

  /// Switches to [locale], or back to the system language when `null`.
  void select(Locale? locale) => value = locale;
}
