import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/content/tutorial_library.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/solar/solar_activity.dart';
import '../../core/solar/solar_day.dart';
import '../../core/solar/solar_events.dart';
import '../../core/solar/solar_safety.dart';

/// Immutable UI state for the solar observing screen.
@immutable
class SolarState {
  const SolarState({
    required this.safetyRecord,
    required this.safetyLoaded,
    required this.safetySaveFailed,
    required this.sessionOnly,
    required this.localDate,
    required this.assessment,
    required this.selectedImageSource,
    this.site,
    this.profile,
    this.dayWindow,
    this.specialEvents,
    this.activityResult,
    this.activityLoading = false,
    this.imageResults = const <String, SolarImageResult>{},
    this.imageLoadingIds = const <String>{},
  });

  final SolarSafetyRecord safetyRecord;
  final bool safetyLoaded;
  final bool safetySaveFailed;
  final bool sessionOnly;

  /// Selected local calendar date represented as UTC midnight (`YYYY-MM-DD`).
  final DateTime localDate;
  final ObservingSite? site;
  final EquipmentProfile? profile;
  final SolarSafetyAssessment assessment;
  final SolarDayWindow? dayWindow;
  final SolarSpecialEvents? specialEvents;
  final SolarActivityResult? activityResult;
  final bool activityLoading;
  final SolarImagerySource selectedImageSource;
  final Map<String, SolarImageResult> imageResults;
  final Set<String> imageLoadingIds;

  bool get safetyAcknowledged => safetyRecord.isCurrentAcknowledged;

  SolarImageResult? get currentImageResult =>
      imageResults[selectedImageSource.id];

  bool get isCurrentImageLoading =>
      imageLoadingIds.contains(selectedImageSource.id);

  SolarState copyWith({
    SolarSafetyRecord? safetyRecord,
    bool? safetyLoaded,
    bool? safetySaveFailed,
    bool? sessionOnly,
    DateTime? localDate,
    ObservingSite? site,
    bool clearSite = false,
    EquipmentProfile? profile,
    bool clearProfile = false,
    SolarSafetyAssessment? assessment,
    SolarDayWindow? dayWindow,
    bool clearDayWindow = false,
    SolarSpecialEvents? specialEvents,
    bool clearSpecialEvents = false,
    SolarActivityResult? activityResult,
    bool? activityLoading,
    SolarImagerySource? selectedImageSource,
    Map<String, SolarImageResult>? imageResults,
    Set<String>? imageLoadingIds,
  }) {
    return SolarState(
      safetyRecord: safetyRecord ?? this.safetyRecord,
      safetyLoaded: safetyLoaded ?? this.safetyLoaded,
      safetySaveFailed: safetySaveFailed ?? this.safetySaveFailed,
      sessionOnly: sessionOnly ?? this.sessionOnly,
      localDate: localDate ?? this.localDate,
      site: clearSite ? null : (site ?? this.site),
      profile: clearProfile ? null : (profile ?? this.profile),
      assessment: assessment ?? this.assessment,
      dayWindow: clearDayWindow ? null : (dayWindow ?? this.dayWindow),
      specialEvents: clearSpecialEvents
          ? null
          : (specialEvents ?? this.specialEvents),
      activityResult: activityResult ?? this.activityResult,
      activityLoading: activityLoading ?? this.activityLoading,
      selectedImageSource: selectedImageSource ?? this.selectedImageSource,
      imageResults: imageResults ?? this.imageResults,
      imageLoadingIds: imageLoadingIds ?? this.imageLoadingIds,
    );
  }
}

