import 'package:material_ui/material_ui.dart';

import '../../ui/theme/palette.dart';

/// Night / day / red-light choice. Defaults to night: the app is mostly used
/// in the dark. Persistence is added with the settings store.
class AppearanceController extends ValueNotifier<Appearance> {
  AppearanceController([super.value = Appearance.night]);

  void select(Appearance appearance) => value = appearance;
}
