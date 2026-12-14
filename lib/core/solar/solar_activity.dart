import 'dart:async';
import 'dart:convert' show JsonEncoder, jsonDecode, utf8;
import 'dart:io';
import 'dart:typed_data';

import '../equipment/equipment_profile.dart';
import '../geo/place_search.dart' show HttpGet, HttpReply, NominatimPlaceSearch;

/// GOES X-ray solar flare classification level (weakest to strongest).
enum SolarFlareLevel {
  none,
  a,
  b,
  c,
  m,
  x,
  unknown;

  /// Parses the leading letter of a GOES class string such as `"M1.4"` or
  /// `"C3.2"`.
  static SolarFlareLevel fromClassString(String? raw) {
    if (raw == null) {
      return SolarFlareLevel.none;
    }
    final String trimmed = raw.trim().toUpperCase();
    if (trimmed.isEmpty) {
      return SolarFlareLevel.none;
    }
    return switch (trimmed[0]) {
      'A' => SolarFlareLevel.a,
      'B' => SolarFlareLevel.b,
      'C' => SolarFlareLevel.c,
      'M' => SolarFlareLevel.m,
      'X' => SolarFlareLevel.x,
      _ => SolarFlareLevel.unknown,
    };
  }
}

/// One NOAA-numbered solar active region (sunspot group).
class SolarActiveRegion {
  const SolarActiveRegion({
    required this.regionNumber,
    required this.location,
    this.area,
    this.spotCount,
    this.spotClass,
    this.magneticClass,
    this.cFlareProbability,
    this.mFlareProbability,
    this.xFlareProbability,
  });

  factory SolarActiveRegion.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('active region is not an object');
    }
    final Object? numVal = json['regionNumber'];
    final Object? loc = json['location'];
    if (numVal is! int || loc is! String) {
      throw const FormatException('active region fields are mistyped');
    }
    int? optInt(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is! int) {
        throw FormatException('active region "$key" is mistyped');
      }
      return v;
    }

    String? optStr(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is! String) {
        throw FormatException('active region "$key" is mistyped');
      }
      return v;
    }

    return SolarActiveRegion(
      regionNumber: numVal,
      location: loc,
      area: optInt('area'),
      spotCount: optInt('spotCount'),
      spotClass: optStr('spotClass'),
      magneticClass: optStr('magneticClass'),
      cFlareProbability: optInt('cFlareProbability'),
      mFlareProbability: optInt('mFlareProbability'),
      xFlareProbability: optInt('xFlareProbability'),
    );
  }

  /// NOAA active region number (e.g. 3912 → AR 3912).
  final int regionNumber;

  /// Heliographic coordinates (e.g. `"N12E24"`).
  final String location;

  /// Sunspot group area in millionths of the solar hemisphere.
  final int? area;

  /// Number of individual sunspots counted in the group.
  final int? spotCount;

  /// McIntosh / Zurich spot classification (e.g. `"Dki"`).
  final String? spotClass;

  /// Mount Wilson magnetic classification (e.g. `"Beta-Gamma"`).
  final String? magneticClass;

  /// 24-hour flare probabilities in percent (0..100).
  final int? cFlareProbability;
  final int? mFlareProbability;
  final int? xFlareProbability;

  Map<String, Object> toJson() => <String, Object>{
    'regionNumber': regionNumber,
    'location': location,
    'area': ?area,
    'spotCount': ?spotCount,
    'spotClass': ?spotClass,
    'magneticClass': ?magneticClass,
    'cFlareProbability': ?cFlareProbability,
    'mFlareProbability': ?mFlareProbability,
    'xFlareProbability': ?xFlareProbability,
  };

  @override
  bool operator ==(Object other) =>
      other is SolarActiveRegion &&
      other.regionNumber == regionNumber &&
      other.location == location &&
      other.area == area &&
      other.spotCount == spotCount &&
      other.spotClass == spotClass &&
      other.magneticClass == magneticClass &&
      other.cFlareProbability == cFlareProbability &&
      other.mFlareProbability == mFlareProbability &&
      other.xFlareProbability == xFlareProbability;

  @override
  int get hashCode => Object.hash(
    regionNumber,
    location,
    area,
    spotCount,
    spotClass,
    magneticClass,
    cFlareProbability,
    mFlareProbability,
    xFlareProbability,
  );
}

/// Summary of the most recent GOES X-ray solar flare.
class SolarFlareInfo {
  const SolarFlareInfo({
    required this.flareClass,
    required this.level,
    this.beginTimeUtc,
    this.peakTimeUtc,
    this.endTimeUtc,
  });

