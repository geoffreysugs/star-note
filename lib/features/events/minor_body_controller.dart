import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';

import '../../core/events/minor_bodies/minor_bodies.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/store/preference_store.dart';

/// Function signature for evaluating nightly minor-body ephemerides
/// (injectable for synchronous deterministic widget tests).
typedef MinorBodyNightCompute = Future<List<MinorBodyNightSummary>> Function({
  required List<MinorBodyEntry> entries,
  required ObservingSite site,
  required LocalDate eveningDate,
  required double maxMagnitude,
});

final class _MinorBodyComputeRequest {
  const _MinorBodyComputeRequest({
    required this.entries,
    required this.site,
    required this.eveningDate,
    required this.maxMagnitude,
  });

  final List<MinorBodyEntry> entries;
  final ObservingSite site;
  final LocalDate eveningDate;
  final double maxMagnitude;
}

List<MinorBodyNightSummary> _computeNightIsolate(
  _MinorBodyComputeRequest req,
) => MinorBodyPlanner.evaluateNight(
  entries: req.entries,
  site: req.site,
  eveningDate: req.eveningDate,
  maxMagnitude: req.maxMagnitude,
);

Future<List<MinorBodyNightSummary>> _defaultNightCompute({
  required List<MinorBodyEntry> entries,
  required ObservingSite site,
  required LocalDate eveningDate,
  required double maxMagnitude,
}) => compute<_MinorBodyComputeRequest, List<MinorBodyNightSummary>>(
  _computeNightIsolate,
  _MinorBodyComputeRequest(
    entries: entries,
    site: site,
    eveningDate: eveningDate,
    maxMagnitude: maxMagnitude,
  ),
);

/// Immutable UI state managed by [MinorBodyController].
final class MinorBodyState {
  const MinorBodyState({
    this.catalog,
    this.source,
    this.error,
    this.rateLimited = false,
    this.loadingElements = false,
    this.computing = false,
    this.summaries = const <MinorBodyNightSummary>[],
    this.pinnedBodies = const <MinorBodyEntry>[],
    this.computedKey,
  });

  final MpcCatalog? catalog;
  final MpcDataSource? source;
  final MpcServiceError? error;
  final bool rateLimited;
  final bool loadingElements;
  final bool computing;
  final List<MinorBodyNightSummary> summaries;
  final List<MinorBodyEntry> pinnedBodies;
  final String? computedKey;

  bool get hasCatalog => catalog != null && !catalog!.isEmpty;

  bool isPinned(String id) =>
      pinnedBodies.any((MinorBodyEntry e) => e.id == id);

  MinorBodyState copyWith({
    MpcCatalog? catalog,
    MpcDataSource? source,
    MpcServiceError? error,
    bool clearError = false,
    bool? rateLimited,
    bool? loadingElements,
    bool? computing,
    List<MinorBodyNightSummary>? summaries,
    List<MinorBodyEntry>? pinnedBodies,
    String? computedKey,
  }) => MinorBodyState(
    catalog: catalog ?? this.catalog,
    source: source ?? this.source,
    error: clearError ? null : (error ?? this.error),
    rateLimited: rateLimited ?? this.rateLimited,
    loadingElements: loadingElements ?? this.loadingElements,
    computing: computing ?? this.computing,
    summaries: summaries ?? this.summaries,
    pinnedBodies: pinnedBodies ?? this.pinnedBodies,
    computedKey: computedKey ?? this.computedKey,
  );
}

/// Manages MPC orbital-element downloads, caching, background nightly
/// ephemeris evaluation, and the user's pinned comets & asteroids added to
/// the Tonight observing list.
class MinorBodyController extends ChangeNotifier {
  MinorBodyController({
    MpcService? service,
    PreferenceStore? preferences,
    MinorBodyNightCompute? nightCompute,
  }) : _service = service ?? MpcService(),
       _preferences = preferences ?? MemoryPreferenceStore(),
       _nightCompute = nightCompute ?? _defaultNightCompute;

