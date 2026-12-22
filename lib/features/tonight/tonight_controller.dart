import 'dart:async' show Completer, Timer, unawaited;
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../../core/data/catalog_database.dart';
import '../../core/data/sky_glow_atlas.dart';
import '../../core/events/minor_bodies/minor_bodies.dart';
import '../../core/geo/observing_site.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/sky/observability.dart';
import '../../core/sky/score_weights.dart';
import '../../core/sky/sky_brightness.dart';
import '../../core/weather/weather.dart';
import 'named_target.dart';

/// Supplies candidate targets and dark-sky brightness for [TonightController].
///
/// The default implementation loads the bundled `catalog.sqlite` and
/// `skyglow.bin` once and caches them; tests can supply an in-memory source.
abstract class TonightDataSource {
  Future<List<CatalogCandidate>> loadCandidates();
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  );
  Future<void> dispose();
}

/// Asset-backed [TonightDataSource] using `catalog.sqlite` and `skyglow.bin`.
class AssetTonightDataSource implements TonightDataSource {
  Future<List<CatalogCandidate>>? _candidatesFuture;
  Future<SkyGlowAtlas>? _atlasFuture;

  @override
  Future<List<CatalogCandidate>> loadCandidates() =>
      _candidatesFuture ??= _openAndLoadCandidates();

  Future<List<CatalogCandidate>> _openAndLoadCandidates() async {
    final CatalogDatabase db = await CatalogDatabase.openAsset();
    try {
      return await TonightPlanner.loadCandidates(db);
    } finally {
      await db.close();
    }
  }

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async {
    final SkyGlowAtlas atlas = await (_atlasFuture ??=
        SkyGlowAtlas.openAsset());
    final SkyGlowSample sample = atlas.sample(latitudeDeg, longitudeDeg);
    return (brightness: sample.brightness, covered: sample.covered);
  }

  @override
  Future<void> dispose() async {
    _candidatesFuture = null;
    _atlasFuture = null;
  }
}

/// Snapshot of state exposed by [TonightController].
@immutable
class TonightState {
  const TonightState({
    this.plan,
    this.loading = false,
    this.error,
    this.eveningDate,
    this.category,
    this.onlyVisible = true,
    this.sort = TonightSort.schedule,
    this.selectedTargetId,
    this.weatherResult,
    this.weatherLoading = false,
    this.weatherEnabled = true,
    this.timeRange,
  });

  final TonightPlan? plan;
  final bool loading;
  final Object? error;
  final LocalDate? eveningDate;
  final TargetCategory? category;
  final bool onlyVisible;
  final TonightSort sort;
  final String? selectedTargetId;
  final WeatherFetchResult? weatherResult;
  final bool weatherLoading;
  final bool weatherEnabled;

  /// Part of the night the plan is limited to; null for the whole night.
  final ObservingTimeRange? timeRange;

  /// Filtered and sorted targets for the current controls.
  List<PlannedTarget> get filteredTargets => plan == null
      ? const <PlannedTarget>[]
      : plan!.query(category: category, onlyVisible: onlyVisible, sort: sort);

  static const Object _keep = Object();

  TonightState copyWith({
    Object? plan = _keep,
    bool? loading,
    Object? error = _keep,
    Object? eveningDate = _keep,
    Object? category = _keep,
    bool? onlyVisible,
    TonightSort? sort,
    Object? selectedTargetId = _keep,
    Object? weatherResult = _keep,
    bool? weatherLoading,
    bool? weatherEnabled,
    Object? timeRange = _keep,
  }) => TonightState(
    plan: identical(plan, _keep) ? this.plan : plan as TonightPlan?,
    loading: loading ?? this.loading,
    error: identical(error, _keep) ? this.error : error,
    eveningDate: identical(eveningDate, _keep)
        ? this.eveningDate
        : eveningDate as LocalDate?,
    category: identical(category, _keep)
        ? this.category
        : category as TargetCategory?,
    onlyVisible: onlyVisible ?? this.onlyVisible,
    sort: sort ?? this.sort,
    selectedTargetId: identical(selectedTargetId, _keep)
        ? this.selectedTargetId
        : selectedTargetId as String?,
    weatherResult: identical(weatherResult, _keep)
        ? this.weatherResult
        : weatherResult as WeatherFetchResult?,
    weatherLoading: weatherLoading ?? this.weatherLoading,
    weatherEnabled: weatherEnabled ?? this.weatherEnabled,
    timeRange: identical(timeRange, _keep)
        ? this.timeRange
        : timeRange as ObservingTimeRange?,
  );
}

