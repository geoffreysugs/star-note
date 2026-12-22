import 'package:flutter/foundation.dart';

import '../../core/store/preference_store.dart';
import 'sky_glow_layer.dart';

/// Which optional map layers are on, remembered between runs, and the
/// light-pollution tile source (opened once, on first use).
class MapLayerController extends ChangeNotifier {
  MapLayerController({
    PreferenceStore? preferences,
    Future<SkyGlowTileSource> Function()? openSkyGlow,
  }) : _preferences = preferences ?? MemoryPreferenceStore(),
       _openSkyGlow = openSkyGlow ?? IsolateSkyGlowTileSource.openAsset;

  /// `local.` keys are device settings and are never synced.
  static const String skyGlowKey = 'local.map.skyGlow';

  final PreferenceStore _preferences;
  final Future<SkyGlowTileSource> Function() _openSkyGlow;

  bool _skyGlow = false;
  bool get skyGlow => _skyGlow;

  SkyGlowTileSource? _source;

  /// Null until the layer is first switched on and the grid has been read.
  SkyGlowTileSource? get skyGlowSource => _source;

  bool _failed = false;
  bool get skyGlowFailed => _failed;

  Future<void>? _loading;
  Future<void>? _opening;
  bool _chosen = false;
  bool _disposed = false;

  /// Reads the saved choice; safe to call every time a map opens.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    bool saved = false;
    try {
      saved = await _preferences.getBool(skyGlowKey) ?? false;
    } on Object catch (e) {
      debugPrint('Map layer choice not loaded: $e');
    }
    // A tap made while reading wins over the stored value.
    if (_chosen || !saved) return;
    _skyGlow = true;
    _notify();
    await _open();
  }

  Future<void> setSkyGlow(bool on) async {
    _chosen = true;
    _skyGlow = on;
    _notify();
    try {
      await _preferences.setBool(skyGlowKey, on);
    } on Object catch (e) {
      debugPrint('Map layer choice not saved: $e');
    }
    if (on) await _open();
  }

  Future<void> _open() => _source != null
      ? Future<void>.value()
      : _opening ??= () async {
          try {
            _source = await _openSkyGlow();
            _failed = false;
          } on Object catch (e) {
            debugPrint('Light-pollution grid not loaded: $e');
            _failed = true;
            _opening = null;
          }
          _notify();
        }();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
