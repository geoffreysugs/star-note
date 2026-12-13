import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/data/sky_glow_atlas.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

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
}
