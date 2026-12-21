import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/satellites/satellites.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/place_search.dart' show HttpReply;

const String _issL1 =
    '1 25544U 98067A   26165.50000000  .00016717  00000+0  29980-3 0  9995';
const String _issL2 =
    '2 25544  51.6416 247.4627 0006703 130.5360 325.0288 15.50120000456789';

const String _cssL1 =
    '1 48274U 21035A   26165.50000000  .00021500  00000+0  24800-3 0  9993';
const String _cssL2 =
    '2 48274  41.4730 112.3450 0005120  85.1200 274.9800 15.61200000291234';

const String _hstL1 =
    '1 20580U 90037B   26165.50000000  .00001820  00000+0  85200-4 0  9992';
const String _hstL2 =
    '2 20580  28.4690  45.1200 0002850 210.4500 149.6100 15.13450000789011';

// Deep-space GEO satellite (mean motion ~ 1.0027 rev/day, period ~ 1436 min).
const String _geoL1 =
    '1 41866U 16071A   26165.50000000 -.00000100  00000+0  00000+0 0  9992';
const String _geoL2 =
    '2 41866   0.0450 270.0000 0001200 180.0000  90.0000  1.00271000035001';

String _fixChecksum(String line) {
  final String body = line.substring(0, 68);
  int sum = 0;
  for (int i = 0; i < 68; i++) {
    final int code = body.codeUnitAt(i);
    if (code >= 48 && code <= 57) {
      sum += code - 48;
    } else if (code == 45) {
      sum += 1;
    }
  }
  return '$body${sum % 10}';
}