  factory SolarFlareInfo.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('flare info is not an object');
    }
    final Object? cls = json['flareClass'];
    if (cls is! String || cls.trim().isEmpty) {
      throw const FormatException('flareClass is missing or mistyped');
    }
    DateTime? optTime(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is! String) {
        throw FormatException('flare "$key" is mistyped');
      }
      final DateTime? parsed = DateTime.tryParse(v)?.toUtc();
      if (parsed == null) {
        throw FormatException('flare "$key" is not an ISO timestamp');
      }
      return parsed;
    }

    return SolarFlareInfo(
      flareClass: cls.trim(),
      level: SolarFlareLevel.fromClassString(cls),
      beginTimeUtc: optTime('beginTimeUtc'),
      peakTimeUtc: optTime('peakTimeUtc'),
      endTimeUtc: optTime('endTimeUtc'),
    );
  }

  /// GOES class string such as `"M1.4"` or `"C2.8"`.
  final String flareClass;
  final SolarFlareLevel level;
  final DateTime? beginTimeUtc;
  final DateTime? peakTimeUtc;
  final DateTime? endTimeUtc;

  Map<String, Object?> toJson() => <String, Object?>{
    'flareClass': flareClass,
    if (beginTimeUtc != null)
      'beginTimeUtc': beginTimeUtc!.toUtc().toIso8601String(),
    if (peakTimeUtc != null)
      'peakTimeUtc': peakTimeUtc!.toUtc().toIso8601String(),
    if (endTimeUtc != null) 'endTimeUtc': endTimeUtc!.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is SolarFlareInfo &&
      other.flareClass == flareClass &&
      other.level == level &&
      other.beginTimeUtc == beginTimeUtc &&
      other.peakTimeUtc == peakTimeUtc &&
      other.endTimeUtc == endTimeUtc;

  @override
  int get hashCode =>
      Object.hash(flareClass, level, beginTimeUtc, peakTimeUtc, endTimeUtc);
}

/// Snapshot of real-time solar activity assembled from NOAA SWPC feeds.
///
/// Tracks independent fetch timestamps for the active-regions feed
/// ([regionsFetchedAtUtc]) and the GOES X-ray flare feed ([flareFetchedAtUtc])
/// so partial failures never disguise stale data from one feed as fresh.
class SolarActivitySnapshot {
  SolarActivitySnapshot({
    required List<SolarActiveRegion> activeRegions,
    DateTime? regionsFetchedAtUtc,
    DateTime? flareFetchedAtUtc,
    this.sunspotNumber,
    this.totalSpotCount,
    this.observedDateUtc,
    this.latestFlare,
  }) : regionsFetchedAtUtc = regionsFetchedAtUtc?.toUtc(),
       flareFetchedAtUtc = flareFetchedAtUtc?.toUtc(),
       fetchedAtUtc = _oldestTimestamp(
         regionsFetchedAtUtc?.toUtc(),
         flareFetchedAtUtc?.toUtc(),
       ),
       activeRegions = List<SolarActiveRegion>.unmodifiable(activeRegions);

  factory SolarActivitySnapshot.parse(String source) {
    final Object? json = jsonDecode(source);
    if (json is! Map<String, Object?>) {
      throw const FormatException('solar activity cache is not an object');
    }
    final Object? version = json['formatVersion'];
    if (version is! int || version < 1 || version > formatVersion) {
      throw FormatException(
        'unsupported solar activity cache version $version',
      );
    }

    DateTime? optTime(String key) {
      final Object? raw = json[key];
      if (raw == null) {
        return null;
      }
      if (raw is! String) {
        throw FormatException('solar activity $key is mistyped');
      }
      final DateTime? parsed = DateTime.tryParse(raw)?.toUtc();
      if (parsed == null) {
        throw FormatException('solar activity $key is invalid');
      }
      return parsed;
    }

    final Object? regionsRaw = json['activeRegions'];
    if (regionsRaw is! List<Object?>) {
      throw const FormatException('solar activity activeRegions is mistyped');
    }

    final DateTime? observedDate = optTime('observedDateUtc');
    final Object? flareRaw = json['latestFlare'];
    final SolarFlareInfo? flare = flareRaw == null
        ? null
        : SolarFlareInfo.fromJson(flareRaw);
    final List<SolarActiveRegion> regions = <SolarActiveRegion>[
      for (final Object? item in regionsRaw) SolarActiveRegion.fromJson(item),
    ];

    if (version == 1) {
      final DateTime? fetchedAt = optTime('fetchedAtUtc');
      final Object? ssn = json['sunspotNumber'];
      final Object? totalSpots = json['totalSpotCount'];
      if (fetchedAt == null || ssn is! int || totalSpots is! int) {
        throw const FormatException('solar activity v1 fields are mistyped');
      }
      return SolarActivitySnapshot(
        regionsFetchedAtUtc: fetchedAt,
        flareFetchedAtUtc: fetchedAt,
        observedDateUtc: observedDate,
        sunspotNumber: ssn,
        totalSpotCount: totalSpots,
        activeRegions: regions,
        latestFlare: flare,
      );
    }

    final DateTime? regionsAt = optTime('regionsFetchedAtUtc');
    final DateTime? flareAt = optTime('flareFetchedAtUtc');
    if (regionsAt == null && flareAt == null) {
      throw const FormatException(
        'solar activity cache has neither regions nor flare timestamp',
      );
    }

    final Object? ssn = json['sunspotNumber'];
    final Object? totalSpots = json['totalSpotCount'];
    if (regionsAt != null) {
      if (ssn is! int || totalSpots is! int) {
        throw const FormatException(
          'solar activity sunspot fields are mistyped',
        );
      }
    } else if ((ssn != null && ssn is! int) ||
        (totalSpots != null && totalSpots is! int)) {
      throw const FormatException('solar activity sunspot fields are mistyped');
    }

    return SolarActivitySnapshot(
      regionsFetchedAtUtc: regionsAt,
      flareFetchedAtUtc: flareAt,
      observedDateUtc: observedDate,
      sunspotNumber: ssn as int?,
      totalSpotCount: totalSpots as int?,
      activeRegions: regions,
      latestFlare: flare,
    );
  }