  static const String pinnedPrefKey = 'local.minor_bodies.pinned_v1';

  final MpcService _service;
  final PreferenceStore _preferences;
  final MinorBodyNightCompute _nightCompute;

  MinorBodyState _value = const MinorBodyState();
  MinorBodyState get value => _value;

  int _requestToken = 0;
  bool _pinnedLoaded = false;

  /// Loads persisted pinned minor bodies from [PreferenceStore].
  Future<void> loadPinned() async {
    if (_pinnedLoaded) {
      return;
    }
    _pinnedLoaded = true;
    try {
      final String? raw = await _preferences.getString(pinnedPrefKey);
      if (raw == null || raw.isEmpty) {
        return;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return;
      }
      final List<MinorBodyEntry> loaded = <MinorBodyEntry>[];
      final Set<String> seen = <String>{};
      for (final Object? item in decoded) {
        if (item is Map<String, Object?>) {
          try {
            final MinorBodyEntry entry = MinorBodyEntry.fromJson(item);
            if (seen.add(entry.id)) {
              loaded.add(entry);
            }
          } on FormatException {
            // Skip corrupt entries.
          }
        }
      }
      if (loaded.isNotEmpty) {
        _value = _value.copyWith(
          pinnedBodies: List<MinorBodyEntry>.unmodifiable(loaded),
        );
        notifyListeners();
      }
    } on Object {
      // Ignore unreadable preference; start with empty pinned list.
    }
  }

  /// Toggles whether [entry] is pinned to the Tonight observing list.
  Future<void> togglePin(MinorBodyEntry entry) async {
    await loadPinned();
    final List<MinorBodyEntry> next = List<MinorBodyEntry>.of(
      _value.pinnedBodies,
    );
    final int existing = next.indexWhere(
      (MinorBodyEntry e) => e.id == entry.id,
    );
    if (existing >= 0) {
      next.removeAt(existing);
    } else {
      next.add(entry);
    }
    _value = _value.copyWith(
      pinnedBodies: List<MinorBodyEntry>.unmodifiable(next),
    );
    notifyListeners();
    await _savePinned(next);
  }

  /// Loads MPC elements (from cache or remote) and evaluates nightly positions
  /// and estimated brightness for [site].
  Future<void> ensureLoaded({
    required ObservingSite site,
    required DateTime nowUtc,
    required double maxMagnitude,
    bool forceRefreshElements = false,
  }) async {
    await loadPinned();
    final MpcCatalog? existing = _value.catalog;
    final bool catalogStale =
        existing == null ||
        existing.isEmpty ||
        nowUtc.toUtc().difference(existing.fetchedAtUtc) >= _service.cacheTtl;

    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final LocalDate eveningDate = LocalDate.forObservingInstant(
      nowUtc.toUtc(),
      zoneId,
    );

    final String baseKey = _requestKey(
      site: site,
      eveningDate: eveningDate,
      maxMagnitude: maxMagnitude,
      catalog: existing,
    );
    if (!forceRefreshElements &&
        !catalogStale &&
        _value.hasCatalog &&
        _value.computedKey == baseKey &&
        !_value.loadingElements &&
        !_value.computing) {
      return;
    }

    final int token = ++_requestToken;
    MpcCatalog? activeCatalog = existing;

    if (forceRefreshElements || catalogStale) {
      _value = _value.copyWith(
        loadingElements: true,
        clearError: true,
        rateLimited: false,
      );
      notifyListeners();

      final MpcFetchResult fetched = await _service.fetchCatalog(
        forceRefresh: forceRefreshElements,
      );
      if (token != _requestToken) {
        return;
      }

      activeCatalog = fetched.catalog ?? existing;
      _value = _value.copyWith(
        catalog: activeCatalog,
        source: fetched.source,
        error: fetched.error,
        clearError: fetched.error == null,
        rateLimited: fetched.rateLimited,
        loadingElements: false,
      );

      // Refresh orbital elements of any already-pinned bodies from the new catalog.
      if (activeCatalog != null && _value.pinnedBodies.isNotEmpty) {
        await _refreshPinnedElements(activeCatalog);
      }

      if (activeCatalog == null || activeCatalog.isEmpty) {
        _value = _value.copyWith(
          summaries: const <MinorBodyNightSummary>[],
          computing: false,
        );
        notifyListeners();
        return;
      }
      notifyListeners();
    }

    if (activeCatalog == null || activeCatalog.isEmpty) {
      return;
    }

    final String nextKey = _requestKey(
      site: site,
      eveningDate: eveningDate,
      maxMagnitude: maxMagnitude,
      catalog: activeCatalog,
    );
    if (!forceRefreshElements && _value.computedKey == nextKey) {
      return;
    }

    _value = _value.copyWith(computing: true);
    notifyListeners();

    try {
      final List<MinorBodyNightSummary> summaries = await _nightCompute(
        entries: activeCatalog.allEntries,
        site: site,
        eveningDate: eveningDate,
        maxMagnitude: maxMagnitude,
      );
      if (token != _requestToken) {
        return;
      }
      _value = _value.copyWith(
        summaries: List<MinorBodyNightSummary>.unmodifiable(summaries),
        computing: false,
        computedKey: nextKey,
      );
      notifyListeners();
    } on Object {
      if (token != _requestToken) {
        return;
      }
      _value = _value.copyWith(computing: false);
      notifyListeners();
    }
  }

