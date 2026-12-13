import 'dart:async';
import 'dart:convert' show jsonDecode, jsonEncode, utf8;
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Raw HTTP response returned by a [TileHttpGet] implementation.
typedef TileHttpReply = ({
  int statusCode,
  Uint8List bytes,
  Map<String, String> headers,
});

/// Performs a single HTTP GET for a raster map tile.
///
/// If [cancel] completes before the request finishes, the implementation should
/// abort the transfer and throw [TileLoadCancelledException].
typedef TileHttpGet = Future<TileHttpReply> Function(
  Uri uri,
  Map<String, String> headers, {
  Future<void>? cancel,
});

/// Thrown when an in-flight tile request is aborted because the tile was pruned
/// from the viewport.
class TileLoadCancelledException implements Exception {
  const TileLoadCancelledException();
}

/// Parsed HTTP caching directives for a tile response.
@immutable
class TileCachePolicy {
  const TileCachePolicy({
    required this.store,
    required this.expiresAtUtc,
    this.etag,
    this.lastModified,
  });

  /// False when the server sent `Cache-Control: no-store`.
  final bool store;

  /// UTC instant after which the cached tile must be revalidated.
  final DateTime expiresAtUtc;

  final String? etag;
  final String? lastModified;

  /// Parses `Cache-Control`, `Expires`, `ETag`, and `Last-Modified` per
  /// RFC 9111 and OpenStreetMap's Tile Usage Policy.
  ///
  /// When neither `Cache-Control` nor `Expires` specifies a lifetime, falls
  /// back to [defaultTtl] (OSM recommends caching tiles for at least 7 days).
  static TileCachePolicy fromHeaders(
    Map<String, String> headers,
    DateTime nowUtc, {
    Duration defaultTtl = const Duration(days: 7),
  }) {
    final Map<String, String> lower = <String, String>{
      for (final MapEntry<String, String> e in headers.entries)
        e.key.toLowerCase(): e.value,
    };
    final String? etag = _nonEmpty(lower['etag']);
    final String? lastModified = _nonEmpty(lower['last-modified']);
    final String? cacheControl = lower['cache-control'];

    if (cacheControl != null) {
      final List<String> directives = cacheControl
          .split(',')
          .map((String s) => s.trim().toLowerCase())
          .where((String s) => s.isNotEmpty)
          .toList();
      if (directives.contains('no-store')) {
        return TileCachePolicy(
          store: false,
          expiresAtUtc: nowUtc,
          etag: etag,
          lastModified: lastModified,
        );
      }
      if (directives.contains('no-cache')) {
        return TileCachePolicy(
          store: true,
          expiresAtUtc: nowUtc,
          etag: etag,
          lastModified: lastModified,
        );
      }
      for (final String d in directives) {
        if (d.startsWith('max-age=')) {
          final String raw = d.substring('max-age='.length).replaceAll('"', '');
          final int? seconds = int.tryParse(raw);
          if (seconds != null) {
            final int clamped = seconds < 0 ? 0 : seconds;
            return TileCachePolicy(
              store: true,
              expiresAtUtc: nowUtc.add(Duration(seconds: clamped)),
              etag: etag,
              lastModified: lastModified,
            );
          }
        }
      }
    }

    final String? expires = _nonEmpty(lower['expires']);
    if (expires != null) {
      try {
        final DateTime parsed = HttpDate.parse(expires).toUtc();
        return TileCachePolicy(
          store: true,
          expiresAtUtc: parsed,
          etag: etag,
          lastModified: lastModified,
        );
      } on HttpException {
        // Invalid Expires header (e.g. "0" or "-1") means already expired.
        return TileCachePolicy(
          store: true,
          expiresAtUtc: nowUtc,
          etag: etag,
          lastModified: lastModified,
        );
      }
    }

    return TileCachePolicy(
      store: true,
      expiresAtUtc: nowUtc.add(defaultTtl),
      etag: etag,
      lastModified: lastModified,
    );
  }

  static String? _nonEmpty(String? v) {
    if (v == null) {
      return null;
    }
    final String t = v.trim();
    return t.isEmpty ? null : t;
  }
}