  static const int formatVersion = 2;

  /// Older of [regionsFetchedAtUtc] and [flareFetchedAtUtc] (or the sole
  /// available timestamp when only one feed has been fetched).
  final DateTime fetchedAtUtc;

  /// When the NOAA SWPC active-regions feed was last fetched (UTC), or `null`
  /// if it has never succeeded in this snapshot.
  final DateTime? regionsFetchedAtUtc;

  /// When the NOAA SWPC GOES X-ray flare feed was last fetched (UTC), or
  /// `null` if it has never succeeded in this snapshot.
  final DateTime? flareFetchedAtUtc;

  /// Observation date reported by NOAA SWPC (UTC midnight), if available.
  final DateTime? observedDateUtc;

  /// Wolf / Zurich relative sunspot number `R = 10 * groups + spots` computed
  /// from the active regions on [observedDateUtc], or `null` when active-region
  /// data is unavailable.
  final int? sunspotNumber;

  /// Total individual sunspots counted across [activeRegions], or `null` when
  /// active-region data is unavailable.
  final int? totalSpotCount;

  /// Active regions sorted by area descending, then region number ascending.
  final List<SolarActiveRegion> activeRegions;

  /// Most recent GOES X-ray flare, if any.
  final SolarFlareInfo? latestFlare;

  /// True when active-region / sunspot data is present in this snapshot.
  bool get regionsAvailable => regionsFetchedAtUtc != null;

  /// True when the GOES X-ray flare feed has been fetched in this snapshot.
  bool get flareAvailable => flareFetchedAtUtc != null;

  String toJsonString() =>
      const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        'formatVersion': formatVersion,
        'fetchedAtUtc': fetchedAtUtc.toUtc().toIso8601String(),
        if (regionsFetchedAtUtc != null)
          'regionsFetchedAtUtc': regionsFetchedAtUtc!.toUtc().toIso8601String(),
        if (flareFetchedAtUtc != null)
          'flareFetchedAtUtc': flareFetchedAtUtc!.toUtc().toIso8601String(),
        if (observedDateUtc != null)
          'observedDateUtc': observedDateUtc!.toUtc().toIso8601String(),
        if (sunspotNumber != null) 'sunspotNumber': sunspotNumber,
        if (totalSpotCount != null) 'totalSpotCount': totalSpotCount,
        'activeRegions': <Object>[
          for (final SolarActiveRegion r in activeRegions) r.toJson(),
        ],
        if (latestFlare != null) 'latestFlare': latestFlare!.toJson(),
      });

  static DateTime _oldestTimestamp(DateTime? a, DateTime? b) {
    if (a != null && b != null) {
      return a.isBefore(b) ? a : b;
    }
    if (a != null) {
      return a;
    }
    if (b != null) {
      return b;
    }
    throw ArgumentError(
      'At least one of regionsFetchedAtUtc or flareFetchedAtUtc is required',
    );
  }
}

/// Parsers for public NOAA SWPC JSON feeds.
abstract final class SolarActivityParser {
  /// Parses `https://services.swpc.noaa.gov/json/solar_regions.json`.
  ///
  /// Filters to the latest `observed_date` present in the feed so multi-day
  /// history rows are not double-counted, deduplicates by region number, and
  /// computes the Wolf relative sunspot number `10 * groups + spots`.
  static ({
    DateTime? observedDateUtc,
    int sunspotNumber,
    int totalSpotCount,
    List<SolarActiveRegion> regions,
  })
  parseRegions(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (e) {
      throw FormatException('invalid solar_regions JSON: ${e.message}');
    }
    if (decoded is! List<Object?>) {
      throw const FormatException('solar_regions JSON is not a list');
    }

    String? latestDateStr;
    for (final Object? item in decoded) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      final Object? d = item['observed_date'];
      if (d is String && d.trim().isNotEmpty) {
        final String s = d.trim();
        if (latestDateStr == null || s.compareTo(latestDateStr) > 0) {
          latestDateStr = s;
        }
      }
    }

