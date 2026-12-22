import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/data/sky_glow_atlas.dart';
import 'package:star_note/core/events/minor_bodies/minor_bodies.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/weather/weather.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final ObservingSite taipei = ObservingSite(
    id: 'taipei',
    name: 'Taipei',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
    timeZoneId: 'Asia/Taipei',
  );

  final ObservingSite hehuanshan = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );

  final ObservingSite tromso = ObservingSite(
    id: 'tromso',
    name: 'Tromsø',
    latitudeDeg: 69.649,
    longitudeDeg: 18.956,
    elevationM: 10,
    timeZoneId: 'Europe/Berlin',
  );

  group('LocalDate', () {
    test('before 06:00 local time stays on previous evening', () {
      // 2026-12-14 19:00 UTC = 2026-12-15 03:00 Asia/Taipei -> evening 12-14.
      final LocalDate d = LocalDate.forObservingInstant(
        DateTime.utc(2026, 12, 14, 19),
        'Asia/Taipei',
      );
      expect(d, const LocalDate(2026, 12, 14));
    });

    test('after 06:00 local time uses current calendar date', () {
      // 2026-12-15 04:00 UTC = 2026-12-15 12:00 Asia/Taipei -> evening 12-15.
      final LocalDate d = LocalDate.forObservingInstant(
        DateTime.utc(2026, 12, 15, 4),
        'Asia/Taipei',
      );
      expect(d, const LocalDate(2026, 12, 15));
    });

    test('addDays crosses month and year boundaries', () {
      expect(
        const LocalDate(2026, 12, 31).addDays(1),
        const LocalDate(2027, 1, 1),
      );
      expect(
        const LocalDate(2026, 1, 1).addDays(-1),
        const LocalDate(2025, 12, 31),
      );
    });
  });

  group('CompassDirection', () {
    test('maps azimuths around the full circle', () {
      expect(CompassDirection.fromAzimuth(0), CompassDirection.n);
      expect(CompassDirection.fromAzimuth(359), CompassDirection.n);
      expect(CompassDirection.fromAzimuth(45), CompassDirection.ne);
      expect(CompassDirection.fromAzimuth(90), CompassDirection.e);
      expect(CompassDirection.fromAzimuth(135), CompassDirection.se);
      expect(CompassDirection.fromAzimuth(180), CompassDirection.s);
      expect(CompassDirection.fromAzimuth(225), CompassDirection.sw);
      expect(CompassDirection.fromAzimuth(270), CompassDirection.w);
      expect(CompassDirection.fromAzimuth(315), CompassDirection.nw);
    });
  });

  group('TargetCategory.fromDsoType', () {
    test('maps OpenNGC codes to categories', () {
      expect(TargetCategory.fromDsoType('G'), TargetCategory.galaxy);
      expect(TargetCategory.fromDsoType('GGroup'), TargetCategory.galaxy);
      expect(TargetCategory.fromDsoType('OCl'), TargetCategory.cluster);
      expect(TargetCategory.fromDsoType('GCl'), TargetCategory.cluster);
      expect(TargetCategory.fromDsoType('HII'), TargetCategory.nebula);
      expect(TargetCategory.fromDsoType('PN'), TargetCategory.nebula);
      expect(TargetCategory.fromDsoType('*'), TargetCategory.star);
    });
  });

  group('CatalogCandidate.fromDso', () {
    test('preserves position angle from catalog row', () {
      const DsoRow withPa = DsoRow(
        id: 'NGC0224',
        des: 'NGC 224',
        messier: 31,
        type: 'G',
        con: 'And',
        ra: 10.6847,
        dec: 41.2687,
        vmag: 3.44,
        maj: 178.0,
        min: 63.0,
        pa: 35.0,
        zhDraft: false,
      );
      final CatalogCandidate cWithPa = CatalogCandidate.fromDso(withPa);
      expect(cWithPa.photometry?.positionAngleDeg, 35.0);

      const DsoRow withoutPa = DsoRow(
        id: 'NGC1976',
        des: 'NGC 1976',
        messier: 42,
        type: 'HII',
        con: 'Ori',
        ra: 83.8221,
        dec: -5.3911,
        vmag: 4.0,
        maj: 85.0,
        min: 60.0,
        zhDraft: false,
      );
      final CatalogCandidate cWithoutPa = CatalogCandidate.fromDso(withoutPa);
      expect(cWithoutPa.photometry?.positionAngleDeg, isNull);
    });
  });

  group('TonightPlanner with bundled catalog and skyglow atlas', () {
    late List<CatalogCandidate> candidates;
    late SkyGlowAtlas atlas;

    setUpAll(() async {
      final Uint8List dbBytes = File(CatalogDatabase.assetPath)
          .readAsBytesSync();
      final CatalogDatabase db = CatalogDatabase.fromBytes(dbBytes);
      try {
        candidates = await TonightPlanner.loadCandidates(db);
      } finally {
        await db.close();
      }
      final Uint8List skyBytes = File(SkyGlowAtlas.assetPath).readAsBytesSync();
      atlas = SkyGlowAtlas.fromBytes(skyBytes);
    });

    test('builds a complete winter plan with schedule and top picks', () {
      final SkyGlowSample sky = atlas.sample(
        hehuanshan.latitudeDeg,
        hehuanshan.longitudeDeg,
      );
      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: Instrument.telescope(apertureMm: 200),
        darkSky: sky.brightness,
        skyGlowCovered: sky.covered,
        candidates: candidates,
      );

      expect(plan.night.darkness, Darkness.astronomical);
      expect(plan.suitabilityScore, inInclusiveRange(0, 100));
      expect(plan.targets, isNotEmpty);
      expect(plan.visibleCount, greaterThan(20));
      expect(plan.schedule.entries, isNotEmpty);
      expect(plan.topRecommendations, hasLength(3));

      // M42 (Orion Nebula) should be visible in mid-December from Taiwan.
      final PlannedTarget m42 = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.designation == 'M42',
      );
      expect(m42.isVisible, isTrue);
      expect(m42.peakAltitudeDeg, greaterThan(45));
    });

    test('larger aperture sees more targets than naked eye under same sky', () {
      final SkyGlowSample sky = atlas.sample(
        taipei.latitudeDeg,
        taipei.longitudeDeg,
      );
      final TonightPlan nakedEye = TonightPlanner.build(
        site: taipei,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: sky.brightness,
        candidates: candidates,
      );
      final TonightPlan scope = TonightPlanner.build(
        site: taipei,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: Instrument.telescope(apertureMm: 200),
        darkSky: sky.brightness,
        candidates: candidates,
      );
      expect(scope.visibleCount, greaterThan(nakedEye.visibleCount));
    });

    test('query filters by category and visibility, and sorts accurately', () {
      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: Instrument.binoculars(apertureMm: 50, magnification: 10),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: candidates,
      );

      final List<PlannedTarget> visibleOnly = plan.query();
      final List<PlannedTarget> allTargets = plan.query(onlyVisible: false);
      expect(visibleOnly.every((PlannedTarget t) => t.isVisible), isTrue);
      expect(allTargets.length, greaterThanOrEqualTo(visibleOnly.length));

      final List<PlannedTarget> nebulae = plan.query(
        category: TargetCategory.nebula,
      );
      expect(nebulae, isNotEmpty);
      expect(
        nebulae.every(
          (PlannedTarget t) => t.candidate.category == TargetCategory.nebula,
        ),
        isTrue,
      );

      final List<PlannedTarget> byScore = plan.query(sort: TonightSort.score);
      for (int i = 1; i < byScore.length; i++) {
        expect(
          byScore[i].bestScore,
          lessThanOrEqualTo(byScore[i - 1].bestScore),
        );
      }

      final List<PlannedTarget> byMag = plan.query(sort: TonightSort.magnitude);
      for (int i = 1; i < byMag.length; i++) {
        expect(
          byMag[i].magnitude,
          greaterThanOrEqualTo(byMag[i - 1].magnitude),
        );
      }

      final List<PlannedTarget> byAlt = plan.query(sort: TonightSort.altitude);
      for (int i = 1; i < byAlt.length; i++) {
        expect(
          byAlt[i].peakAltitudeDeg,
          lessThanOrEqualTo(byAlt[i - 1].peakAltitudeDeg),
        );
      }

      final List<PlannedTarget> byTime = plan.query(sort: TonightSort.bestTime);
      for (int i = 1; i < byTime.length; i++) {
        expect(
          byTime[i].effectiveTime.isBefore(byTime[i - 1].effectiveTime),
          isFalse,
        );
      }

      // Schedule sort puts scheduled entries first in ascending scheduleIndex.
      final List<PlannedTarget> bySched = plan.query();
      bool sawUnscheduled = false;
      int lastIdx = -1;
      for (final PlannedTarget t in bySched) {
        if (t.isScheduled) {
          expect(sawUnscheduled, isFalse);
          expect(t.scheduleIndex!, greaterThan(lastIdx));
          lastIdx = t.scheduleIndex!;
        } else {
          sawUnscheduled = true;
        }
      }
    });

    group('night verdict', () {
      TonightPlan plan(LocalDate date, {double? cloudPct}) =>
          TonightPlanner.build(
            site: hehuanshan,
            eveningDate: date,
            instrument: const Instrument.nakedEye(),
            darkSky: SkyBrightness.fromBortle(2),
            candidates: TonightPlanner.solarSystemCandidates(),
            weatherForecast: cloudPct == null
                ? null
                : WeatherForecast(
                    latitudeDeg: hehuanshan.latitudeDeg,
                    longitudeDeg: hehuanshan.longitudeDeg,
                    fetchedAtUtc: DateTime.utc(date.year, date.month, date.day),
                    hourly: <HourlyWeather>[
                      for (int i = 0; i < 48; i++)
                        HourlyWeather(
                          timeUtc: DateTime.utc(
                            date.year,
                            date.month,
                            date.day,
                            i,
                          ),
                          cloudCoverPct: cloudPct,
                          cloudLowPct: cloudPct,
                          cloudMidPct: 0,
                          cloudHighPct: 0,
                          relativeHumidityPct: 50,
                          dewPointC: 0,
                          temperatureC: 10,
                          windSpeedKmh: 5,
                          windSpeed250hPaKmh: 35,
                        ),
                    ],
                  ),
          );

      test('a moonless night at a dark site is excellent', () {
        expect(
          plan(const LocalDate(2026, 12, 9)).suitability,
          NightSuitability.excellent,
        );
      });

      test('a bright Moon rules out excellent', () {
        final TonightPlan p = plan(const LocalDate(2026, 12, 22));
        expect(p.moon.illuminatedFraction, greaterThan(0.9));
        expect(p.suitability, NightSuitability.good);
      });

      test('the weather score is an upper limit', () {
        final TonightPlan cloudy = plan(
          const LocalDate(2026, 12, 9),
          cloudPct: 95,
        );
        expect(cloudy.suitabilityScore, cloudy.weather!.verdictScore);
        expect(cloudy.suitability, NightSuitability.poor);
        expect(
          plan(const LocalDate(2026, 12, 9), cloudPct: 0).suitability,
          NightSuitability.excellent,
        );
      });
    });

    test('handles polar day without error', () {
      final TonightPlan plan = TonightPlanner.build(
        site: tromso,
        eveningDate: const LocalDate(2026, 6, 21),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(4),
        candidates: TonightPlanner.solarSystemCandidates(),
      );
      expect(plan.night.darkness, Darkness.polarDay);
      expect(plan.suitability, NightSuitability.daylight);
      expect(plan.suitabilityScore, 0);
    });
  });

  group('Pinned comets & asteroids', () {
    test('flags pinned minor body within 20 deg of the Sun with needsSunSafetyWarning', () {
      // Circular orbit at q = 0.20 AU guarantees solar elongation <= arcsin(0.20)
      // (~11.5 deg < 20 deg) on any date.
      final double perihelionJd = MpcParser.dateTimeUtcToJdTt(
        DateTime.utc(2026, 6, 15),
      );
      final CometElements nearSunComet = CometElements(
        id: 'comet:C/2026 NEAR',
        designation: 'C/2026 NEAR',
        name: 'C/2026 NEAR (Test)',
        perihelionJdTt: perihelionJd,
        perihelionDistanceAu: 0.20,
        eccentricity: 0.0,
        argOfPerihelionDeg: 0.0,
        ascendingNodeDeg: 0.0,
        inclinationDeg: 0.0,
        absMagnitude: 4.0,
        slopeParameter: 4.0,
      );

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 6, 15),
        instrument: Instrument.binoculars(apertureMm: 50, magnification: 10),
        darkSky: SkyBrightness.fromBortle(4),
        candidates: const <CatalogCandidate>[],
        minorBodies: <MinorBodyEntry>[MinorBodyEntry.comet(nearSunComet)],
      );

      final PlannedTarget target = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == nearSunComet.id,
      );
      expect(target.candidate.solarElongationDeg, isNotNull);
      expect(
        target.candidate.solarElongationDeg!,
        lessThan(MinorBodyEphemeris.nearSunElongationDeg),
      );
      expect(target.candidate.needsSunSafetyWarning, isTrue);
      expect(target.candidate.category, TargetCategory.minorBody);
    });

    test('scores comets as extended objects lower than a point source of equal total magnitude and separates minorBody from planet', () {
      // Place a circular comet at q = 1.6 AU near opposition on 2026-12-14
      // (Earth heliocentric ecliptic longitude is ~82 deg in mid-December).
      final double perihelionJd = MpcParser.dateTimeUtcToJdTt(
        DateTime.utc(2026, 12, 14),
      );
      final CometElements comet = CometElements(
        id: 'comet:C/2026 OPP',
        designation: 'C/2026 OPP',
        name: 'C/2026 OPP (Test)',
        perihelionJdTt: perihelionJd,
        perihelionDistanceAu: 1.6,
        eccentricity: 0.0,
        argOfPerihelionDeg: 82.0,
        ascendingNodeDeg: 0.0,
        inclinationDeg: 0.0,
        absMagnitude: 7.5,
        slopeParameter: 4.0,
      );
      final MinorBodyEntry cometEntry = MinorBodyEntry.comet(comet);

      // Compute the exact ephemeris at solar midnight so we can pair it with
      // an identical-position, identical-magnitude point source.
      final TonightPlan probePlan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: Instrument.telescope(apertureMm: 80),
        darkSky: SkyBrightness.fromBortle(5),
        candidates: const <CatalogCandidate>[],
        minorBodies: <MinorBodyEntry>[cometEntry],
      );
      final Observer obs = Observer(
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        elevationM: hehuanshan.elevationM,
      );
      final MinorBodyEphemeris ephem = KeplerEphemeris.compute(
        cometEntry,
        probePlan.night.solarMidnight,
        obs,
      );

      final CatalogCandidate pointTwin = CatalogCandidate(
        id: 'point:twin',
        designation: 'Point Twin',
        category: TargetCategory.minorBody,
        dsoType: 'Asteroid',
        raHours: ephem.j2000.raHours,
        decDeg: ephem.j2000.decDeg,
        photometry: TargetPhotometry(magnitude: ephem.magnitude),
        solarElongationDeg: ephem.elongationDeg,
      );

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: Instrument.telescope(apertureMm: 80),
        darkSky: SkyBrightness.fromBortle(5),
        candidates: <CatalogCandidate>[
          CatalogCandidate.fromBody(Body.jupiter),
          pointTwin,
        ],
        minorBodies: <MinorBodyEntry>[cometEntry],
      );

      final PlannedTarget cometTarget = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == comet.id,
      );
      final PlannedTarget pointTarget = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == pointTwin.id,
      );

      expect(cometTarget.candidate.category, TargetCategory.minorBody);
      expect(cometTarget.candidate.needsSunSafetyWarning, isFalse);
      expect(cometTarget.candidate.photometry?.isExtended, isTrue);
      expect(cometTarget.surfaceBrightness, isNotNull);
      expect(pointTarget.candidate.photometry?.isExtended, isFalse);
      expect(cometTarget.bestScore, lessThan(pointTarget.bestScore));

      // Category filtering keeps comets/asteroids out of planets.
      final List<PlannedTarget> planets = plan.query(
        category: TargetCategory.planet,
        onlyVisible: false,
      );
      expect(
        planets.any((PlannedTarget t) => t.candidate.id == comet.id),
        isFalse,
      );
      final List<PlannedTarget> minorBodies = plan.query(
        category: TargetCategory.minorBody,
        onlyVisible: false,
      );
      expect(
        minorBodies.any((PlannedTarget t) => t.candidate.id == comet.id),
        isTrue,
      );
    });
  });
}