/// Coordinates computing [TonightPlan] and holding the Tonight page's date,
/// filter, and sort controls.
class TonightController extends ValueNotifier<TonightState> {
  TonightController({
    TonightDataSource? dataSource,
    this.weatherService,
    DateTime Function()? clock,
    this.useIsolate = true,
    TonightPlan? initialPlan,
    this.weatherAutoRefreshInterval = weatherRetryInterval,
  }) : _dataSource = dataSource ?? AssetTonightDataSource(),
       _ownsDataSource = dataSource == null,
       _clock = clock ?? _defaultClock,
       super(
         TonightState(plan: initialPlan, eveningDate: initialPlan?.eveningDate),
       ) {
    _startWeatherTimer();
  }

  final TonightDataSource _dataSource;
  final bool _ownsDataSource;
  final OpenMeteoService? weatherService;
  final DateTime Function() _clock;
  final bool useIsolate;

  /// Interval for periodic background weather auto-retry/refresh checks.
  final Duration weatherAutoRefreshInterval;

  /// Minimum cooldown between automatic weather retry/refresh attempts.
  static const Duration weatherRetryInterval = Duration(minutes: 10);

  ObservingSite? _lastSite;
  Instrument? _lastInstrument;
  List<MinorBodyEntry> _lastMinorBodies = const <MinorBodyEntry>[];
  ScoreWeights _lastWeights = ScoreWeights.standard;
  int _generation = 0;
  int _weatherGeneration = 0;
  String? _weatherSiteKey;
  DateTime? _lastWeatherAttemptUtc;
  Timer? _weatherTimer;
  bool _disposed = false;

  /// Whether this controller is wired to a weather service.
  bool get hasWeatherService => weatherService != null;

  static DateTime _defaultClock() => DateTime.now().toUtc();

  /// Current UTC instant according to the controller's clock.
  DateTime get nowUtc => _clock().toUtc();

