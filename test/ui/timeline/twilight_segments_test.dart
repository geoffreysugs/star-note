import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/ui/theme/palette.dart';
import 'package:star_note/ui/timeline/timeline.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final double la = _luminance(a);
  final double lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void _expectContiguousCoverage(
  List<TwilightSegment> segments,
  DateTime expectedStart,
  DateTime expectedEnd,
) {
  expect(segments, isNotEmpty);
  expect(segments.first.span.start, expectedStart);
  expect(segments.last.span.end, expectedEnd);
  for (int i = 0; i < segments.length; i++) {
    expect(segments[i].span.isEmpty, isFalse);
    if (i > 0) {
      expect(segments[i].span.start, segments[i - 1].span.end);
      expect(
        segments[i].phase,
        isNot(segments[i - 1].phase),
        reason: 'adjacent segments of equal phase should be merged',
      );
    }
  }
}

void main() {
  group('TimeSpan', () {
    test('normalizes to UTC, checks bounds, and intersects cleanly', () {
      final TimeSpan a = TimeSpan(
        DateTime(2026, 12, 13, 20),
        DateTime(2026, 12, 13, 23),
      );
      expect(a.start.isUtc, isTrue);
      expect(a.end.isUtc, isTrue);
      expect(a.duration, const Duration(hours: 3));

      expect(
        () => TimeSpan(
          DateTime.utc(2026, 12, 13, 12),
          DateTime.utc(2026, 12, 13, 11),
        ),
        throwsArgumentError,
      );

      final TimeSpan b = TimeSpan(a.start.add(const Duration(hours: 1)), a.end);
      expect(a.intersect(b), b);

      // Touching at a single instant produces null rather than an empty span.
      final TimeSpan touching = TimeSpan(
        a.end,
        a.end.add(const Duration(hours: 2)),
      );
      expect(a.intersect(touching), isNull);
    });

    test('aboveThreshold interpolates sub-step crossings and dual windows', () {
      final DateTime origin = DateTime.utc(2026, 12, 13, 12);
      const Duration step = Duration(minutes: 20);

      // Rises 3/4 through step 0 (12:15) and sets 1/4 through step 1 (12:25).
      final List<TimeSpan> single = TimeSpan.aboveThreshold(
        start: origin,
        step: step,
        values: const <double>[10, 50, 10],
        threshold: 40,
      );
      expect(single, <TimeSpan>[
        TimeSpan(
          DateTime.utc(2026, 12, 13, 12, 15),
          DateTime.utc(2026, 12, 13, 12, 25),
        ),
      ]);

      // Sets after dusk, then rises again before dawn.
      final List<TimeSpan> dual = TimeSpan.aboveThreshold(
        start: origin,
        step: const Duration(hours: 1),
        values: const <double>[60, 20, 20, 60],
        threshold: 40,
      );
      expect(dual, <TimeSpan>[
        TimeSpan(
          DateTime.utc(2026, 12, 13, 12),
          DateTime.utc(2026, 12, 13, 12, 30),
        ),
        TimeSpan(
          DateTime.utc(2026, 12, 13, 14, 30),
          DateTime.utc(2026, 12, 13, 15),
        ),
      ]);

      // Touching the threshold at a single sample emits no zero-width span.
      expect(
        TimeSpan.aboveThreshold(
          start: origin,
          step: step,
          values: const <double>[10, 40, 10],
          threshold: 40,
        ),
        isEmpty,
      );

      // Non-finite samples are treated as below threshold without throwing.
      expect(
        TimeSpan.aboveThreshold(
          start: origin,
          step: step,
          values: const <double>[double.nan, 60, double.negativeInfinity],
          threshold: 40,
        ),
        isEmpty,
      );
    });
  });

  group('TwilightTimeline.segmentsOf', () {
    test('Taipei winter night produces all nine dusk-night-dawn stages', () {
      const Observer taipei = Observer(
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 10,
      );
      final NightWindow night = NightWindow.compute(
        taipei,
        DateTime.utc(2026, 12, 13, 4), // 12:00 UTC+8
      );

      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      _expectContiguousCoverage(segments, night.start, night.end);
      expect(
        segments.map((TwilightSegment s) => s.phase).toList(),
        const <SkyPhase>[
          SkyPhase.day,
          SkyPhase.civil,
          SkyPhase.nautical,
          SkyPhase.astronomical,
          SkyPhase.night,
          SkyPhase.astronomical,
          SkyPhase.nautical,
          SkyPhase.civil,
          SkyPhase.day,
        ],
      );
      expect(segments[4].span.start, night.astronomicalDusk);
      expect(segments[4].span.end, night.astronomicalDawn);
    });

    test('Sydney summer night resolves southern hemisphere stages', () {
      const Observer sydney = Observer(
        latitudeDeg: -33.868,
        longitudeDeg: 151.209,
        elevationM: 20,
      );
      final NightWindow night = NightWindow.compute(
        sydney,
        DateTime.utc(2026, 12, 21, 1), // 12:00 UTC+11
      );
      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      _expectContiguousCoverage(segments, night.start, night.end);
      expect(segments[4].phase, SkyPhase.night);
    });

    test('Manchester solstice night bottoms out in astronomical twilight', () {
      // At 53.48°N on the June solstice the Sun dips to ≈ −13.1°: nautical
      // dusk (−12°) occurs, astronomical dusk (−18°) does not.
      const Observer manchester = Observer(
        latitudeDeg: 53.481,
        longitudeDeg: -2.243,
      );
      final NightWindow night = NightWindow.compute(
        manchester,
        DateTime.utc(2026, 6, 21, 12),
      );
      expect(night.darkness, Darkness.nautical);
      expect(night.astronomicalDusk, isNull);
      expect(night.nauticalDusk, isNotNull);
      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      _expectContiguousCoverage(segments, night.start, night.end);
      expect(
        segments.map((TwilightSegment s) => s.phase).toList(),
        const <SkyPhase>[
          SkyPhase.day,
          SkyPhase.civil,
          SkyPhase.nautical,
          SkyPhase.astronomical,
          SkyPhase.nautical,
          SkyPhase.civil,
          SkyPhase.day,
        ],
      );
    });

    test('Edinburgh solstice white night bottoms out in nautical twilight', () {
      // At 55.95°N on the June solstice the Sun dips only to about
      // −(90 − 55.95 − 23.44) ≈ −10.6°: civil twilight ends (−6°), nautical
      // twilight (−12°) never does, so neither astronomical twilight nor night
      // appears.
      const Observer edinburgh = Observer(
        latitudeDeg: 55.953,
        longitudeDeg: -3.188,
      );
      final NightWindow night = NightWindow.compute(
        edinburgh,
        DateTime.utc(2026, 6, 21, 12),
      );
      expect(night.darkness, Darkness.civil);
      expect(night.sunAltitudeAtMidnightDeg, closeTo(-10.6, 0.3));
      expect(night.astronomicalDusk, isNull);
      expect(night.nauticalDusk, isNull);
      expect(night.civilDusk, isNotNull);
      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      _expectContiguousCoverage(segments, night.start, night.end);
      expect(
        segments.map((TwilightSegment s) => s.phase).toList(),
        const <SkyPhase>[
          SkyPhase.day,
          SkyPhase.civil,
          SkyPhase.nautical,
          SkyPhase.civil,
          SkyPhase.day,
        ],
      );
    });

    test('Reykjavik solstice white night stays in civil twilight', () {
      // At 64.15°N on the June solstice the Sun sets briefly to ≈ −2.4°, never
      // crossing −6°.
      const Observer reykjavik = Observer(
        latitudeDeg: 64.147,
        longitudeDeg: -21.942,
      );
      final NightWindow night = NightWindow.compute(
        reykjavik,
        DateTime.utc(2026, 6, 21, 13),
      );
      expect(night.darkness, Darkness.bright);
      expect(night.sunset, isNotNull);
      expect(night.civilDusk, isNull);
      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      _expectContiguousCoverage(segments, night.start, night.end);
      expect(
        segments.map((TwilightSegment s) => s.phase).toList(),
        const <SkyPhase>[SkyPhase.day, SkyPhase.civil, SkyPhase.day],
      );
    });

    test('Tromsø winter solstice starts in civil twilight, never daylight', () {
      const Observer tromso = Observer(
        latitudeDeg: 69.649,
        longitudeDeg: 18.956,
      );
      final NightWindow night = NightWindow.compute(
        tromso,
        DateTime.utc(2026, 12, 21, 11),
      );
      expect(night.isPolarNight, isTrue);
      expect(night.civilDusk, isNotNull);

      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      _expectContiguousCoverage(segments, night.start, night.end);
      expect(
        segments.map((TwilightSegment s) => s.phase).toList(),
        const <SkyPhase>[
          SkyPhase.civil,
          SkyPhase.nautical,
          SkyPhase.astronomical,
          SkyPhase.night,
          SkyPhase.astronomical,
          SkyPhase.nautical,
          SkyPhase.civil,
        ],
      );
    });

    test('Svalbard winter solstice starts in nautical twilight at noon', () {
      const Observer longyearbyen = Observer(
        latitudeDeg: 78.223,
        longitudeDeg: 15.627,
      );
      final NightWindow night = NightWindow.compute(
        longyearbyen,
        DateTime.utc(2026, 12, 21, 11),
      );
      expect(night.sunset, isNull);
      expect(night.civilDusk, isNull);
      expect(night.nauticalDusk, isNotNull);

      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      _expectContiguousCoverage(segments, night.start, night.end);
      expect(
        segments.map((TwilightSegment s) => s.phase).toList(),
        const <SkyPhase>[
          SkyPhase.nautical,
          SkyPhase.astronomical,
          SkyPhase.night,
          SkyPhase.astronomical,
          SkyPhase.nautical,
        ],
      );
    });

    test(
      '89°N winter solstice is uninterrupted 24-hour astronomical night',
      () {
        const Observer nearPole = Observer(latitudeDeg: 89, longitudeDeg: 0);
        final NightWindow night = NightWindow.compute(
          nearPole,
          DateTime.utc(2026, 12, 21, 12),
        );
        final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(
          night,
        );
        expect(segments, <TwilightSegment>[
          TwilightSegment(TimeSpan(night.start, night.end), SkyPhase.night),
        ]);
        expect(
          TwilightTimeline.defaultViewport(night),
          TimeSpan(night.start, night.end),
        );
      },
    );

    test('Tromsø summer solstice is uninterrupted 24-hour polar day', () {
      const Observer tromso = Observer(
        latitudeDeg: 69.649,
        longitudeDeg: 18.956,
      );
      final NightWindow night = NightWindow.compute(
        tromso,
        DateTime.utc(2026, 6, 21, 10),
      );
      expect(night.darkness, Darkness.polarDay);
      final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(night);
      expect(segments, <TwilightSegment>[
        TwilightSegment(TimeSpan(night.start, night.end), SkyPhase.day),
      ]);
      expect(
        TwilightTimeline.defaultViewport(night),
        TimeSpan(night.start, night.end),
      );
    });

    test('asymmetric polar-transition night and viewport clipping work', () {
      final DateTime start = DateTime.utc(2026, 11, 18, 12);
      final DateTime end = start.add(const Duration(hours: 24));
      final NightWindow asymmetric = NightWindow(
        start: start,
        end: end,
        solarMidnight: start.add(const Duration(hours: 12)),
        sunAltitudeAtMidnightDeg: -22,
        darkness: Darkness.astronomical,
        // Sun sets for the last time this season: sunset exists, sunrise null.
        sunset: start.add(const Duration(hours: 1)),
        civilDusk: start.add(const Duration(hours: 3)),
        nauticalDusk: start.add(const Duration(hours: 5)),
        astronomicalDusk: start.add(const Duration(hours: 7)),
        astronomicalDawn: start.add(const Duration(hours: 17)),
        nauticalDawn: start.add(const Duration(hours: 19)),
        civilDawn: start.add(const Duration(hours: 21)),
      );
      final List<TwilightSegment> full = TwilightTimeline.segmentsOf(
        asymmetric,
      );
      _expectContiguousCoverage(full, start, end);
      expect(full.first.phase, SkyPhase.day);
      expect(full.last.phase, SkyPhase.civil);

      final TimeSpan clip = TimeSpan(
        start.add(const Duration(hours: 6)),
        start.add(const Duration(hours: 18)),
      );
      final List<TwilightSegment> clipped = TwilightTimeline.segmentsOf(
        asymmetric,
        clip: clip,
      );
      _expectContiguousCoverage(clipped, clip.start, clip.end);
      expect(
        clipped.map((TwilightSegment s) => s.phase).toList(),
        const <SkyPhase>[
          SkyPhase.astronomical,
          SkyPhase.night,
          SkyPhase.astronomical,
        ],
      );
    });
  });

  group('TwilightTimeline colours & DESIGN.md guarantees', () {
    test('red-light bands emit zero green/blue and rise monotonically', () {
      double prevRed = -1;
      for (final SkyPhase phase in SkyPhase.values) {
        final Color header = TwilightTimeline.bandColor(Palette.red, phase);
        final Color row = TwilightTimeline.rowBandColor(Palette.red, phase);
        expect(header.g, 0, reason: 'header $phase has green');
        expect(header.b, 0, reason: 'header $phase has blue');
        expect(row.g, 0, reason: 'row $phase has green');
        expect(row.b, 0, reason: 'row $phase has blue');
        expect(header.r, greaterThan(prevRed));
        prevRed = header.r;
      }
    });

    test('night and day bands have monotonic grayscale luminance', () {
      double prevNightLum = -1;
      for (final SkyPhase phase in SkyPhase.values) {
        final double lum = _luminance(
          TwilightTimeline.bandColor(Palette.night, phase),
        );
        expect(lum, greaterThan(prevNightLum));
        prevNightLum = lum;
      }

      double prevDayLum = 2;
      for (final SkyPhase phase in SkyPhase.values.reversed) {
        final double lum = _luminance(
          TwilightTimeline.bandColor(Palette.day, phase),
        );
        expect(lum, lessThan(prevDayLum));
        prevDayLum = lum;
      }
    });

    test('brass and ink bars keep >= 3:1 contrast against every band', () {
      for (final Palette p in const <Palette>[Palette.night, Palette.day]) {
        for (final SkyPhase phase in SkyPhase.values) {
          final Color header = TwilightTimeline.bandColor(p, phase);
          final Color row = TwilightTimeline.rowBandColor(p, phase);
          expect(
            _contrast(p.accent, header),
            greaterThanOrEqualTo(3.0),
            reason: 'accent on header $phase',
          );
          expect(
            _contrast(p.accent, row),
            greaterThanOrEqualTo(3.0),
            reason: 'accent on row $phase',
          );
          expect(
            _contrast(p.text, row),
            greaterThanOrEqualTo(4.5),
            reason: 'text on row $phase',
          );
        }
      }
    });
  });

  group('TwilightTimeline.computeHourTicks', () {
    test('aligns to :00 local hours in half-hour and 45-minute zones', () {
      final TimeSpan view = TimeSpan(
        DateTime.utc(2026, 12, 13, 12),
        DateTime.utc(2026, 12, 14, 1),
      );
      for (final String zone in const <String>[
        'Asia/Kolkata',
        'Asia/Kathmandu',
      ]) {
        final List<TimelineTick> ticks = TwilightTimeline.computeHourTicks(
          viewport: view,
          widthPx: 900,
          timeZoneId: zone,
        );
        expect(ticks, isNotEmpty);
        for (final TimelineTick t in ticks) {
          expect(
            t.label.endsWith(':00'),
            isTrue,
            reason: '$zone tick ${t.label} should fall on a whole local hour',
          );
        }
      }
    });

    test('handles DST spring-forward and autumn fall-back cleanly', () {
      // America/New_York springs forward on 2026-03-08 (02:00 -> 03:00)
      // and falls back on 2026-11-01 (01:00 EDT -> 01:00 EST).
      final TimeSpan spring = TimeSpan(
        DateTime.utc(2026, 3, 8, 1),
        DateTime.utc(2026, 3, 8, 12),
      );
      final List<TimelineTick> springTicks = TwilightTimeline.computeHourTicks(
        viewport: spring,
        widthPx: 1200,
        timeZoneId: 'America/New_York',
      );
      expect(
        springTicks.map((TimelineTick t) => t.label),
        isNot(contains('02:00')),
      );
      expect(
        springTicks.map((TimelineTick t) => t.label),
        containsAll(<String>['01:00', '03:00']),
      );

      final TimeSpan autumn = TimeSpan(
        DateTime.utc(2026, 11, 1, 1),
        DateTime.utc(2026, 11, 1, 12),
      );
      final List<TimelineTick> autumnTicks = TwilightTimeline.computeHourTicks(
        viewport: autumn,
        widthPx: 240, // Narrow phone width: ticks must never collide.
        timeZoneId: 'America/New_York',
      );
      expect(autumnTicks, isNotEmpty);
      for (int i = 1; i < autumnTicks.length; i++) {
        final double gapPx =
            (autumnTicks[i].fraction - autumnTicks[i - 1].fraction) * 240;
        expect(gapPx, greaterThanOrEqualTo(42));
      }
    });

    test(
      'handles 30-minute DST shift (Lord Howe) and unknown zone fallback',
      () {
        // Australia/Lord_Howe shifts by 30 minutes (+10:30 -> +11:00 on first
        // Sunday in October: 2026-10-04).
        final TimeSpan lordHoweSpring = TimeSpan(
          DateTime.utc(2026, 10, 3, 12),
          DateTime.utc(2026, 10, 3, 20),
        );
        final List<TimelineTick> lhTicks = TwilightTimeline.computeHourTicks(
          viewport: lordHoweSpring,
          widthPx: 900,
          timeZoneId: 'Australia/Lord_Howe',
        );
        expect(lhTicks, isNotEmpty);
        for (final TimelineTick t in lhTicks) {
          expect(t.label.endsWith(':00'), isTrue);
        }

        // Unknown timeZoneId falls back cleanly to utcOffset without throwing.
        final List<TimelineTick> fallbackTicks =
            TwilightTimeline.computeHourTicks(
              viewport: TimeSpan(
                DateTime.utc(2026, 12, 13, 12),
                DateTime.utc(2026, 12, 13, 18),
              ),
              widthPx: 600,
              timeZoneId: 'Mars/Olympus_Mons',
              utcOffset: const Duration(hours: 8),
            );
        expect(
          fallbackTicks.map((TimelineTick t) => t.label).toList(),
          const <String>[
            '20:00',
            '21:00',
            '22:00',
            '23:00',
            '00:00',
            '01:00',
            '02:00',
          ],
        );
      },
    );
  });
}
