import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/events/satellites/satellites.dart';
import '../../core/geo/horizon_profile.dart';
import '../../core/geo/observing_site.dart';

/// Function signature for predicting satellite passes (injectable for
/// synchronous deterministic widget tests).
typedef SatellitePassCompute = Future<List<SatellitePass>> Function({
  required List<Tle> catalog,
  required Observer observer,
  required DateTime fromUtc,
  required Duration horizon,
  required bool visibleOnly,
  HorizonProfile? horizonProfile,
});

final class _PassComputeRequest {
  const _PassComputeRequest({
    required this.catalog,
    required this.observer,
    required this.fromUtc,
    required this.horizonDays,
    required this.visibleOnly,
    this.horizonProfile,
  });

  final List<Tle> catalog;
  final Observer observer;
  final DateTime fromUtc;
  final int horizonDays;
  final bool visibleOnly;
  final HorizonProfile? horizonProfile;
}

List<SatellitePass> _computePassesIsolate(_PassComputeRequest req) =>
    SatellitePassPredictor.predictCatalogPasses(
      req.catalog,
      req.observer,
      req.fromUtc,
      horizon: Duration(days: req.horizonDays),
      visibleOnly: req.visibleOnly,
      horizonProfile: req.horizonProfile,
    );

Future<List<SatellitePass>> _defaultPassCompute({
  required List<Tle> catalog,
  required Observer observer,
  required DateTime fromUtc,
  required Duration horizon,
  required bool visibleOnly,
  HorizonProfile? horizonProfile,
}) => compute<_PassComputeRequest, List<SatellitePass>>(
  _computePassesIsolate,
  _PassComputeRequest(
    catalog: catalog,
    observer: observer,
    fromUtc: fromUtc,
    horizonDays: horizon.inDays,
    visibleOnly: visibleOnly,
    horizonProfile: horizonProfile,
  ),
);

/// Immutable UI state managed by [SatelliteController].
final class SatelliteState {
  const SatelliteState({
    this.catalog,
    this.source,
    this.error,
    this.rateLimited = false,
    this.loadingTle = false,
    this.computingPasses = false,
    this.passes = const <SatellitePass>[],
    this.computedKey,
  });

  final TleCatalog? catalog;
  final TleDataSource? source;
  final TleServiceError? error;
  final bool rateLimited;
  final bool loadingTle;
  final bool computingPasses;
  final List<SatellitePass> passes;
  final String? computedKey;

  bool get hasCatalog => catalog != null && catalog!.satellites.isNotEmpty;

  SatelliteState copyWith({
    TleCatalog? catalog,
    TleDataSource? source,
    TleServiceError? error,
    bool clearError = false,
    bool? rateLimited,
    bool? loadingTle,
    bool? computingPasses,
    List<SatellitePass>? passes,
    String? computedKey,
  }) => SatelliteState(
    catalog: catalog ?? this.catalog,
    source: source ?? this.source,
    error: clearError ? null : (error ?? this.error),
    rateLimited: rateLimited ?? this.rateLimited,
    loadingTle: loadingTle ?? this.loadingTle,
    computingPasses: computingPasses ?? this.computingPasses,
    passes: passes ?? this.passes,
    computedKey: computedKey ?? this.computedKey,
  );
}

/// Manages CelesTrak TLE downloads, caching, and isolate pass predictions.
class SatelliteController extends ChangeNotifier {
  SatelliteController({
    CelesTrakService? service,
    SatellitePassCompute? passCompute,
  }) : _service = service ?? CelesTrakService(),
       _passCompute = passCompute ?? _defaultPassCompute;

  final CelesTrakService _service;
  final SatellitePassCompute _passCompute;

  SatelliteState _value = const SatelliteState();
  SatelliteState get value => _value;

  int _requestToken = 0;

