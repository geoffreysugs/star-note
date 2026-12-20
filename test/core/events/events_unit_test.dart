import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/events.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

void main() {
  const Observer taipei = Observer(
    latitudeDeg: 25.0330,
    longitudeDeg: 121.5654,
    elevationM: 10,
  );
  const Observer sydney = Observer(
    latitudeDeg: -33.8688,
    longitudeDeg: 151.2093,
    elevationM: 30,
  );
  const Observer longyearbyen = Observer(
    latitudeDeg: 78.2232,
    longitudeDeg: 15.6267,
    elevationM: 10,
  );

  group('MeteorShowerCalculator', () {
    test(
      'catalog has 12 unique showers and case-insensitive byCode lookup',
      () {
        expect(MeteorShowerCatalog.major.length, 12);
        final Set<String> codes = MeteorShowerCatalog.major
            .map((MeteorShower s) => s.code)
            .toSet();
        expect(codes.length, 12);
        expect(MeteorShowerCatalog.byCode('per')?.zhr, 100);
        expect(MeteorShowerCatalog.byCode(' GEM ')?.zhr, 150);
        expect(MeteorShowerCatalog.byCode('UNKNOWN'), isNull);
      },
    );

    test('distinguishes dark new-moon Perseids vs bright full-moon Quadrantids in 2026', () {
      // 2026 Quadrantids peak ~Jan 3 2026 right at Full Moon (Jan 3 10:03 UTC).
      final List<MeteorShowerEvent> qua = MeteorShowerCalculator.search(
        taipei,
        DateTime.utc(2026),
        DateTime.utc(2026, 1, 10),
        showers: <MeteorShower>[MeteorShowerCatalog.byCode('QUA')!],
        darkSky: SkyBrightness.fromBortle(2),
      );
      expect(qua.length, 1);
      expect(qua.first.moonIlluminationFraction, greaterThan(0.95));
      expect(qua.first.moonInterference, MoonInterference.severe);

      // 2026 Perseids peak ~Aug 13 2026 right at New Moon (Aug 12 17:37 UTC).
      final List<MeteorShowerEvent> per = MeteorShowerCalculator.search(
        taipei,
        DateTime.utc(2026, 8),
        DateTime.utc(2026, 8, 20),
        showers: <MeteorShower>[MeteorShowerCatalog.byCode('PER')!],
        darkSky: SkyBrightness.fromBortle(2),
      );
      expect(per.length, 1);
      expect(per.first.moonIlluminationFraction, lessThan(0.05));
      expect(per.first.moonInterference, MoonInterference.minimal);
      expect(per.first.estimatedPeakRate, greaterThan(30.0));
      expect(per.first.isActiveAt(per.first.peakUtc), isTrue);
      expect(per.first.activeStartUtc.isBefore(per.first.peakUtc), isTrue);
      expect(per.first.activeEndUtc.isAfter(per.first.peakUtc), isTrue);
    });

    test('radiant that never rises produces zero estimated rate', () {
      // Ursids radiant is at Dec +76° -> never rises in Sydney (-33.87°).
      final List<MeteorShowerEvent> urs = MeteorShowerCalculator.search(
        sydney,
        DateTime.utc(2026, 12, 15),
        DateTime.utc(2026, 12, 31),
        showers: <MeteorShower>[MeteorShowerCatalog.byCode('URS')!],
      );
      expect(urs.length, 1);
      expect(urs.first.peakRadiantAltitudeDeg, isNotNull);
      expect(urs.first.peakRadiantAltitudeDeg!, lessThan(0.0));
      expect(urs.first.estimatedPeakRate, 0.0);
    });

    test('polar day yields null radiant altitude and zero estimated rate', () {
      final NightWindow polarDayNight = NightWindow.compute(
        longyearbyen,
        DateTime.utc(2026, 6, 21, 11),
      );
      expect(polarDayNight.darkness, Darkness.polarDay);
      final eval = MeteorShowerCalculator.evaluateNight(
        MeteorShowerCatalog.byCode('PER')!,
        longyearbyen,
        polarDayNight,
      );
      expect(eval.peakRadiantAltitudeDeg, isNull);
      expect(eval.peakRadiantTimeUtc, isNull);
      expect(eval.estimatedRate, 0.0);
    });

    test('activeDuring finds Perseids on a night well before peak', () {
      final List<MeteorShowerEvent> active =
          MeteorShowerCalculator.activeDuring(
            taipei,
            DateTime.utc(2026, 8, 1, 12),
            DateTime.utc(2026, 8, 2, 12),
          );
      expect(
        active.map((MeteorShowerEvent e) => e.shower.code),
        contains('PER'),
      );
    });

    test('2026 Perseids peak accounts for J2000->of-date precession (8-10 h later)', () {
      final List<MeteorShowerEvent> per = MeteorShowerCalculator.search(
        taipei,
        DateTime.utc(2026, 8),
        DateTime.utc(2026, 8, 20),
        showers: <MeteorShower>[MeteorShowerCatalog.byCode('PER')!],
      );
      expect(per.length, 1);
      final DateTime? rawOfDate = AstroEngine.searchSunLongitude(
        140.0,
        DateTime.utc(2026, 8),
      );
      expect(rawOfDate, isNotNull);
      final double diffHours =
          per.first.peakUtc.difference(rawOfDate!).inMinutes / 60.0;
      expect(diffHours, inInclusiveRange(8.0, 10.0));
    });
  });

  group('ConjunctionCalculator', () {
    test('handles empty or reversed windows safely', () {
      final DateTime t = DateTime.utc(2026, 5);
      expect(ConjunctionCalculator.searchLunar(taipei, t, t), isEmpty);
      expect(
        ConjunctionCalculator.searchPlanetary(
          taipei,
          t.add(const Duration(days: 5)),
          t,
        ),
        isEmpty,
      );
    });

    test('respects minSunElongationDeg glare filter', () {
      final List<ConjunctionEvent> unfiltered =
          ConjunctionCalculator.searchLunar(
            taipei,
            DateTime.utc(2026),
            DateTime.utc(2026, 4),
            minSunElongationDeg: 0.0,
          );
      final List<ConjunctionEvent> filtered = ConjunctionCalculator.searchLunar(
        taipei,
        DateTime.utc(2026),
        DateTime.utc(2026, 4),
        minSunElongationDeg: 15.0,
      );
      expect(
        filtered.every((ConjunctionEvent e) => e.sunElongationDeg >= 15.0),
        isTrue,
      );
      expect(filtered.length, lessThanOrEqualTo(unfiltered.length));
    });

    test(
      'needsSunSafetyWarning flags conjunctions closer than 15 deg to Sun',
      () {
        ConjunctionEvent make(double sunElong) => ConjunctionEvent(
          kind: ConjunctionKind.planetary,
          primary: Body.mercury,
          secondary: Body.venus,
          closestApproachUtc: DateTime.utc(2026, 2, 1, 10),
          separationDeg: 1.0,
          primaryAltitudeDeg: 5.0,
          secondaryAltitudeDeg: 5.5,
          sunAltitudeDeg: -5.0,
          sunElongationDeg: sunElong,
        );
        expect(make(10.0).needsSunSafetyWarning, isTrue);
        expect(make(14.9).needsSunSafetyWarning, isTrue);
        expect(make(15.0).needsSunSafetyWarning, isFalse);
        expect(make(45.0).needsSunSafetyWarning, isFalse);
      },
    );
  });

  group('OppositionCalculator & MaxElongationCalculator', () {
    test(
      'oppositions ignore non-superior bodies and report physical diameters',
      () {
        final List<OppositionEvent> events = OppositionCalculator.search(
          DateTime.utc(2026),
          DateTime.utc(2027, 3),
          planets: const <Body>[
            Body.sun,
            Body.moon,
            Body.venus,
            Body.jupiter,
            Body.mars,
            Body.saturn,
          ],
        );
        expect(
          events.every(
            (OppositionEvent e) =>
                e.body == Body.jupiter ||
                e.body == Body.mars ||
                e.body == Body.saturn,
          ),
          isTrue,
        );
        final OppositionEvent jup = events.firstWhere(
          (OppositionEvent e) => e.body == Body.jupiter,
        );
        expect(jup.apparentDiameterArcsec, inInclusiveRange(43.0, 50.0));
        expect(jup.magnitude, lessThan(-2.0));
      },
    );

    test(
      'elongations return twilight altitude at Taipei and null in polar day',
      () {
        final List<MaxElongationEvent> taipeiElongs =
            MaxElongationCalculator.search(
              taipei,
              DateTime.utc(2026, 6),
              DateTime.utc(2026, 7),
            );
        expect(taipeiElongs.length, 1);
        expect(taipeiElongs.first.body, Body.mercury);
        expect(taipeiElongs.first.side, ElongationSide.eastern);
        expect(taipeiElongs.first.altitudeAtTwilightDeg, isNotNull);

        final List<MaxElongationEvent> arcticElongs =
            MaxElongationCalculator.search(
              longyearbyen,
              DateTime.utc(2026, 6),
              DateTime.utc(2026, 7),
            );
        expect(arcticElongs.length, 1);
        expect(arcticElongs.first.altitudeAtTwilightDeg, isNull);
      },
    );

    test('MaxElongationEvent.needsSunSafetyWarning flags tight (< 20 deg) elongations', () {
      // 2026-02-19 Mercury eastern (~18.1 deg) -> needs warning
      // 2026-04-03 Mercury western (~27.8 deg) -> safe
      // 2026-08-15 Venus eastern (~45.9 deg) -> safe
      final List<MaxElongationEvent> events = MaxElongationCalculator.search(
        taipei,
        DateTime.utc(2026, 2),
        DateTime.utc(2026, 9),
      );
      final MaxElongationEvent tightMercury = events.firstWhere(
        (MaxElongationEvent e) =>
            e.body == Body.mercury && e.timeUtc.month == 2,
      );
      final MaxElongationEvent wideMercury = events.firstWhere(
        (MaxElongationEvent e) =>
            e.body == Body.mercury && e.timeUtc.month == 4,
      );
      final MaxElongationEvent venus = events.firstWhere(
        (MaxElongationEvent e) => e.body == Body.venus,
      );
      expect(tightMercury.needsSunSafetyWarning, isTrue);
      expect(wideMercury.needsSunSafetyWarning, isFalse);
      expect(venus.needsSunSafetyWarning, isFalse);
    });
  });

  group('LunarOccultationCalculator', () {
    test('moonSemiDiameterDeg is within physical perigee/apogee bounds', () {
      // Mean distance ~0.00257 AU -> semi-diameter ~0.259° (15.5')
      final double sdMean = LunarOccultationCalculator.moonSemiDiameterDeg(
        0.00257,
      );
      expect(sdMean, inInclusiveRange(0.245, 0.275));
    });

    test('returns empty for empty star list or reversed window', () {
      expect(
        LunarOccultationCalculator.search(
          taipei,
          DateTime.utc(2026),
          DateTime.utc(2026, 2),
          stars: const <OccultationStar>[],
        ),
        isEmpty,
      );
      expect(
        LunarOccultationCalculator.search(
          taipei,
          DateTime.utc(2026, 2),
          DateTime.utc(2026),
        ),
        isEmpty,
      );
    });

    test('dark-limb immersion flag matches waxing/waning Moon phase', () {
      final List<LunarOccultationEvent> events =
          LunarOccultationCalculator.search(
            taipei,
            DateTime.utc(2026),
            DateTime.utc(2027),
            stars: BrightZodiacalStars.all.take(15).toList(),
          );
      expect(events, isNotEmpty);
      for (final LunarOccultationEvent e in events) {
        expect(e.immersionUtc.isBefore(e.closestApproachUtc), isTrue);
        expect(e.closestApproachUtc.isBefore(e.emersionUtc), isTrue);
        expect(e.duration.inMinutes, inInclusiveRange(1, 100));
        expect(e.isAboveHorizon, isTrue);
        expect(e.isDarkLimbImmersion, e.moonPhaseAngleDeg < 180.0);
      }
    });

    test('applies proper motion to high-PM zodiacal stars and shifts occultation timing', () {
      final OccultationStar zavijava = BrightZodiacalStars.byHip(57757)!;
      final Equatorial z2026 = zavijava.positionAtEpoch(DateTime.utc(2026, 7));
      final double shiftArcsec =
          angularSeparationDeg(zavijava.j2000, z2026) * 3600.0;
      // ~0.79"/yr * 26.5 yr ≈ 20.9"
      expect(shiftArcsec, inInclusiveRange(19.0, 23.0));

      // Regulus (HIP 49669, pmRA = -249.4 mas/yr) is occulted at Taipei on
      // 2026-05-23. Proper motion (~6.5") shifts limb contacts by > 5 s.
      final OccultationStar regulus = BrightZodiacalStars.byHip(49669)!;
      final OccultationStar regulusNoPm = OccultationStar(
        hip: regulus.hip,
        name: regulus.name,
        bayer: regulus.bayer,
        j2000: regulus.j2000,
        magnitude: regulus.magnitude,
      );
      final List<LunarOccultationEvent> withPm =
          LunarOccultationCalculator.search(
            taipei,
            DateTime.utc(2026, 5, 22),
            DateTime.utc(2026, 5, 24),
            stars: <OccultationStar>[regulus],
          );
      final List<LunarOccultationEvent> withoutPm =
          LunarOccultationCalculator.search(
            taipei,
            DateTime.utc(2026, 5, 22),
            DateTime.utc(2026, 5, 24),
            stars: <OccultationStar>[regulusNoPm],
          );
      expect(withPm.length, 1);
      expect(withoutPm.length, 1);
      final int immShiftSec = withPm.first.immersionUtc
          .difference(withoutPm.first.immersionUtc)
          .abs()
          .inSeconds;
      expect(immShiftSec, greaterThan(5));
    });
  });

  group('CelestialEventsService', () {
    test(
      'upcoming merges all event types chronologically and runs in isolate',
      () async {
        final Stopwatch sw = Stopwatch()..start();
        final CelestialEventsBundle bundle = await Isolate.run(
          () => CelestialEventsService.upcoming(taipei, DateTime.utc(2026)),
        );
        sw.stop();

        expect(bundle.isEmpty, isFalse);
        expect(bundle.meteorShowers, isNotEmpty);
        expect(bundle.lunarConjunctions, isNotEmpty);
        expect(bundle.oppositions, isNotEmpty);
        expect(bundle.maxElongations, isNotEmpty);
        expect(bundle.lunarEclipses, isNotEmpty);

        // Strictly chronological order
        for (int i = 1; i < bundle.allChronological.length; i++) {
          expect(
            bundle.allChronological[i].peakUtc.isBefore(
              bundle.allChronological[i - 1].peakUtc,
            ),
            isFalse,
          );
        }
        // Unique deterministic IDs
        final Set<String> ids = bundle.allChronological
            .map((CelestialEventItem e) => e.id)
            .toSet();
        expect(ids.length, bundle.allChronological.length);

        // Performance sanity check: 90-day scan should finish well under 3 seconds.
        expect(sw.elapsedMilliseconds, lessThan(3000));
      },
    );

    test('forNight returns active meteor showers for Perseids peak night', () {
      final NightWindow night = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 8, 12, 4), // 12:00 CST in Taipei
      );
      final CelestialEventsBundle bundle = CelestialEventsService.forNight(
        taipei,
        night,
      );
      expect(
        bundle.meteorShowers.map((MeteorShowerEvent e) => e.shower.code),
        contains('PER'),
      );
    });

    test('forNight includes daytime-peak lunar conjunction on the visible night only', () {
      // Moon-Jupiter closest approach: 2026-01-04T00:37Z (08:37 CST in
      // Taipei, daytime, sep 2.89 deg). During the preceding night
      // (Jan 3 -> Jan 4, Taipei midnight 2026-01-03T16:00Z) they are still
      // within 6 deg; the nights before and after are > 6 deg apart.
      final NightWindow prevNight = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 1, 2, 4),
      );
      final NightWindow visibleNight = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 1, 3, 4),
      );
      final NightWindow nextNight = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 1, 4, 4),
      );

      bool hasMoonJupiter(CelestialEventsBundle b) => b.lunarConjunctions.any(
        (ConjunctionEvent e) =>
            e.primary == Body.moon && e.secondary == Body.jupiter,
      );

      final CelestialEventsBundle bPrev = CelestialEventsService.forNight(
        taipei,
        prevNight,
      );
      final CelestialEventsBundle bVis = CelestialEventsService.forNight(
        taipei,
        visibleNight,
      );
      final CelestialEventsBundle bNext = CelestialEventsService.forNight(
        taipei,
        nextNight,
      );

      expect(hasMoonJupiter(bPrev), isFalse);
      expect(hasMoonJupiter(bVis), isTrue);
      expect(hasMoonJupiter(bNext), isFalse);

      final ConjunctionEvent conj = bVis.lunarConjunctions.firstWhere(
        (ConjunctionEvent e) => e.secondary == Body.jupiter,
      );
      expect(conj.separationAtNightDeg, isNotNull);
      expect(conj.separationAtNightDeg!, lessThanOrEqualTo(6.0));
    });

    test('forNight assigns daytime opposition to the single nearest observing night', () {
      // Jupiter opposition: 2026-01-10T08:42Z (16:42 CST in Taipei, daytime).
      // Nearest night midpoint is Jan 10 -> Jan 11 (2026-01-10T16:00Z).
      final NightWindow prevNight = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 1, 9, 4),
      );
      final NightWindow targetNight = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 1, 10, 4),
      );
      final NightWindow nextNight = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 1, 11, 4),
      );

      bool hasJupiterOpp(CelestialEventsBundle b) =>
          b.oppositions.any((OppositionEvent e) => e.body == Body.jupiter);

      expect(
        hasJupiterOpp(CelestialEventsService.forNight(taipei, prevNight)),
        isFalse,
      );
      expect(
        hasJupiterOpp(CelestialEventsService.forNight(taipei, targetNight)),
        isTrue,
      );
      expect(
        hasJupiterOpp(CelestialEventsService.forNight(taipei, nextNight)),
        isFalse,
      );
    });
  });
}
