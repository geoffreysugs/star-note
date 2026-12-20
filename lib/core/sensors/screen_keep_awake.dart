import 'dart:async';

import 'package:flutter/foundation.dart'
    show
        BindingBase,
        TargetPlatform,
        defaultTargetPlatform,
        kIsWeb,
        visibleForTesting;
import 'package:flutter/services.dart';

/// Prevents the Android screen from dimming or locking while the user is
/// actively aiming the phone at the sky or sweeping the horizon.
///
/// Backed by `MainActivity.kt` (`io.starnote/screen` → `keepScreenOn`), which
/// toggles `WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON` on the activity
/// window. Reference-counted so overlapping screens do not prematurely clear
/// the flag. On desktop (Windows) and web, all calls are no-ops.
abstract final class ScreenKeepAwake {
  static const MethodChannel channel = MethodChannel('io.starnote/screen');

  static int _refCount = 0;

  /// Whether the current platform supports keeping the screen awake via
  /// [channel]. Uses [defaultTargetPlatform] so tests can override it.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Acquires one keep-screen-on hold. When transitioning from 0 → 1 on
  /// Android, notifies the native activity to set `FLAG_KEEP_SCREEN_ON`.
  static void acquire() {
    if (!isSupported || !_bindingReady) {
      return;
    }
    _refCount++;
    if (_refCount == 1) {
      unawaited(setEnabled(true));
    }
  }

  /// Releases one keep-screen-on hold. When transitioning from 1 → 0 on
  /// Android, notifies the native activity to clear `FLAG_KEEP_SCREEN_ON`.
  static void release() {
    if (!isSupported || !_bindingReady) {
      return;
    }
    if (_refCount <= 0) {
      _refCount = 0;
      return;
    }
    _refCount--;
    if (_refCount == 0) {
      unawaited(setEnabled(false));
    }
  }

  /// Sends the raw `keepScreenOn` request to the platform channel.
  ///
  /// Missing handlers or platform errors are ignored so the app keeps working
  /// normally on embedders that do not register [channel].
  static Future<void> setEnabled(bool enabled) async {
    try {
      await channel.invokeMethod<void>('keepScreenOn', <String, Object>{
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Embedder without the screen channel; ignore.
    } on PlatformException {
      // Native window unavailable; ignore.
    }
  }

  @visibleForTesting
  static void resetForTesting() {
    _refCount = 0;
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
