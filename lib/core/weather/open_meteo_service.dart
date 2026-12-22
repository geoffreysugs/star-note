import 'dart:async';
import 'dart:convert' show jsonDecode, utf8;
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import '../geo/place_search.dart' show HttpGet, HttpReply, NominatimPlaceSearch;
import 'weather_models.dart';

/// Parses Open-Meteo `/v1/forecast` hourly JSON responses into [WeatherForecast].
abstract final class OpenMeteoParser {
  static final Uri defaultEndpoint = Uri.parse(
    'https://api.open-meteo.com/v1/forecast',
  );

  /// Hourly variables requested from Open-Meteo (free, no API key required).
  static const List<String> hourlyVariables = <String>[
    'cloud_cover',
    'cloud_cover_low',
    'cloud_cover_mid',
    'cloud_cover_high',
    'relative_humidity_2m',
    'dew_point_2m',
    'temperature_2m',
    'wind_speed_10m',
    'wind_gusts_10m',
    'wind_speed_250hPa',
  ];

  /// Builds the Open-Meteo forecast URI for ([latitudeDeg], [longitudeDeg]).
  static Uri buildUri({
    required double latitudeDeg,
    required double longitudeDeg,
    int forecastDays = 7,
    Uri? endpoint,
  }) {
    final Uri base = endpoint ?? defaultEndpoint;
    final int days = forecastDays.clamp(1, 16);
    return base.replace(
      queryParameters: <String, String>{
        'latitude': latitudeDeg.toStringAsFixed(2),
        'longitude': longitudeDeg.toStringAsFixed(2),
        'hourly': hourlyVariables.join(','),
        'timezone': 'GMT',
        'forecast_days': '$days',
        'wind_speed_unit': 'kmh',
      },
    );
  }

  /// Parses an Open-Meteo JSON response body into [WeatherForecast].
  ///
  /// Throws [FormatException] when required structures are missing or yield no
  /// usable hourly entries.
  static WeatherForecast parseResponse(
    String body, {
    required double latitudeDeg,
    required double longitudeDeg,
    required DateTime fetchedAtUtc,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (e) {
      throw FormatException('invalid Open-Meteo JSON: ${e.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Open-Meteo response is not an object');
    }
    if (decoded['error'] == true) {
      final Object? reason = decoded['reason'];
      throw FormatException(
        'Open-Meteo returned error: ${reason ?? 'unknown'}',
      );
    }

    final Object? hourlyObj = decoded['hourly'];
    if (hourlyObj is! Map<String, Object?>) {
      throw const FormatException('Open-Meteo response missing "hourly"');
    }
    final Object? rawTimes = hourlyObj['time'];
    if (rawTimes is! List<Object?> || rawTimes.isEmpty) {
      throw const FormatException('Open-Meteo response missing "hourly.time"');
    }

    List<Object?>? listOrNull(String key) {
      final Object? v = hourlyObj[key];
      return v is List<Object?> ? v : null;
    }

    final List<Object?>? cloudTotal = listOrNull('cloud_cover');
    final List<Object?>? cloudLow = listOrNull('cloud_cover_low');
    final List<Object?>? cloudMid = listOrNull('cloud_cover_mid');
    final List<Object?>? cloudHigh = listOrNull('cloud_cover_high');
    final List<Object?>? humidity = listOrNull('relative_humidity_2m');
    final List<Object?>? dewPoint = listOrNull('dew_point_2m');
    final List<Object?>? temperature = listOrNull('temperature_2m');
    final List<Object?>? wind10m = listOrNull('wind_speed_10m');
    final List<Object?>? gusts10m = listOrNull('wind_gusts_10m');
    final List<Object?>? wind250 = listOrNull('wind_speed_250hPa');

    if (cloudTotal == null ||
        humidity == null ||
        dewPoint == null ||
        wind10m == null) {
      throw const FormatException(
        'Open-Meteo response missing required hourly arrays',
      );
    }

    double? readNum(List<Object?>? list, int index) {
      if (list == null || index >= list.length) {
        return null;
      }
      final Object? v = list[index];
      if (v is num && v.isFinite) {
        return v.toDouble();
      }
      return null;
    }

    final List<HourlyWeather> entries = <HourlyWeather>[];
    for (int i = 0; i < rawTimes.length; i++) {
      final Object? rawT = rawTimes[i];
      if (rawT is! String) {
        continue;
      }
      final DateTime? timeUtc = _parseUtcIso(rawT);
      if (timeUtc == null) {
        continue;
      }
      final double? cTotal = readNum(cloudTotal, i);
      final double? rh = readNum(humidity, i);
      final double? dp = readNum(dewPoint, i);
      final double? wind = readNum(wind10m, i);
      if (cTotal == null || rh == null || dp == null || wind == null) {
        continue;
      }
      final double cLow = (readNum(cloudLow, i) ?? cTotal).clamp(0.0, 100.0);
      final double cMid = (readNum(cloudMid, i) ?? 0.0).clamp(0.0, 100.0);
      final double cHigh = (readNum(cloudHigh, i) ?? 0.0).clamp(0.0, 100.0);

      entries.add(
        HourlyWeather(
          timeUtc: timeUtc,
          cloudCoverPct: cTotal.clamp(0.0, 100.0),
          cloudLowPct: cLow,
          cloudMidPct: cMid,
          cloudHighPct: cHigh,
          relativeHumidityPct: rh.clamp(0.0, 100.0),
          dewPointC: dp,
          windSpeedKmh: wind.clamp(0.0, 500.0),
          temperatureC: readNum(temperature, i),
          windGustsKmh: readNum(gusts10m, i)?.clamp(0.0, 500.0),
          windSpeed250hPaKmh: readNum(wind250, i)?.clamp(0.0, 600.0),
        ),
      );
    }

    if (entries.isEmpty) {
      throw const FormatException('Open-Meteo response had no valid hours');
    }

    final double respLat =
        decoded['latitude'] is num && (decoded['latitude']! as num).isFinite
        ? (decoded['latitude']! as num).toDouble()
        : latitudeDeg;
    final double respLon =
        decoded['longitude'] is num && (decoded['longitude']! as num).isFinite
        ? (decoded['longitude']! as num).toDouble()
        : longitudeDeg;

    return WeatherForecast(
      latitudeDeg: respLat,
      longitudeDeg: respLon,
      fetchedAtUtc: fetchedAtUtc,
      hourly: entries,
    );
  }

  /// Open-Meteo returns `"2026-12-14T18:00"` (without `Z`) when `timezone=GMT`.
  static DateTime? _parseUtcIso(String raw) {
    final String s = raw.trim();
    if (s.isEmpty) {
      return null;
    }
    final bool hasZone =
        s.endsWith('Z') ||
        s.endsWith('z') ||
        RegExp(r'[+-]\d\d:\d\d$').hasMatch(s);
    final DateTime? parsed = DateTime.tryParse(hasZone ? s : '${s}Z');
    return parsed?.toUtc();
  }
}

/// Persists cached [WeatherForecast] entries keyed by rounded site coordinate.
abstract interface class WeatherCacheStore {
  Future<WeatherForecast?> load(String siteKey);

