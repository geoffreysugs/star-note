import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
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
  });
}
