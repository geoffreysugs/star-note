import 'dart:async';
import 'dart:convert' show JsonEncoder, jsonDecode, utf8;
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import '../../geo/place_search.dart'
    show HttpGet, HttpReply, NominatimPlaceSearch;
import 'mpc_elements.dart';

/// Origin of a [MpcCatalog] returned by [MpcService].
enum MpcDataSource {
  /// Freshly downloaded from the Minor Planet Center.
  live,

  /// Loaded from a fresh local cache.
  cache,

  /// Remote download failed; returning older cached elements.
  staleCache,

  /// Neither remote nor local cache is available.
  unavailable,
}

/// Typed error reported when MPC cannot be reached or parsed.
enum MpcServiceError { offline, serviceError, badResponse }

/// A cached or freshly fetched catalog of MPC comets and bright asteroids.
final class MpcCatalog {
  MpcCatalog({
    required DateTime fetchedAtUtc,
    required List<CometElements> comets,
    required List<AsteroidElements> asteroids,
  }) : fetchedAtUtc = fetchedAtUtc.toUtc(),
       comets = List<CometElements>.unmodifiable(comets),
       asteroids = List<AsteroidElements>.unmodifiable(asteroids);

  factory MpcCatalog.parse(String text) {
    final Object? decoded = jsonDecode(text);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('MPC cache is not a JSON object');
    }
    final Object? rawFetched = decoded['fetchedAtUtc'];
    if (rawFetched is! String) {
      throw const FormatException('MPC cache missing fetchedAtUtc');
    }
    final DateTime? fetchedAt = DateTime.tryParse(rawFetched)?.toUtc();
    if (fetchedAt == null) {
      throw const FormatException('MPC cache has invalid fetchedAtUtc');
    }
    final List<CometElements> comets = <CometElements>[];
    final Object? rawComets = decoded['comets'];
    if (rawComets is List<Object?>) {
      for (final Object? item in rawComets) {
        if (item is Map<String, Object?>) {
          try {
            comets.add(CometElements.fromJson(item));
          } on FormatException {
            // Skip individual corrupt entries.
          }
        }
      }
    }
    final List<AsteroidElements> asteroids = <AsteroidElements>[];
    final Object? rawAsteroids = decoded['asteroids'];
    if (rawAsteroids is List<Object?>) {
      for (final Object? item in rawAsteroids) {
        if (item is Map<String, Object?>) {
          try {
            asteroids.add(AsteroidElements.fromJson(item));
          } on FormatException {
            // Skip individual corrupt entries.
          }
        }
      }
    }
    return MpcCatalog(
      fetchedAtUtc: fetchedAt,
      comets: comets,
      asteroids: asteroids,
    );
  }

  final DateTime fetchedAtUtc;
  final List<CometElements> comets;
  final List<AsteroidElements> asteroids;

  bool get isEmpty => comets.isEmpty && asteroids.isEmpty;
  int get totalCount => comets.length + asteroids.length;

  /// Age of the downloaded elements relative to [atUtc] in days.
  double ageDaysAt(DateTime atUtc) =>
      atUtc.toUtc().difference(fetchedAtUtc).inSeconds / 86400.0;

  /// All comets and asteroids wrapped as [MinorBodyEntry].
  List<MinorBodyEntry> get allEntries => <MinorBodyEntry>[
    for (final CometElements c in comets) MinorBodyEntry.comet(c),
    for (final AsteroidElements a in asteroids) MinorBodyEntry.asteroid(a),
  ];

  String encode() {
    final Map<String, Object?> map = <String, Object?>{
      'version': 1,
      'fetchedAtUtc': fetchedAtUtc.toIso8601String(),
      'comets': comets.map((CometElements c) => c.toJson()).toList(),
      'asteroids': asteroids.map((AsteroidElements a) => a.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }
}

/// Result returned by [MpcService.fetchCatalog].
final class MpcFetchResult {
  const MpcFetchResult({
    required this.source,
    this.catalog,
    this.error,
    this.rateLimited = false,
  });

  final MpcDataSource source;
  final MpcCatalog? catalog;
  final MpcServiceError? error;

  /// True when a manual refresh was skipped to respect the minimum refresh
  /// interval for MPC servers.
  final bool rateLimited;

  bool get hasData => catalog != null && !catalog!.isEmpty;
}

/// Abstract local cache for [MpcCatalog].
abstract interface class MpcCacheStore {
  Future<MpcCatalog?> load();
  Future<void> save(MpcCatalog catalog);
}

/// In-memory [MpcCacheStore] for tests and session-only fallback.
class MemoryMpcCacheStore implements MpcCacheStore {
  MemoryMpcCacheStore([this._catalog]);

  MpcCatalog? _catalog;
  int saves = 0;

  @override
  Future<MpcCatalog?> load() async => _catalog;

  @override
  Future<void> save(MpcCatalog catalog) async {
    _catalog = catalog;
    saves += 1;
  }
}

/// Persists [MpcCatalog] atomically to `<directory>/mpc_elements_cache.json`.
class FileMpcCacheStore implements MpcCacheStore {
  FileMpcCacheStore(this.directory);

  static const String fileName = 'mpc_elements_cache.json';

  final Directory directory;

  File get _file => File('${directory.path}${Platform.pathSeparator}$fileName');

  @override
  Future<MpcCatalog?> load() async {
    final File f = _file;
    if (!f.existsSync()) {
      return null;
    }
    try {
      final String text = await f.readAsString();
      return MpcCatalog.parse(text);
    } on Object {
      await _setAsideCorrupt(f);
      return null;
    }
  }

  @override
  Future<void> save(MpcCatalog catalog) async {
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    final File target = _file;
    final File tmp = File('${target.path}.tmp');
    await tmp.writeAsString(catalog.encode(), flush: true);
    if (target.existsSync()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }

  Future<void> _setAsideCorrupt(File file) async {
    try {
      final int stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
      await file.rename('${file.path}.corrupt-$stamp');
    } on FileSystemException {
      // Best effort; never crash on unreadable cache.
    }
  }
}

/// Fetches comet and bright-asteroid orbital elements from the Minor Planet
/// Center (`Soft00Cmt.txt` + `Soft00Bright.txt`) with local caching, request
/// coalescing, and polite rate limiting.
class MpcService {
  MpcService({
    MpcCacheStore? cacheStore,
    HttpGet? httpGet,
    DateTime Function()? clock,
    this.cacheTtl = defaultCacheTtl,
    this.minRefreshInterval = defaultMinRefreshInterval,
    this.requestTimeout = defaultRequestTimeout,
    this.userAgent = NominatimPlaceSearch.defaultUserAgent,
  }) : _cacheStore = cacheStore ?? MemoryMpcCacheStore(),
       _httpGet = httpGet ?? _defaultHttpGet,
       _clock = clock ?? _defaultClock;

  /// Cache freshness window (24 hours; comet & bright asteroid elements update
  /// daily at MPC).
  static const Duration defaultCacheTtl = Duration(hours: 24);

  /// Minimum interval between manual remote refreshes (2 hours).
  static const Duration defaultMinRefreshInterval = Duration(hours: 2);

  static const Duration defaultRequestTimeout = Duration(seconds: 20);

  /// Maximum response body size accepted from MPC (8 MiB).
  static const int maxResponseBytes = 8 * 1024 * 1024;

  /// MPC comet orbital elements in Cartes du Ciel / standard 1-line format.
  static final Uri cometsUri = Uri.parse(
    'https://www.minorplanetcenter.net/iau/Ephemerides/Comets/Soft00Cmt.txt',
  );

  /// MPC bright minor planets at opposition for [year].
  static Uri brightAsteroidsUri(int year) => Uri.parse(
    'https://www.minorplanetcenter.net/iau/Ephemerides/Bright/$year/Soft00Bright.txt',
  );

  final MpcCacheStore _cacheStore;
  final HttpGet _httpGet;
  final DateTime Function() _clock;
  final Duration cacheTtl;
  final Duration minRefreshInterval;
  final Duration requestTimeout;
  final String userAgent;

  Future<MpcFetchResult>? _inflight;

  static DateTime _defaultClock() => DateTime.now().toUtc();

  /// Returns cached or freshly downloaded MPC orbital elements.
  Future<MpcFetchResult> fetchCatalog({bool forceRefresh = false}) {
    if (_inflight != null) {
      return _inflight!;
    }
    final Future<MpcFetchResult> task = _fetchInternal(
      forceRefresh: forceRefresh,
    );
    _inflight = task;
    unawaited(
      task.whenComplete(() {
        if (identical(_inflight, task)) {
          _inflight = null;
        }
      }),
    );
    return task;
  }

  Future<MpcFetchResult> _fetchInternal({required bool forceRefresh}) async {
    final DateTime now = _clock().toUtc();
    final MpcCatalog? cached = await _cacheStore.load();

    if (cached != null && !cached.isEmpty) {
      final Duration age = now.difference(cached.fetchedAtUtc);
      if (!forceRefresh && age >= Duration.zero && age < cacheTtl) {
        return MpcFetchResult(source: MpcDataSource.cache, catalog: cached);
      }
      if (forceRefresh && age >= Duration.zero && age < minRefreshInterval) {
        return MpcFetchResult(
          source: MpcDataSource.cache,
          catalog: cached,
          rateLimited: true,
        );
      }
    }

    final Map<String, String> headers = <String, String>{
      'User-Agent': userAgent,
      'Accept': 'text/plain',
    };

    List<CometElements> comets = const <CometElements>[];
    List<AsteroidElements> asteroids = const <AsteroidElements>[];
    MpcServiceError? firstError;
    int succeededFeeds = 0;

    // 1. Fetch comets.
    try {
      final HttpReply reply = await _httpGet(
        cometsUri,
        headers,
      ).timeout(requestTimeout);
      if (reply.status == 200) {
        final List<CometElements> parsed = MpcParser.parseComets(reply.body);
        if (parsed.isNotEmpty) {
          comets = parsed;
          succeededFeeds += 1;
        } else {
          firstError ??= MpcServiceError.badResponse;
        }
      } else {
        firstError ??= MpcServiceError.serviceError;
      }
    } on TimeoutException {
      firstError ??= MpcServiceError.offline;
    } on SocketException {
      firstError ??= MpcServiceError.offline;
    } on HttpException {
      firstError ??= MpcServiceError.serviceError;
    } on Object {
      firstError ??= MpcServiceError.offline;
    }

    // 2. Fetch bright asteroids for current year (fallback to previous year on 404).
    try {
      HttpReply reply = await _httpGet(
        brightAsteroidsUri(now.year),
        headers,
      ).timeout(requestTimeout);
      if (reply.status == 404) {
        reply = await _httpGet(
          brightAsteroidsUri(now.year - 1),
          headers,
        ).timeout(requestTimeout);
      }
      if (reply.status == 200) {
        final List<AsteroidElements> parsed = MpcParser.parseAsteroids(
          reply.body,
        );
        if (parsed.isNotEmpty) {
          asteroids = parsed;
          succeededFeeds += 1;
        } else {
          firstError ??= MpcServiceError.badResponse;
        }
      } else {
        firstError ??= MpcServiceError.serviceError;
      }
    } on TimeoutException {
      firstError ??= MpcServiceError.offline;
    } on SocketException {
      firstError ??= MpcServiceError.offline;
    } on HttpException {
      firstError ??= MpcServiceError.serviceError;
    } on Object {
      firstError ??= MpcServiceError.offline;
    }

    if (succeededFeeds == 0) {
      if (cached != null && !cached.isEmpty) {
        return MpcFetchResult(
          source: MpcDataSource.staleCache,
          catalog: cached,
          error: firstError ?? MpcServiceError.serviceError,
        );
      }
      return MpcFetchResult(
        source: MpcDataSource.unavailable,
        error: firstError ?? MpcServiceError.serviceError,
      );
    }

    // If one feed failed transiently, preserve the cached entries for that feed.
    final List<CometElements> finalComets = comets.isNotEmpty
        ? comets
        : (cached?.comets ?? const <CometElements>[]);
    final List<AsteroidElements> finalAsteroids = asteroids.isNotEmpty
        ? asteroids
        : (cached?.asteroids ?? const <AsteroidElements>[]);

    final MpcCatalog fresh = MpcCatalog(
      fetchedAtUtc: now,
      comets: finalComets,
      asteroids: finalAsteroids,
    );
    await _cacheStore.save(fresh);
    return MpcFetchResult(source: MpcDataSource.live, catalog: fresh);
  }

  static Future<HttpReply> _defaultHttpGet(
    Uri uri,
    Map<String, String> headers,
  ) async {
    if (uri.scheme != 'https') {
      throw const HttpException('MPC requests require HTTPS');
    }
    final HttpClient client = HttpClient()
      ..connectionTimeout = defaultRequestTimeout;
    try {
      final HttpClientRequest req = await client.getUrl(uri);
      headers.forEach(req.headers.set);
      final HttpClientResponse res = await req.close();
      final BytesBuilder builder = BytesBuilder(copy: false);
      int total = 0;
      await for (final List<int> chunk in res) {
        total += chunk.length;
        if (total > maxResponseBytes) {
          throw const HttpException('MPC response exceeded size limit');
        }
        builder.add(chunk);
      }
      final String body = utf8.decode(
        builder.takeBytes(),
        allowMalformed: true,
      );
      return (status: res.statusCode, body: body);
    } finally {
      client.close();
    }
  }
}