  /// Loads TLEs (from cache or CelesTrak) and computes upcoming passes for
  /// [site] if the request key changed or [forceRefreshTle] is true.
  Future<void> ensureLoaded({
    required ObservingSite site,
    required DateTime nowUtc,
    required int horizonDays,
    required bool visibleOnly,
    bool forceRefreshTle = false,
  }) async {
    final TleCatalog? existingCatalog = _value.catalog;
    final bool catalogStale =
        existingCatalog == null ||
        existingCatalog.satellites.isEmpty ||
        nowUtc.toUtc().difference(existingCatalog.fetchedAtUtc) >=
            _service.cacheTtl;

    final String baseKey = _requestKey(
      site: site,
      nowUtc: nowUtc,
      horizonDays: horizonDays,
      visibleOnly: visibleOnly,
      catalog: existingCatalog,
    );
    if (!forceRefreshTle &&
        !catalogStale &&
        _value.hasCatalog &&
        _value.computedKey == baseKey &&
        !_value.loadingTle &&
        !_value.computingPasses) {
      return;
    }

    final int token = ++_requestToken;
    TleCatalog? catalog = existingCatalog;

    if (forceRefreshTle || catalogStale) {
      _value = _value.copyWith(
        loadingTle: true,
        clearError: true,
        rateLimited: false,
      );
      notifyListeners();

      final TleFetchResult res = await _service.fetchCatalog(
        forceRefresh: forceRefreshTle,
      );
      if (token != _requestToken) {
        return;
      }

      catalog = res.catalog;
      _value = _value.copyWith(
        catalog: catalog,
        source: res.source,
        error: res.error,
        clearError: res.error == null,
        rateLimited: res.rateLimited,
        loadingTle: false,
      );
      notifyListeners();

      if (catalog == null || catalog.satellites.isEmpty) {
        return;
      }
    }

    if (catalog == null || catalog.satellites.isEmpty) {
      return;
    }

    final String computedKey = _requestKey(
      site: site,
      nowUtc: nowUtc,
      horizonDays: horizonDays,
      visibleOnly: visibleOnly,
      catalog: catalog,
    );

    _value = _value.copyWith(computingPasses: true);
    notifyListeners();

    final List<SatellitePass> passes;
    try {
      passes = await _passCompute(
        catalog: catalog.satellites,
        observer: Observer(
          latitudeDeg: site.latitudeDeg,
          longitudeDeg: site.longitudeDeg,
          elevationM: site.elevationM,
        ),
        fromUtc: nowUtc.toUtc(),
        horizon: Duration(days: horizonDays),
        visibleOnly: visibleOnly,
        horizonProfile: site.horizon,
      );
    } on Object {
      if (token == _requestToken) {
        _value = _value.copyWith(computingPasses: false);
        notifyListeners();
      }
      return;
    }
    if (token != _requestToken) {
      return;
    }

    _value = _value.copyWith(
      passes: List<SatellitePass>.unmodifiable(passes),
      computingPasses: false,
      computedKey: computedKey,
    );
    notifyListeners();
  }

  String _requestKey({
    required ObservingSite site,
    required DateTime nowUtc,
    required int horizonDays,
    required bool visibleOnly,
    required TleCatalog? catalog,
  }) {
    final DateTime u = nowUtc.toUtc();
    // Bucket by 5-minute intervals so opening the page repeatedly doesn't
    // recompute unnecessarily while still staying current.
    final int bucket = u.millisecondsSinceEpoch ~/ 300000;
    return '${site.id}|${site.latitudeDeg}|${site.longitudeDeg}|'
        '${site.elevationM}|$bucket|$horizonDays|$visibleOnly|'
        '${site.horizon?.hashCode ?? 0}|'
        '${catalog?.fetchedAtUtc.millisecondsSinceEpoch ?? 0}';
  }
}

/// Exposes [SatelliteController] to descendant widgets.
class SatelliteScope extends InheritedNotifier<SatelliteController> {
  const SatelliteScope({
    required SatelliteController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static SatelliteController of(BuildContext context) {
    final SatelliteController? c = maybeOf(context);
    assert(c != null, 'No SatelliteScope found in context');
    return c!;
  }

  static SatelliteController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SatelliteScope>()?.notifier;
}
