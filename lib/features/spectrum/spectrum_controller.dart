import 'dart:async' show unawaited;
import 'dart:isolate';

import 'package:material_ui/material_ui.dart';

import '../../core/data/catalog_database.dart';
import '../../core/data/sky_glow_atlas.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/geo/observing_site.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/sky/sky_brightness.dart';
import '../../core/spectrum/spectrum_plan.dart';

/// Supplies bright-star catalog data and dark-sky brightness for
/// [SpectrumController].
abstract class SpectrumDataSource {
  Future<SpectrumCatalogData> loadCatalogData();
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  );
  Future<void> dispose();
}

/// Asset-backed [SpectrumDataSource] reading `catalog.sqlite` and
/// `skyglow.bin` once and caching the result.
///
/// Failed loads clear their cached [Future] so a subsequent retry can recover.
class AssetSpectrumDataSource implements SpectrumDataSource {
  AssetSpectrumDataSource({
    Future<SpectrumCatalogData> Function()? loadCatalog,
    Future<SkyGlowAtlas> Function()? loadAtlas,
  }) : _loadCatalog = loadCatalog ?? _defaultOpenAndLoad,
       _loadAtlas = loadAtlas ?? SkyGlowAtlas.openAsset;

  final Future<SpectrumCatalogData> Function() _loadCatalog;
  final Future<SkyGlowAtlas> Function() _loadAtlas;
  Future<SpectrumCatalogData>? _catalogFuture;
  Future<SkyGlowAtlas>? _atlasFuture;

  @override
  Future<SpectrumCatalogData> loadCatalogData() =>
      _catalogFuture ??= _loadCatalog().catchError((Object e, StackTrace s) {
        _catalogFuture = null;
        Error.throwWithStackTrace(e, s);
      });

  static Future<SpectrumCatalogData> _defaultOpenAndLoad() async {
    final CatalogDatabase db = await CatalogDatabase.openAsset();
    try {
      return await SpectrumPlanner.loadCatalogData(db);
    } finally {
      await db.close();
    }
  }

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async {
    final SkyGlowAtlas atlas = await (_atlasFuture ??= _loadAtlas().catchError((
      Object e,
      StackTrace s,
    ) {
      _atlasFuture = null;
      Error.throwWithStackTrace(e, s);
    }));
    final SkyGlowSample sample = atlas.sample(latitudeDeg, longitudeDeg);
    return (brightness: sample.brightness, covered: sample.covered);
  }

  @override
  Future<void> dispose() async {
    _catalogFuture = null;
    _atlasFuture = null;
  }
}

/// Section filter on the spectroscopy observing screen.
enum SpectrumSectionFilter { all, tour, special, emission, planets }

/// Immutable UI state exposed by [SpectrumController].
@immutable
class SpectrumState {
  const SpectrumState({
    this.plan,
    this.loading = false,
    this.error,
    this.eveningDate,
    this.filter = SpectrumSectionFilter.all,
  });

  final SpectrumPlan? plan;
  final bool loading;
  final Object? error;
  final LocalDate? eveningDate;
  final SpectrumSectionFilter filter;

  static const Object _keep = Object();

  SpectrumState copyWith({
    Object? plan = _keep,
    bool? loading,
    Object? error = _keep,
    Object? eveningDate = _keep,
    SpectrumSectionFilter? filter,
  }) => SpectrumState(
    plan: identical(plan, _keep) ? this.plan : plan as SpectrumPlan?,
    loading: loading ?? this.loading,
    error: identical(error, _keep) ? this.error : error,
    eveningDate: identical(eveningDate, _keep)
        ? this.eveningDate
        : eveningDate as LocalDate?,
    filter: filter ?? this.filter,
  );
}

/// Coordinates computing [SpectrumPlan] in a background isolate and managing
/// the spectroscopy screen's date and section filter state.
class SpectrumController extends ValueNotifier<SpectrumState> {
  SpectrumController({
    SpectrumDataSource? dataSource,
    DateTime Function()? clock,
    this.useIsolate = true,
    SpectrumPlan? initialPlan,
  }) : _dataSource = dataSource ?? AssetSpectrumDataSource(),
       _ownsDataSource = dataSource == null,
       _clock = clock ?? _defaultClock,
       super(
         SpectrumState(
           plan: initialPlan,
           eveningDate: initialPlan?.eveningDate,
         ),
       );

  final SpectrumDataSource _dataSource;
  final bool _ownsDataSource;
  final DateTime Function() _clock;
  final bool useIsolate;

  ObservingSite? _lastSite;
  EquipmentProfile? _lastEquipment;
  int _generation = 0;
  bool _disposed = false;

  static DateTime _defaultClock() => DateTime.now().toUtc();

  DateTime get nowUtc => _clock().toUtc();