  /// Recomputes the plan when [site], [instrument], or [weatherEnabled]
  /// changes (or when forced).
  Future<void> syncInputs({
    required ObservingSite? site,
    required Instrument instrument,
    bool force = false,
    bool weatherEnabled = true,
    List<MinorBodyEntry>? minorBodies,
    ScoreWeights? weights,
  }) async {
    if (_disposed) {
      return;
    }
    if (site == null) {
      _generation++;
      _weatherGeneration++;
      _lastSite = null;
      _lastInstrument = instrument;
      _lastWeights = weights ?? _lastWeights;
      _weatherSiteKey = null;
      _lastWeatherAttemptUtc = null;
      value = value.copyWith(
        plan: null,
        loading: false,
        error: null,
        weatherResult: null,
        weatherLoading: false,
        weatherEnabled: weatherEnabled,
      );
      return;
    }
    final bool weatherEnabledChanged = value.weatherEnabled != weatherEnabled;
    final bool hadWeatherData =
        value.weatherResult?.hasData == true || value.plan?.weather != null;
    final String nextWeatherKey = OpenMeteoService.siteKey(
      site.latitudeDeg,
      site.longitudeDeg,
    );
    final bool weatherKeyChanged = _weatherSiteKey != nextWeatherKey;
    if (!weatherEnabled) {
      _weatherGeneration++;
      _weatherSiteKey = nextWeatherKey;
      _lastWeatherAttemptUtc = null;
      if (weatherEnabledChanged ||
          value.weatherResult != null ||
          value.weatherLoading) {
        value = value.copyWith(
          weatherEnabled: false,
          weatherResult: null,
          weatherLoading: false,
        );
      }
    } else {
      if (weatherEnabledChanged) {
        value = value.copyWith(weatherEnabled: true);
      }
      if (weatherKeyChanged) {
        _weatherSiteKey = nextWeatherKey;
        _lastWeatherAttemptUtc = null;
        value = value.copyWith(weatherResult: null, weatherLoading: false);
      }
      final OpenMeteoService? service = weatherService;
      if (service != null &&
          !value.weatherLoading &&
          (weatherKeyChanged ||
              value.weatherResult == null ||
              _shouldAutoRefreshWeather(service))) {
        unawaited(_fetchWeather(site, forceRefresh: false));
      }
    }
    final LocalDate targetDate =
        value.eveningDate ??
        LocalDate.forObservingInstant(nowUtc, site.timeZoneId);
    final List<MinorBodyEntry> effectiveMinorBodies = minorBodies != null
        ? List<MinorBodyEntry>.unmodifiable(minorBodies)
        : _lastMinorBodies;
    final ScoreWeights effectiveWeights = weights ?? _lastWeights;
    final bool sameWeights = _lastWeights == effectiveWeights;
    final bool sameSite = _lastSite == site;
    final bool sameInstrument =
        _lastInstrument != null &&
        _sameInstrument(_lastInstrument!, instrument);
    final bool sameMinorBodies = _sameMinorBodies(
      _lastMinorBodies,
      effectiveMinorBodies,
    );
    final bool sameDate = value.plan?.eveningDate == targetDate;
    final ObservingTimeRange? timeRange = value.timeRange;
    final bool effectiveForce =
        force || (weatherEnabledChanged && !weatherEnabled && hadWeatherData);
    if (!effectiveForce &&
        sameSite &&
        sameInstrument &&
        sameMinorBodies &&
        sameWeights &&
        sameDate &&
        value.plan != null) {
      return;
    }

    _lastSite = site;
    _lastInstrument = instrument;
    _lastMinorBodies = effectiveMinorBodies;
    _lastWeights = effectiveWeights;
    final int gen = ++_generation;
    value = value.copyWith(loading: true, error: null, eveningDate: targetDate);

    try {
      final List<CatalogCandidate> candidates = await _dataSource
          .loadCandidates();
      final ({SkyBrightness brightness, bool covered}) sky = await _dataSource
          .darkSkyAt(site.latitudeDeg, site.longitudeDeg);
      if (_disposed || gen != _generation) {
        return;
      }
      final WeatherForecast? activeForecast =
          weatherEnabled && _weatherSiteKey == nextWeatherKey
          ? value.weatherResult?.forecast
          : null;
      // The user's own reading for this site wins over the atlas.
      final SkyBrightness darkSky = site.skyOverride ?? sky.brightness;
      final bool covered = site.skyOverride != null || sky.covered;
      final TonightPlan plan = useIsolate
          ? await Isolate.run<TonightPlan>(
              () => TonightPlanner.build(
                site: site,
                eveningDate: targetDate,
                instrument: instrument,
                darkSky: darkSky,
                skyGlowCovered: covered,
                candidates: candidates,
                minorBodies: effectiveMinorBodies,
                weatherForecast: activeForecast,
                weights: effectiveWeights,
                timeRange: timeRange,
              ),
            )
          : TonightPlanner.build(
              site: site,
              eveningDate: targetDate,
              instrument: instrument,
              darkSky: darkSky,
              skyGlowCovered: covered,
              candidates: candidates,
              minorBodies: effectiveMinorBodies,
              weatherForecast: activeForecast,
              weights: effectiveWeights,
              timeRange: timeRange,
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

  void _startWeatherTimer() {
    _weatherTimer?.cancel();
    _weatherTimer = null;
    if (_disposed ||
        weatherService == null ||
        weatherAutoRefreshInterval <= Duration.zero) {
      return;
    }
    _weatherTimer = Timer.periodic(
      weatherAutoRefreshInterval,
      (_) => _onWeatherAutoRefreshTick(),
    );
  }

  void _onWeatherAutoRefreshTick() {
    final OpenMeteoService? service = weatherService;
    final ObservingSite? site = _lastSite;
    if (_disposed ||
        service == null ||
        site == null ||
        _lastInstrument == null ||
        !value.weatherEnabled ||
        value.weatherLoading) {
      return;
    }
    if (_shouldAutoRefreshWeather(service)) {
      unawaited(_fetchWeather(site, forceRefresh: false));
    }
  }

  bool _shouldAutoRefreshWeather(OpenMeteoService service) {
    final WeatherFetchResult? r = value.weatherResult;
    if (r == null) {
      return true;
    }
    final DateTime now = nowUtc;
    final bool staleOrExpired =
        r.source == WeatherDataSource.unavailable ||
        r.source == WeatherDataSource.staleCache ||
        (r.forecast != null &&
            now.difference(r.forecast!.fetchedAtUtc) >= service.cacheTtl);
    if (!staleOrExpired) {
      return false;
    }
    final DateTime? lastAttempt = _lastWeatherAttemptUtc;
    if (lastAttempt != null &&
        now.difference(lastAttempt) < weatherAutoRefreshInterval) {
      return false;
    }
    return true;
  }

  /// Forces a fresh weather fetch for the active site and updates the plan.
  Future<void> refreshWeather() async {
    final ObservingSite? site = _lastSite;
    if (_disposed ||
        weatherService == null ||
        site == null ||
        !value.weatherEnabled) {
      return;
    }
    await _fetchWeather(site, forceRefresh: true);
  }

  Future<void> _fetchWeather(
    ObservingSite site, {
    required bool forceRefresh,
  }) async {
    final OpenMeteoService? service = weatherService;
    if (_disposed || service == null || !value.weatherEnabled) {
      return;
    }
    final String key = OpenMeteoService.siteKey(
      site.latitudeDeg,
      site.longitudeDeg,
    );
    final int wGen = ++_weatherGeneration;
    _lastWeatherAttemptUtc = nowUtc;
    _startWeatherTimer();
    value = value.copyWith(weatherLoading: true);
    final WeatherFetchResult result = await service.fetch(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      forceRefresh: forceRefresh,
    );
    if (_disposed ||
        wGen != _weatherGeneration ||
        _weatherSiteKey != key ||
        !value.weatherEnabled) {
      return;
    }
    value = value.copyWith(weatherResult: result, weatherLoading: false);
    final ObservingSite? currentSite = _lastSite;
    final Instrument? currentInstrument = _lastInstrument;
    if (result.hasData && currentSite != null && currentInstrument != null) {
      await syncInputs(
        site: currentSite,
        instrument: currentInstrument,
        force: true,
        weatherEnabled: value.weatherEnabled,
      );
    }
  }

  /// Moves to the previous observing night.
  Future<void> previousNight() => _shiftDays(-1);

  /// Moves to the next observing night.
  Future<void> nextNight() => _shiftDays(1);

  /// Jumps back to tonight in the active site's time zone.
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

  /// Sets a specific observing evening date and recomputes.
  Future<void> setDate(LocalDate date) async {
    if (_disposed) {
      return;
    }
    value = value.copyWith(eveningDate: date);
    final ObservingSite? site = _lastSite;
    final Instrument? instrument = _lastInstrument;
    if (site != null && instrument != null) {
      await syncInputs(
        site: site,
        instrument: instrument,
        force: true,
        weatherEnabled: value.weatherEnabled,
      );
    }
  }

  /// Limits the plan to [range], or clears the limit, and recomputes.
  Future<void> setTimeRange(ObservingTimeRange? range) async {
    if (_disposed || value.timeRange == range) {
      return;
    }
    value = value.copyWith(timeRange: range);
    final ObservingSite? site = _lastSite;
    final Instrument? instrument = _lastInstrument;
    if (site != null && instrument != null) {
      await syncInputs(
        site: site,
        instrument: instrument,
        force: true,
        weatherEnabled: value.weatherEnabled,
      );
    }
  }

  /// Whether [name] is one of the targets the planner considers at all.
  Future<bool> isCatalogued(String name) async {
    try {
      final List<CatalogCandidate> all = await _dataSource.loadCandidates();
      return all.any((CatalogCandidate c) => candidateMatches(c, name));
    } on Object {
      return false;
    }
  }

  /// The plan once no recompute is running.
  Future<TonightPlan?> whenSettled() {
    if (_disposed || !value.loading) {
      return Future<TonightPlan?>.value(value.plan);
    }
    final Completer<TonightPlan?> done = Completer<TonightPlan?>();
    void check() {
      if (!value.loading) {
        removeListener(check);
        done.complete(value.plan);
      }
    }

    addListener(check);
    return done.future;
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

  void setCategory(TargetCategory? category) {
    if (value.category == category) {
      return;
    }
    value = value.copyWith(category: category);
  }

  void setOnlyVisible({required bool onlyVisible}) {
    if (value.onlyVisible == onlyVisible) {
      return;
    }
    value = value.copyWith(onlyVisible: onlyVisible);
  }

  void setSort(TonightSort sort) {
    if (value.sort == sort) {
      return;
    }
    value = value.copyWith(sort: sort);
  }

  void selectTarget(String? id) {
    value = value.copyWith(
      selectedTargetId: value.selectedTargetId == id ? null : id,
    );
  }

  static bool _sameInstrument(Instrument a, Instrument b) =>
      a.apertureMm == b.apertureMm &&
      a.minMagnification == b.minMagnification &&
      a.maxMagnification == b.maxMagnification &&
      a.lightLossMag == b.lightLossMag;

  static bool _sameMinorBodies(List<MinorBodyEntry> a, List<MinorBodyEntry> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _weatherTimer?.cancel();
    _weatherTimer = null;
    _generation++;
    _weatherGeneration++;
    if (_ownsDataSource) {
      unawaited(_dataSource.dispose());
    }
    super.dispose();
  }
}
