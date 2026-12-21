import 'dart:async';
import 'dart:convert' show JsonEncoder, jsonDecode, utf8;
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import '../../geo/place_search.dart'
    show HttpGet, HttpReply, NominatimPlaceSearch;
import 'tle.dart';

/// Origin of a [TleCatalog] returned by [CelesTrakService].
enum TleDataSource {
  /// Freshly downloaded from CelesTrak.
  live,

  /// Loaded from a fresh local cache.
  cache,

  /// Remote download failed; returning older cached TLEs.
  staleCache,

  /// Neither remote nor local cache is available.
  unavailable,
}

/// Typed error reported when CelesTrak cannot be reached or parsed.
enum TleServiceError { offline, serviceError, badResponse }

/// A cached or freshly fetched set of satellite TLEs.
final class TleCatalog {
  TleCatalog({
    required DateTime fetchedAtUtc,
    required List<Tle> satellites,
    this.groups = const <String>['stations', 'visual'],
  }) : fetchedAtUtc = fetchedAtUtc.toUtc(),
       satellites = List<Tle>.unmodifiable(satellites);

  factory TleCatalog.parse(String text) {
    final Object? decoded = jsonDecode(text);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('TLE cache is not a JSON object');
    }
    final Object? rawFetched = decoded['fetchedAtUtc'];
    if (rawFetched is! String) {
      throw const FormatException('TLE cache missing fetchedAtUtc');
    }
    final DateTime? fetchedAt = DateTime.tryParse(rawFetched)?.toUtc();
    if (fetchedAt == null) {
      throw const FormatException('TLE cache has invalid fetchedAtUtc');
    }
    final Object? rawSats = decoded['satellites'];
    if (rawSats is! List<Object?>) {
      throw const FormatException('TLE cache missing satellites array');
    }
    final List<Tle> sats = <Tle>[];
    for (final Object? item in rawSats) {
      if (item is Map<String, Object?>) {
        try {
          sats.add(Tle.fromJson(item));
        } on FormatException {
          // Skip individual corrupt entries.
        }
      }
    }
    final List<String> groups = decoded['groups'] is List<Object?>
        ? (decoded['groups']! as List<Object?>).whereType<String>().toList()
        : const <String>['stations', 'visual'];
    return TleCatalog(
      fetchedAtUtc: fetchedAt,
      satellites: sats,
      groups: groups,
    );
  }

  final DateTime fetchedAtUtc;
  final List<Tle> satellites;
  final List<String> groups;

  /// Age of the oldest TLE epoch in the catalog relative to [atUtc], or `null`
  /// if empty.
  double? maxTleAgeDaysAt(DateTime atUtc) {
    if (satellites.isEmpty) {
      return null;
    }
    double maxAge = double.negativeInfinity;
    for (final Tle t in satellites) {
      final double age = t.ageDaysAt(atUtc);
      if (age > maxAge) {
        maxAge = age;
      }
    }
    return maxAge;
  }

  /// Median TLE epoch age relative to [atUtc] (robust against one old debris
  /// entry), or `null` if empty.
  double? medianTleAgeDaysAt(DateTime atUtc) {
    if (satellites.isEmpty) {
      return null;
    }
    final List<double> ages =
        satellites.map((Tle t) => t.ageDaysAt(atUtc)).toList()..sort();
    return ages[ages.length ~/ 2];
  }

  String encode() {
    final Map<String, Object?> map = <String, Object?>{
      'version': 1,
      'fetchedAtUtc': fetchedAtUtc.toIso8601String(),
      'groups': groups,
      'satellites': satellites.map((Tle t) => t.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }
}

/// Result returned by [CelesTrakService.fetchCatalog].
final class TleFetchResult {
  const TleFetchResult({
    required this.source,
    this.catalog,
    this.error,
    this.rateLimited = false,
  });

  final TleDataSource source;
  final TleCatalog? catalog;
  final TleServiceError? error;

  /// True when a manual refresh was skipped to respect CelesTrak's 2-hour
  /// minimum update interval.
  final bool rateLimited;

  bool get hasData => catalog != null && catalog!.satellites.isNotEmpty;
}

/// Abstract local cache for [TleCatalog].
abstract interface class TleCacheStore {
  Future<TleCatalog?> load();
  Future<void> save(TleCatalog catalog);
}

/// In-memory [TleCacheStore] for tests and session-only fallback.
class MemoryTleCacheStore implements TleCacheStore {
  MemoryTleCacheStore([this._catalog]);

  TleCatalog? _catalog;
  int saves = 0;

  @override
  Future<TleCatalog?> load() async => _catalog;

  @override
  Future<void> save(TleCatalog catalog) async {
    _catalog = catalog;
    saves += 1;
  }
}

/// Persists [TleCatalog] atomically to `<directory>/satellites_tle_cache.json`.
class FileTleCacheStore implements TleCacheStore {
  FileTleCacheStore(this.directory);

  final Directory directory;

  File get file => File(
    '${directory.path}${Platform.pathSeparator}satellites_tle_cache.json',
  );

  @override
  Future<TleCatalog?> load() async {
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
      return TleCatalog.parse(text);
    } on Object {
      // Cache is regenerable; treat corrupt files as a cache miss.
      return null;
    }
  }

  @override
  Future<void> save(TleCatalog catalog) async {
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    final File target = file;
    final File tmp = File('${target.path}.tmp');
    try {
      await tmp.writeAsString(catalog.encode(), flush: true);
      if (target.existsSync()) {
        await target.delete();
      }
      await tmp.rename(target.path);
    } on Object {
      if (tmp.existsSync()) {
        try {
          await tmp.delete();
        } on Object {
          // Best-effort cleanup.
        }
      }
      rethrow;
    }
  }
}

