import 'dart:convert' show JsonEncoder, jsonDecode;

import '../sky/sky_brightness.dart';
import 'horizon_profile.dart';
import 'time_zone_grid.dart';
import 'time_zone_rules.dart';

/// Called when a saved site's time zone was unknown and has been replaced;
/// [unknownZone] is the id that was stored.
typedef ZoneReplaced = void Function(ObservingSite site, String unknownZone);

/// A place the user observes from.
///
/// The time zone is stored with the site rather than looked up each time:
/// the coordinate grid takes a moment to load, and a zone the user picked by
/// hand must survive anyway. [timeZoneManual] tells the editor whether to
/// follow the coordinates when they change.
class ObservingSite {
  ObservingSite({
    required this.id,
    required this.name,
    required this.latitudeDeg,
    required this.longitudeDeg,
    required this.elevationM,
    required this.timeZoneId,
    this.timeZoneManual = false,
    String? unknownTimeZoneId,
    HorizonProfile? horizon,
    SkyBrightness? skyOverride,
  }) : skyOverride = skyOverride?.userStorage == null ? null : skyOverride,
       unknownTimeZoneId =
           (unknownTimeZoneId == null || unknownTimeZoneId.isEmpty)
           ? null
           : unknownTimeZoneId,
       horizon = (horizon != null && horizon.hasObstructions) ? horizon : null {
    final SiteProblem? problem = validate(
      name: name,
      latitudeDeg: latitudeDeg,
      longitudeDeg: longitudeDeg,
      elevationM: elevationM,
      timeZoneId: timeZoneId,
    );
    if (id.isEmpty || problem != null) {
      throw ArgumentError('invalid site: ${problem ?? 'empty id'}');
    }
  }

