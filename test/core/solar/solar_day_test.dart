import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/solar/solar_day.dart';

void main() {
  const Observer taipei = Observer(latitudeDeg: 25.033, longitudeDeg: 121.565);
  const Observer sydney = Observer(
    latitudeDeg: -33.8688,
    longitudeDeg: 151.2093,
  );
  const Observer tromso = Observer(latitudeDeg: 69.6492, longitudeDeg: 18.9553);
  const Observer oslo = Observer(latitudeDeg: 59.9139, longitudeDeg: 10.7522);
  const Observer northPole = Observer(latitudeDeg: 89.5, longitudeDeg: 0);

  group('SolarDayWindow mid-latitude & Southern Hemisphere', () {
    test(
      'Taipei summer solstice has high sun, sunrise/sunset, and >20° span',
      () {
        // 2026-06-21 00:00 UTC+8 = 2026-06-20 16:00 UTC.
        final SolarDayWindow day = SolarDayWindow.compute(
          taipei,
          DateTime.utc(2026, 6, 20, 16),
        );

        expect(day.daylight, SolarDaylight.normal);
        expect(day.isPolarDay, isFalse);
        expect(day.isPolarNight, isFalse);
        expect(day.sunrise, isNotNull);
        expect(day.sunset, isNotNull);
        expect(day.sunrise!.isBefore(day.solarNoon.time), isTrue);
        expect(day.solarNoon.time.isBefore(day.sunset!), isTrue);
        expect(day.maxAltitudeDeg, greaterThan(85));
        expect(day.daylightDuration.inHours, greaterThanOrEqualTo(13));
        expect(day.optimalSpans, hasLength(1));
        expect(day.primaryOptimalSpan, isNotNull);
        expect(day.primaryOptimalSpan!.start.isAfter(day.sunrise!), isTrue);
        expect(day.primaryOptimalSpan!.end.isBefore(day.sunset!), isTrue);
        expect(day.optimalDuration.inHours, greaterThanOrEqualTo(10));
        expect(day.samples.length, 145);
        // At solar noon the airmass is finite; at midnight it is null.
        expect(day.samples.first.airmass, isNull);
        expect(
          day.samples.any((SolarAltitudeSample s) => s.airmass != null),
          isTrue,
        );
      },
    );

    test(
      'Sydney Southern Hemisphere seasons are reversed (Dec high, Jun lower)',
      () {
        // Sydney Dec 21 (UTC+11 → 2026-12-20 13:00 UTC)
        final SolarDayWindow summer = SolarDayWindow.compute(
          sydney,
          DateTime.utc(2026, 12, 20, 13),
        );
        // Sydney Jun 21 (UTC+10 → 2026-06-20 14:00 UTC)
        final SolarDayWindow winter = SolarDayWindow.compute(
          sydney,
          DateTime.utc(2026, 6, 20, 14),
        );

        expect(summer.daylight, SolarDaylight.normal);
        expect(winter.daylight, SolarDaylight.normal);
        expect(summer.maxAltitudeDeg, greaterThan(78));
        expect(winter.maxAltitudeDeg, inInclusiveRange(30, 35));
        expect(summer.daylightDuration, greaterThan(winter.daylightDuration));
        expect(summer.optimalDuration, greaterThan(winter.optimalDuration));
      },
    );
  });

  group('SolarDayWindow polar & low-sun boundaries', () {
    test('Tromsø just before polar day (May 17) splits into two daylight spans', () {
      // Tromsø (69.65°N, 18.96°E, Europe/Oslo = UTC+2 in May):
      // 2026-05-17 00:00 CEST = 2026-05-16 22:00 UTC.
      // Because solar midnight falls around 00:45 CEST, the Sun is still up at
      // 00:00 CEST, sets briefly after midnight, rises again around 01:xx CEST,
      // and stays up past 24:00 CEST → two daylight spans separated by a short
      // night gap.
      final SolarDayWindow day = SolarDayWindow.compute(
        tromso,
        DateTime.utc(2026, 5, 16, 22),
      );

      expect(day.daylight, SolarDaylight.normal);
      expect(day.daylightSpans, hasLength(2));
      expect(day.daylightSpans.first.start, day.start);
      expect(day.daylightSpans.last.end, day.end);
      expect(day.daylightSpan, isNotNull);
      expect(day.daylightSpan!.contains(day.solarNoon.time), isTrue);

      final Duration nightGap = day.daylightSpans[1].start.difference(
        day.daylightSpans[0].end,
      );
      expect(nightGap, greaterThan(Duration.zero));
      expect(nightGap, lessThan(const Duration(hours: 3)));
      expect(day.daylightDuration, const Duration(hours: 24) - nightGap);
    });

    test('Tromsø polar day (June 21) never sets and still has >20° window', () {
      // UTC+2 → 2026-06-20 22:00 UTC
      final SolarDayWindow day = SolarDayWindow.compute(
        tromso,
        DateTime.utc(2026, 6, 20, 22),
      );

      expect(day.daylight, SolarDaylight.polarDay);
      expect(day.isPolarDay, isTrue);
      expect(day.sunrise, isNull);
      expect(day.sunset, isNull);
      expect(day.daylightSpan, isNotNull);
      expect(day.daylightDuration, const Duration(hours: 24));
      expect(day.minAltitudeDeg, greaterThan(0));
      expect(day.maxAltitudeDeg, greaterThan(40));
      expect(day.optimalSpans, isNotEmpty);
      expect(day.optimalDuration.inHours, greaterThan(8));
    });

    test('North Pole summer solstice stays >20° for the entire 24 hours', () {
      final SolarDayWindow day = SolarDayWindow.compute(
        northPole,
        DateTime.utc(2026, 6, 21),
      );

      expect(day.daylight, SolarDaylight.polarDay);
      expect(day.minAltitudeDeg, greaterThan(20));
      expect(day.optimalSpans, hasLength(1));
      expect(day.optimalDuration, const Duration(hours: 24));
    });

    test(
      'Tromsø polar night (Dec 21) never rises and has no optimal window',
      () {
        // UTC+1 → 2026-12-20 23:00 UTC
        final SolarDayWindow day = SolarDayWindow.compute(
          tromso,
          DateTime.utc(2026, 12, 20, 23),
        );

        expect(day.daylight, SolarDaylight.polarNight);
        expect(day.isPolarNight, isTrue);
        expect(day.sunrise, isNull);
        expect(day.sunset, isNull);
        expect(day.daylightSpan, isNull);
        expect(day.daylightDuration, Duration.zero);
        expect(day.maxAltitudeDeg, lessThan(0));
        expect(day.optimalSpans, isEmpty);
        expect(day.primaryOptimalSpan, isNull);
        expect(day.optimalDuration, Duration.zero);
      },
    );

    test('Oslo winter solstice rises but stays below 20° (lowSun)', () {
      // UTC+1 → 2026-12-20 23:00 UTC
      final SolarDayWindow day = SolarDayWindow.compute(
        oslo,
        DateTime.utc(2026, 12, 20, 23),
      );

      expect(day.daylight, SolarDaylight.lowSun);
      expect(day.sunrise, isNotNull);
      expect(day.sunset, isNotNull);
      expect(day.daylightSpan, isNotNull);
      expect(day.maxAltitudeDeg, greaterThan(5));
      expect(day.maxAltitudeDeg, lessThan(20));
      expect(day.optimalSpans, isEmpty);
      expect(day.primaryOptimalSpan, isNull);
    });

    test('rejects non-positive step', () {
      expect(
        () => SolarDayWindow.compute(
          taipei,
          DateTime.utc(2026, 6, 21),
          step: Duration.zero,
        ),
        throwsArgumentError,
      );
    });
  });
}