/// Cached tile bytes and HTTP revalidation metadata on disk.
@immutable
class CachedTileEntry {
  const CachedTileEntry({
    required this.bytes,
    required this.expiresAtUtc,
    this.etag,
    this.lastModified,
  });

  final Uint8List bytes;
  final DateTime expiresAtUtc;
  final String? etag;
  final String? lastModified;
}

/// Plugin-free disk cache for raster map tiles, honoring HTTP cache headers
/// (`Cache-Control`, `Expires`, `ETag`, `Last-Modified`, and `304 Not Modified`).
///
/// Tiles are stored under `<directory>/<z>/<x>/<y>.png` with a companion
/// `<y>.meta` JSON file, written atomically via temporary files.
class TileCacheStore {
  TileCacheStore(
    this.directory, {
    DateTime Function()? clock,
    this.maxBytes = defaultMaxBytes,
    this.defaultTtl = const Duration(days: 7),
  }) : _clock = clock ?? _utcNow;

  /// Default disk budget for cached map tiles (64 MiB).
  static const int defaultMaxBytes = 64 * 1024 * 1024;

  final Directory directory;
  final DateTime Function() _clock;
  final int maxBytes;
  final Duration defaultTtl;

  Future<void>? _pruneInFlight;

  static DateTime _utcNow() => DateTime.now().toUtc();

  File _tileFile(int z, int x, int y) => File(
    '${directory.path}${Platform.pathSeparator}$z'
    '${Platform.pathSeparator}$x${Platform.pathSeparator}$y.png',
  );

  File _metaFile(int z, int x, int y) => File(
    '${directory.path}${Platform.pathSeparator}$z'
    '${Platform.pathSeparator}$x${Platform.pathSeparator}$y.meta',
  );