    final Map<int, SolarActiveRegion> byRegion = <int, SolarActiveRegion>{};
    for (final Object? item in decoded) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      if (latestDateStr != null) {
        final Object? d = item['observed_date'];
        if (d is String && d.trim() != latestDateStr) {
          continue;
        }
      }
      final int? regionNum = _readInt(item['region']);
      if (regionNum == null || regionNum <= 0) {
        continue;
      }
      final String location = _readString(item['location']) ?? '';
      byRegion[regionNum] = SolarActiveRegion(
        regionNumber: regionNum,
        location: location,
        area: _readInt(item['area']),
        spotCount: _readInt(item['number_spots']),
        spotClass: _readString(item['spot_class']),
        magneticClass: _readString(item['mag_class']),
        cFlareProbability: _readInt(item['c_flare_probability']),
        mFlareProbability: _readInt(item['m_flare_probability']),
        xFlareProbability: _readInt(item['x_flare_probability']),
      );
    }

    final List<SolarActiveRegion> regions = byRegion.values.toList()
      ..sort((SolarActiveRegion a, SolarActiveRegion b) {
        final int areaCmp = (b.area ?? -1).compareTo(a.area ?? -1);
        if (areaCmp != 0) {
          return areaCmp;
        }
        return a.regionNumber.compareTo(b.regionNumber);
      });

    int totalSpots = 0;
    int groupsWithSpots = 0;
    for (final SolarActiveRegion r in regions) {
      final int spots = r.spotCount ?? 0;
      if (spots > 0) {
        totalSpots += spots;
        groupsWithSpots++;
      }
    }
    final int ssn = groupsWithSpots == 0
        ? 0
        : 10 * groupsWithSpots + totalSpots;

    DateTime? observedDate;
    if (latestDateStr != null) {
      final DateTime? parsed = DateTime.tryParse('${latestDateStr}T00:00:00Z');
      observedDate = parsed?.toUtc();
    }

    return (
      observedDateUtc: observedDate,
      sunspotNumber: ssn,
      totalSpotCount: totalSpots,
      regions: List<SolarActiveRegion>.unmodifiable(regions),
    );
  }

  /// Parses `https://services.swpc.noaa.gov/json/goes/primary/xray-flares-latest.json`.
  ///
  /// Returns `null` when the list is empty or contains no usable flare entries.
  static SolarFlareInfo? parseLatestFlare(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (e) {
      throw FormatException('invalid xray-flares JSON: ${e.message}');
    }
    if (decoded is! List<Object?>) {
      throw const FormatException('xray-flares JSON is not a list');
    }

    SolarFlareInfo? latest;
    DateTime? latestStamp;

    for (final Object? item in decoded) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      final String? cls =
          _readString(item['max_class']) ??
          _readString(item['current_class']) ??
          _readString(item['begin_class']);
      if (cls == null) {
        continue;
      }
      final DateTime? begin = _readIsoTime(item['begin_time']);
      final DateTime? peak =
          _readIsoTime(item['max_time']) ?? _readIsoTime(item['time_tag']);
      final DateTime? end = _readIsoTime(item['end_time']);
      final DateTime? stamp = peak ?? begin ?? end;

      final SolarFlareInfo candidate = SolarFlareInfo(
        flareClass: cls,
        level: SolarFlareLevel.fromClassString(cls),
        beginTimeUtc: begin,
        peakTimeUtc: peak,
        endTimeUtc: end,
      );

      if (latest == null) {
        latest = candidate;
        latestStamp = stamp;
      } else if (stamp != null &&
          (latestStamp == null || stamp.isAfter(latestStamp))) {
        latest = candidate;
        latestStamp = stamp;
      }
    }
    return latest;
  }

  static int? _readInt(Object? v) => switch (v) {
    final int i => i,
    final num n when n.isFinite => n.round(),
    final String s => int.tryParse(s.trim()),
    _ => null,
  };

  static String? _readString(Object? v) {
    if (v is! String) {
      return null;
    }
    final String s = v.trim();
    return s.isEmpty ? null : s;
  }

  static DateTime? _readIsoTime(Object? v) {
    if (v is! String) {
      return null;
    }
    return DateTime.tryParse(v.trim())?.toUtc();
  }
}

/// Provenance of data returned by [SolarActivityService] or
/// [SolarImageryService].
enum SolarDataSource {
  /// Freshly downloaded from the remote observatory.
  live,

  /// Served from local cache within its freshness window.
  cache,

  /// Remote fetch failed; serving older cached data for offline degradation.
  staleCache,

  /// Remote fetch failed and no local cache is available.
  unavailable,
}

/// Typed failure reason when a remote solar service cannot be reached.
enum SolarServiceError {
  /// No connection, DNS failure, TLS error, or timeout.
  offline,

  /// Remote server returned a non-200 HTTP status.
  serviceError,

  /// Response body could not be parsed as expected.
  badResponse,
}

/// Typed result of fetching NOAA SWPC solar activity.
class SolarActivityResult {
  const SolarActivityResult({
    required this.source,
    this.snapshot,
    this.error,
    this.isPartial = false,
  });

  final SolarDataSource source;
  final SolarActivitySnapshot? snapshot;
  final SolarServiceError? error;

  /// True when live fetch succeeded for one NOAA feed while the other failed.
  final bool isPartial;

  bool get hasData => snapshot != null;
  bool get isStale => source == SolarDataSource.staleCache;
}

/// Persists the most recent [SolarActivitySnapshot] locally for offline use.
abstract interface class SolarActivityCacheStore {
  Future<SolarActivitySnapshot?> load();

  Future<void> save(SolarActivitySnapshot snapshot);
}

/// In-memory cache store for tests.
class MemorySolarActivityCacheStore implements SolarActivityCacheStore {
  MemorySolarActivityCacheStore([this.snapshot]);

  SolarActivitySnapshot? snapshot;
  int saves = 0;

  @override
  Future<SolarActivitySnapshot?> load() async => snapshot;

  @override
  Future<void> save(SolarActivitySnapshot snapshot) async {
    this.snapshot = snapshot;
    saves++;
  }
}

