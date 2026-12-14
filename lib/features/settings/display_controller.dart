import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/settings/display_settings.dart';
import '../../core/settings/display_store.dart';
import '../../ui/theme/palette.dart';
import 'window_chrome.dart';

/// Holds the active [DisplaySettings] (appearance, red-light brightness, and
/// observing text size) and persists changes through a [DisplayStore].
///
/// Mirrors [WindowChrome.sync] whenever the active [Appearance] changes so the
/// Windows title bar matches night/red (dark) or day (light).
class DisplayController extends ValueNotifier<DisplaySettings> {
  DisplayController([
    DisplayStore? store,
    super.value = const DisplaySettings(),
    this.sessionOnly = false,
  ]) : _store = store ?? MemoryDisplayStore(value) {
    WindowChrome.sync(value.appearance);
  }

  final DisplayStore _store;

  /// True when no persistent storage folder was available and changes only
  /// last for this session.
  final bool sessionOnly;

  bool _loaded = false;
  bool get loaded => _loaded;

  bool _readFailed = false;
  bool get readFailed => _readFailed;

  bool _saveFailed = false;
  bool get saveFailed => _saveFailed;

  String? _setAsidePath;
  String? get setAsidePath => _setAsidePath;

  Future<void> _writeQueue = Future<void>.value();

  /// Loads persisted settings from the store. Safe to call more than once.
  Future<void> load() async {
    try {
      final DisplaySettings saved = await _store.load();
      _readFailed = false;
      _setAsidePath = null;
      _loaded = true;
      _applyValue(saved);
    } on FormatException {
      try {
        _setAsidePath = await _store.setAsideUnreadable();
      } on Object {
        _setAsidePath = null;
      }
      _readFailed = false;
      _loaded = true;
      _applyValue(const DisplaySettings());
    } on Object {
      _readFailed = true;
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> setAppearance(Appearance appearance) =>
      _update(value.withAppearance(appearance));

  Future<void> toggleRedLight() => _update(value.toggleRedLight());

  Future<void> setRedBrightness(double brightness) =>
      _update(value.withRedBrightness(brightness));

  Future<void> setTextSize(TextSizeMode textSize) =>
      _update(value.withTextSize(textSize));

  Future<void> toggleLargeText() => _update(value.toggleLargeText());

  Future<void> setWeatherForecastEnabled(bool enabled) =>
      _update(value.withWeatherForecastEnabled(enabled));

  /// Updates the in-memory appearance without queuing a disk write (used when
  /// an externally injected `AppearanceController` drives the theme in tests).
  void syncExternalAppearance(Appearance appearance) {
    if (value.appearance == appearance) {
      return;
    }
    _applyValue(value.withAppearance(appearance));
  }

  void _applyValue(DisplaySettings next) {
    final bool appearanceChanged = value.appearance != next.appearance;
    if (value == next) {
      return;
    }
    value = next;
    if (appearanceChanged) {
      WindowChrome.sync(value.appearance);
    }
  }

  Future<void> _update(DisplaySettings next) {
    if (value == next) {
      return _writeQueue;
    }
    _applyValue(next);
    if (_readFailed) {
      // Do not overwrite an unreadable file that failed due to transient I/O.
      return _writeQueue;
    }
    final DisplaySettings snapshot = value;
    _writeQueue = _writeQueue.then((_) async {
      try {
        await _store.save(snapshot);
        if (_saveFailed) {
          _saveFailed = false;
          notifyListeners();
        }
      } on Object {
        if (!_saveFailed) {
          _saveFailed = true;
          notifyListeners();
        }
      }
    });
    return _writeQueue;
  }

  /// Waits for any queued persistence writes to finish (for tests).
  Future<void> flush() => _writeQueue;
}

/// Exposes [DisplayController] to descendant screens.
class DisplayScope extends InheritedNotifier<DisplayController> {
  const DisplayScope({
    required DisplayController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static DisplayController of(BuildContext context) {
    final DisplayScope? scope = context
        .dependOnInheritedWidgetOfExactType<DisplayScope>();
    assert(scope != null, 'No DisplayScope found in widget tree');
    return scope!.notifier!;
  }

  static DisplayController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DisplayScope>()?.notifier;
}