  /// Reads a cached tile from disk, or returns null if missing or damaged.
  Future<CachedTileEntry?> read(int z, int x, int y) async {
    final File tile = _tileFile(z, x, y);
    final File meta = _metaFile(z, x, y);
    if (!tile.existsSync() || !meta.existsSync()) {
      return null;
    }
    try {
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        tile.readAsBytes(),
        meta.readAsString(),
      ]);
      final Uint8List bytes = results[0] as Uint8List;
      if (bytes.isEmpty) {
        return null;
      }
      final Object? decoded = jsonDecode(results[1] as String);
      if (decoded is! Map<String, Object?>) {
        return null;
      }
      final Object? expiresMs = decoded['expiresAtUtcMs'];
      if (expiresMs is! int) {
        return null;
      }
      return CachedTileEntry(
        bytes: bytes,
        expiresAtUtc: DateTime.fromMillisecondsSinceEpoch(
          expiresMs,
          isUtc: true,
        ),
        etag: decoded['etag'] is String ? decoded['etag']! as String : null,
        lastModified: decoded['lastModified'] is String
            ? decoded['lastModified']! as String
            : null,
      );
    } on Object {
      // Corrupt or concurrently replaced cache files are treated as a miss.
      return null;
    }
  }

  /// Writes tile bytes and metadata atomically to disk.
  Future<void> write(int z, int x, int y, CachedTileEntry entry) async {
    final File tile = _tileFile(z, x, y);
    final File meta = _metaFile(z, x, y);
    await tile.parent.create(recursive: true);
    final String metaJson = jsonEncode(<String, Object?>{
      'expiresAtUtcMs': entry.expiresAtUtc.millisecondsSinceEpoch,
      if (entry.etag != null) 'etag': entry.etag,
      if (entry.lastModified != null) 'lastModified': entry.lastModified,
    });
    await _atomicWriteBytes(tile, entry.bytes);
    await _atomicWriteBytes(meta, utf8.encode(metaJson));
  }

  Future<void> _writeMetaOnly(
    int z,
    int x,
    int y,
    DateTime expiresAtUtc,
    String? etag,
    String? lastModified,
  ) async {
    final File meta = _metaFile(z, x, y);
    await meta.parent.create(recursive: true);
    final String metaJson = jsonEncode(<String, Object?>{
      'expiresAtUtcMs': expiresAtUtc.millisecondsSinceEpoch,
      'etag': ?etag,
      'lastModified': ?lastModified,
    });
    await _atomicWriteBytes(meta, utf8.encode(metaJson));
  }

  Future<void> _atomicWriteBytes(File target, List<int> bytes) async {
    final File tmp = File(
      '${target.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await tmp.writeAsBytes(bytes, flush: true);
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

  /// Evicts the least-recently-used cached tiles (by modification time,
  /// refreshed on cache hits) until total disk usage is at or below
  /// [maxBytes], and removes orphaned `.tmp` files older than one hour.
  Future<void> pruneIfNeeded() {
    final Future<void>? inFlight = _pruneInFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final Future<void> run = _pruneOnce();
    _pruneInFlight = run;
    return run.whenComplete(() {
      if (identical(_pruneInFlight, run)) {
        _pruneInFlight = null;
      }
    });
  }

  Future<void> _pruneOnce() async {
    if (!directory.existsSync() || maxBytes <= 0) {
      return;
    }
    final String dirPath = directory.path;
    final int budget = maxBytes;
    final int staleTmpCutoffMs = _clock()
        .toUtc()
        .subtract(const Duration(hours: 1))
        .millisecondsSinceEpoch;
    await Isolate.run(
      () => _pruneDirectorySync(dirPath, budget, staleTmpCutoffMs),
    );
  }

  static void _pruneDirectorySync(
    String dirPath,
    int maxBytes,
    int staleTmpCutoffMs,
  ) {
    final Directory dir = Directory(dirPath);
    if (!dir.existsSync() || maxBytes <= 0) {
      return;
    }
    final DateTime staleTmpCutoff = DateTime.fromMillisecondsSinceEpoch(
      staleTmpCutoffMs,
      isUtc: true,
    );
    final List<({File tile, File meta, int size, DateTime modified})> entries =
        <({File tile, File meta, int size, DateTime modified})>[];
    int totalBytes = 0;
    try {
      for (final FileSystemEntity entity in dir.listSync(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) {
          continue;
        }
        if (entity.path.endsWith('.tmp')) {
          final FileStat stat = entity.statSync();
          if (stat.type != FileSystemEntityType.notFound &&
              stat.modified.toUtc().isBefore(staleTmpCutoff)) {
            try {
              entity.deleteSync();
            } on FileSystemException {
              // Ignore temp files locked by a concurrent write.
            }
          }
          continue;
        }
        if (!entity.path.endsWith('.png')) {
          continue;
        }
        final FileStat stat = entity.statSync();
        if (stat.type == FileSystemEntityType.notFound) {
          continue;
        }
        final String base = entity.path.substring(0, entity.path.length - 4);
        final File meta = File('$base.meta');
        final FileStat metaStat = meta.statSync();
        final int metaSize = metaStat.type == FileSystemEntityType.notFound
            ? 0
            : metaStat.size;
        final int entrySize = stat.size + metaSize;
        totalBytes += entrySize;
        entries.add((
          tile: entity,
          meta: meta,
          size: entrySize,
          modified: stat.modified,
        ));
      }
    } on FileSystemException {
      return;
    }
    if (totalBytes <= maxBytes) {
      return;
    }
    entries.sort((a, b) => a.modified.compareTo(b.modified));
    for (final e in entries) {
      if (totalBytes <= maxBytes) {
        break;
      }
      try {
        if (e.tile.existsSync()) {
          e.tile.deleteSync();
        }
        if (e.meta.existsSync()) {
          e.meta.deleteSync();
        }
        totalBytes -= e.size;
      } on FileSystemException {
        // Ignore files locked by a concurrent read.
      }
    }
  }

  Future<void> _touchTile(int z, int x, int y, DateTime timestampUtc) async {
    try {
      await _tileFile(z, x, y).setLastModified(timestampUtc);
    } on FileSystemException {
      // Best-effort LRU timestamp refresh.
    }
  }

  /// Fetches a tile, serving fresh hits directly from disk and revalidating
  /// expired entries with conditional HTTP headers.
  Future<Uint8List> fetchTile({
    required Uri uri,
    required int z,
    required int x,
    required int y,
    required Map<String, String> headers,
    required TileHttpGet get,
    Future<void>? cancel,
  }) async {
    final DateTime now = _clock().toUtc();
    final CachedTileEntry? cached = await read(z, x, y);
    if (cached != null && now.isBefore(cached.expiresAtUtc)) {
      await _touchTile(z, x, y, now);
      return cached.bytes;
    }

    final Map<String, String> reqHeaders = Map<String, String>.of(headers);
    if (cached != null) {
      if (cached.etag != null) {
        reqHeaders[HttpHeaders.ifNoneMatchHeader] = cached.etag!;
      }
      if (cached.lastModified != null) {
        reqHeaders[HttpHeaders.ifModifiedSinceHeader] = cached.lastModified!;
      }
    }

    final TileHttpReply reply;
    try {
      reply = await get(uri, reqHeaders, cancel: cancel);
    } on TileLoadCancelledException {
      rethrow;
    } on Object {
      // Offline or transient network error: serve stale cached tile if we have
      // one so previously visited areas remain usable without hammering OSM.
      if (cached != null) {
        return cached.bytes;
      }
      rethrow;
    }

    final DateTime responseNow = _clock().toUtc();
    if (reply.statusCode == HttpStatus.notModified && cached != null) {
      final TileCachePolicy policy = TileCachePolicy.fromHeaders(
        reply.headers,
        responseNow,
        defaultTtl: defaultTtl,
      );
      if (policy.store) {
        try {
          await _writeMetaOnly(
            z,
            x,
            y,
            policy.expiresAtUtc,
            policy.etag ?? cached.etag,
            policy.lastModified ?? cached.lastModified,
          );
        } on FileSystemException {
          // Non-fatal: still return the cached tile bytes.
        }
      }
      await _touchTile(z, x, y, responseNow);
      return cached.bytes;
    }

    if (reply.statusCode == HttpStatus.ok && reply.bytes.isNotEmpty) {
      final TileCachePolicy policy = TileCachePolicy.fromHeaders(
        reply.headers,
        responseNow,
        defaultTtl: defaultTtl,
      );
      if (policy.store) {
        try {
          await write(
            z,
            x,
            y,
            CachedTileEntry(
              bytes: reply.bytes,
              expiresAtUtc: policy.expiresAtUtc,
              etag: policy.etag,
              lastModified: policy.lastModified,
            ),
          );
        } on FileSystemException {
          // Cache write failure should not prevent displaying the tile.
        }
      }
      return reply.bytes;
    }

    if (reply.statusCode >= 500 && cached != null) {
      return cached.bytes;
    }

    throw HttpException(
      'Map tile request failed with status ${reply.statusCode}',
      uri: uri,
    );
  }
}

/// Creates a [TileHttpGet] backed by `dart:io` [HttpClient] with cancellation
/// support via [HttpClientRequest.abort].
TileHttpGet createDartIoTileGet(HttpClient client) {
  return (Uri uri, Map<String, String> headers, {Future<void>? cancel}) async {
    bool cancelled = false;
    HttpClientRequest? activeRequest;
    final Completer<void> cancelDone = Completer<void>();

    if (cancel != null) {
      unawaited(
        cancel.then((_) {
          cancelled = true;
          activeRequest?.abort(const TileLoadCancelledException());
          if (!cancelDone.isCompleted) {
            cancelDone.complete();
          }
        }),
      );
    }

    if (cancelled) {
      throw const TileLoadCancelledException();
    }

    try {
      final HttpClientRequest request = await client.getUrl(uri);
      activeRequest = request;
      if (cancelled) {
        request.abort(const TileLoadCancelledException());
        throw const TileLoadCancelledException();
      }
      headers.forEach(request.headers.set);
      final HttpClientResponse response = await request.close();
      if (cancelled) {
        await response.drain<void>();
        throw const TileLoadCancelledException();
      }
      final BytesBuilder builder = BytesBuilder(copy: false);
      await for (final List<int> chunk in response) {
        if (cancelled) {
          throw const TileLoadCancelledException();
        }
        builder.add(chunk);
      }
      final Map<String, String> responseHeaders = <String, String>{};
      response.headers.forEach((String name, List<String> values) {
        if (values.isNotEmpty) {
          responseHeaders[name.toLowerCase()] = values.join(', ');
        }
      });
      return (
        statusCode: response.statusCode,
        bytes: builder.takeBytes(),
        headers: responseHeaders,
      );
    } on TileLoadCancelledException {
      rethrow;
    } on Object {
      if (cancelled) {
        throw const TileLoadCancelledException();
      }
      rethrow;
    }
  };
}

/// A [TileProvider] that fetches raster tiles over `dart:io` [HttpClient],
/// caches them on disk respecting HTTP headers, and aborts stale in-flight
/// requests when tiles leave the viewport.
///
/// Requires no Flutter plugins, so Windows builds work without Developer Mode.
class CachedNetworkTileProvider extends TileProvider {
  CachedNetworkTileProvider({
    super.headers,
    this.cacheDirectory,
    TileHttpGet? get,
    DateTime Function()? clock,
    int maxCacheBytes = TileCacheStore.defaultMaxBytes,
  }) : _ownsClient = get == null,
       _client = get == null
           ? (HttpClient()
               // Do not send Dart's default User-Agent; headers carry ours.
               ..userAgent = null
               ..connectionTimeout = const Duration(seconds: 15))
           : null,
       _store = cacheDirectory == null
           ? null
           : TileCacheStore(
               cacheDirectory,
               clock: clock,
               maxBytes: maxCacheBytes,
             ) {
    _get = get ?? createDartIoTileGet(_client!);
    if (_store != null) {
      unawaited(_store.pruneIfNeeded());
    }
  }

  /// Directory where cached tiles are persisted; null disables disk caching.
  final Directory? cacheDirectory;

  final bool _ownsClient;
  final HttpClient? _client;
  final TileCacheStore? _store;
  late final TileHttpGet _get;

  @override
  bool get supportsCancelLoading => true;

  @override
  ImageProvider<Object> getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) {
    final Uri uri = Uri.parse(getTileUrl(coordinates, options));
    return _CachedTileImageProvider(
      uri: uri,
      coordinates: coordinates,
      headers: Map<String, String>.of(headers),
      get: _get,
      store: _store,
      cancelLoading: cancelLoading,
    );
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client?.close(force: true);
    }
    super.dispose();
  }
}