/// Manages solar safety acknowledgement, daytime solar altitude windows,
/// offline solar eclipse/transit forecasts, and live NOAA SWPC + SDO/GONG
/// reference imagery with local caching and offline degradation.
class SolarController extends ValueNotifier<SolarState> {
  SolarController({
    SolarSafetyStore? safetyStore,
    SolarActivityService? activityService,
    SolarImageryService? imageryService,
    DateTime Function()? clock,
    bool sessionOnly = false,
    SolarSafetyRecord initialSafetyRecord = const SolarSafetyRecord(),
  }) : _safetyStore =
           safetyStore ?? MemorySolarSafetyStore(initialSafetyRecord),
       _activityService = activityService ?? SolarActivityService(),
       _imageryService = imageryService ?? SolarImageryService(),
       _clock = clock ?? _utcNow,
       super(
         SolarState(
           safetyRecord: initialSafetyRecord,
           safetyLoaded: false,
           safetySaveFailed: false,
           sessionOnly: sessionOnly,
           localDate: _todayDate((clock ?? _utcNow)().toUtc(), null),
           assessment: SolarSafetyGate.evaluate(
             profile: null,
             safetyAcknowledged: initialSafetyRecord.isCurrentAcknowledged,
           ),
           selectedImageSource: SolarImageryCatalog.sdoHmiContinuum,
         ),
       );

  final SolarSafetyStore _safetyStore;
  final SolarActivityService _activityService;
  final SolarImageryService _imageryService;
  final DateTime Function() _clock;

