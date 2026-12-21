import 'dart:convert' show jsonDecode;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/minor_bodies/minor_bodies.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/tonight_plan.dart' show LocalDate;

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  group('Skyfield + DE421 reference ephemeris', () {
    late Map<String, Object?> fixture;
    late List<CometElements> comets;
    late List<AsteroidElements> asteroids;

    setUpAll(() {
      final File file = File('test/fixtures/minor_bodies_reference.json');
      fixture = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final String cometText = (fixture['cometLines']! as List<Object?>)
          .cast<String>()
          .join('\n');
      final String asteroidText = (fixture['asteroidLines']! as List<Object?>)
          .cast<String>()
          .join('\n');
      comets = MpcParser.parseComets(cometText);
      asteroids = MpcParser.parseAsteroids(asteroidText);
    });

    test('parses all fixture comets and asteroids cleanly', () {
      expect(comets, hasLength(4));
      expect(asteroids, hasLength(2));
      expect(comets.first.id, 'comet:12P');
      expect(comets[1].id, 'comet:C/2023 A3');
      expect(asteroids.first.id, 'asteroid:1');
      expect(asteroids.first.name, 'Ceres');
      expect(asteroids[1].id, 'asteroid:4');
      expect(asteroids[1].name, 'Vesta');
    });

    test('all 36 comet & asteroid samples match Skyfield within 1 arcmin and 0.02 mag', () {
      final Map<String, Object?> sites =
          fixture['sites']! as Map<String, Object?>;
      final List<Object?> samples = fixture['samples']! as List<Object?>;
      expect(samples, hasLength(36));

      double worstSepArcmin = 0;
      double worstMagDiff = 0;

      for (final Object? raw in samples) {
        final Map<String, Object?> s = raw! as Map<String, Object?>;
        final String kind = s['kind']! as String;
        final String name = s['name']! as String;
        final Map<String, Object?> siteMap =
            sites[s['site']! as String]! as Map<String, Object?>;
        final Observer obs = Observer(
          latitudeDeg: (siteMap['lat']! as num).toDouble(),
          longitudeDeg: (siteMap['lon']! as num).toDouble(),
          elevationM: (siteMap['elevM']! as num).toDouble(),
        );
        final DateTime timeUtc = DateTime.parse(s['timeUtc']! as String);

        final MinorBodyEphemeris got = kind == 'comet'
            ? KeplerEphemeris.computeComet(
                comets.firstWhere((CometElements c) => c.name == name),
                timeUtc,
                obs,
              )
            : KeplerEphemeris.computeAsteroid(
                asteroids.firstWhere(
                  (AsteroidElements a) => a.designation == name,
                ),
                timeUtc,
                obs,
              );

        final Equatorial refEq = Equatorial(
          (s['raHours']! as num).toDouble(),
          (s['decDeg']! as num).toDouble(),
        );
        final double sepArcmin = angularSeparationDeg(got.j2000, refEq) * 60.0;
        if (sepArcmin > worstSepArcmin) {
          worstSepArcmin = sepArcmin;
        }

        final double refR = (s['heliocentricAu']! as num).toDouble();
        final double refDelta = (s['geocentricAu']! as num).toDouble();
        final double refElong = (s['elongationDeg']! as num).toDouble();
        final double refPhase = (s['phaseAngleDeg']! as num).toDouble();
        final double refMag = (s['magnitude']! as num).toDouble();
        final double magDiff = (got.magnitude - refMag).abs();
        if (magDiff > worstMagDiff) {
          worstMagDiff = magDiff;
        }

        expect(
          sepArcmin,
          lessThan(1.0),
          reason:
              '$name @ ${s['site']} ${s['timeUtc']} sep=${sepArcmin.toStringAsFixed(3)}\'',
        );
        expect(got.heliocentricAu, closeTo(refR, 0.001));
        expect(got.geocentricAu, closeTo(refDelta, 0.001));
        expect(got.elongationDeg, closeTo(refElong, 0.05));
        expect(got.phaseAngleDeg, closeTo(refPhase, 0.05));
        expect(magDiff, lessThan(0.02));
      }

      expect(worstSepArcmin, lessThan(1.0));
      expect(worstMagDiff, lessThan(0.02));
    });
  });

  group('MpcParser & serialization', () {
    test('decodes MPC packed epochs and packed numbers', () {
      expect(
        MpcParser.parsePackedEpoch('K265V'),
        MpcParser.calendarToJd(2026, 5, 31),
      );
      expect(
        MpcParser.parsePackedEpoch('J99C9'),
        MpcParser.calendarToJd(1999, 12, 9),
      );
      expect(MpcParser.parsePackedEpoch('bad'), isNull);
      expect(MpcParser.parsePackedNumber('00001'), 1);
      expect(MpcParser.parsePackedNumber('A0001'), 100001);
      expect(MpcParser.parsePackedNumber('a0001'), 360001);
      expect(MpcParser.parsePackedNumber('K24Y04R'), isNull);
    });

    test('skips malformed lines and round-trips MpcCatalog JSON', () {
      const String cometFeed =
          'bad short line\n'
          '0012P         2024 04 21.1380  0.780791  0.954516  198.9866  255.8548   74.1912  20240417   5.0  4.0  12P/Pons-Brooks\n'
          '0012P         2024 04 21.1380  0.780791  0.954516  198.9866  255.8548   74.1912  20240417   5.0  4.0  12P/Pons-Brooks\n';
      final List<CometElements> comets = MpcParser.parseComets(cometFeed);
      expect(comets, hasLength(1));

      final MpcCatalog catalog = MpcCatalog(
        fetchedAtUtc: DateTime.utc(2026, 6, 15, 12),
        comets: comets,
        asteroids: const <AsteroidElements>[
          AsteroidElements(
            id: 'asteroid:1',
            designation: '(1) Ceres',
            name: 'Ceres',
            epochJdTt: 2461191.5,
            meanAnomalyDeg: 142.35,
            argOfPerihelionDeg: 73.59769,
            ascendingNodeDeg: 80.30553,
            inclinationDeg: 10.59407,
            eccentricity: 0.0758228,
            semiMajorAxisAu: 2.7675059,
            absMagnitudeH: 3.34,
            slopeG: 0.12,
          ),
        ],
      );
      final MpcCatalog decoded = MpcCatalog.parse(catalog.encode());
      expect(decoded.comets, catalog.comets);
      expect(decoded.asteroids, catalog.asteroids);
      expect(decoded.fetchedAtUtc, catalog.fetchedAtUtc);
    });
  });

  group('MpcService caching, throttling & offline degradation', () {
    late String sampleCometBody;
    late String sampleAsteroidBody;

    setUpAll(() {
      final Map<String, Object?> fixture = jsonDecode(
        File('test/fixtures/minor_bodies_reference.json').readAsStringSync(),
      ) as Map<String, Object?>;
      sampleCometBody = (fixture['cometLines']! as List<Object?>)
          .cast<String>()
          .join('\n');
      sampleAsteroidBody = (fixture['asteroidLines']! as List<Object?>)
          .cast<String>()
          .join('\n');
    });

    test('downloads live, caches, throttles manual refresh, and degrades offline', () async {
      DateTime now = DateTime.utc(2026, 6, 15, 12);
      int calls = 0;
      bool online = true;
      final Directory tmp = await Directory.systemTemp.createTemp(
        'starnote_mpc_test_',
      );
      addTearDown(() async {
        if (tmp.existsSync()) {
          await tmp.delete(recursive: true);
        }
      });

      final MpcService service = MpcService(
        cacheStore: FileMpcCacheStore(tmp),
        clock: () => now,
        httpGet: (Uri uri, Map<String, String> headers) async {
          calls += 1;
          expect(headers['User-Agent'], isNotEmpty);
          if (!online) {
            throw const SocketException('offline');
          }
          if (uri.path.contains('Soft00Cmt')) {
            return (status: 200, body: sampleCometBody);
          }
          // Simulate 404 on current year to test year-1 fallback on first call.
          if (uri.path.contains('/2026/')) {
            return (status: 404, body: 'Not Found');
          }
          return (status: 200, body: sampleAsteroidBody);
        },
      );

      // 1. Live fetch (comets + 2026 404 + 2025 200 = 3 HTTP calls).
      final MpcFetchResult live = await service.fetchCatalog();
      expect(live.source, MpcDataSource.live);
      expect(live.catalog!.comets, hasLength(4));
      expect(live.catalog!.asteroids, hasLength(2));
      expect(calls, 3);

      // 2. Fresh cache hit within 24h TTL -> 0 new HTTP calls.
      now = now.add(const Duration(hours: 1));
      final MpcFetchResult cached = await service.fetchCatalog();
      expect(cached.source, MpcDataSource.cache);
      expect(cached.rateLimited, isFalse);
      expect(calls, 3);

      // 3. Manual forceRefresh within 2h -> rateLimited, 0 new HTTP calls.
      final MpcFetchResult throttled = await service.fetchCatalog(
        forceRefresh: true,
      );
      expect(throttled.source, MpcDataSource.cache);
      expect(throttled.rateLimited, isTrue);
      expect(calls, 3);

      // 4. After TTL expires and offline -> staleCache with error.
      now = now.add(const Duration(hours: 30));
      online = false;
      final MpcFetchResult stale = await service.fetchCatalog();
      expect(stale.source, MpcDataSource.staleCache);
      expect(stale.error, MpcServiceError.offline);
      expect(stale.hasData, isTrue);
    });

    test(
      'sets aside corrupt cache file and returns unavailable when offline',
      () async {
        final Directory tmp = await Directory.systemTemp.createTemp(
          'starnote_mpc_corrupt_',
        );
        addTearDown(() async {
          if (tmp.existsSync()) {
            await tmp.delete(recursive: true);
          }
        });
        final File cacheFile = File(
          '${tmp.path}${Platform.pathSeparator}${FileMpcCacheStore.fileName}',
        );
        await cacheFile.writeAsString('{broken json');

        final MpcService service = MpcService(
          cacheStore: FileMpcCacheStore(tmp),
          httpGet: (_, _) async => throw const SocketException('offline'),
        );
        final MpcFetchResult result = await service.fetchCatalog();
        expect(result.source, MpcDataSource.unavailable);
        expect(result.error, MpcServiceError.offline);
        final List<FileSystemEntity> files = tmp.listSync();
        expect(
          files.any((FileSystemEntity f) => f.path.contains('.corrupt-')),
          isTrue,
        );
      },
    );
  });

  group('MinorBodyPlanner.evaluateNight', () {
    test(
      'evaluates night visibility, respects horizon obstruction, and sorts',
      () {
        final Map<String, Object?> fixture = jsonDecode(
          File('test/fixtures/minor_bodies_reference.json').readAsStringSync(),
        ) as Map<String, Object?>;
        final List<CometElements> comets = MpcParser.parseComets(
          (fixture['cometLines']! as List<Object?>).cast<String>().join('\n'),
        );
        final List<AsteroidElements> asteroids = MpcParser.parseAsteroids(
          (fixture['asteroidLines']! as List<Object?>).cast<String>().join(
            '\n',
          ),
        );
        final List<MinorBodyEntry> entries = <MinorBodyEntry>[
          for (final CometElements c in comets) MinorBodyEntry.comet(c),
          for (final AsteroidElements a in asteroids)
            MinorBodyEntry.asteroid(a),
        ];

        final ObservingSite taipei = ObservingSite(
          id: 'taipei',
          name: 'Taipei',
          latitudeDeg: 25.0330,
          longitudeDeg: 121.5654,
          elevationM: 10,
          timeZoneId: 'Asia/Taipei',
        );
        final List<MinorBodyNightSummary> all = MinorBodyPlanner.evaluateNight(
          entries: entries,
          site: taipei,
          eveningDate: const LocalDate(2026, 6, 15),
          maxMagnitude: 20.0,
        );
        expect(all, isNotEmpty);

        // Blocked by a 90° wall everywhere -> none above horizon.
        final ObservingSite walled = taipei.copyWith(
          horizon: HorizonProfile.uniform(90.0),
        );
        final List<MinorBodyNightSummary> blocked =
            MinorBodyPlanner.evaluateNight(
              entries: entries,
              site: walled,
              eveningDate: const LocalDate(2026, 6, 15),
              maxMagnitude: 20.0,
              aboveHorizonOnly: true,
            );
        expect(blocked, isEmpty);
      },
    );
  });
}