  /// Recomputes [SpectrumPlan] when [site] or [equipment] changes.
  Future<void> syncInputs({
    required ObservingSite? site,
    required EquipmentProfile? equipment,
    bool force = false,
  }) async {
    if (_disposed) {
      return;
    }
    if (site == null) {
      _generation++;
      _lastSite = null;
      _lastEquipment = equipment;
      value = value.copyWith(plan: null, loading: false, error: null);
      return;
    }
    final LocalDate targetDate =
        value.eveningDate ??
        LocalDate.forObservingInstant(nowUtc, site.timeZoneId);
    final bool sameSite = _sameSite(_lastSite, site);
    final bool sameEquip = _sameEquipment(_lastEquipment, equipment);
    final bool sameDate = value.plan?.eveningDate == targetDate;
    if (!force && sameSite && sameEquip && sameDate && value.plan != null) {
      return;
    }

    _lastSite = site;
    _lastEquipment = equipment;
    final int gen = ++_generation;
    value = value.copyWith(loading: true, error: null, eveningDate: targetDate);

    try {
      final SpectrumCatalogData catalog = await _dataSource.loadCatalogData();
      final ({SkyBrightness brightness, bool covered}) sky = await _dataSource
          .darkSkyAt(site.latitudeDeg, site.longitudeDeg);
      if (_disposed || gen != _generation) {
        return;
      }
      final SkyBrightness darkSky = site.skyOverride ?? sky.brightness;
      final SpectrumPlan plan = useIsolate
          ? await Isolate.run<SpectrumPlan>(
              () => SpectrumPlanner.build(
                site: site,
                eveningDate: targetDate,
                darkSky: darkSky,
                catalog: catalog,
                equipment: equipment,
              ),
            )
          : SpectrumPlanner.build(
              site: site,
              eveningDate: targetDate,
              darkSky: darkSky,
              catalog: catalog,
              equipment: equipment,
            );
      if (_disposed || gen != _generation) {
        return;
      }
      value = value.copyWith(plan: plan, loading: false, error: null);
    } on Object catch (e) {
      if (_disposed || gen != _generation) {
        return;
      }
      value = value.copyWith(loading: false, error: e);
    }
  }

  Future<void> previousNight() => _shiftDays(-1);
  Future<void> nextNight() => _shiftDays(1);

  Future<void> resetToTonight() async {
    final ObservingSite? site = _lastSite;
    if (site == null) {
      return;
    }
    final LocalDate tonight = LocalDate.forObservingInstant(
      nowUtc,
      site.timeZoneId,
    );
    await setDate(tonight);
  }

  Future<void> setDate(LocalDate date) async {
    if (_disposed) {
      return;
    }
    value = value.copyWith(eveningDate: date);
    final ObservingSite? site = _lastSite;
    if (site != null) {
      await syncInputs(site: site, equipment: _lastEquipment, force: true);
    }
  }

  Future<void> _shiftDays(int delta) async {
    final ObservingSite? site = _lastSite;
    final LocalDate? current =
        value.eveningDate ??
        (site == null
            ? null
            : LocalDate.forObservingInstant(nowUtc, site.timeZoneId));
    if (current == null) {
      return;
    }
    await setDate(current.addDays(delta));
  }

  void setFilter(SpectrumSectionFilter filter) {
    if (value.filter == filter) {
      return;
    }
    value = value.copyWith(filter: filter);
  }

  static bool _sameSite(ObservingSite? a, ObservingSite? b) {
    if (identical(a, b)) {
      return true;
    }
    if (a == null || b == null) {
      return false;
    }
    return a.id == b.id &&
        a.latitudeDeg == b.latitudeDeg &&
        a.longitudeDeg == b.longitudeDeg &&
        a.elevationM == b.elevationM &&
        a.timeZoneId == b.timeZoneId &&
        a.horizon == b.horizon &&
        a.skyOverride == b.skyOverride;
  }

  static bool _sameEquipment(EquipmentProfile? a, EquipmentProfile? b) {
    if (identical(a, b)) {
      return true;
    }
    if (a == null || b == null) {
      return false;
    }
    return a.id == b.id &&
        a.opticsKind == b.opticsKind &&
        a.apertureMm == b.apertureMm &&
        a.spectrograph == b.spectrograph &&
        a.lightLossMag == b.lightLossMag;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    if (_ownsDataSource) {
      unawaited(_dataSource.dispose());
    }
    super.dispose();
  }
}

/// Provides [SpectrumController] to descendant widgets.
class SpectrumScope extends InheritedWidget {
  const SpectrumScope({
    required this.controller,
    required super.child,
    super.key,
  });

  final SpectrumController controller;

  static SpectrumController of(BuildContext context) {
    final SpectrumScope? scope = context
        .dependOnInheritedWidgetOfExactType<SpectrumScope>();
    assert(scope != null, 'No SpectrumScope above this widget');
    return scope!.controller;
  }

  static SpectrumController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpectrumScope>()?.controller;

  @override
  bool updateShouldNotify(SpectrumScope oldWidget) =>
      controller != oldWidget.controller;
}