  /// Throws [FormatException] for missing, mistyped or out-of-range fields.
  ///
  /// A time zone the bundled tz database does not know (renamed or dropped
  /// in a later release) does not reject the site: it gets the nautical zone
  /// for its longitude, follows the coordinates again, and [onZoneReplaced]
  /// is told so the user can be asked to check it.
  factory ObservingSite.fromJson(Object? json, {ZoneReplaced? onZoneReplaced}) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('site is not an object');
    }
    T field<T>(String key) {
      final Object? v = json[key];
      if (v is! T) {
        throw FormatException('site field "$key" is missing or mistyped');
      }
      return v;
    }

    final String id = field<String>('id');
    final String name = field<String>('name');
    final double lat = field<num>('lat').toDouble();
    final double lon = field<num>('lon').toDouble();
    final double elevation = field<num>('elevationM').toDouble();
    final String storedZone = field<String>('timeZone');
    final bool manual = field<bool>('timeZoneManual');
    final Object? rawUnknown = json['unknownTimeZone'];
    if (rawUnknown != null && rawUnknown is! String) {
      throw const FormatException(
        'site field "unknownTimeZone" is missing or mistyped',
      );
    }
    final Object? rawHorizon = json['horizon'];
    final HorizonProfile? horizon = rawHorizon == null
        ? null
        : HorizonProfile.fromJson(rawHorizon);
    final Object? rawSky = json['sky'];
    return fromStoredFields(
      id: id,
      name: name,
      latitudeDeg: lat,
      longitudeDeg: lon,
      elevationM: elevation,
      timeZoneId: storedZone,
      timeZoneManual: manual,
      unknownTimeZoneId: rawUnknown as String?,
      horizon: horizon,
      // A value this version cannot read falls back to the automatic one.
      skyOverride: SkyBrightness.tryParseUser(rawSky is String ? rawSky : null),
      onZoneReplaced: onZoneReplaced,
    );
  }

  /// Builds a site from stored fields (JSON or a user.sqlite row), applying
  /// the shared unknown-time-zone rules: a saved unknown zone that this build
  /// now knows is recovered; otherwise an unknown zone falls back to the
  /// nautical zone for the longitude, manual is cleared, and [onZoneReplaced]
  /// is told. Throws [FormatException] when the fields are invalid.
  static ObservingSite fromStoredFields({
    required String id,
    required String name,
    required double latitudeDeg,
    required double longitudeDeg,
    required double elevationM,
    required String timeZoneId,
    required bool timeZoneManual,
    String? unknownTimeZoneId,
    HorizonProfile? horizon,
    SkyBrightness? skyOverride,
    ZoneReplaced? onZoneReplaced,
  }) {
    final String storedZone = timeZoneId;
    final double lon = longitudeDeg;
    final String? savedUnknown =
        (unknownTimeZoneId != null && unknownTimeZoneId.isNotEmpty)
        ? unknownTimeZoneId
        : null;
    final bool zoneKnown = TimeZoneRules.isKnown(storedZone);
    final String? recoveredZone =
        (savedUnknown != null && TimeZoneRules.isKnown(savedUnknown))
        ? savedUnknown
        : null;
    final String zone =
        recoveredZone ??
        (zoneKnown
            ? storedZone
            : (lon.isFinite ? TimeZoneGrid.nauticalZone(lon) : storedZone));
    final String? unverifiedUnknown = recoveredZone != null
        ? null
        : (!zoneKnown ? (savedUnknown ?? storedZone) : savedUnknown);
    final SiteProblem? problem = validate(
      name: name,
      latitudeDeg: latitudeDeg,
      longitudeDeg: lon,
      elevationM: elevationM,
      timeZoneId: zone,
    );
    if (id.isEmpty || problem != null) {
      throw FormatException('site "$id" is invalid: ${problem ?? 'empty id'}');
    }
    final ObservingSite site = ObservingSite(
      id: id,
      name: name,
      latitudeDeg: latitudeDeg,
      longitudeDeg: lon,
      elevationM: elevationM,
      timeZoneId: zone,
      timeZoneManual: zoneKnown && unverifiedUnknown == null && timeZoneManual,
      unknownTimeZoneId: unverifiedUnknown,
      horizon: horizon,
      skyOverride: skyOverride,
    );
    if (unverifiedUnknown != null) {
      onZoneReplaced?.call(site, unverifiedUnknown);
    }
    return site;
  }

  static const Object _keep = Object();

  /// Longest name accepted, in UTF-16 code units.
  static const int maxNameLength = 60;

  /// Lowest elevation accepted (shore of the Dead Sea is about −430 m).
  static const double minElevationM = -500;

  /// Highest elevation accepted.
  static const double maxElevationM = 9000;

  /// Stable identifier; never shown.
  final String id;

  final String name;

  /// Geodetic latitude, north positive.
  final double latitudeDeg;

  /// Geodetic longitude, east positive, in [−180°, 180°].
  final double longitudeDeg;

  /// Height above mean sea level in metres.
  final double elevationM;

  /// IANA zone id used to show local times for this site.
  final String timeZoneId;

  /// True when the user chose [timeZoneId] instead of the coordinate lookup.
  final bool timeZoneManual;

  /// Original time zone id that was not recognised by the bundled tz database
  /// when loaded, kept until the user saves the site again so the replacement
  /// notice survives across restarts (and the original id can be restored if
  /// a later tz update knows it).
  final String? unknownTimeZoneId;

  /// Optional local horizon obstruction profile (azimuth → altitude).
  /// `null` means a clear 0° horizon all around.
  final HorizonProfile? horizon;

  /// Sky brightness the user set for this site (Bortle class or meter
  /// reading); null to use the light-pollution atlas.
  final SkyBrightness? skyOverride;

  /// True when this site defines a non-zero horizon obstruction profile.
  bool get hasHorizon => horizon != null && horizon!.hasObstructions;

  /// The first problem with these values, or null if a site can be built.
  static SiteProblem? validate({
    required String name,
    required double latitudeDeg,
    required double longitudeDeg,
    required double elevationM,
    required String timeZoneId,
  }) {
    if (name.trim().isEmpty) {
      return SiteProblem.nameEmpty;
    }
    if (name.length > maxNameLength) {
      return SiteProblem.nameTooLong;
    }
    if (!latitudeDeg.isFinite || latitudeDeg.abs() > 90) {
      return SiteProblem.latitude;
    }
    if (!longitudeDeg.isFinite || longitudeDeg.abs() > 180) {
      return SiteProblem.longitude;
    }
    if (!elevationM.isFinite ||
        elevationM < minElevationM ||
        elevationM > maxElevationM) {
      return SiteProblem.elevation;
    }
    if (!TimeZoneRules.isKnown(timeZoneId)) {
      return SiteProblem.timeZone;
    }
    return null;
  }

  ObservingSite copyWith({
    String? name,
    double? latitudeDeg,
    double? longitudeDeg,
    double? elevationM,
    String? timeZoneId,
    bool? timeZoneManual,
    Object? unknownTimeZoneId = _keep,
    Object? horizon = _keep,
    Object? skyOverride = _keep,
  }) => ObservingSite(
    id: id,
    name: name ?? this.name,
    latitudeDeg: latitudeDeg ?? this.latitudeDeg,
    longitudeDeg: longitudeDeg ?? this.longitudeDeg,
    elevationM: elevationM ?? this.elevationM,
    timeZoneId: timeZoneId ?? this.timeZoneId,
    timeZoneManual: timeZoneManual ?? this.timeZoneManual,
    unknownTimeZoneId: identical(unknownTimeZoneId, _keep)
        ? this.unknownTimeZoneId
        : unknownTimeZoneId as String?,
    horizon: identical(horizon, _keep)
        ? this.horizon
        : horizon as HorizonProfile?,
    skyOverride: identical(skyOverride, _keep)
        ? this.skyOverride
        : skyOverride as SkyBrightness?,
  );

  Map<String, Object> toJson() => <String, Object>{
    'id': id,
    'name': name,
    'lat': latitudeDeg,
    'lon': longitudeDeg,
    'elevationM': elevationM,
    'timeZone': timeZoneId,
    'timeZoneManual': timeZoneManual,
    'unknownTimeZone': ?unknownTimeZoneId,
    if (horizon != null && horizon!.hasObstructions)
      'horizon': horizon!.toJson(),
    'sky': ?skyOverride?.userStorage,
  };

  @override
  bool operator ==(Object other) =>
      other is ObservingSite &&
      other.id == id &&
      other.name == name &&
      other.latitudeDeg == latitudeDeg &&
      other.longitudeDeg == longitudeDeg &&
      other.elevationM == elevationM &&
      other.timeZoneId == timeZoneId &&
      other.timeZoneManual == timeZoneManual &&
      other.unknownTimeZoneId == unknownTimeZoneId &&
      other.horizon == horizon &&
      other.skyOverride == skyOverride;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    latitudeDeg,
    longitudeDeg,
    elevationM,
    timeZoneId,
    timeZoneManual,
    unknownTimeZoneId,
    horizon,
    skyOverride,
  );

  @override
  String toString() =>
      'ObservingSite($id, $name, $latitudeDeg, $longitudeDeg, '
      '${elevationM}m, $timeZoneId${timeZoneManual ? ' (manual)' : ''}'
      '${unknownTimeZoneId != null ? ' (was $unknownTimeZoneId)' : ''})';
}