  Future<void> _refreshPinnedElements(MpcCatalog catalog) async {
    final Map<String, MinorBodyEntry> byId = <String, MinorBodyEntry>{
      for (final MinorBodyEntry e in catalog.allEntries) e.id: e,
    };
    bool changed = false;
    final List<MinorBodyEntry> updated = <MinorBodyEntry>[];
    for (final MinorBodyEntry pinned in _value.pinnedBodies) {
      final MinorBodyEntry? fresh = byId[pinned.id];
      if (fresh != null && fresh != pinned) {
        updated.add(fresh);
        changed = true;
      } else {
        updated.add(pinned);
      }
    }
    if (changed) {
      _value = _value.copyWith(
        pinnedBodies: List<MinorBodyEntry>.unmodifiable(updated),
      );
      await _savePinned(updated);
    }
  }

  Future<void> _savePinned(List<MinorBodyEntry> list) async {
    try {
      final String encoded = jsonEncode(
        list.map((MinorBodyEntry e) => e.toJson()).toList(),
      );
      await _preferences.setString(pinnedPrefKey, encoded);
    } on Object {
      // Best-effort persistence; state remains updated in memory.
    }
  }

  static String _requestKey({
    required ObservingSite site,
    required LocalDate eveningDate,
    required double maxMagnitude,
    required MpcCatalog? catalog,
  }) =>
      '${site.id}:${site.latitudeDeg.toStringAsFixed(4)}:'
      '${site.longitudeDeg.toStringAsFixed(4)}:'
      '${site.horizon?.hashCode ?? 0}:'
      '${eveningDate.iso}:${maxMagnitude.toStringAsFixed(1)}:'
      '${catalog?.fetchedAtUtc.millisecondsSinceEpoch ?? 0}';
}

/// Provides [MinorBodyController] to descendant widgets.
class MinorBodyScope extends InheritedNotifier<MinorBodyController> {
  const MinorBodyScope({
    required MinorBodyController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static MinorBodyController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MinorBodyScope>()?.notifier;

  static MinorBodyController of(BuildContext context) {
    final MinorBodyController? ctrl = maybeOf(context);
    assert(ctrl != null, 'No MinorBodyScope found in context');
    return ctrl!;
  }
}