  Future<void> save(String siteKey, WeatherForecast forecast);
}

/// In-memory [WeatherCacheStore] for tests and session-only fallback.
class MemoryWeatherCacheStore implements WeatherCacheStore {
  MemoryWeatherCacheStore([Map<String, WeatherForecast>? initial])
    : _entries = <String, WeatherForecast>{...?initial};

  final Map<String, WeatherForecast> _entries;
  int saves = 0;

  @override
  Future<WeatherForecast?> load(String siteKey) async => _entries[siteKey];

  @override
  Future<void> save(String siteKey, WeatherForecast forecast) async {
    _entries[siteKey] = forecast;
    saves++;
  }
}

/// Persists [WeatherForecast] atomically in
/// `<directory>/weather_<siteKey>.json`.
class FileWeatherCacheStore implements WeatherCacheStore {
  FileWeatherCacheStore(this.directory);

  final Directory directory;

  File fileFor(String siteKey) {
    final String safe = siteKey.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return File('${directory.path}${Platform.pathSeparator}weather_$safe.json');
  }

  @override
  Future<WeatherForecast?> load(String siteKey) async {
    final File f = fileFor(siteKey);
    if (!f.existsSync()) {
      return null;
    }
    try {
      final List<int> bytes = await f.readAsBytes();
      String text = utf8.decode(bytes);
      if (text.startsWith('\uFEFF')) {
        text = text.substring(1);
      }
      return WeatherForecast.parse(text);
    } on Object {
      // Cache is regenerable; treat corrupt files as a cache miss.
      return null;
    }
  }

  @override
  Future<void> save(String siteKey, WeatherForecast forecast) async {
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    final File target = fileFor(siteKey);
    final File tmp = File('${target.path}.tmp');
    try {
      await tmp.writeAsString(forecast.encode(), flush: true);
      if (target.existsSync()) {
        await target.delete();
      }
      await tmp.rename(target.path);
    } on Object {
      if (tmp.existsSync()) {
        try {
          await tmp.delete();
        } on Object {
          // Best-effort cleanup of temp file.
        }
      }
      rethrow;
    }
  }
}

/// Fetches hourly weather forecasts from Open-Meteo with local caching,
/// in-flight request deduplication, and offline stale-cache degradation.
class OpenMeteoService {
  OpenMeteoService({
    HttpGet? get,
    WeatherCacheStore? cacheStore,
    DateTime Function()? clock,
    this.cacheTtl = const Duration(hours: 1),
    this.forecastDays = 7,
    this.userAgent = NominatimPlaceSearch.defaultUserAgent,
    Uri? endpoint,
  }) : _get = get ?? defaultHttpGet,
       _cacheStore = cacheStore ?? MemoryWeatherCacheStore(),
       _clock = clock ?? _defaultClock,
       _endpoint = endpoint ?? OpenMeteoParser.defaultEndpoint;