/// Downloads and caches bright-satellite and space-station TLEs from CelesTrak
/// (`celestrak.org/NORAD/elements/gp.php`).
///
/// Respects CelesTrak's data-usage policy (GP elements update roughly every
/// 2 hours): automatic refreshes use a 6-hour TTL and manual refreshes are
/// guarded by a 2-hour minimum interval when a fresh cache is already present.
class CelesTrakService {
  CelesTrakService({
    HttpGet? get,
    TleCacheStore? cacheStore,
    DateTime Function()? clock,
    this.cacheTtl = const Duration(hours: 6),
    this.minRefreshInterval = const Duration(hours: 2),
    this.groups = const <String>['stations', 'visual'],
    this.userAgent = NominatimPlaceSearch.defaultUserAgent,
    Uri? endpoint,
  }) : _get = get ?? defaultHttpGet,
       _cacheStore = cacheStore ?? MemoryTleCacheStore(),
       _clock = clock ?? _defaultClock,
       _endpoint = endpoint ?? defaultEndpoint;

  static final Uri defaultEndpoint = Uri.parse(
    'https://celestrak.org/NORAD/elements/gp.php',
  );

  static const Duration _timeout = Duration(seconds: 15);
  static const int maxResponseBytes = 2 * 1024 * 1024; // 2 MiB

  final HttpGet _get;
  final TleCacheStore _cacheStore;
  final DateTime Function() _clock;
  final Duration cacheTtl;
  final Duration minRefreshInterval;
  final List<String> groups;
  final String userAgent;
  final Uri _endpoint;

  Future<TleFetchResult>? _inFlight;

  static DateTime _defaultClock() => DateTime.now().toUtc();

  /// Builds the CelesTrak GP TLE download URI for [group].
  Uri buildGroupUri(String group) => _endpoint.replace(
    queryParameters: <String, String>{'GROUP': group, 'FORMAT': 'tle'},
  );

  /// Fetches the satellite TLE catalog, using local cache when fresh and
  /// falling back to stale cache when offline.
  Future<TleFetchResult> fetchCatalog({bool forceRefresh = false}) {
    final Future<TleFetchResult>? active = _inFlight;
    if (active != null) {
      return active;
    }
    final Future<TleFetchResult> task = _fetchImpl(forceRefresh: forceRefresh);
    _inFlight = task;
    unawaited(
      task.whenComplete(() {
        if (identical(_inFlight, task)) {
          _inFlight = null;
        }
      }),
    );
    return task;
  }

  /// Reads the local cache without making any network requests.
  Future<TleCatalog?> loadCachedOnly() => _safeLoadCache();

