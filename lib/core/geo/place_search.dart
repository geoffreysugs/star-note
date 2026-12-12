import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// One place found by name.
class PlaceResult {
  const PlaceResult({
    required this.displayName,
    required this.latitudeDeg,
    required this.longitudeDeg,
    this.kind = '',
  });

  /// Full name as the service writes it ("Hehuanshan, Ren'ai, Nantou…").
  final String displayName;
  final double latitudeDeg;
  final double longitudeDeg;

  /// OSM category/type ("natural/peak"), for telling similar names apart.
  final String kind;

  /// The part before the first comma, a sensible default site name.
  String get shortName {
    final int i = displayName.indexOf(',');
    return (i < 0 ? displayName : displayName.substring(0, i)).trim();
  }
}

/// Why a search failed, so the page can say something useful.
enum PlaceSearchError {
  /// No connection, DNS failure, timeout.
  network,

  /// The service asked us to slow down (HTTP 429) or refused (403).
  refused,

  /// Any other non-200 answer, or a body that is not the expected JSON.
  badResponse,
}

class PlaceSearchException implements Exception {
  const PlaceSearchException(this.error, [this.detail = '']);

  final PlaceSearchError error;
  final String detail;

  @override
  String toString() => 'PlaceSearchException($error, $detail)';
}

/// A finished HTTP exchange: status code and body text.
typedef HttpReply = ({int status, String body});

/// Sends one GET request. Injected so tests never touch the network.
typedef HttpGet = Future<HttpReply> Function(
  Uri uri,
  Map<String, String> headers,
);

/// Looks places up by name with OpenStreetMap Nominatim.
///
/// Follows the public server's usage policy
/// (https://operations.osmfoundation.org/policies/nominatim/):
/// - at most one request per second, from this client as a whole;
/// - a User-Agent naming the app (not the HTTP library's default);
/// - searches only when the user submits, never per keystroke (the page
///   enforces that; this class has no autocomplete entry point);
/// - answers are cached, so repeating a search does not ask again.
///
/// Results are © OpenStreetMap contributors (ODbL); the page shows that.
class NominatimPlaceSearch {
  NominatimPlaceSearch({
    HttpGet? get,
    DateTime Function()? clock,
    Future<void> Function(Duration)? wait,
    this.userAgent = defaultUserAgent,
    Uri? endpoint,
    this.limit = 10,
    this.cacheSize = 50,
  }) : _get = get ?? ioGet,
       _clock = clock ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed,
       endpoint = endpoint ?? defaultEndpoint;

  static final Uri defaultEndpoint = Uri.parse(
    'https://nominatim.openstreetmap.org/search',
  );

  /// Names the app and where it comes from; carries no user data.
  static const String defaultUserAgent =
      'StarNote/1.0 (observing planner; io.starnote)';

  /// Minimum gap between the starts of two requests.
  static const Duration minInterval = Duration(seconds: 1);

  final HttpGet _get;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _wait;
  final String userAgent;
  final Uri endpoint;
  final int limit;
  final int cacheSize;

  /// Insertion-ordered, so the first key is the least recently used.
  final Map<String, List<PlaceResult>> _cache = <String, List<PlaceResult>>{};

  /// Tail of the request queue: each request starts after the one before
  /// it has been sent and the interval has passed.
  Future<void>? _queue;
  DateTime? _lastSent;

  /// Number of requests actually sent (tests, diagnostics).
  int get requestCount => _requestCount;
  int _requestCount = 0;

