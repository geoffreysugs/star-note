import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:material_ui/material_ui.dart';

import '../../core/geo/device_location.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/place_search.dart';
import '../../core/geo/site_store.dart';
import '../../core/geo/time_zone_grid.dart';
import '../../core/geo/time_zone_rules.dart';
import 'map_layer_controller.dart';

/// Holds the [SiteBook] for the app and writes every change to a
/// [SiteStore].
class SiteController extends ValueNotifier<SiteBook> {
  /// [sessionOnly] marks a [store] that does not outlive the app (no storage
  /// folder was available), so the locations page can say so.
  ///
  /// When [timeZones] is provided and a saved site's time zone is no longer
  /// known to the bundled tz database, [load] looks up the regional IANA zone
  /// from its coordinates instead of leaving the longitude-based fallback.
  SiteController(
    this.store, {
    this.timeZones,
    this._newId,
    this.sessionOnly = false,
  }) : super(SiteBook());

  final SiteStore store;
  final TimeZoneGridSource? timeZones;
  final String Function()? _newId;
  int _counter = 0;

  /// True when changes are kept only until the app closes.
  final bool sessionOnly;

  /// False until [load] has finished.
  bool get loaded => _loaded;
  bool _loaded = false;

  /// Where unreadable saved data was moved by [load], if that happened.
  String? get setAsidePath => _setAsidePath;
  String? _setAsidePath;

  /// True when [load] could not read the saved data at all (locked file, no
  /// permission). The file is left as it is and nothing is written over it
  /// for the rest of this run; changes are kept in memory only.
  bool get readFailed => _readFailed;
  bool _readFailed = false;

  /// Sites whose saved time zone was unknown and was replaced on [load],
  /// by id, with the zone id that had been stored. A site leaves this list
  /// once the user saves it again.
  Map<String, String> get replacedZones =>
      Map<String, String>.unmodifiable(_replacedZones);
  final Map<String, String> _replacedZones = <String, String>{};

  /// Subset of [replacedZones] whose replacement came from the coordinate grid
  /// rather than the longitude-only fallback.
  Set<String> get replacedFromGrid =>
      Set<String>.unmodifiable(_replacedFromGrid);
  final Set<String> _replacedFromGrid = <String>{};

  /// Reads the saved book. Never throws: damaged data is moved aside (never
  /// deleted) and the app starts with an empty book; data that cannot be
  /// read at all is left untouched and the app starts with an empty book
  /// that is not saved.
  Future<void> load() async {
    _replacedZones.clear();
    _replacedFromGrid.clear();
    try {
      SiteBook book = await store.load(
        onZoneReplaced: (ObservingSite site, String unknownZone) =>
            _replacedZones[site.id] = unknownZone,
      );
      final TimeZoneGridSource? tzSource = timeZones;
      if (_replacedZones.isNotEmpty && tzSource != null) {
        try {
          final TimeZoneGrid grid = await tzSource.grid;
          book = _resolveZonesWithGrid(book, grid);
        } on Object {
          // Keep the longitude-based fallback; never stop startup.
        }
      }
      value = book;
    } on FormatException {
      _replacedZones.clear();
      _replacedFromGrid.clear();
      try {
        _setAsidePath = await store.setAsideUnreadable();
      } on Object {
        // Could not move it either: leave it alone and do not write over it.
        _readFailed = true;
      }
      value = SiteBook();
    } on Object {
      _replacedZones.clear();
      _replacedFromGrid.clear();
      _readFailed = true;
      value = SiteBook();
    }
    _loaded = true;
    notifyListeners();
  }

  /// Replaces the temporary nautical zone on sites in [_replacedZones] with
  /// the regional IANA zone from [grid] so daylight saving rules are kept.
  SiteBook _resolveZonesWithGrid(SiteBook book, TimeZoneGrid grid) {
    bool changed = false;
    final List<ObservingSite> updated = <ObservingSite>[];
    for (final ObservingSite s in book.sites) {
      if (_replacedZones.containsKey(s.id) && !s.timeZoneManual) {
        final String zone = grid.zoneAt(
          latitudeDeg: s.latitudeDeg,
          longitudeDeg: s.longitudeDeg,
        );
        if (TimeZoneRules.isKnown(zone)) {
          _replacedFromGrid.add(s.id);
          if (zone != s.timeZoneId) {
            updated.add(s.copyWith(timeZoneId: zone));
            changed = true;
            continue;
          }
        }
      }
      updated.add(s);
    }
    return changed
        ? SiteBook(sites: updated, selectedId: book.selectedId)
        : book;
  }