/// Persists [SolarActivitySnapshot] atomically in
/// `<directory>/solar_activity_cache.json`.
class FileSolarActivityCacheStore implements SolarActivityCacheStore {
  FileSolarActivityCacheStore(this.directory);

  final Directory directory;

  static const String fileName = 'solar_activity_cache.json';

  File get file => File('${directory.path}${Platform.pathSeparator}$fileName');

  @override
  Future<SolarActivitySnapshot?> load() async {
    final File f = file;
    if (!f.existsSync()) {
      return null;
    }
    try {
      final List<int> bytes = await f.readAsBytes();
      String text = utf8.decode(bytes);
      if (text.startsWith('\uFEFF')) {
        text = text.substring(1);
      }
      return SolarActivitySnapshot.parse(text);
    } on Object {
      // Cache is regenerable; treat corrupt cache as a cache miss.
      return null;
    }
  }

  @override
  Future<void> save(SolarActivitySnapshot snapshot) async {
    await directory.create(recursive: true);
    final File tmp = File('${file.path}.tmp');
    await tmp.writeAsString(snapshot.toJsonString(), flush: true);
    await tmp.rename(file.path);
  }
}

/// Fetches real-time solar activity from NOAA SWPC with local caching and
/// offline degradation. Never throws raw network or parse exceptions to callers.
class SolarActivityService {
  SolarActivityService({
    HttpGet? get,
    DateTime Function()? clock,
    SolarActivityCacheStore? cacheStore,
    this.cacheTtl = defaultCacheTtl,
    this.userAgent = NominatimPlaceSearch.defaultUserAgent,
    Uri? regionsEndpoint,
    Uri? flaresEndpoint,
  }) : _get = get ?? NominatimPlaceSearch.ioGet,
       _clock = clock ?? _utcNow,
       _cacheStore = cacheStore ?? MemorySolarActivityCacheStore(),
       regionsEndpoint = regionsEndpoint ?? defaultRegionsEndpoint,
       flaresEndpoint = flaresEndpoint ?? defaultFlaresEndpoint;

  static final Uri defaultRegionsEndpoint = Uri.parse(
    'https://services.swpc.noaa.gov/json/solar_regions.json',
  );
  static final Uri defaultFlaresEndpoint = Uri.parse(
    'https://services.swpc.noaa.gov/json/goes/primary/xray-flares-latest.json',
  );
  static const Duration defaultCacheTtl = Duration(minutes: 30);

  final HttpGet _get;
  final DateTime Function() _clock;
  final SolarActivityCacheStore _cacheStore;
  final Duration cacheTtl;
  final String userAgent;
  final Uri regionsEndpoint;
  final Uri flaresEndpoint;

  /// Returns solar activity from fresh cache, live NOAA SWPC feeds, or stale
  /// cache when offline.
  ///
  /// Each feed (active regions and GOES X-ray flares) is tracked with its own
  /// timestamp so if one feed fails, only the succeeding feed's timestamp is
  /// advanced and the failed/expired feed is retried on the next call.
  Future<SolarActivityResult> fetch({bool forceRefresh = false}) async {
    final DateTime now = _clock().toUtc();
    final SolarActivitySnapshot? cached = await _cacheStore.load();
    final bool regionsFresh =
        !forceRefresh && _isFresh(cached?.regionsFetchedAtUtc, now);
    final bool flareFresh =
        !forceRefresh && _isFresh(cached?.flareFetchedAtUtc, now);

    if (regionsFresh && flareFresh && cached != null) {
      return SolarActivityResult(
        source: SolarDataSource.cache,
        snapshot: cached,
      );
    }

    final Map<String, String> headers = <String, String>{
      HttpHeaders.userAgentHeader: userAgent,
      HttpHeaders.acceptHeader: 'application/json',
    };

    ({
      ({
        DateTime? observedDateUtc,
        int sunspotNumber,
        int totalSpotCount,
        List<SolarActiveRegion> regions,
      })?
      data,
      SolarServiceError? error,
    })?
    regionsRes;
    if (!regionsFresh) {
      regionsRes = await _fetchRegions(headers);
    }

    ({SolarFlareInfo? flare, bool ok, SolarServiceError? error})? flaresRes;
    if (!flareFresh) {
      flaresRes = await _fetchFlares(headers);
    }

    final bool regionsSucceeded = regionsRes?.data != null;
    final bool flaresSucceeded = flaresRes?.ok ?? false;
    final bool regionsFailed = regionsRes != null && !regionsSucceeded;
    final bool flaresFailed = flaresRes != null && !flaresSucceeded;

    if (regionsSucceeded || flaresSucceeded) {
      final SolarActivitySnapshot snapshot = SolarActivitySnapshot(
        regionsFetchedAtUtc: regionsSucceeded
            ? now
            : cached?.regionsFetchedAtUtc,
        flareFetchedAtUtc: flaresSucceeded ? now : cached?.flareFetchedAtUtc,
        observedDateUtc: regionsSucceeded
            ? regionsRes!.data!.observedDateUtc
            : cached?.observedDateUtc,
        sunspotNumber: regionsSucceeded
            ? regionsRes!.data!.sunspotNumber
            : cached?.sunspotNumber,
        totalSpotCount: regionsSucceeded
            ? regionsRes!.data!.totalSpotCount
            : cached?.totalSpotCount,
        activeRegions: regionsSucceeded
            ? regionsRes!.data!.regions
            : (cached?.activeRegions ?? const <SolarActiveRegion>[]),
        latestFlare: flaresSucceeded ? flaresRes!.flare : cached?.latestFlare,
      );
      await _cacheStore.save(snapshot);
      return SolarActivityResult(
        source: SolarDataSource.live,
        snapshot: snapshot,
        isPartial: regionsFailed || flaresFailed,
        error: regionsRes?.error ?? flaresRes?.error,
      );
    }

    final SolarServiceError err =
        regionsRes?.error ?? flaresRes?.error ?? SolarServiceError.offline;
    if (cached != null) {
      return SolarActivityResult(
        source: SolarDataSource.staleCache,
        snapshot: cached,
        isPartial: regionsFresh || flareFresh,
        error: err,
      );
    }
    return SolarActivityResult(source: SolarDataSource.unavailable, error: err);
  }