  final HttpGet _get;
  final WeatherCacheStore _cacheStore;
  final DateTime Function() _clock;
  final Duration cacheTtl;
  final int forecastDays;
  final String userAgent;
  final Uri _endpoint;

  final Map<String, Completer<WeatherFetchResult>> _inFlight =
      <String, Completer<WeatherFetchResult>>{};

  /// Maximum accepted HTTP response body size (512 KiB).
  static const int maxResponseBytes = 512 * 1024;
  static const Duration _timeout = Duration(seconds: 12);

  static DateTime _defaultClock() => DateTime.now().toUtc();

  /// Stable cache key rounding coordinates to 0.01° (~1.1 km).
  static String siteKey(double latitudeDeg, double longitudeDeg) =>
      '${latitudeDeg.toStringAsFixed(2)}_${longitudeDeg.toStringAsFixed(2)}';

  /// The stored forecast for a site, however old, without using the network.
  Future<WeatherForecast?> cached({
    required double latitudeDeg,
    required double longitudeDeg,
  }) => _safeLoadCache(siteKey(latitudeDeg, longitudeDeg));

  /// Fetches the forecast for ([latitudeDeg], [longitudeDeg]).
  ///
  /// Returns fresh cache when within [cacheTtl] and [forceRefresh] is false.
  /// Falls back to stale cache on network/service/parse errors.
  Future<WeatherFetchResult> fetch({
    required double latitudeDeg,
    required double longitudeDeg,
    bool forceRefresh = false,
  }) async {
    final String key = siteKey(latitudeDeg, longitudeDeg);
    if (!forceRefresh) {
      final Completer<WeatherFetchResult>? existing = _inFlight[key];
      if (existing != null) {
        return existing.future;
      }
    }
    final Completer<WeatherFetchResult> completer =
        Completer<WeatherFetchResult>();
    _inFlight[key] = completer;
    try {
      final WeatherFetchResult result = await _fetchImpl(
        key: key,
        latitudeDeg: latitudeDeg,
        longitudeDeg: longitudeDeg,
        forceRefresh: forceRefresh,
      );
      completer.complete(result);
      return result;
    } on Object catch (e, st) {
      completer.completeError(e, st);
      rethrow;
    } finally {
      if (identical(_inFlight[key], completer)) {
        _inFlight.remove(key);
      }
    }
  }

  Future<WeatherFetchResult> _fetchImpl({
    required String key,
    required double latitudeDeg,
    required double longitudeDeg,
    required bool forceRefresh,
  }) async {
    final DateTime now = _clock().toUtc();
    final WeatherForecast? cached = await _safeLoadCache(key);
    if (!forceRefresh && cached != null) {
      final Duration age = now.difference(cached.fetchedAtUtc);
      if (age >= Duration.zero && age < cacheTtl) {
        return WeatherFetchResult(
          source: WeatherDataSource.cache,
          forecast: cached,
        );
      }
    }

    final Uri uri = OpenMeteoParser.buildUri(
      latitudeDeg: latitudeDeg,
      longitudeDeg: longitudeDeg,
      forecastDays: forecastDays,
      endpoint: _endpoint,
    );
    final HttpReply reply;
    try {
      reply = await _get(uri, <String, String>{
        'User-Agent': userAgent,
        'Accept': 'application/json',
      });
    } on Object {
      return _fallback(cached, WeatherServiceError.offline);
    }

    if (reply.status != 200) {
      return _fallback(cached, WeatherServiceError.serviceError);
    }

    final WeatherForecast parsed;
    try {
      parsed = OpenMeteoParser.parseResponse(
        reply.body,
        latitudeDeg: latitudeDeg,
        longitudeDeg: longitudeDeg,
        fetchedAtUtc: now,
      );
    } on FormatException {
      return _fallback(cached, WeatherServiceError.badResponse);
    }

    await _safeSaveCache(key, parsed);
    return WeatherFetchResult(source: WeatherDataSource.live, forecast: parsed);
  }

  WeatherFetchResult _fallback(
    WeatherForecast? cached,
    WeatherServiceError error,
  ) {
    if (cached != null) {
      return WeatherFetchResult(
        source: WeatherDataSource.staleCache,
        forecast: cached,
        error: error,
      );
    }
    return WeatherFetchResult(
      source: WeatherDataSource.unavailable,
      error: error,
    );
  }

  Future<WeatherForecast?> _safeLoadCache(String key) async {
    try {
      return await _cacheStore.load(key);
    } on Object {
      return null;
    }
  }

  Future<void> _safeSaveCache(String key, WeatherForecast forecast) async {
    try {
      await _cacheStore.save(key, forecast);
    } on Object {
      // Failing to persist cache must not fail a successful live fetch.
    }
  }

  /// Default `dart:io` HTTPS GET with timeout and response-size cap.
  static Future<HttpReply> defaultHttpGet(
    Uri uri,
    Map<String, String> headers,
  ) async {
    if (uri.scheme != 'https') {
      throw const HttpException('Open-Meteo requires HTTPS');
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
          throw const HttpException('Open-Meteo response too large');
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