  Future<TleFetchResult> _fetchImpl({required bool forceRefresh}) async {
    final DateTime now = _clock().toUtc();
    final TleCatalog? cached = await _safeLoadCache();

    if (cached != null && cached.satellites.isNotEmpty) {
      final Duration age = now.difference(cached.fetchedAtUtc);
      if (!forceRefresh && age >= Duration.zero && age < cacheTtl) {
        return TleFetchResult(source: TleDataSource.cache, catalog: cached);
      }
      if (forceRefresh && age >= Duration.zero && age < minRefreshInterval) {
        return TleFetchResult(
          source: TleDataSource.cache,
          catalog: cached,
          rateLimited: true,
        );
      }
    }

    final Map<int, Tle> merged = <int, Tle>{};
    TleServiceError? lastError;

    for (final String group in groups) {
      final Uri uri = buildGroupUri(group);
      final HttpReply reply;
      try {
        reply = await _get(uri, <String, String>{
          'User-Agent': userAgent,
          'Accept': 'text/plain',
        });
      } on Object {
        lastError = TleServiceError.offline;
        continue;
      }

      if (reply.status != 200) {
        lastError = TleServiceError.serviceError;
        continue;
      }

      final List<Tle> parsed = TleParser.parseCatalog(reply.body);
      if (parsed.isEmpty) {
        lastError = TleServiceError.badResponse;
        continue;
      }

      for (final Tle tle in parsed) {
        if (!tle.isNearEarth) {
          continue;
        }
        // Keep the newest epoch if a satellite appears in both stations and visual.
        final Tle? existing = merged[tle.noradId];
        if (existing == null || tle.epochUtc.isAfter(existing.epochUtc)) {
          merged[tle.noradId] = tle;
        }
      }
    }

    if (merged.isEmpty) {
      return _fallback(cached, lastError ?? TleServiceError.offline);
    }

    // Order stations first (ISS, Tiangong), then known bright satellites, then
    // remaining visual satellites by NORAD ID.
    final List<Tle> ordered = merged.values.toList()
      ..sort((Tle a, Tle b) {
        final bool sa = BrightSatelliteCatalog.isStation(a.noradId);
        final bool sb = BrightSatelliteCatalog.isStation(b.noradId);
        if (sa != sb) {
          return sa ? -1 : 1;
        }
        final double ma = BrightSatelliteCatalog.standardMagFor(a.noradId);
        final double mb = BrightSatelliteCatalog.standardMagFor(b.noradId);
        final int magCmp = ma.compareTo(mb);
        if (magCmp != 0) {
          return magCmp;
        }
        return a.noradId.compareTo(b.noradId);
      });

    final TleCatalog fresh = TleCatalog(
      fetchedAtUtc: now,
      satellites: ordered,
      groups: groups,
    );
    await _safeSaveCache(fresh);
    return TleFetchResult(source: TleDataSource.live, catalog: fresh);
  }

  TleFetchResult _fallback(TleCatalog? cached, TleServiceError error) {
    if (cached != null && cached.satellites.isNotEmpty) {
      return TleFetchResult(
        source: TleDataSource.staleCache,
        catalog: cached,
        error: error,
      );
    }
    return TleFetchResult(source: TleDataSource.unavailable, error: error);
  }

  Future<TleCatalog?> _safeLoadCache() async {
    try {
      return await _cacheStore.load();
    } on Object {
      return null;
    }
  }

  Future<void> _safeSaveCache(TleCatalog catalog) async {
    try {
      await _cacheStore.save(catalog);
    } on Object {
      // Cache persistence failure must not break a successful fetch.
    }
  }

  /// Default `dart:io` HTTPS GET with timeout and response-size cap.
  static Future<HttpReply> defaultHttpGet(
    Uri uri,
    Map<String, String> headers,
  ) async {
    if (uri.scheme != 'https') {
      throw const HttpException('CelesTrak requires HTTPS');
    }
    final HttpClient client = HttpClient()..connectionTimeout = _timeout;
    try {
      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(_timeout);
      headers.forEach(request.headers.set);
      final HttpClientResponse response = await request.close().timeout(
        _timeout,
      );
      final BytesBuilder builder = BytesBuilder(copy: false);
      int total = 0;
      await for (final List<int> chunk in response.timeout(_timeout)) {
        total += chunk.length;
        if (total > maxResponseBytes) {
          throw const HttpException('CelesTrak response too large');
        }
        builder.add(chunk);
      }
      final String body = utf8.decode(
        builder.takeBytes(),
        allowMalformed: true,
      );
      return (status: response.statusCode, body: body);
    } finally {
      client.close(force: true);
    }
  }
}
