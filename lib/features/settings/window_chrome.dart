import 'dart:async';

import 'package:flutter/foundation.dart'
    show BindingBase, TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

import '../../ui/theme/palette.dart';

/// Keeps native desktop window chrome (the Windows DWM title bar) in step
/// with the in-app [Appearance].
///
/// On Windows the runner (`windows/runner/flutter_window.cpp`) listens on
/// [channel] for `setDarkTitleBar {dark: bool}` and calls
/// `DwmSetWindowAttribute(..., DWMWA_USE_IMMERSIVE_DARK_MODE, ...)`:
/// night and red-light get a dark frame, day gets a light frame. Everywhere
/// else (Android, tests, web) every call is a no-op.
abstract final class WindowChrome {
  static const MethodChannel channel = MethodChannel('io.starnote/window');

  /// Whether [appearance] should use a dark window frame.
  static bool usesDarkTitleBar(Appearance appearance) =>
      Palette.of(appearance).brightness == Brightness.dark;

  /// Whether this platform has a runner that understands [channel].
  ///
  /// Uses [defaultTargetPlatform] so tests can opt in with
  /// `debugDefaultTargetPlatformOverride`; under `flutter test` it reports
  /// Android, so ordinary widget tests never touch the channel.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Fire-and-forget form of [applyAppearance], used by
  /// `AppearanceController` whenever the appearance is created or changes.
  ///
  /// Skipped when the platform has no runner channel, or (in debug builds)
  /// when no binding exists yet, so plain Dart unit tests can create
  /// controllers without `TestWidgetsFlutterBinding.ensureInitialized()`.
  /// In the running app the binding always exists before any controller.
  static void sync(Appearance appearance) {
    if (!isSupported || !_bindingReady) {
      return;
    }
    unawaited(applyAppearance(appearance));
  }

  /// Sends the title-bar brightness for [appearance] to the runner.
  ///
  /// A missing handler or a rejected DWM call is not an error worth
  /// surfacing: the app works the same with a mismatched frame.
  static Future<void> applyAppearance(Appearance appearance) async {
    try {
      await channel.invokeMethod<void>('setDarkTitleBar', <String, Object>{
        'dark': usesDarkTitleBar(appearance),
      });
    } on MissingPluginException {
      // Runner without the channel (older build, other embedders).
    } on PlatformException {
      // DWM rejected the attribute (pre-1809 Windows 10); keep going.
    }
  }

  static bool get _bindingReady {
    bool? debugReady;
    assert(() {
      debugReady = BindingBase.debugBindingType() != null;
      return true;
    }());
    return debugReady ?? ServicesBinding.rootIsolateToken != null;
  }
}
