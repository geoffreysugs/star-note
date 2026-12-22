import 'package:material_ui/material_ui.dart';

import '../../core/sky/score_weights.dart';
import '../../core/store/preference_store.dart';

/// Choices about the night list that are remembered between runs.
class ObservingPrefsController extends ChangeNotifier {
  ObservingPrefsController({PreferenceStore? store})
    : _store = store ?? MemoryPreferenceStore();

  static const String hideLoggedKey = 'tonight.hideLogged';

  static const String scoreWeightsKey = 'tonight.scoreWeights';

  static const String listLimitKey = 'tonight.listLimit';

  /// Choices for how many targets the list shows; 0 is all of them.
  static const List<int> listLimits = <int>[10, 20, 50, 0];

  final PreferenceStore _store;
  Future<void> _writeQueue = Future<void>.value();
  bool _disposed = false;

  bool _hideLogged = false;

  /// Whether targets already in the observing journal leave the night list.
  bool get hideLogged => _hideLogged;

  int _listLimit = 0;

  /// Most targets shown after filtering; 0 shows all.
  int get listLimit => _listLimit;

  ScoreWeights _weights = ScoreWeights.standard;

  /// Custom score weights; used in advanced mode only.
  ScoreWeights get weights => _weights;

  /// Reads the saved choices. Never throws: unreadable data keeps the
  /// defaults.
  Future<void> load() async {
    try {
      _hideLogged = await _store.getBool(hideLoggedKey) ?? false;
      _weights = ScoreWeights.parse(await _store.getString(scoreWeightsKey));
      final int limit =
          int.tryParse(await _store.getString(listLimitKey) ?? '') ?? 0;
      _listLimit = listLimits.contains(limit) ? limit : 0;
    } on Object catch (e) {
      debugPrint('Observing preferences not loaded: $e');
    }
    _notify();
  }

  Future<void> setHideLogged(bool value) {
    if (_hideLogged == value) {
      return _writeQueue;
    }
    _hideLogged = value;
    _notify();
    return _write(() => _store.setBool(hideLoggedKey, value));
  }

  Future<void> setListLimit(int value) {
    if (_listLimit == value || !listLimits.contains(value)) {
      return _writeQueue;
    }
    _listLimit = value;
    _notify();
    return _write(
      () => _store.setString(listLimitKey, value == 0 ? null : '$value'),
    );
  }

  Future<void> setWeights(ScoreWeights value) {
    if (_weights == value) {
      return _writeQueue;
    }
    _weights = value;
    _notify();
    return _write(
      () => _store.setString(
        scoreWeightsKey,
        value == ScoreWeights.standard ? null : value.toJsonString(),
      ),
    );
  }

  Future<void> _write(Future<void> Function() save) =>
      _writeQueue = _writeQueue.then((_) => save()).catchError((Object e) {
        debugPrint('Observing preferences not saved: $e');
      });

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

/// Makes [ObservingPrefsController] available to pages below it.
class ObservingPrefsScope extends InheritedNotifier<ObservingPrefsController> {
  const ObservingPrefsScope({
    required ObservingPrefsController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static ObservingPrefsController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ObservingPrefsScope>()
      ?.notifier;
}