  bool _isFresh(DateTime? stamp, DateTime now) =>
      stamp != null && now.difference(stamp) < cacheTtl && !now.isBefore(stamp);

  Future<
    ({
      ({
        DateTime? observedDateUtc,
        int sunspotNumber,
        int totalSpotCount,
        List<SolarActiveRegion> regions,
      })?
      data,
      SolarServiceError? error,
    })
  >
  _fetchRegions(Map<String, String> headers) async {
    final ({HttpReply? reply, SolarServiceError? error}) res = await _safeGet(
      regionsEndpoint,
      headers,
    );
    if (res.reply == null) {
      return (data: null, error: res.error);
    }
    try {
      return (
        data: SolarActivityParser.parseRegions(res.reply!.body),
        error: null,
      );
    } on FormatException {
      return (data: null, error: SolarServiceError.badResponse);
    }
  }

  Future<({SolarFlareInfo? flare, bool ok, SolarServiceError? error})>
  _fetchFlares(Map<String, String> headers) async {
    final ({HttpReply? reply, SolarServiceError? error}) res = await _safeGet(
      flaresEndpoint,
      headers,
    );
    if (res.reply == null) {
      return (flare: null, ok: false, error: res.error);
    }
    try {
      return (
        flare: SolarActivityParser.parseLatestFlare(res.reply!.body),
        ok: true,
        error: null,
      );
    } on FormatException {
      return (flare: null, ok: false, error: SolarServiceError.badResponse);
    }
  }

  Future<({HttpReply? reply, SolarServiceError? error})> _safeGet(
    Uri uri,
    Map<String, String> headers,
  ) async {
    try {
      final HttpReply reply = await _get(uri, headers);
      if (reply.status != 200) {
        return (reply: null, error: SolarServiceError.serviceError);
      }
      return (reply: reply, error: null);
    } on IOException {
      return (reply: null, error: SolarServiceError.offline);
    } on TimeoutException {
      return (reply: null, error: SolarServiceError.offline);
    } on FormatException {
      return (reply: null, error: SolarServiceError.badResponse);
    }
  }

  static DateTime _utcNow() => DateTime.now().toUtc();
}

/// Spectral channel of a real-time reference solar image (SDO / GONG).
enum SolarImageryChannel {
  whiteLight,
  hAlpha,
  aia304,
  aia1600,
  aia171,
  magnetogram,
}

/// Descriptor for a public real-time solar reference image.
class SolarImagerySource {
  const SolarImagerySource({
    required this.id,
    required this.channel,
    required this.imageUri,
    required this.observatory,
    this.matchingFilter,
  });

  final String id;
  final SolarImageryChannel channel;
  final Uri imageUri;

  /// Attribution / source name (e.g. `"NASA/SDO HMI"`, `"NSO GONG"`).
  final String observatory;

  /// Certified solar filter this image most closely corresponds to, if any.
  final ObservingFilter? matchingFilter;
}

/// Built-in catalogue of public-domain NASA SDO and NSO GONG solar imagery.
abstract final class SolarImageryCatalog {
  static final SolarImagerySource sdoHmiContinuum = SolarImagerySource(
    id: 'sdo_hmi_continuum',
    channel: SolarImageryChannel.whiteLight,
    imageUri: Uri.parse(
      'https://sdo.gsfc.nasa.gov/assets/img/latest/latest_1024_HMIIC.jpg',
    ),
    observatory: 'NASA/SDO HMI',
    matchingFilter: ObservingFilter.solarWhiteLight,
  );

  static final SolarImagerySource gongHAlpha = SolarImagerySource(
    id: 'gong_halpha',
    channel: SolarImageryChannel.hAlpha,
    imageUri: Uri.parse('https://gong2.nso.edu/HA/hag/latest_halpha.jpg'),
    observatory: 'NSO GONG',
    matchingFilter: ObservingFilter.solarHAlpha,
  );

  static final SolarImagerySource sdoAia304 = SolarImagerySource(
    id: 'sdo_aia_304',
    channel: SolarImageryChannel.aia304,
    imageUri: Uri.parse(
      'https://sdo.gsfc.nasa.gov/assets/img/latest/latest_1024_0304.jpg',
    ),
    observatory: 'NASA/SDO AIA',
    matchingFilter: ObservingFilter.solarHAlpha,
  );

