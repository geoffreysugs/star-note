import 'package:material_ui/material_ui.dart';

import '../../ui/theme/palette.dart';
import 'window_chrome.dart';

/// Night / day / red-light choice. Defaults to night: the app is mostly used
/// in the dark. Persistence is added with the settings store.
///
/// Whenever the appearance is created or changed, notifies native desktop
/// window chrome ([WindowChrome.sync]) so the Windows title bar switches
/// between dark and light frames to match.
class AppearanceController extends ValueNotifier<Appearance> {
  AppearanceController([super.value = Appearance.night]) {
    WindowChrome.sync(value);
  }

  void select(Appearance appearance) {
    if (value == appearance) {
      return;
    }
    value = appearance;
  }

  @override
  set value(Appearance newValue) {
    final bool changed = super.value != newValue;
    super.value = newValue;
    if (changed) {
      WindowChrome.sync(value);
    }
  }
}