  bool _disposed = false;
  bool _hasCustomDate = false;
  bool _userPickedImageSource = false;
  int _activityEpoch = 0;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Loads the persisted solar safety confirmation record.
  Future<void> loadSafety() async {
    SolarSafetyRecord loaded = const SolarSafetyRecord();
    try {
      loaded = await _safetyStore.load();
    } on Object {
      try {
        await _safetyStore.setAsideUnreadable();
      } on Object {
        // Ignore rename errors; stay unacknowledged for safety.
      }
      loaded = const SolarSafetyRecord();
    }
    if (_disposed) {
      return;
    }
    final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
      profile: value.profile,
      safetyAcknowledged: loaded.isCurrentAcknowledged,
    );
    value = value.copyWith(
      safetyRecord: loaded,
      safetyLoaded: true,
      assessment: assessment,
      selectedImageSource: _resolveImageSource(assessment),
    );
  }

  /// Records the user's explicit confirmation of the current solar safety
  /// notice and re-evaluates [SolarSafetyGate].
  Future<void> confirmSafetyNotice() async {
    final SolarSafetyRecord confirmed = SolarSafetyRecord.confirm(
      _clock().toUtc(),
    );
    bool saveFailed = false;
    try {
      await _safetyStore.save(confirmed);
    } on Object {
      saveFailed = true;
    }
    if (_disposed) {
      return;
    }
    final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
      profile: value.profile,
      safetyAcknowledged: confirmed.isCurrentAcknowledged,
    );
    value = value.copyWith(
      safetyRecord: confirmed,
      safetyLoaded: true,
      safetySaveFailed: saveFailed,
      assessment: assessment,
      selectedImageSource: _resolveImageSource(assessment),
    );
  }

  /// Synchronizes the active observing site and equipment profile from app
  /// scopes and recalculates solar ephemeris when inputs change.
  void syncInputs({
    required ObservingSite? site,
    required EquipmentProfile? profile,
  }) {
    final bool siteChanged = !_sameSite(value.site, site);
    final bool profileChanged = !_sameProfile(value.profile, profile);
    final bool needsDayWindow = site != null && value.dayWindow == null;
    final bool needsEvents = site != null && value.specialEvents == null;

    if (!siteChanged && !profileChanged && !needsDayWindow && !needsEvents) {
      return;
    }

    final DateTime date = _hasCustomDate
        ? value.localDate
        : _todayDate(_clock().toUtc(), site);

    final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
      profile: profile,
      safetyAcknowledged: value.safetyAcknowledged,
    );

    final SolarDayWindow? dayWindow = site == null
        ? null
        : _computeDayWindow(site, date);

    final SolarSpecialEvents? events;
    if (site == null) {
      events = null;
    } else if (siteChanged || value.specialEvents == null) {
      events = SolarEventsService.upcoming(
        _observerFor(site),
        _clock().toUtc(),
      );
    } else {
      events = value.specialEvents;
    }

    value = value.copyWith(
      site: site,
      clearSite: site == null,
      profile: profile,
      clearProfile: profile == null,
      localDate: date,
      assessment: assessment,
      dayWindow: dayWindow,
      clearDayWindow: dayWindow == null,
      specialEvents: events,
      clearSpecialEvents: events == null,
      selectedImageSource: _resolveImageSource(assessment),
    );
  }

  /// Shifts the selected local date by [deltaDays] and recalculates the
  /// daytime solar altitude curve.
  void shiftDate(int deltaDays) {
    final DateTime next = DateTime.utc(
      value.localDate.year,
      value.localDate.month,
      value.localDate.day + deltaDays,
    );
    setDate(next);
  }

  /// Selects a specific local calendar date.
  void setDate(DateTime date) {
    final DateTime normalized = DateTime.utc(date.year, date.month, date.day);
    _hasCustomDate = true;
    final ObservingSite? site = value.site;
    final SolarDayWindow? dayWindow = site == null
        ? null
        : _computeDayWindow(site, normalized);
    value = value.copyWith(
      localDate: normalized,
      dayWindow: dayWindow,
      clearDayWindow: dayWindow == null,
    );
  }

  /// Resets the selected date to today in the active site's time zone.
  void resetToday() {
    _hasCustomDate = false;
    final DateTime today = _todayDate(_clock().toUtc(), value.site);
    final ObservingSite? site = value.site;
    final SolarDayWindow? dayWindow = site == null
        ? null
        : _computeDayWindow(site, today);
    value = value.copyWith(
      localDate: today,
      dayWindow: dayWindow,
      clearDayWindow: dayWindow == null,
    );
  }

  /// Current UTC instant from the controller's clock (pinned in tests).
  DateTime nowUtc() => _clock().toUtc();

  /// True when the selected date matches today in the active site's time zone.
  bool get isToday {
    final DateTime today = _todayDate(_clock().toUtc(), value.site);
    return value.localDate.year == today.year &&
        value.localDate.month == today.month &&
        value.localDate.day == today.day;
  }

  /// Ensures NOAA solar activity and the currently selected reference image
  /// have been requested at least once.
  Future<void> ensureLiveDataLoaded() async {
    final List<Future<void>> tasks = <Future<void>>[];
    if (value.activityResult == null && !value.activityLoading) {
      tasks.add(loadActivity());
    }
    final SolarImagerySource img = value.selectedImageSource;
    if (!value.imageResults.containsKey(img.id) &&
        !value.imageLoadingIds.contains(img.id)) {
      tasks.add(_loadImage(img));
    }
    if (tasks.isNotEmpty) {
      await Future.wait(tasks);
    }
  }

  /// Forces a live refresh of both NOAA SWPC activity and the selected
  /// SDO/GONG reference image.
  Future<void> refreshLiveData() async {
    await Future.wait(<Future<void>>[
      loadActivity(forceRefresh: true),
      _loadImage(value.selectedImageSource, forceRefresh: true),
    ]);
  }

  /// Loads NOAA SWPC real-time solar activity (with cache and offline
  /// degradation handled inside [SolarActivityService]).
  Future<void> loadActivity({bool forceRefresh = false}) async {
    final int epoch = ++_activityEpoch;
    value = value.copyWith(activityLoading: true);
    final SolarActivityResult result = await _activityService.fetch(
      forceRefresh: forceRefresh,
    );
    if (_disposed || epoch != _activityEpoch) {
      return;
    }
    value = value.copyWith(activityResult: result, activityLoading: false);
  }

  /// Switches the active SDO/GONG reference imagery channel and loads it if
  /// not already cached in memory.
  Future<void> selectImageSource(
    SolarImagerySource source, {
    bool forceRefresh = false,
  }) async {
    _userPickedImageSource = true;
    value = value.copyWith(selectedImageSource: source);
    if (forceRefresh || !value.imageResults.containsKey(source.id)) {
      await _loadImage(source, forceRefresh: forceRefresh);
    }
  }

  Future<void> _loadImage(
    SolarImagerySource source, {
    bool forceRefresh = false,
  }) async {
    if (value.imageLoadingIds.contains(source.id) && !forceRefresh) {
      return;
    }
    final Set<String> loading = Set<String>.of(value.imageLoadingIds)
      ..add(source.id);
    value = value.copyWith(imageLoadingIds: Set<String>.unmodifiable(loading));

    final SolarImageResult result = await _imageryService.fetchImage(
      source,
      forceRefresh: forceRefresh,
    );
    if (_disposed) {
      return;
    }
    final Set<String> nextLoading = Set<String>.of(value.imageLoadingIds)
      ..remove(source.id);
    final Map<String, SolarImageResult> nextResults =
        Map<String, SolarImageResult>.of(value.imageResults)
          ..[source.id] = result;
    value = value.copyWith(
      imageResults: Map<String, SolarImageResult>.unmodifiable(nextResults),
      imageLoadingIds: Set<String>.unmodifiable(nextLoading),
    );
  }

  SolarImagerySource _resolveImageSource(SolarSafetyAssessment assessment) {
    if (_userPickedImageSource) {
      return value.selectedImageSource;
    }
    final List<SolarImagerySource> ordered =
        SolarImageryCatalog.prioritizedForFilters(
          assessment.certifiedSolarFilters,
        );
    return ordered.first;
  }

  static SolarDayWindow _computeDayWindow(
    ObservingSite site,
    DateTime localDate,
  ) {
    final DateTime startUtc = _localMidnightUtc(site.timeZoneId, localDate);
    return SolarDayWindow.compute(_observerFor(site), startUtc);
  }

  static DateTime _localMidnightUtc(String timeZoneId, DateTime localDate) {
    if (TimeZoneRules.isKnown(timeZoneId)) {
      return TimeZoneRules.localToUtc(
        timeZoneId,
        localDate.year,
        localDate.month,
        localDate.day,
      );
    }
    return DateTime.utc(localDate.year, localDate.month, localDate.day);
  }

  static DateTime _todayDate(DateTime nowUtc, ObservingSite? site) {
    if (site != null && TimeZoneRules.isKnown(site.timeZoneId)) {
      final Duration offset = TimeZoneRules.offsetAt(site.timeZoneId, nowUtc);
      final DateTime wall = nowUtc.add(offset);
      return DateTime.utc(wall.year, wall.month, wall.day);
    }
    final DateTime local = nowUtc.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  static Observer _observerFor(ObservingSite site) => Observer(
    latitudeDeg: site.latitudeDeg,
    longitudeDeg: site.longitudeDeg,
    elevationM: site.elevationM,
  );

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
        a.timeZoneId == b.timeZoneId;
  }

  static bool _sameProfile(EquipmentProfile? a, EquipmentProfile? b) {
    if (identical(a, b)) {
      return true;
    }
    if (a == null || b == null) {
      return false;
    }
    if (a.id != b.id || a.filters.length != b.filters.length) {
      return false;
    }
    return a.filters.containsAll(b.filters);
  }

  static DateTime _utcNow() => DateTime.now().toUtc();
}

/// Provides [SolarController] and a [ContentReader] for the offline
/// `solar-safety` guide to descendant widgets.
class SolarScope extends InheritedWidget {
  const SolarScope({
    required this.controller,
    required super.child,
    super.key,
    this.contentReader,
  });

  final SolarController controller;
  final ContentReader? contentReader;

  ContentReader get effectiveContentReader =>
      contentReader ?? rootBundle.loadString;

  static SolarScope of(BuildContext context) {
    final SolarScope? scope = context
        .dependOnInheritedWidgetOfExactType<SolarScope>();
    assert(scope != null, 'No SolarScope above this widget');
    return scope!;
  }

  static SolarScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SolarScope>();

  @override
  bool updateShouldNotify(SolarScope oldWidget) =>
      controller != oldWidget.controller ||
      contentReader != oldWidget.contentReader;
}