  static final SolarImagerySource sdoAia1600 = SolarImagerySource(
    id: 'sdo_aia_1600',
    channel: SolarImageryChannel.aia1600,
    imageUri: Uri.parse(
      'https://sdo.gsfc.nasa.gov/assets/img/latest/latest_1024_1600.jpg',
    ),
    observatory: 'NASA/SDO AIA',
    matchingFilter: ObservingFilter.solarCaK,
  );

  static final SolarImagerySource sdoAia171 = SolarImagerySource(
    id: 'sdo_aia_171',
    channel: SolarImageryChannel.aia171,
    imageUri: Uri.parse(
      'https://sdo.gsfc.nasa.gov/assets/img/latest/latest_1024_0171.jpg',
    ),
    observatory: 'NASA/SDO AIA',
  );

  static final SolarImagerySource sdoHmiMagnetogram = SolarImagerySource(
    id: 'sdo_hmi_magnetogram',
    channel: SolarImageryChannel.magnetogram,
    imageUri: Uri.parse(
      'https://sdo.gsfc.nasa.gov/assets/img/latest/latest_1024_HMIB.jpg',
    ),
    observatory: 'NASA/SDO HMI',
  );

  static final List<SolarImagerySource> all =
      List<SolarImagerySource>.unmodifiable(<SolarImagerySource>[
        sdoHmiContinuum,
        gongHAlpha,
        sdoAia304,
        sdoAia1600,
        sdoAia171,
        sdoHmiMagnetogram,
      ]);

  /// Returns reference imagery sources ordered so those matching [filters]
  /// come first. When [filters] is empty, returns white-light and H-alpha
  /// overview channels first (reference imagery is always safe to view on
  /// screen).
  static List<SolarImagerySource> prioritizedForFilters(
    Set<ObservingFilter> filters,
  ) {
    if (filters.isEmpty) {
      return all;
    }
    final List<SolarImagerySource> matched = <SolarImagerySource>[];
    final List<SolarImagerySource> rest = <SolarImagerySource>[];
    for (final SolarImagerySource s in all) {
      if (s.matchingFilter != null && filters.contains(s.matchingFilter)) {
        matched.add(s);
      } else {
        rest.add(s);
      }
    }
    return List<SolarImagerySource>.unmodifiable(<SolarImagerySource>[
      ...matched,
      ...rest,
    ]);
  }
}

/// Binary HTTP GET reply for reference solar imagery.
typedef HttpBytesReply = ({int status, Uint8List bytes});

/// Injectable binary HTTP GET function so tests never touch the network.
typedef HttpBytesGet = Future<HttpBytesReply> Function(
  Uri uri,
  Map<String, String> headers,
);

/// Cached reference solar image payload with timestamp.
class CachedSolarImage {
  const CachedSolarImage({required this.bytes, required this.fetchedAtUtc});

  final Uint8List bytes;
  final DateTime fetchedAtUtc;
}

/// Typed result of fetching a SDO/GONG reference solar image.
class SolarImageResult {
  const SolarImageResult({
    required this.source,
    required this.imagerySource,
    this.bytes,
    this.fetchedAtUtc,
    this.error,
  });

  final SolarDataSource source;
  final SolarImagerySource imagerySource;
  final Uint8List? bytes;
  final DateTime? fetchedAtUtc;
  final SolarServiceError? error;

  bool get hasImage => bytes != null && bytes!.isNotEmpty;
  bool get isStale => source == SolarDataSource.staleCache;
}

/// Local cache store for downloaded SDO/GONG reference solar images.
abstract interface class SolarImageCacheStore {
  Future<CachedSolarImage?> load(String id);

  Future<void> save(String id, CachedSolarImage image);
}

/// In-memory image cache store for tests.
class MemorySolarImageCacheStore implements SolarImageCacheStore {
  final Map<String, CachedSolarImage> _items = <String, CachedSolarImage>{};

  @override
  Future<CachedSolarImage?> load(String id) async => _items[id];

  @override
  Future<void> save(String id, CachedSolarImage image) async {
    _items[id] = image;
  }
}

/// Disk cache for SDO/GONG reference images under `<directory>/solar_images/`.
class FileSolarImageCacheStore implements SolarImageCacheStore {
  FileSolarImageCacheStore(this.directory);

  final Directory directory;

  Directory get _dir =>
      Directory('${directory.path}${Platform.pathSeparator}solar_images');

  String _safeId(String id) => id.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');

  File _dataFile(String id) =>
      File('${_dir.path}${Platform.pathSeparator}${_safeId(id)}.img');

  File _metaFile(String id) =>
      File('${_dir.path}${Platform.pathSeparator}${_safeId(id)}.meta.json');

