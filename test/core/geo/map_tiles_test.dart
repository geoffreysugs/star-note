import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/map_tiles.dart';
import 'package:star_note/core/geo/tile_cache.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  group('OsmTilePolicy', () {
    test('uses the canonical HTTPS OSM tile host without subdomains', () {
      expect(
        OsmTilePolicy.urlTemplate,
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      );
      expect(OsmTilePolicy.urlTemplate, isNot(contains('{s}')));
    });

    test(
      'sets an identifying app User-Agent, panBuffer 0, and valid zoom bounds',
      () {
        expect(OsmTilePolicy.userAgent, contains('StarNote'));
        expect(OsmTilePolicy.userAgent, contains('io.starnote'));
        expect(OsmTilePolicy.packageName, 'io.starnote');
        expect(OsmTilePolicy.minZoom, greaterThanOrEqualTo(0));
        expect(OsmTilePolicy.maxNativeZoom, 19);
        expect(OsmTilePolicy.maxZoom, lessThanOrEqualTo(19));
        expect(OsmTilePolicy.panBuffer, 0);

        final TileProvider provider = OsmTilePolicy.defaultTileProvider();
        addTearDown(provider.dispose);
        expect(provider, isA<CachedNetworkTileProvider>());
        expect(provider.supportsCancelLoading, isTrue);
        expect(provider.headers['User-Agent'], OsmTilePolicy.userAgent);
      },
    );
  });

  group('TileCachePolicy', () {
    final DateTime now = DateTime.utc(2026, 12, 14, 12);

    test('honors Cache-Control max-age over Expires', () {
      final TileCachePolicy policy = TileCachePolicy.fromHeaders(
        <String, String>{
          'Cache-Control': 'public, max-age=3600',
          'Expires': HttpDate.format(now.add(const Duration(days: 30))),
          'ETag': '"v1"',
          'Last-Modified': HttpDate.format(now),
        },
        now,
      );
      expect(policy.store, isTrue);
      expect(policy.expiresAtUtc, now.add(const Duration(seconds: 3600)));
      expect(policy.etag, '"v1"');
      expect(policy.lastModified, HttpDate.format(now));
    });

    test('falls back to Expires when Cache-Control is absent', () {
      final DateTime expiry = now.add(const Duration(hours: 6));
      final TileCachePolicy policy = TileCachePolicy.fromHeaders(
        <String, String>{'Expires': HttpDate.format(expiry)},
        now,
      );
      expect(policy.store, isTrue);
      expect(policy.expiresAtUtc, expiry);
    });

    test('respects no-store and no-cache directives', () {
      final TileCachePolicy noStore = TileCachePolicy.fromHeaders(
        const <String, String>{'Cache-Control': 'no-store, max-age=600'},
        now,
      );
      expect(noStore.store, isFalse);

      final TileCachePolicy noCache = TileCachePolicy.fromHeaders(
        const <String, String>{'Cache-Control': 'no-cache'},
        now,
      );
      expect(noCache.store, isTrue);
      expect(noCache.expiresAtUtc, now);
    });

    test('uses default 7-day TTL when cache headers are absent', () {
      final TileCachePolicy policy = TileCachePolicy.fromHeaders(
        const <String, String>{},
        now,
      );
      expect(policy.store, isTrue);
      expect(policy.expiresAtUtc, now.add(const Duration(days: 7)));
    });
  });

  group('TileCacheStore', () {
    late Directory tempDir;
    late DateTime now;
    final Uint8List tileV1 = Uint8List.fromList(<int>[1, 2, 3, 4]);
    final Uint8List tileV2 = Uint8List.fromList(<int>[5, 6, 7, 8, 9]);
    final Uri sampleUri = Uri.parse(
      'https://tile.openstreetmap.org/10/858/438.png',
    );

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('star_note_tile_cache_');
      now = DateTime.utc(2026, 12, 14, 12);
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'serves fresh tiles from disk across store instances without network',
      () async {
        int requests = 0;
        Future<TileHttpReply> fakeGet(
          Uri uri,
          Map<String, String> headers, {
          Future<void>? cancel,
        }) async {
          requests++;
          return (
            statusCode: 200,
            bytes: tileV1,
            headers: const <String, String>{'cache-control': 'max-age=3600'},
          );
        }

        final TileCacheStore store1 = TileCacheStore(tempDir, clock: () => now);
        final Uint8List first = await store1.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{
            'User-Agent': OsmTilePolicy.userAgent,
          },
          get: fakeGet,
        );
        expect(first, tileV1);
        expect(requests, 1);

        // Simulate reopening the app 30 minutes later with a fresh store.
        now = now.add(const Duration(minutes: 30));
        final TileCacheStore store2 = TileCacheStore(tempDir, clock: () => now);
        final Uint8List second = await store2.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{
            'User-Agent': OsmTilePolicy.userAgent,
          },
          get: fakeGet,
        );
        expect(second, tileV1);
        expect(requests, 1);
      },
    );

    test(
      'revalidates stale tiles with ETag/Last-Modified and handles 304',
      () async {
        final List<Map<String, String>> sentHeaders = <Map<String, String>>[];
        int call = 0;
        Future<TileHttpReply> fakeGet(
          Uri uri,
          Map<String, String> headers, {
          Future<void>? cancel,
        }) async {
          sentHeaders.add(headers);
          call++;
          if (call == 1) {
            return (
              statusCode: 200,
              bytes: tileV1,
              headers: const <String, String>{
                'cache-control': 'max-age=60',
                'etag': '"abc"',
                'last-modified': 'Mon, 14 Dec 2026 00:00:00 GMT',
              },
            );
          }
          return (
            statusCode: 304,
            bytes: Uint8List(0),
            headers: const <String, String>{'cache-control': 'max-age=120'},
          );
        }

        final TileCacheStore store = TileCacheStore(tempDir, clock: () => now);
        await store.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{
            'User-Agent': OsmTilePolicy.userAgent,
          },
          get: fakeGet,
        );

        // Advance past initial 60s expiry; should send conditional headers.
        now = now.add(const Duration(seconds: 61));
        final Uint8List revalidated = await store.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{
            'User-Agent': OsmTilePolicy.userAgent,
          },
          get: fakeGet,
        );
        expect(revalidated, tileV1);
        expect(call, 2);
        expect(sentHeaders[1][HttpHeaders.ifNoneMatchHeader], '"abc"');
        expect(
          sentHeaders[1][HttpHeaders.ifModifiedSinceHeader],
          'Mon, 14 Dec 2026 00:00:00 GMT',
        );

        // 304 extended TTL by 120s; within that window, no network call.
        now = now.add(const Duration(seconds: 100));
        final Uint8List cachedAgain = await store.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{
            'User-Agent': OsmTilePolicy.userAgent,
          },
          get: fakeGet,
        );
        expect(cachedAgain, tileV1);
        expect(call, 2);
      },
    );

    test('replaces stale cache on 200 OK and respects no-store', () async {
      int call = 0;
      Future<TileHttpReply> fakeGet(
        Uri uri,
        Map<String, String> headers, {
        Future<void>? cancel,
      }) async {
        call++;
        if (call == 1) {
          return (
            statusCode: 200,
            bytes: tileV1,
            headers: const <String, String>{'cache-control': 'max-age=10'},
          );
        }
        return (
          statusCode: 200,
          bytes: tileV2,
          headers: const <String, String>{'cache-control': 'no-store'},
        );
      }

      final TileCacheStore store = TileCacheStore(tempDir, clock: () => now);
      expect(
        await store.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{},
          get: fakeGet,
        ),
        tileV1,
      );

      now = now.add(const Duration(seconds: 20));
      expect(
        await store.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{},
          get: fakeGet,
        ),
        tileV2,
      );
      expect(call, 2);

      // Because call 2 returned no-store, disk still holds stale tileV1, so
      // the next request hits the network again.
      await store.fetchTile(
        uri: sampleUri,
        z: 10,
        x: 858,
        y: 438,
        headers: const <String, String>{},
        get: fakeGet,
      );
      expect(call, 3);
    });

    test(
      'falls back to stale cached tile when offline and throws if uncached',
      () async {
        final TileCacheStore store = TileCacheStore(tempDir, clock: () => now);
        await store.fetchTile(
          uri: sampleUri,
          z: 10,
          x: 858,
          y: 438,
          headers: const <String, String>{},
          get: (Uri _, Map<String, String> _, {Future<void>? cancel}) async => (
            statusCode: 200,
            bytes: tileV1,
            headers: const <String, String>{'cache-control': 'max-age=10'},
          ),
        );

        now = now.add(const Duration(hours: 1));
        Future<TileHttpReply> offline(
          Uri _,
          Map<String, String> _, {
          Future<void>? cancel,
        }) async => throw const SocketException('offline');

        expect(
          await store.fetchTile(
            uri: sampleUri,
            z: 10,
            x: 858,
            y: 438,
            headers: const <String, String>{},
            get: offline,
          ),
          tileV1,
        );

        await expectLater(
          store.fetchTile(
            uri: sampleUri,
            z: 10,
            x: 999,
            y: 999,
            headers: const <String, String>{},
            get: offline,
          ),
          throwsA(isA<SocketException>()),
        );
      },
    );

    test('prunes oldest cached tiles when disk budget is exceeded and removes stale tmp files', () async {
      final TileCacheStore store = TileCacheStore(
        tempDir,
        clock: () => now,
        maxBytes: 120,
      );
      final Uint8List payload = Uint8List(50);
      for (int i = 0; i < 4; i++) {
        await store.write(
          10,
          i,
          0,
          CachedTileEntry(
            bytes: payload,
            expiresAtUtc: now.add(const Duration(days: 1)),
          ),
        );
        // Ensure distinct file timestamps on filesystems with coarse mtime.
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      // Plant one orphaned .tmp older than 1 hour and one active .tmp.
      final File staleTmp = File(
        '${tempDir.path}${Platform.pathSeparator}10'
        '${Platform.pathSeparator}0${Platform.pathSeparator}orphan.png.tmp',
      )..writeAsBytesSync(<int>[1, 2, 3]);
      staleTmp.setLastModifiedSync(now.subtract(const Duration(hours: 2)));

      final File freshTmp = File(
        '${tempDir.path}${Platform.pathSeparator}10'
        '${Platform.pathSeparator}0${Platform.pathSeparator}active.png.tmp',
      )..writeAsBytesSync(<int>[1, 2, 3]);
      freshTmp.setLastModifiedSync(now);

      await store.pruneIfNeeded();
      final int remaining = tempDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.png'))
          .length;
      expect(remaining, lessThan(4));
      expect(remaining, greaterThan(0));
      expect(staleTmp.existsSync(), isFalse);
      expect(freshTmp.existsSync(), isTrue);
    });

    test('dart:io fetcher sends custom User-Agent without Dart default and supports cancel', () async {
      final HttpOverrides? savedOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = savedOverrides);

      final HttpServer server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(() => server.close(force: true));

      String? receivedUa;
      final Completer<void> holdResponse = Completer<void>();
      server.listen((HttpRequest req) async {
        receivedUa = req.headers.value(HttpHeaders.userAgentHeader);
        if (req.uri.path == '/slow') {
          await holdResponse.future;
        }
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.set('cache-control', 'max-age=60');
        req.response.add(tileV1);
        await req.response.close();
      });

      final HttpClient client = HttpClient()..userAgent = null;
      addTearDown(() => client.close(force: true));
      final TileHttpGet get = createDartIoTileGet(client);

      final TileHttpReply reply = await get(
        Uri.parse('http://127.0.0.1:${server.port}/fast'),
        const <String, String>{'User-Agent': OsmTilePolicy.userAgent},
      );
      expect(reply.statusCode, HttpStatus.ok);
      expect(reply.bytes, tileV1);
      expect(receivedUa, OsmTilePolicy.userAgent);
      expect(receivedUa, isNot(contains('Dart')));

      final Completer<void> cancel = Completer<void>();
      final Future<TileHttpReply> slowFuture = get(
        Uri.parse('http://127.0.0.1:${server.port}/slow'),
        const <String, String>{'User-Agent': OsmTilePolicy.userAgent},
        cancel: cancel.future,
      );
      cancel.complete();
      await expectLater(slowFuture, throwsA(isA<TileLoadCancelledException>()));
      holdResponse.complete();
    });
  });

  group('CachedNetworkTileProvider ImageCache eviction', () {
    testWidgets(
      'evicts cancelled tile from ImageCache so revisiting the tile reloads it',
      (WidgetTester tester) async {
        PaintingBinding.instance.imageCache.clear();
        int requests = 0;
        final Completer<void> firstInFlight = Completer<void>();

        final CachedNetworkTileProvider tileProvider =
            CachedNetworkTileProvider(
              get:
                  (
                    Uri uri,
                    Map<String, String> headers, {
                    Future<void>? cancel,
                  }) async {
                    requests++;
                    if (requests == 1) {
                      firstInFlight.complete();
                      await cancel;
                      throw const TileLoadCancelledException();
                    }
                    return (
                      statusCode: HttpStatus.ok,
                      bytes: TileProvider.transparentImage,
                      headers: const <String, String>{},
                    );
                  },
            );
        addTearDown(tileProvider.dispose);

        final TileLayer options = TileLayer(
          urlTemplate: OsmTilePolicy.urlTemplate,
          tileProvider: tileProvider,
        );
        const TileCoordinates coords = TileCoordinates(858, 438, 10);

        final Completer<void> cancelFirst = Completer<void>();
        final ImageProvider<Object> firstImage = tileProvider
            .getImageWithCancelLoadingSupport(
              coords,
              options,
              cancelFirst.future,
            );

        await tester.runAsync(() async {
          final Completer<void> firstResolved = Completer<void>();
          final ImageStream firstStream = firstImage.resolve(
            ImageConfiguration.empty,
          );
          final ImageStreamListener firstListener = ImageStreamListener(
            (ImageInfo info, bool synchronousCall) {
              info.dispose();
              if (!firstResolved.isCompleted) {
                firstResolved.complete();
              }
            },
            onError: (Object error, StackTrace? stack) {
              if (!firstResolved.isCompleted) {
                firstResolved.completeError(error, stack);
              }
            },
          );
          firstStream.addListener(firstListener);
          try {
            await firstInFlight.future;
            cancelFirst.complete();
            await firstResolved.future;
          } finally {
            firstStream.removeListener(firstListener);
          }
        });
        await tester.pump();

        expect(requests, 1);
        expect(
          PaintingBinding.instance.imageCache.containsKey(firstImage),
          isFalse,
        );

        // Revisiting the same tile must invoke get again rather than serving
        // the cancelled transparent placeholder from ImageCache.
        final Completer<void> cancelSecond = Completer<void>();
        final ImageProvider<Object> secondImage = tileProvider
            .getImageWithCancelLoadingSupport(
              coords,
              options,
              cancelSecond.future,
            );
        await tester.runAsync(() async {
          final Completer<void> secondResolved = Completer<void>();
          final ImageStream secondStream = secondImage.resolve(
            ImageConfiguration.empty,
          );
          final ImageStreamListener secondListener = ImageStreamListener((
            ImageInfo info,
            bool synchronousCall,
          ) {
            info.dispose();
            if (!secondResolved.isCompleted) {
              secondResolved.complete();
            }
          });
          secondStream.addListener(secondListener);
          try {
            await secondResolved.future;
          } finally {
            secondStream.removeListener(secondListener);
          }
        });
        await tester.pump();
        expect(requests, 2);
      },
    );

    testWidgets(
      'evicts failed tile from ImageCache so a subsequent resolve retries',
      (WidgetTester tester) async {
        PaintingBinding.instance.imageCache.clear();
        int requests = 0;

        final CachedNetworkTileProvider tileProvider =
            CachedNetworkTileProvider(
              get:
                  (
                    Uri uri,
                    Map<String, String> headers, {
                    Future<void>? cancel,
                  }) async {
                    requests++;
                    if (requests == 1) {
                      throw const SocketException('offline');
                    }
                    return (
                      statusCode: HttpStatus.ok,
                      bytes: TileProvider.transparentImage,
                      headers: const <String, String>{},
                    );
                  },
            );
        addTearDown(tileProvider.dispose);

        final TileLayer options = TileLayer(
          urlTemplate: OsmTilePolicy.urlTemplate,
          tileProvider: tileProvider,
        );
        const TileCoordinates coords = TileCoordinates(859, 438, 10);

        final ImageProvider<Object> firstImage = tileProvider
            .getImageWithCancelLoadingSupport(
              coords,
              options,
              Completer<void>().future,
            );
        final Object? error = await tester.runAsync<Object>(() async {
          final Completer<Object> firstError = Completer<Object>();
          final ImageStream firstStream = firstImage.resolve(
            ImageConfiguration.empty,
          );
          final ImageStreamListener firstListener = ImageStreamListener(
            (ImageInfo info, bool synchronousCall) => info.dispose(),
            onError: (Object err, StackTrace? stack) {
              if (!firstError.isCompleted) {
                firstError.complete(err);
              }
            },
          );
          firstStream.addListener(firstListener);
          try {
            return await firstError.future;
          } finally {
            firstStream.removeListener(firstListener);
          }
        });
        expect(error, isA<SocketException>());
        await tester.pump();
        expect(
          PaintingBinding.instance.imageCache.containsKey(firstImage),
          isFalse,
        );

        final ImageProvider<Object> secondImage = tileProvider
            .getImageWithCancelLoadingSupport(
              coords,
              options,
              Completer<void>().future,
            );
        await tester.runAsync(() async {
          final Completer<void> secondResolved = Completer<void>();
          final ImageStream secondStream = secondImage.resolve(
            ImageConfiguration.empty,
          );
          final ImageStreamListener secondListener = ImageStreamListener((
            ImageInfo info,
            bool synchronousCall,
          ) {
            info.dispose();
            if (!secondResolved.isCompleted) {
              secondResolved.complete();
            }
          });
          secondStream.addListener(secondListener);
          try {
            await secondResolved.future;
          } finally {
            secondStream.removeListener(secondListener);
          }
        });
        await tester.pump();
        expect(requests, 2);
      },
    );
  });

  group('normalizeMapCoordinates', () {
    test('rounds to 5 decimal places and strips negative zero', () {
      final PickedCoordinates p = normalizeMapCoordinates(
        24.1370149,
        121.2756481,
      );
      expect(p.latitudeDeg, 24.13701);
      expect(p.longitudeDeg, 121.27565);

      final PickedCoordinates zero = normalizeMapCoordinates(-0.000001, -0.0);
      expect(zero.latitudeDeg.isNegative, isFalse);
      expect(zero.longitudeDeg.isNegative, isFalse);
    });

    test('clamps latitude to [-90, 90]', () {
      expect(normalizeMapCoordinates(95.4, 10).latitudeDeg, 90);
      expect(normalizeMapCoordinates(-91.2, 10).latitudeDeg, -90);
    });

    test('wraps longitudes across the antimeridian into [-180, 180]', () {
      expect(normalizeMapCoordinates(0, 181.5).longitudeDeg, -178.5);
      expect(normalizeMapCoordinates(0, -181.5).longitudeDeg, 178.5);
      expect(normalizeMapCoordinates(0, 540).longitudeDeg, 180);
      expect(normalizeMapCoordinates(0, 180).longitudeDeg, 180);
      expect(normalizeMapCoordinates(0, -180).longitudeDeg, -180);
      expect(normalizeMapCoordinates(0, -360).longitudeDeg, 0);
    });
  });

  group('mapTileColorMatrix', () {
    test('day appearance leaves tiles unmodified', () {
      expect(mapTileColorMatrix(Appearance.day), isNull);
      expect(mapTileColorFilter(Appearance.day), isNull);
    });

    test('night appearance inverts bright land to low-glare ink tones', () {
      final List<double> m = mapTileColorMatrix(Appearance.night)!;
      expect(m, hasLength(20));
      final ({int r, int g, int b}) white = applyColorMatrix(m, 255, 255, 255);
      final ({int r, int g, int b}) black = applyColorMatrix(m, 0, 0, 0);
      expect(white.r, lessThan(40));
      expect(white.g, lessThan(40));
      expect(white.b, lessThan(40));
      expect(black.r, greaterThan(180));
      expect(black.g, greaterThan(180));
      expect(black.b, greaterThan(170));
    });

    test('red-light appearance emits strictly zero green and zero blue', () {
      final List<double> m = mapTileColorMatrix(Appearance.red)!;
      expect(m, hasLength(20));

      // Verify G and B rows are identically zero.
      for (int i = 5; i < 15; i++) {
        expect(m[i], 0, reason: 'matrix[$i] must be 0 in red-light mode');
      }

      // Sweep representative RGB colours including pure white, pure green,
      // pure blue, cyan, yellow, and dark roads.
      const List<(int, int, int)> samples = <(int, int, int)>[
        (255, 255, 255),
        (0, 0, 0),
        (255, 0, 0),
        (0, 255, 0),
        (0, 0, 255),
        (0, 255, 255),
        (255, 255, 0),
        (128, 128, 128),
        (170, 211, 223), // OSM water blue
        (200, 250, 204), // OSM park green
      ];
      for (final (int r, int g, int b) in samples) {
        final ({int r, int g, int b}) out = applyColorMatrix(m, r, g, b);
        expect(out.g, 0, reason: 'green leaked for ($r,$g,$b)');
        expect(out.b, 0, reason: 'blue leaked for ($r,$g,$b)');
      }

      // White land becomes near-black while dark features stay legible red.
      final ({int r, int g, int b}) land = applyColorMatrix(m, 255, 255, 255);
      final ({int r, int g, int b}) road = applyColorMatrix(m, 0, 0, 0);
      expect(land.r, lessThan(10));
      expect(road.r, greaterThan(200));
    });
  });
}