/// Why a set of values cannot form an [ObservingSite].
enum SiteProblem {
  nameEmpty,
  nameTooLong,
  latitude,
  longitude,
  elevation,
  timeZone,
}

/// The user's saved sites and which one is in use. Immutable; every change
/// returns a new book.
class SiteBook {
  SiteBook({
    List<ObservingSite> sites = const <ObservingSite>[],
    String? selectedId,
  }) : sites = List<ObservingSite>.unmodifiable(sites),
       selectedId = sites.any((ObservingSite s) => s.id == selectedId)
           ? selectedId
           : (sites.isEmpty ? null : sites.first.id) {
    final Set<String> ids = <String>{};
    for (final ObservingSite s in sites) {
      if (!ids.add(s.id)) {
        throw ArgumentError('duplicate site id ${s.id}');
      }
    }
  }

  /// Throws [FormatException] if [source] is not a valid book. See
  /// [ObservingSite.fromJson] for [onZoneReplaced].
  factory SiteBook.parse(String source, {ZoneReplaced? onZoneReplaced}) {
    final Object? json = jsonDecode(source);
    if (json is! Map<String, Object?>) {
      throw const FormatException('site book is not an object');
    }
    final Object? version = json['formatVersion'];
    if (version is! int || version < 1 || version > formatVersion) {
      throw FormatException('unsupported site book version $version');
    }
    final Object? list = json['sites'];
    final Object? selected = json['selected'];
    if (list is! List<Object?> || (selected != null && selected is! String)) {
      throw const FormatException('site book fields are mistyped');
    }
    final List<ObservingSite> sites = <ObservingSite>[
      for (final Object? s in list)
        ObservingSite.fromJson(s, onZoneReplaced: onZoneReplaced),
    ];
    final Set<String> ids = <String>{for (final ObservingSite s in sites) s.id};
    if (ids.length != sites.length) {
      throw const FormatException('site book has duplicate ids');
    }
    return SiteBook(sites: sites, selectedId: selected as String?);
  }

  /// Version written by [toJsonString]; [SiteBook.parse] refuses newer files
  /// rather than dropping fields it does not know.
  static const int formatVersion = 1;

  /// In the order the user added them.
  final List<ObservingSite> sites;

  /// Id of the site in use; null only when [sites] is empty. A missing or
  /// stale id falls back to the first site.
  final String? selectedId;

  ObservingSite? get selected {
    for (final ObservingSite s in sites) {
      if (s.id == selectedId) {
        return s;
      }
    }
    return null;
  }

  ObservingSite? byId(String id) {
    for (final ObservingSite s in sites) {
      if (s.id == id) {
        return s;
      }
    }
    return null;
  }

  /// Replaces the site with the same id, or appends a new one. A new site
  /// becomes the selected one when [select] is true.
  SiteBook put(ObservingSite site, {bool select = false}) {
    final bool exists = byId(site.id) != null;
    return SiteBook(
      sites: exists
          ? <ObservingSite>[
              for (final ObservingSite s in sites) s.id == site.id ? site : s,
            ]
          : <ObservingSite>[...sites, site],
      selectedId: select ? site.id : selectedId,
    );
  }

  /// Removes the site; if it was selected, the first remaining one is used.
  SiteBook remove(String id) => SiteBook(
    sites: <ObservingSite>[
      for (final ObservingSite s in sites)
        if (s.id != id) s,
    ],
    selectedId: selectedId == id ? null : selectedId,
  );

  SiteBook select(String id) {
    if (byId(id) == null) {
      throw ArgumentError('no site with id $id');
    }
    return SiteBook(sites: sites, selectedId: id);
  }

  String toJsonString() =>
      const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        'formatVersion': formatVersion,
        'selected': selectedId,
        'sites': <Object>[for (final ObservingSite s in sites) s.toJson()],
      });
}
