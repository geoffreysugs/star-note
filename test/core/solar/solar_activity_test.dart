import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/place_search.dart' show HttpReply;
import 'package:star_note/core/solar/solar_activity.dart';

void main() {
  const String sampleRegionsJson = '''
[
  {
    "observed_date": "2026-12-13",
    "region": 3910,
    "location": "S08W45",
    "area": 120,
    "number_spots": 5,
    "spot_class": "Cao",
    "mag_class": "Beta"
  },
  {
    "observed_date": "2026-12-14",
    "region": 3912,
    "location": "N12E24",
    "area": 450,
    "number_spots": 18,
    "spot_class": "Dki",
    "mag_class": "Beta-Gamma",
    "c_flare_probability": 75,
    "m_flare_probability": 30,
    "x_flare_probability": 5
  },
  {
    "observed_date": "2026-12-14",
    "region": 3915,
    "location": "S15E10",
    "area": 90,
    "number_spots": 4,
    "spot_class": "Cro",
    "mag_class": "Beta"
  },
  {
    "observed_date": "2026-12-14",
    "region": 3916,
    "location": "N04W12",
    "area": 0,
    "number_spots": 0
  }
]
''';

  const String sampleFlaresJson = '''
[
  {
    "time_tag": "2026-12-14T01:10:00Z",
    "begin_time": "2026-12-14T01:02:00Z",
    "max_time": "2026-12-14T01:10:00Z",
    "end_time": "2026-12-14T01:18:00Z",
    "max_class": "C2.4"
  },
  {
    "time_tag": "2026-12-14T06:45:00Z",
    "begin_time": "2026-12-14T06:30:00Z",
    "max_time": "2026-12-14T06:45:00Z",
    "end_time": "2026-12-14T07:05:00Z",
    "max_class": "M1.7"
  }
]
''';

  group('SolarActivityParser', () {
    test(
      'filters to latest observed_date, sorts by area, computes Wolf SSN',
      () {
        final parsed = SolarActivityParser.parseRegions(sampleRegionsJson);

        expect(parsed.observedDateUtc, DateTime.utc(2026, 12, 14));
        expect(
          parsed.regions.map((SolarActiveRegion r) => r.regionNumber),
          <int>[3912, 3915, 3916],
        );
        // 2 groups with spots (3912: 18, 3915: 4; 3916 has 0 spots) → 10*2 + 22 = 42.
        expect(parsed.totalSpotCount, 22);
        expect(parsed.sunspotNumber, 42);
        expect(parsed.regions.first.magneticClass, 'Beta-Gamma');
        expect(parsed.regions.first.mFlareProbability, 30);
      },
    );

    test('handles spotless sun and rejects invalid JSON', () {
      final parsed = SolarActivityParser.parseRegions('[]');
      expect(parsed.sunspotNumber, 0);
      expect(parsed.totalSpotCount, 0);
      expect(parsed.regions, isEmpty);

      expect(
        () => SolarActivityParser.parseRegions('{"not": "a list"}'),
        throwsFormatException,
      );
      expect(
        () => SolarActivityParser.parseRegions('{bad'),
        throwsFormatException,
      );
    });

    test('picks the most recent GOES X-ray flare and classifies level', () {
      final SolarFlareInfo? flare = SolarActivityParser.parseLatestFlare(
        sampleFlaresJson,
      );
      expect(flare, isNotNull);
      expect(flare!.flareClass, 'M1.7');
      expect(flare.level, SolarFlareLevel.m);
      expect(flare.peakTimeUtc, DateTime.utc(2026, 12, 14, 6, 45));

      expect(SolarActivityParser.parseLatestFlare('[]'), isNull);
      expect(SolarFlareLevel.fromClassString('X2.3'), SolarFlareLevel.x);
      expect(SolarFlareLevel.fromClassString('A5.0'), SolarFlareLevel.a);
      expect(SolarFlareLevel.fromClassString(''), SolarFlareLevel.none);
    });
  });

  group('SolarActivityService caching & offline degradation', () {
    test('fetches live data, caches within TTL, and degrades offline to stale cache', () async {
      DateTime now = DateTime.utc(2026, 12, 14, 8);
      int calls = 0;
      bool offline = false;
      String? seenUserAgent;

      final MemorySolarActivityCacheStore cache =
          MemorySolarActivityCacheStore();
      final SolarActivityService service = SolarActivityService(
        clock: () => now,
        cacheStore: cache,
        get: (Uri uri, Map<String, String> headers) async {
          calls++;
          seenUserAgent = headers[HttpHeaders.userAgentHeader];
          if (offline) {
            throw const SocketException('no network');
          }
          if (uri.path.contains('solar_regions')) {
            return (status: 200, body: sampleRegionsJson);
          }
          return (status: 200, body: sampleFlaresJson);
        },
      );

      // 1. Live fetch populates cache.
      final SolarActivityResult live = await service.fetch();
      expect(live.source, SolarDataSource.live);
      expect(live.hasData, isTrue);
      expect(live.isStale, isFalse);
      expect(live.isPartial, isFalse);
      expect(live.snapshot!.sunspotNumber, 42);
      expect(live.snapshot!.latestFlare?.flareClass, 'M1.7');
      expect(seenUserAgent, contains('StarNote'));
      expect(calls, 2);
      expect(cache.saves, 1);

      // 2. Within TTL → serves from cache without HTTP calls.
      now = now.add(const Duration(minutes: 10));
      final SolarActivityResult cached = await service.fetch();
      expect(cached.source, SolarDataSource.cache);
      expect(cached.hasData, isTrue);
      expect(calls, 2);

      // 3. After TTL + offline → degrades to staleCache with offline error.
      now = now.add(const Duration(minutes: 45));
      offline = true;
      final SolarActivityResult stale = await service.fetch();
      expect(stale.source, SolarDataSource.staleCache);
      expect(stale.isStale, isTrue);
      expect(stale.hasData, isTrue);
      expect(stale.error, SolarServiceError.offline);
      expect(stale.snapshot!.sunspotNumber, 42);
    });

    test('returns unavailable when offline with no prior cache', () async {
      final SolarActivityService service = SolarActivityService(
        get: (Uri uri, Map<String, String> headers) async {
          throw TimeoutException('timed out');
        },
      );

      final SolarActivityResult res = await service.fetch();
      expect(res.source, SolarDataSource.unavailable);
      expect(res.hasData, isFalse);
      expect(res.error, SolarServiceError.offline);
    });

    test(
      'handles partial NOAA failure (regions ok, flares HTTP 503)',
      () async {
        final SolarActivityService service = SolarActivityService(
          get: (Uri uri, Map<String, String> headers) async {
            if (uri.path.contains('solar_regions')) {
              return (status: 200, body: sampleRegionsJson);
            }
            return (status: 503, body: 'unavailable');
          },
        );

        final SolarActivityResult res = await service.fetch();
        expect(res.source, SolarDataSource.live);
        expect(res.isPartial, isTrue);
        expect(res.error, SolarServiceError.serviceError);
        expect(res.snapshot!.sunspotNumber, 42);
        expect(res.snapshot!.latestFlare, isNull);
      },
    );

    test(
      'FileSolarActivityCacheStore round-trips and ignores corrupt cache',
      () async {
        final Directory tmp = await Directory.systemTemp.createTemp(
          'star_note_solar_cache_',
        );
        addTearDown(() => tmp.delete(recursive: true));

        final FileSolarActivityCacheStore store = FileSolarActivityCacheStore(
          tmp,
        );
        expect(await store.load(), isNull);

        final SolarActivitySnapshot snap = SolarActivitySnapshot(
          fetchedAtUtc: DateTime.utc(2026, 12, 14, 8),
          observedDateUtc: DateTime.utc(2026, 12, 14),
          sunspotNumber: 42,
          totalSpotCount: 22,
          activeRegions: const <SolarActiveRegion>[
            SolarActiveRegion(
              regionNumber: 3912,
              location: 'N12E24',
              area: 450,
              spotCount: 18,
            ),
          ],
          latestFlare: SolarFlareInfo(
            flareClass: 'M1.7',
            level: SolarFlareLevel.m,
            peakTimeUtc: DateTime.utc(2026, 12, 14, 6, 45),
          ),
        );
        await store.save(snap);
        final SolarActivitySnapshot? loaded = await store.load();
        expect(loaded, isNotNull);
        expect(loaded!.sunspotNumber, 42);
        expect(loaded.activeRegions.single.regionNumber, 3912);
        expect(loaded.latestFlare?.flareClass, 'M1.7');

        await store.file.writeAsString('not valid json');
        expect(await store.load(), isNull);
      },
    );
  });

  group('SolarImageryCatalog & SolarImageryService', () {
    final Uint8List fakeJpeg = Uint8List.fromList(<int>[
      0xFF,
      0xD8,
      0xFF,
      0xE0,
      0x00,
      0x10,
    ]);

    test('prioritizes imagery matching configured solar filters', () {
      final List<SolarImagerySource> haFirst =
          SolarImageryCatalog.prioritizedForFilters(const <ObservingFilter>{
            ObservingFilter.solarHAlpha,
          });
      expect(haFirst.first.matchingFilter, ObservingFilter.solarHAlpha);
      for (final SolarImagerySource s in SolarImageryCatalog.all) {
        expect(s.imageUri.scheme, 'https');
      }
    });

    test(
      'caches valid JPEG to disk and degrades offline to stale cache',
      () async {
        final Directory tmp = await Directory.systemTemp.createTemp(
          'star_note_solar_img_',
        );
        addTearDown(() => tmp.delete(recursive: true));

        DateTime now = DateTime.utc(2026, 12, 14, 9);
        bool offline = false;
        int calls = 0;

        final SolarImageryService service = SolarImageryService(
          clock: () => now,
          cacheStore: FileSolarImageCacheStore(tmp),
          getBytes: (Uri uri, Map<String, String> headers) async {
            calls++;
            if (offline) {
              throw const SocketException('offline');
            }
            return (status: 200, bytes: fakeJpeg);
          },
        );

        final SolarImageResult live = await service.fetchImage(
          SolarImageryCatalog.sdoHmiContinuum,
        );
        expect(live.source, SolarDataSource.live);
        expect(live.hasImage, isTrue);
        expect(calls, 1);

        // Fresh cache hit.
        now = now.add(const Duration(minutes: 5));
        final SolarImageResult cached = await service.fetchImage(
          SolarImageryCatalog.sdoHmiContinuum,
        );
        expect(cached.source, SolarDataSource.cache);
        expect(cached.bytes, fakeJpeg);
        expect(calls, 1);

        // Expired + offline → stale cache.
        now = now.add(const Duration(hours: 2));
        offline = true;
        final SolarImageResult stale = await service.fetchImage(
          SolarImageryCatalog.sdoHmiContinuum,
        );
        expect(stale.source, SolarDataSource.staleCache);
        expect(stale.isStale, isTrue);
        expect(stale.bytes, fakeJpeg);
        expect(stale.error, SolarServiceError.offline);
      },
    );

    test('rejects HTML error page disguised as HTTP 200', () async {
      final SolarImageryService service = SolarImageryService(
        getBytes: (Uri uri, Map<String, String> headers) async => (
          status: 200,
          bytes: Uint8List.fromList(utf8.encode('<html>not an image</html>')),
        ),
      );

      final SolarImageResult res = await service.fetchImage(
        SolarImageryCatalog.gongHAlpha,
      );
      expect(res.source, SolarDataSource.unavailable);
      expect(res.hasImage, isFalse);
      expect(res.error, SolarServiceError.badResponse);
    });
  });

  // Ensure HttpReply typedef import stays exercised.
  test('HttpReply record type matches expected shape', () {
    const HttpReply reply = (status: 200, body: '[]');
    expect(reply.status, 200);
  });
}
