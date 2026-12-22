import 'package:material_ui/material_ui.dart';

import '../../core/sensors/screen_keep_awake.dart';
import '../../core/store/preference_store.dart';
import 'display_controller.dart';

/// Whether red-light mode keeps the phone screen on. On by default: at the
/// telescope a screen that goes dark has to be unlocked with a bright lock
/// screen. Device-local, so it is not part of the synced display settings.
class ScreenWakeController extends ChangeNotifier {
  ScreenWakeController({PreferenceStore? store})
    : _store = store ?? MemoryPreferenceStore();

  static const String preferenceKey = 'display.keepAwakeInRedMode';

  final PreferenceStore _store;
  Future<void> _writeQueue = Future<void>.value();
  bool _disposed = false;

  bool _keepAwakeInRedMode = true;
  bool get keepAwakeInRedMode => _keepAwakeInRedMode;

  /// Reads the saved choice. Never throws: unreadable data keeps the default.
  Future<void> load() async {
    try {
      _keepAwakeInRedMode = await _store.getBool(preferenceKey) ?? true;
    } on Object catch (e) {
      debugPrint('Screen wake preference not loaded: $e');
    }
    _notify();
  }

  Future<void> setKeepAwakeInRedMode(bool value) {
    if (_keepAwakeInRedMode == value) {
      return _writeQueue;
    }
    _keepAwakeInRedMode = value;
    _notify();
    return _writeQueue = _writeQueue
        .then((_) => _store.setBool(preferenceKey, value))
        .catchError((Object e) {
          debugPrint('Screen wake preference not saved: $e');
        });
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Makes [ScreenWakeController] available to pages below it.
class ScreenWakeScope extends InheritedNotifier<ScreenWakeController> {
  const ScreenWakeScope({
    required ScreenWakeController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static ScreenWakeController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScreenWakeScope>()?.notifier;
}

/// Holds one [ScreenKeepAwake] request while red-light mode is on, the setting
/// allows it and the app is in the foreground. Does nothing on Windows.
class RedModeWakeHost extends StatefulWidget {
  const RedModeWakeHost({
    required this.display,
    required this.wake,
    required this.child,
    super.key,
  });

  final DisplayController display;
  final ScreenWakeController wake;
  final Widget child;

  @override
  State<RedModeWakeHost> createState() => _RedModeWakeHostState();
}

class _RedModeWakeHostState extends State<RedModeWakeHost>
    with WidgetsBindingObserver {
  bool _foreground = true;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
    widget.display.addListener(_update);
    widget.wake.addListener(_update);
    _update();
  }

  @override
  void didUpdateWidget(RedModeWakeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.display != widget.display) {
      oldWidget.display.removeListener(_update);
      widget.display.addListener(_update);
    }
    if (oldWidget.wake != widget.wake) {
      oldWidget.wake.removeListener(_update);
      widget.wake.addListener(_update);
    }
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = _isForeground(state);
    _update();
  }

  /// `inactive` still counts: a system dialog or the notification shade is
  /// over the app, but the app has not been left.
  static bool _isForeground(AppLifecycleState? state) =>
      state == null ||
      state == AppLifecycleState.resumed ||
      state == AppLifecycleState.inactive;

  void _update() {
    final bool wanted =
        _foreground &&
        widget.wake.keepAwakeInRedMode &&
        widget.display.value.isRedLight;
    if (wanted == _holding) {
      return;
    }
    _holding = wanted;
    wanted ? ScreenKeepAwake.acquire() : ScreenKeepAwake.release();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.display.removeListener(_update);
    widget.wake.removeListener(_update);
    if (_holding) {
      _holding = false;
      ScreenKeepAwake.release();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