  @override
  Future<CachedSolarImage?> load(String id) async {
    final File data = _dataFile(id);
    final File meta = _metaFile(id);
    if (!data.existsSync() || !meta.existsSync()) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(await meta.readAsString());
      if (decoded is! Map<String, Object?>) {
        return null;
      }
      final Object? rawTime = decoded['fetchedAtUtc'];
      if (rawTime is! String) {
        return null;
      }
      final DateTime? fetchedAt = DateTime.tryParse(rawTime)?.toUtc();
      if (fetchedAt == null) {
        return null;
      }
      final Uint8List bytes = await data.readAsBytes();
      if (bytes.isEmpty) {
        return null;
      }
      return CachedSolarImage(bytes: bytes, fetchedAtUtc: fetchedAt);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(String id, CachedSolarImage image) async {
    await _dir.create(recursive: true);
    final File dataTmp = File('${_dataFile(id).path}.tmp');
    await dataTmp.writeAsBytes(image.bytes, flush: true);
    await dataTmp.rename(_dataFile(id).path);

    final File metaTmp = File('${_metaFile(id).path}.tmp');
    await metaTmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(<String, Object>{
        'fetchedAtUtc': image.fetchedAtUtc.toUtc().toIso8601String(),
      }),
      flush: true,
    );
    await metaTmp.rename(_metaFile(id).path);
  }
}

/// Fetches SDO / GONG reference solar imagery with local caching and offline
/// degradation.
class SolarImageryService {
  SolarImageryService({
    HttpBytesGet? getBytes,
    DateTime Function()? clock,
    SolarImageCacheStore? cacheStore,
    this.cacheTtl = defaultCacheTtl,
    this.maxImageBytes = defaultMaxImageBytes,
    this.userAgent = NominatimPlaceSearch.defaultUserAgent,
  }) : _getBytes = getBytes ?? ioGetBytes,
       _clock = clock ?? _utcNow,
       _cacheStore = cacheStore ?? MemorySolarImageCacheStore();

  static const Duration defaultCacheTtl = Duration(minutes: 30);
  static const int defaultMaxImageBytes = 5 * 1024 * 1024;

  final HttpBytesGet _getBytes;
  final DateTime Function() _clock;
  final SolarImageCacheStore _cacheStore;
  final Duration cacheTtl;
  final int maxImageBytes;
  final String userAgent;

  /// Downloads or serves cached bytes for [imagerySource].
  Future<SolarImageResult> fetchImage(
    SolarImagerySource imagerySource, {
    bool forceRefresh = false,
  }) async {
    final DateTime now = _clock().toUtc();
    final CachedSolarImage? cached = await _cacheStore.load(imagerySource.id);
    if (!forceRefresh &&
        cached != null &&
        now.difference(cached.fetchedAtUtc) < cacheTtl &&
        !now.isBefore(cached.fetchedAtUtc)) {
      return SolarImageResult(
        source: SolarDataSource.cache,
        imagerySource: imagerySource,
        bytes: cached.bytes,
        fetchedAtUtc: cached.fetchedAtUtc,
      );
    }

    SolarServiceError? error;
    try {
      final HttpBytesReply reply = await _getBytes(
        imagerySource.imageUri,
        <String, String>{
          HttpHeaders.userAgentHeader: userAgent,
          HttpHeaders.acceptHeader: 'image/jpeg, image/png, image/*',
        },
      );
      if (reply.status != 200) {
        error = SolarServiceError.serviceError;
      } else if (reply.bytes.isEmpty ||
          reply.bytes.length > maxImageBytes ||
          !_looksLikeImage(reply.bytes)) {
        error = SolarServiceError.badResponse;
      } else {
        final CachedSolarImage fresh = CachedSolarImage(
          bytes: reply.bytes,
          fetchedAtUtc: now,
        );
        await _cacheStore.save(imagerySource.id, fresh);
        return SolarImageResult(
          source: SolarDataSource.live,
          imagerySource: imagerySource,
          bytes: fresh.bytes,
          fetchedAtUtc: fresh.fetchedAtUtc,
        );
      }
    } on IOException {
      error = SolarServiceError.offline;
    } on TimeoutException {
      error = SolarServiceError.offline;
    }

    if (cached != null) {
      return SolarImageResult(
        source: SolarDataSource.staleCache,
        imagerySource: imagerySource,
        bytes: cached.bytes,
        fetchedAtUtc: cached.fetchedAtUtc,
        error: error,
      );
    }
    return SolarImageResult(
      source: SolarDataSource.unavailable,
      imagerySource: imagerySource,
      error: error,
    );
  }

  /// Accepts JPEG (`FF D8 FF`) or PNG (`89 50 4E 47`) payloads.
  static bool _looksLikeImage(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return true;
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    return false;
  }

  /// Binary GET with `dart:io`, 15 s timeout, bounded at [defaultMaxImageBytes].
  static Future<HttpBytesReply> ioGetBytes(
    Uri uri,
    Map<String, String> headers,
  ) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = null;
    try {
      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      headers.forEach(request.headers.set);
      final HttpClientResponse response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      final BytesBuilder builder = BytesBuilder(copy: false);
      int total = 0;
      await for (final List<int> chunk in response.timeout(
        const Duration(seconds: 15),
      )) {
        total += chunk.length;
        if (total > defaultMaxImageBytes) {
          return (status: response.statusCode, bytes: Uint8List(0));
        }
        builder.add(chunk);
      }
      return (status: response.statusCode, bytes: builder.takeBytes());
    } finally {
      client.close(force: true);
    }
  }

  static DateTime _utcNow() => DateTime.now().toUtc();
}