  /// A fresh id for a new site.
  String newId() {
    final String Function()? f = _newId;
    if (f != null) {
      return f();
    }
    _counter++;
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
        '-${_counter.toRadixString(36)}';
  }

  /// Adds or replaces [site]; a new site becomes the one in use.
  ///
  /// Saving a site confirms its time zone, clearing any unverified unknown
  /// zone notice for it.
  Future<void> put(ObservingSite site) {
    final bool isNew = value.byId(site.id) == null;
    final ObservingSite confirmed = site.unknownTimeZoneId == null
        ? site
        : site.copyWith(unknownTimeZoneId: null);
    // The new book below notifies listeners.
    _replacedZones.remove(site.id);
    _replacedFromGrid.remove(site.id);
    return _commit(value.put(confirmed, select: isNew));
  }

  Future<void> remove(String id) {
    _replacedZones.remove(id);
    _replacedFromGrid.remove(id);
    return _commit(value.remove(id));
  }

  Future<void> select(String id) => _commit(value.select(id));

  /// Shows the change at once, then saves. Saves run one at a time in
  /// order, so an older book never lands after a newer one.
  ///
  /// With nothing in flight the save starts right away instead of chaining
  /// onto a finished future: such a future belongs to the zone the
  /// controller was made in, and waiting on it from another zone (a widget
  /// test's fake clock) would never finish.
  Future<void> _commit(SiteBook next) {
    value = next;
    if (_readFailed) {
      return Future<void>.value();
    }
    final Future<void>? previous = _pending;
    final Future<void> write = previous == null
        ? store.save(next)
        : previous.then((_) => store.save(next));
    late final Future<void> settled;
    settled = write.catchError((Object _) {}).whenComplete(() {
      if (identical(_pending, settled)) {
        _pending = null;
      }
    });
    _pending = settled;
    return write;
  }

  /// The last save still running, if any.
  Future<void>? _pending;
}

/// Loads the coordinate → time zone grid off the UI thread, once.
class TimeZoneGridSource {
  TimeZoneGridSource([Future<TimeZoneGrid> Function()? loader])
    : _loader = loader ?? _fromAssets;

  /// A source that already has its grid (tests).
  TimeZoneGridSource.ready(TimeZoneGrid grid)
    : _loader = (() => Future<TimeZoneGrid>.value(grid));

  final Future<TimeZoneGrid> Function() _loader;
  Future<TimeZoneGrid>? _grid;

  Future<TimeZoneGrid> get grid => _grid ??= _loader();

  static Future<TimeZoneGrid> _fromAssets() async {
    final ByteData data = await rootBundle.load('assets/geo/timezones.bin');
    final Uint8List bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    return Isolate.run(() => TimeZoneGrid.parse(bytes));
  }
}

/// Makes the site controller, time zone grid and place search available to
/// the pages.
class LocationScope extends InheritedWidget {
  const LocationScope({
    super.key,
    required this.sites,
    required this.timeZones,
    required this.places,
    required super.child,
    this.mapTileProviderBuilder,
    this.mapLayers,
    this.deviceLocation = const AndroidDeviceLocationService(),
  });

  final SiteController sites;
  final TimeZoneGridSource timeZones;

  /// One instance for the whole app, so its rate limit and cache are shared.
  final NominatimPlaceSearch places;

  /// Creates a fresh [TileProvider] for each map picker; tests pass an
  /// in-memory provider so widget tests never hit the network.
  final TileProvider Function()? mapTileProviderBuilder;

  /// Optional map layers (light pollution) and the remembered choice.
  final MapLayerController? mapLayers;

  /// On-demand device GPS service (supported on Android only).
  final DeviceLocationService deviceLocation;

  static LocationScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocationScope>();

  static LocationScope of(BuildContext context) {
    final LocationScope? scope = maybeOf(context);
    assert(scope != null, 'No LocationScope above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(LocationScope oldWidget) =>
      sites != oldWidget.sites ||
      timeZones != oldWidget.timeZones ||
      places != oldWidget.places ||
      mapTileProviderBuilder != oldWidget.mapTileProviderBuilder ||
      mapLayers != oldWidget.mapLayers ||
      deviceLocation != oldWidget.deviceLocation;
}