class _CachedTileImageProvider extends ImageProvider<_CachedTileImageProvider> {
  const _CachedTileImageProvider({
    required this.uri,
    required this.coordinates,
    required this.headers,
    required this.get,
    required this.store,
    required this.cancelLoading,
  });

  final Uri uri;
  final TileCoordinates coordinates;
  final Map<String, String> headers;
  final TileHttpGet get;
  final TileCacheStore? store;
  final Future<void> cancelLoading;

  @override
  Future<_CachedTileImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) => SynchronousFuture<_CachedTileImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    _CachedTileImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(decode),
      scale: 1,
      debugLabel: uri.toString(),
      informationCollector: () => <DiagnosticsNode>[
        DiagnosticsProperty<Uri>('Tile URL', uri),
      ],
    );
  }

  Future<ui.Codec> _loadAsync(ImageDecoderCallback decode) async {
    try {
      final Uint8List bytes;
      final TileCacheStore? cache = store;
      if (cache != null) {
        bytes = await cache.fetchTile(
          uri: uri,
          z: coordinates.z,
          x: coordinates.x,
          y: coordinates.y,
          headers: headers,
          get: get,
          cancel: cancelLoading,
        );
      } else {
        final TileHttpReply reply = await get(
          uri,
          headers,
          cancel: cancelLoading,
        );
        if (reply.statusCode != HttpStatus.ok || reply.bytes.isEmpty) {
          throw HttpException(
            'Map tile request failed with status ${reply.statusCode}',
            uri: uri,
          );
        }
        bytes = reply.bytes;
      }
      final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
        bytes,
      );
      return await decode(buffer);
    } on TileLoadCancelledException {
      // Evict before returning the transparent placeholder so Flutter's
      // ImageCache never retains it under this tile's URL key.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      // Per flutter_map's TileProvider contract, cancelled tiles must resolve
      // to the transparent placeholder rather than throwing.
      final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
        TileProvider.transparentImage,
      );
      return decode(buffer);
    } on Object {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is _CachedTileImageProvider &&
      other.uri == uri &&
      other.store?.directory.path == store?.directory.path;

  @override
  int get hashCode => Object.hash(uri, store?.directory.path);
}
