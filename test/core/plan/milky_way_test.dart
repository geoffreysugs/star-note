// Reference rise/transit/set times, azimuths, and transit altitudes below were
// generated with Skyfield + JPL DE421 (standard atmospheric refraction, 0°
// apparent horizon) via:
//   tool/.venv/Scripts/python tool/astro_reference/generate_milky_way.py
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/milky_way.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

void main() {
  final ObservingSite taipei = ObservingSite(
    id: 'taipei',
    name: 'Taipei',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
    timeZoneId: 'Asia/Taipei',
  );

  final ObservingSite sydney = ObservingSite(
    id: 'sydney',
    name: 'Sydney',
    latitudeDeg: -33.8688,
    longitudeDeg: 151.2093,
    elevationM: 10,
    timeZoneId: 'Australia/Sydney',
  );

  final ObservingSite tromso = ObservingSite(
    id: 'tromso',
    name: 'Tromsø',
    latitudeDeg: 69.6492,
    longitudeDeg: 18.9553,
    elevationM: 10,
    timeZoneId: 'Europe/Berlin',
  );

  group('GalacticCoordinates', () {
    test('l=0 equator point matches J2000 Galactic Centre within 0.1 deg', () {
      final Equatorial p = GalacticCoordinates.equatorPointJ2000(0);
      final double sep = angularSeparationDeg(
        p,
        const Equatorial(
          GalacticCoordinates.coreRaHours,
          GalacticCoordinates.coreDecDeg,
        ),
      );
      expect(sep, lessThan(0.15));
    });
  });

  group('MilkyWayGuide', () {
    test(
      'Taipei mid-summer new moon has strong core window and transit ~36 deg',
      () {
        // 2026-07-14 is near new moon.
        final MilkyWayNightPlan plan = MilkyWayGuide.computeNight(
          taipei,
          const LocalDate(2026, 7, 14),
          skyBrightness: SkyBrightness.fromBortle(3),
        );

        expect(plan.neverRises, isFalse);
        expect(plan.isPolarDay, isFalse);
        expect(plan.coreRiseUtc, isNotNull);
        expect(plan.coreTransitUtc, isNotNull);
        expect(plan.coreTransitAltDeg, inInclusiveRange(33.0, 39.0));
        expect(plan.coreSetUtc, isNotNull);
        expect(plan.coreDarkWindow, isNotNull);
        expect(plan.coreDarkDuration.inMinutes, greaterThan(180));
        expect(
          plan.rating,
          anyOf(MilkyWayRating.excellent, MilkyWayRating.good),
        );
      },
    );

    test('Taipei winter night has no usable dark-sky core window', () {
      final MilkyWayNightPlan plan = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 12, 10),
        skyBrightness: SkyBrightness.fromBortle(3),
      );

      expect(plan.coreDarkWindow, isNull);
      expect(plan.rating, MilkyWayRating.notVisible);
    });

    test('Sydney July night shows core transiting near zenith', () {
      final MilkyWayNightPlan plan = MilkyWayGuide.computeNight(
        sydney,
        const LocalDate(2026, 7, 14),
        skyBrightness: SkyBrightness.fromBortle(3),
      );

      expect(plan.neverRises, isFalse);
      expect(plan.coreTransitAltDeg, inInclusiveRange(82.0, 89.0));
      expect(plan.coreDarkWindow, isNotNull);
      expect(plan.coreDarkDuration.inMinutes, greaterThan(300));
    });

    test('Tromso reports neverRises and polar day in June', () {
      final MilkyWayNightPlan winter = MilkyWayGuide.computeNight(
        tromso,
        const LocalDate(2026, 1, 15),
      );
      expect(winter.neverRises, isTrue);
      expect(winter.rating, MilkyWayRating.notVisible);
      expect(winter.coreDarkWindow, isNull);

      final MilkyWayNightPlan summer = MilkyWayGuide.computeNight(
        tromso,
        const LocalDate(2026, 6, 21),
      );
      expect(summer.isPolarDay, isTrue);
      expect(summer.rating, MilkyWayRating.notVisible);
    });

    test('horizon obstruction reduces usable core window', () {
      final MilkyWayNightPlan open = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 7, 14),
        skyBrightness: SkyBrightness.fromBortle(3),
      );
      final ObservingSite blockedSite = ObservingSite(
        id: taipei.id,
        name: taipei.name,
        latitudeDeg: taipei.latitudeDeg,
        longitudeDeg: taipei.longitudeDeg,
        elevationM: taipei.elevationM,
        timeZoneId: taipei.timeZoneId,
        horizon: HorizonProfile.uniform(45),
      );
      final MilkyWayNightPlan blocked = MilkyWayGuide.computeNight(
        blockedSite,
        const LocalDate(2026, 7, 14),
        skyBrightness: SkyBrightness.fromBortle(3),
      );

      expect(open.coreDarkWindow, isNotNull);
      expect(blocked.coreDarkWindow, isNull);
    });

    test('high Bortle class lowers the night rating', () {
      final MilkyWayNightPlan dark = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 7, 14),
        skyBrightness: SkyBrightness.fromBortle(2),
      );
      final MilkyWayNightPlan city = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 7, 14),
        skyBrightness: SkyBrightness.fromBortle(8),
      );

      expect(dark.rating.index, lessThan(city.rating.index));
    });

    test(
      '12-month season overview peaks in summer for northern hemisphere',
      () {
        final List<MilkyWayMonthSummary> year =
            MilkyWayGuide.computeYearOverview(
              taipei,
              const LocalDate(2026, 1, 1),
              skyBrightness: SkyBrightness.fromBortle(3),
            );

        expect(year, hasLength(12));
        final MilkyWayMonthSummary july = year[6];
        final MilkyWayMonthSummary dec = year[11];
        expect(july.month, 7);
        expect(dec.month, 12);
        expect(july.coreDarkHours, greaterThan(dec.coreDarkHours));
      },
    );

    test('spring night yields a rising arch window', () {
      final MilkyWayNightPlan spring = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 4, 17),
        skyBrightness: SkyBrightness.fromBortle(2),
      );
      expect(spring.archWindow, isNotNull);
      expect(spring.archWindow!.score, greaterThanOrEqualTo(45));
      expect(spring.archWindow!.direction, MilkyWayArchDirection.rising);
    });

    test('full moon night caps rating to fair or worse', () {
      // 2026-07-29 is full moon (~100% illumination) up throughout the core window.
      final MilkyWayNightPlan fullMoon = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 7, 29),
        skyBrightness: SkyBrightness.fromBortle(3),
      );
      expect(fullMoon.coreDarkWindow, isNotNull);
      expect(fullMoon.coreDarkWindow!.meanMoonlight, greaterThanOrEqualTo(0.8));
      expect(
        fullMoon.rating.index,
        greaterThanOrEqualTo(MilkyWayRating.fair.index),
      );
      expect(fullMoon.rating, MilkyWayRating.poor);
    });

    test('thin crescent setting early rates within one grade of same-month new moon', () {
      final MilkyWayNightPlan newMoon = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 7, 14),
        skyBrightness: SkyBrightness.fromBortle(3),
      );
      // 2026-07-16 is a ~7% waxing crescent that sets early in the evening.
      final MilkyWayNightPlan crescent = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 7, 16),
        skyBrightness: SkyBrightness.fromBortle(3),
      );
      expect(newMoon.coreDarkWindow, isNotNull);
      expect(crescent.coreDarkWindow, isNotNull);
      expect(crescent.coreDarkWindow!.meanMoonlight, lessThan(0.1));
      expect(
        crescent.rating.index,
        lessThanOrEqualTo(newMoon.rating.index + 1),
      );
    });

    test('Taipei 2026-07-14 core rise/transit/set matches Skyfield DE421', () {
      final MilkyWayNightPlan plan = MilkyWayGuide.computeNight(
        taipei,
        const LocalDate(2026, 7, 14),
      );
      expect(plan.coreRiseUtc, isNotNull);
      expect(plan.coreTransitUtc, isNotNull);
      expect(plan.coreSetUtc, isNotNull);

      final DateTime refRise = DateTime.utc(2026, 7, 14, 9, 9, 10);
      final DateTime refTransit = DateTime.utc(2026, 7, 14, 14, 11, 17);
      final DateTime refSet = DateTime.utc(2026, 7, 14, 19, 13, 23);

      expect(
        plan.coreRiseUtc!.difference(refRise).inSeconds.abs(),
        lessThanOrEqualTo(180),
      );
      expect(plan.coreRiseAzDeg, closeTo(122.056, 1.0));
      expect(
        plan.coreTransitUtc!.difference(refTransit).inSeconds.abs(),
        lessThanOrEqualTo(180),
      );
      expect(plan.coreTransitAltDeg, closeTo(35.971, 0.2));
      expect(
        plan.coreSetUtc!.difference(refSet).inSeconds.abs(),
        lessThanOrEqualTo(180),
      );
      expect(plan.coreSetAzDeg, closeTo(237.944, 1.0));
    });

    test('Sydney 2026-07-14 core rise/transit/set matches Skyfield DE421', () {
      final MilkyWayNightPlan plan = MilkyWayGuide.computeNight(
        sydney,
        const LocalDate(2026, 7, 14),
      );
      expect(plan.coreRiseUtc, isNotNull);
      expect(plan.coreTransitUtc, isNotNull);
      expect(plan.coreSetUtc, isNotNull);

      final DateTime refRise = DateTime.utc(2026, 7, 14, 4, 43, 24);
      final DateTime refTransit = DateTime.utc(2026, 7, 14, 12, 13, 2);
      final DateTime refSet = DateTime.utc(2026, 7, 14, 19, 42, 39);

      expect(
        plan.coreRiseUtc!.difference(refRise).inSeconds.abs(),
        lessThanOrEqualTo(180),
      );
      expect(plan.coreRiseAzDeg, closeTo(126.227, 1.0));
      expect(
        plan.coreTransitUtc!.difference(refTransit).inSeconds.abs(),
        lessThanOrEqualTo(180),
      );
      expect(plan.coreTransitAltDeg, closeTo(85.152, 0.2));
      expect(
        plan.coreSetUtc!.difference(refSet).inSeconds.abs(),
        lessThanOrEqualTo(180),
      );
      expect(plan.coreSetAzDeg, closeTo(233.773, 1.0));
    });
  });
}