  /// Query text as used for the cache key and the request: trimmed, inner
  /// whitespace collapsed.
  static String normalize(String query) =>
      query.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Places matching [query], best first. [language] is a BCP 47 tag
  /// ("zh-TW", "en") for the names in the answer.
  ///
  /// An empty query returns no results without a request.
  Future<List<PlaceResult>> search(
    String query, {
    String language = 'en',
  }) async {
    final String q = normalize(query);
    if (q.isEmpty) {
      return const <PlaceResult>[];
    }
    final String key = '$language\u0000${q.toLowerCase()}';
    final List<PlaceResult>? hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit;
      return hit;
    }
    // The same search already on its way is shared, not sent twice.
    final Future<List<PlaceResult>> request = _inFlight[key] ??= _throttled(
      () => _fetch(q, language),
    );
    try {
      final List<PlaceResult> results = await request;
      _cache.remove(key);
      _cache[key] = results;
      while (_cache.length > cacheSize) {
        _cache.remove(_cache.keys.first);
      }
      return results;
    } finally {
      if (identical(_inFlight[key], request)) {
        unawaited(_inFlight.remove(key));
      }
    }
  }

  final Map<String, Future<List<PlaceResult>>> _inFlight =
      <String, Future<List<PlaceResult>>>{};

  Future<T> _throttled<T>(Future<T> Function() send) {
    final Future<void>? before = _queue;
    final Completer<void> slot = Completer<void>();
    _queue = slot.future;
    Future<T> run() async {
      try {
        if (before != null) {
          await before;
        }
        final DateTime? last = _lastSent;
        if (last != null) {
          final Duration since = _clock().difference(last);
          if (since < minInterval) {
            await _wait(minInterval - since);
          }
        }
        _lastSent = _clock();
        _requestCount++;
      } finally {
        // The next request may start its own wait once this one is sent;
        // it does not have to wait for this answer.
        slot.complete();
        if (identical(_queue, slot.future)) {
          _queue = null;
        }
      }
      return send();
    }

    return run();
  }

  Future<List<PlaceResult>> _fetch(String q, String language) async {
    final Uri uri = endpoint.replace(
      queryParameters: <String, String>{
        'q': q,
        'format': 'jsonv2',
        'limit': '$limit',
        'accept-language': language,
      },
    );
    final HttpReply reply;
    try {
      reply = await _get(uri, <String, String>{
        HttpHeaders.userAgentHeader: userAgent,
        HttpHeaders.acceptHeader: 'application/json',
      });
    } on IOException catch (e) {
      // Socket, HTTP and TLS failures (a wrong clock, a Wi-Fi login page or
      // a proxy swapping certificates break the handshake) are all
      // "could not reach the service".
      throw PlaceSearchException(PlaceSearchError.network, '$e');
    } on TimeoutException {
      throw const PlaceSearchException(PlaceSearchError.network, 'timeout');
    } on FormatException catch (e) {
      // A body that is not UTF-8.
      throw PlaceSearchException(PlaceSearchError.badResponse, e.message);
    }
    if (reply.status == 429 || reply.status == 403) {
      throw PlaceSearchException(
        PlaceSearchError.refused,
        'HTTP ${reply.status}',
      );
    }
    if (reply.status != 200) {
      throw PlaceSearchException(
        PlaceSearchError.badResponse,
        'HTTP ${reply.status}',
      );
    }
    return parse(reply.body);
  }

  /// Reads a `format=jsonv2` answer. Entries with unreadable or
  /// out-of-range coordinates are skipped; a body that is not a JSON list
  /// is an error.
  static List<PlaceResult> parse(String body) {
    final Object? json;
    try {
      json = jsonDecode(body);
    } on FormatException catch (e) {
      throw PlaceSearchException(PlaceSearchError.badResponse, e.message);
    }
    if (json is! List<Object?>) {
      throw const PlaceSearchException(
        PlaceSearchError.badResponse,
        'not a list',
      );
    }
    final List<PlaceResult> out = <PlaceResult>[];
    for (final Object? item in json) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      final double? lat = _number(item['lat']);
      final double? lon = _number(item['lon']);
      final Object? name = item['display_name'];
      if (lat == null ||
          lon == null ||
          name is! String ||
          name.trim().isEmpty ||
          lat.abs() > 90 ||
          lon.abs() > 180) {
        continue;
      }
      final Object? category = item['category'] ?? item['class'];
      final Object? type = item['type'];
      out.add(
        PlaceResult(
          displayName: name.trim(),
          latitudeDeg: lat,
          longitudeDeg: lon,
          kind: <Object?>[
            category,
            type,
          ].whereType<String>().where((String s) => s.isNotEmpty).join('/'),
        ),
      );
    }
    return List<PlaceResult>.unmodifiable(out);
  }

  /// Nominatim sends coordinates as strings; accept numbers too.
  static double? _number(Object? v) {
    final double? d = switch (v) {
      final num n => n.toDouble(),
      final String s => double.tryParse(s),
      _ => null,
    };
    return d != null && d.isFinite ? d : null;
  }

  /// GET with dart:io, 15 s timeout, body read as UTF-8.
  static Future<HttpReply> ioGet(Uri uri, Map<String, String> headers) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      // Our User-Agent header replaces the default "Dart/x.y" one.
      ..userAgent = null;
    try {
      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      headers.forEach(request.headers.set);
      final HttpClientResponse response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      final String body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));
      return (status: response.statusCode, body: body);
    } finally {
      client.close(force: true);
    }
  }
}