void main() {
  final String issL1 = _fixChecksum(_issL1);
  final String issL2 = _fixChecksum(_issL2);
  final String cssL1 = _fixChecksum(_cssL1);
  final String cssL2 = _fixChecksum(_cssL2);
  final String hstL1 = _fixChecksum(_hstL1);
  final String hstL2 = _fixChecksum(_hstL2);
  final String geoL1 = _fixChecksum(_geoL1);
  final String geoL2 = _fixChecksum(_geoL2);

  group('TleParser', () {
    test('parses 3LE catalog, verifies checksums, skips malformed entries', () {
      final String text =
          '''
ISS (ZARYA)
$issL1
$issL2
BAD ENTRY
1 99999U 00000A   26165.50000000  .00000000  00000+0  00000+0 0  9999
2 99999  51.0000 100.0000 0001000  90.0000 270.0000 15.00000000000009
0 HST
$hstL1
$hstL2
''';
      final List<Tle> list = TleParser.parseCatalog(text);
      expect(list.length, 2);
      expect(list[0].name, 'ISS (ZARYA)');
      expect(list[0].noradId, 25544);
      expect(list[0].epochYear, 2026);
      expect(list[0].bstar, closeTo(0.29980e-3, 1e-12));
      expect(list[0].isNearEarth, isTrue);
      expect(list[1].name, 'HST');
      expect(list[1].noradId, 20580);
    });

    test('rejects NORAD ID mismatch and checksum error', () {
      expect(() => TleParser.parse(issL1, hstL2), throwsFormatException);
      final String badChk =
          '${issL1.substring(0, 68)}${(int.parse(issL1[68]) + 1) % 10}';
      expect(() => TleParser.parse(badChk, issL2), throwsFormatException);
    });

    test('parses implied-decimal exponent fields (positive & negative)', () {
      expect(
        TleParser.parseExponentField(' 29980-3'),
        closeTo(0.29980e-3, 1e-12),
      );
      expect(
        TleParser.parseExponentField('-11606-4'),
        closeTo(-0.11606e-4, 1e-12),
      );
      expect(TleParser.parseExponentField(' 00000+0'), 0.0);
    });

    test('JSON round-trip preserves TLE fields', () {
      final Tle orig = TleParser.parse(issL1, issL2, name: 'ISS (ZARYA)');
      final Tle decoded = Tle.fromJson(orig.toJson());
      expect(decoded.name, orig.name);
      expect(decoded.noradId, orig.noradId);
      expect(decoded.epochUtc, orig.epochUtc);
      expect(decoded.meanMotionRevPerDay, orig.meanMotionRevPerDay);
    });
  });

  group('Sgp4Propagator edge cases', () {
    test('reports deepSpaceUnsupported for GEO satellite', () {
      final Tle geo = TleParser.parse(geoL1, geoL2, name: 'GOES 16');
      expect(geo.isNearEarth, isFalse);
      final Sgp4Propagator prop = Sgp4Propagator.fromTle(geo);
      expect(prop.initError, Sgp4Error.deepSpaceUnsupported);
      expect(prop.propagateTsince(0).error, Sgp4Error.deepSpaceUnsupported);
    });
  });

  group('SatellitePassPredictor & visual magnitude', () {
    const Observer taipei = Observer(
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 10,
    );

    test(
      'visibleOnly filters to sunlit twilight/night passes with magnitude',
      () {
        final Tle iss = TleParser.parse(issL1, issL2, name: 'ISS (ZARYA)');
        final DateTime start = DateTime.utc(2026, 6, 14, 12);
        final List<SatellitePass> all = SatellitePassPredictor.predictPasses(
          iss,
          taipei,
          start,
          horizon: const Duration(days: 5),
          visibleOnly: false,
        );
        final List<SatellitePass> vis = SatellitePassPredictor.predictPasses(
          iss,
          taipei,
          start,
          horizon: const Duration(days: 5),
        );

        expect(all.length, greaterThan(vis.length));
        for (final SatellitePass p in vis) {
          expect(p.isVisible, isTrue);
          expect(p.visibleStartUtc, isNotNull);
          expect(p.visibleEndUtc, isNotNull);
          expect(p.peakMagnitude, isNotNull);
          // At least one sample must be simultaneously sunlit and dark enough.
          final bool hasObservableSample = p.samples.any(
            (SatellitePassSample s) =>
                s.sunlit &&
                SatelliteCoords.sunElevationDeg(taipei, s.timeUtc) <= -6.0,
          );
          expect(hasObservableSample, isTrue);
          // ISS visible pass magnitude should be reasonably bright (-5 to +2).
          expect(p.peakMagnitude!, inInclusiveRange(-5.5, 2.5));
          expect(p.samples.length, greaterThan(5));
        }
      },
    );

    test('horizonProfile excludes visible pass when sunlit segment is obstructed and peak is in shadow', () {
      final DateTime start = DateTime.utc(2026, 6, 14, 12);

      // Find a partially sunlit night pass across ISS/CSS/HST whose sunlit
      // samples are strictly below the shadowed peak elevation.
      final List<Tle> candidates = <Tle>[
        TleParser.parse(issL1, issL2, name: 'ISS (ZARYA)'),
        TleParser.parse(cssL1, cssL2, name: 'CSS (TIANHE)'),
        TleParser.parse(hstL1, hstL2, name: 'HST'),
      ];
      Tle? targetTle;
      SatellitePass? target;
      double maxSunlitElev = -90.0;
      for (final Tle tle in candidates) {
        final List<SatellitePass> all = SatellitePassPredictor.predictPasses(
          tle,
          taipei,
          start,
          horizon: const Duration(days: 15),
          visibleOnly: false,
        );
        for (final SatellitePass p in all) {
          if (p.sunElevationAtPeakDeg > -6.0) {
            continue;
          }
          final List<SatellitePassSample> sunlitSamples = p.samples
              .where((SatellitePassSample s) => s.sunlit)
              .toList();
          final List<SatellitePassSample> shadowSamples = p.samples
              .where((SatellitePassSample s) => !s.sunlit)
              .toList();
          if (sunlitSamples.isEmpty || shadowSamples.isEmpty) {
            continue;
          }
          final double topSunlit = sunlitSamples
              .map((SatellitePassSample s) => s.elevationDeg)
              .reduce((double a, double b) => a > b ? a : b);
          if (p.maxElevationDeg - topSunlit >= 2.0) {
            targetTle = tle;
            target = p;
            maxSunlitElev = topSunlit;
            break;
          }
        }
        if (target != null) {
          break;
        }
      }
      expect(target, isNotNull);

      // Place horizon mask above all sunlit samples, but below the shadowed peak.
      final double maskDeg = (maxSunlitElev + target!.maxElevationDeg) / 2.0;
      expect(maskDeg, lessThan(target.maxElevationDeg));
      final HorizonProfile mask = HorizonProfile.uniform(maskDeg);

      final DateTime winStart = target.riseTimeUtc.subtract(
        const Duration(minutes: 5),
      );
      const Duration winDur = Duration(minutes: 30);

      final List<SatellitePass> visibleWithMask =
          SatellitePassPredictor.predictPasses(
            targetTle!,
            taipei,
            winStart,
            horizon: winDur,
            horizonProfile: mask,
          );
      expect(visibleWithMask, isEmpty);

      // With visibleOnly: false, peak is above the mask so pass is still
      // reported, but marked not visible and sunlit samples flagged obstructed.
      final List<SatellitePass> allWithMask =
          SatellitePassPredictor.predictPasses(
            targetTle,
            taipei,
            winStart,
            horizon: winDur,
            visibleOnly: false,
            horizonProfile: mask,
          );
      expect(allWithMask.length, 1);
      expect(allWithMask.single.isVisible, isFalse);
      expect(allWithMask.single.visibleStartUtc, isNull);
      expect(allWithMask.single.peakMagnitude, isNull);
      expect(
        allWithMask.single.samples
            .where((SatellitePassSample s) => s.sunlit)
            .every((SatellitePassSample s) => s.obstructed),
        isTrue,
      );
    });

    test('includes twilight-straddling pass when post-peak sunlit samples cross darkness threshold', () {
      final DateTime start = DateTime.utc(2026, 6, 14, 10);
      final List<Tle> candidates = <Tle>[
        TleParser.parse(issL1, issL2, name: 'ISS (ZARYA)'),
        TleParser.parse(cssL1, cssL2, name: 'CSS (TIANHE)'),
        TleParser.parse(hstL1, hstL2, name: 'HST'),
      ];

      // Find a pass across ISS/CSS/HST where the Sun is setting during the
      // pass (end darker than peak) and post-peak samples are sunlit.
      Tle? targetTle;
      SatellitePass? target;
      double peakSunAlt = 0;
      double endSunAlt = 0;
      for (final Tle tle in candidates) {
        final List<SatellitePass> all = SatellitePassPredictor.predictPasses(
          tle,
          taipei,
          start,
          horizon: const Duration(days: 15),
          visibleOnly: false,
        );
        for (final SatellitePass p in all) {
          final List<SatellitePassSample> postPeakSunlit = p.samples
              .where(
                (SatellitePassSample s) =>
                    s.sunlit && s.timeUtc.isAfter(p.maxTimeUtc),
              )
              .toList();
          if (postPeakSunlit.length < 3) {
            continue;
          }
          final double sunAtPeak = SatelliteCoords.sunElevationDeg(
            taipei,
            p.maxTimeUtc,
          );
          final double sunAtLast = SatelliteCoords.sunElevationDeg(
            taipei,
            postPeakSunlit.last.timeUtc,
          );
          if (sunAtPeak - sunAtLast >= 0.05) {
            targetTle = tle;
            target = p;
            peakSunAlt = sunAtPeak;
            endSunAlt = sunAtLast;
            break;
          }
        }
        if (target != null) {
          break;
        }
      }
      expect(target, isNotNull);

      // Set threshold between peak Sun altitude and post-peak Sun altitude
      // (analogous to peak at -5.5 deg and second half below -6.0 deg).
      final double threshold = (peakSunAlt + endSunAlt) / 2.0;
      final DateTime winStart = target!.riseTimeUtc.subtract(
        const Duration(minutes: 5),
      );
      final List<SatellitePass> vis = SatellitePassPredictor.predictPasses(
        targetTle!,
        taipei,
        winStart,
        horizon: const Duration(minutes: 30),
        maxSunElevationDeg: threshold,
      );
      expect(vis.length, 1);
      expect(vis.single.isVisible, isTrue);
      expect(vis.single.sunElevationAtPeakDeg, greaterThan(threshold));
      expect(vis.single.visibleStartUtc, isNotNull);
      expect(
        vis.single.visibleStartUtc!.isAfter(vis.single.maxTimeUtc),
        isTrue,
      );
    });

    test(
      'horizonProfile excludes passes completely below local horizon mask',
      () {
        final Tle iss = TleParser.parse(issL1, issL2, name: 'ISS (ZARYA)');
        final DateTime start = DateTime.utc(2026, 6, 14, 12);
        final HorizonProfile highMask = HorizonProfile.uniform(85.0);
        final List<SatellitePass> masked = SatellitePassPredictor.predictPasses(
          iss,
          taipei,
          start,
          horizon: const Duration(days: 2),
          visibleOnly: false,
          horizonProfile: highMask,
        );
        final List<SatellitePass> clear = SatellitePassPredictor.predictPasses(
          iss,
          taipei,
          start,
          horizon: const Duration(days: 2),
          visibleOnly: false,
        );
        expect(clear.length, greaterThan(0));
        expect(masked.length, lessThan(clear.length));
      },
    );
  });

  group('CelesTrakService & FileTleCacheStore', () {
    test('downloads, merges groups, respects 6h TTL and 2h refresh guard', () async {
      int httpCalls = 0;
      DateTime now = DateTime.utc(2026, 6, 15);

      Future<HttpReply> fakeGet(Uri uri, Map<String, String> headers) async {
        httpCalls += 1;
        expect(headers['User-Agent'], isNotEmpty);
        final String? group = uri.queryParameters['GROUP'];
        if (group == 'stations') {
          return (
            status: 200,
            body: 'ISS (ZARYA)\n$issL1\n$issL2\nCSS (TIANHE)\n$cssL1\n$cssL2\n',
          );
        }
        return (
          status: 200,
          body:
              'ISS (ZARYA)\n$issL1\n$issL2\nHST\n$hstL1\n$hstL2\nGOES\n$geoL1\n$geoL2\n',
        );
      }

      final MemoryTleCacheStore cache = MemoryTleCacheStore();
      final CelesTrakService service = CelesTrakService(
        get: fakeGet,
        cacheStore: cache,
        clock: () => now,
      );

      // First fetch hits network for both groups (stations + visual).
      final TleFetchResult r1 = await service.fetchCatalog();
      expect(r1.source, TleDataSource.live);
      expect(httpCalls, 2);
      expect(cache.saves, 1);
      // GEO satellite filtered out; ISS deduplicated; stations ordered first.
      expect(r1.catalog!.satellites.map((Tle t) => t.noradId).toList(), <int>[
        25544,
        48274,
        20580,
      ]);

      // Within 6h TTL -> cache hit, no HTTP.
      now = now.add(const Duration(hours: 1));
      final TleFetchResult r2 = await service.fetchCatalog();
      expect(r2.source, TleDataSource.cache);
      expect(r2.rateLimited, isFalse);
      expect(httpCalls, 2);

      // Manual forceRefresh within 2h -> rateLimited, no HTTP.
      final TleFetchResult r3 = await service.fetchCatalog(forceRefresh: true);
      expect(r3.source, TleDataSource.cache);
      expect(r3.rateLimited, isTrue);
      expect(httpCalls, 2);

      // Manual forceRefresh after 2h -> live fetch allowed.
      now = now.add(const Duration(hours: 2));
      final TleFetchResult r4 = await service.fetchCatalog(forceRefresh: true);
      expect(r4.source, TleDataSource.live);
      expect(httpCalls, 4);
    });

    test(
      'falls back to stale cache when offline, unavailable when empty',
      () async {
        Future<HttpReply> offlineGet(Uri uri, Map<String, String> headers) =>
            Future<HttpReply>.error(const SocketException('offline'));

        // No cache -> unavailable.
        final CelesTrakService emptySvc = CelesTrakService(
          get: offlineGet,
          cacheStore: MemoryTleCacheStore(),
          clock: () => DateTime.utc(2026, 6, 20),
        );
        final TleFetchResult emptyRes = await emptySvc.fetchCatalog();
        expect(emptyRes.source, TleDataSource.unavailable);
        expect(emptyRes.error, TleServiceError.offline);
        expect(emptyRes.hasData, isFalse);

        // Existing old cache -> staleCache fallback.
        final TleCatalog old = TleCatalog(
          fetchedAtUtc: DateTime.utc(2026, 6, 15),
          satellites: <Tle>[TleParser.parse(issL1, issL2, name: 'ISS (ZARYA)')],
        );
        final CelesTrakService staleSvc = CelesTrakService(
          get: offlineGet,
          cacheStore: MemoryTleCacheStore(old),
          clock: () => DateTime.utc(2026, 6, 20),
        );
        final TleFetchResult staleRes = await staleSvc.fetchCatalog();
        expect(staleRes.source, TleDataSource.staleCache);
        expect(staleRes.error, TleServiceError.offline);
        expect(staleRes.hasData, isTrue);
        expect(staleRes.catalog!.satellites.single.noradId, 25544);
      },
    );

    test(
      'FileTleCacheStore writes atomically and handles corrupt file',
      () async {
        final Directory tmp = await Directory.systemTemp.createTemp('sn_tle_');
        try {
          final FileTleCacheStore store = FileTleCacheStore(tmp);
          expect(await store.load(), isNull);

          final TleCatalog cat = TleCatalog(
            fetchedAtUtc: DateTime.utc(2026, 6, 15, 12),
            satellites: <Tle>[
              TleParser.parse(issL1, issL2, name: 'ISS (ZARYA)'),
            ],
          );
          await store.save(cat);
          final TleCatalog? loaded = await store.load();
          expect(loaded, isNotNull);
          expect(loaded!.satellites.single.noradId, 25544);
          expect(loaded.fetchedAtUtc, cat.fetchedAtUtc);

          // Corrupt file returns null instead of throwing.
          await store.file.writeAsString('{broken json');
          expect(await store.load(), isNull);
        } finally {
          await tmp.delete(recursive: true);
        }
      },
    );
  });
}
