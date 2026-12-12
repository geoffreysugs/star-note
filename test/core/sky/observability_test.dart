import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/sky/sky_model.dart';

// Catalogue-style photometry (V mag, size in arcmin) for the anchor targets.
const TargetPhotometry m31 = TargetPhotometry(
  magnitude: 3.4,
  majorArcmin: 178,
  minorArcmin: 70,
);
const TargetPhotometry m33 = TargetPhotometry(
  magnitude: 5.7,
  majorArcmin: 71,
  minorArcmin: 42,
);
const TargetPhotometry m13 = TargetPhotometry(
  magnitude: 5.8,
  majorArcmin: 16.6,
  minorArcmin: 16.6,
);
const TargetPhotometry m57 = TargetPhotometry(
  magnitude: 8.8,
  majorArcmin: 1.4,
  minorArcmin: 1.0,
);
const TargetPhotometry m101 = TargetPhotometry(
  magnitude: 7.9,
  majorArcmin: 28.8,
  minorArcmin: 26.9,
);
const TargetPhotometry m51 = TargetPhotometry(
  magnitude: 8.4,
  majorArcmin: 11,
  minorArcmin: 7,
);
const TargetPhotometry faintGalaxy = TargetPhotometry(
  magnitude: 14,
  majorArcmin: 1.5,
  minorArcmin: 1,
);
const TargetPhotometry star6 = TargetPhotometry(magnitude: 6);

const Instrument eye = Instrument.nakedEye();
final Instrument binoculars = Instrument.binoculars(
  apertureMm: 50,
  magnification: 10,
);
final Instrument scope80 = Instrument.telescope(apertureMm: 80);
final Instrument scope200 = Instrument.telescope(apertureMm: 200);
final Instrument scope400 = Instrument.telescope(apertureMm: 400);

/// Margin for a target at 60° altitude in a moonless, fully dark sky.
double margin(TargetPhotometry t, Instrument i, int bortle) =>
    ObservabilityModel.score(
      target: t,
      altitudeDeg: 60,
      darkSky: SkyBrightness.fromBortle(bortle),
      sunAltitudeDeg: -30,
      instrument: i,
    ).marginMag!;

void main() {
  group('TargetPhotometry', () {
    test('mean surface brightness of a 1′ disc', () {
      const TargetPhotometry t = TargetPhotometry(
        magnitude: 10,
        majorArcmin: 1,
      );
      // 10 + 2.5·log10(π/4 · 60²) = 18.63
      expect(t.meanSurfaceBrightness, closeTo(18.629, 0.001));
    });

    test('point sources and extended objects', () {
      expect(star6.isExtended, isFalse);
      expect(
        const TargetPhotometry(magnitude: 9, majorArcmin: 0.2).isExtended,
        isFalse,
      );
      expect(m57.isExtended, isTrue);
      expect(m57.equivalentDiameterArcmin, closeTo(math.sqrt(1.4), 1e-12));
    });

    test('fromCatalog prefers V, falls back to B − 0.8', () {
      expect(TargetPhotometry.fromCatalog(vmag: 8, bmag: 9)!.magnitude, 8);
      expect(TargetPhotometry.fromCatalog(bmag: 9)!.magnitude, 8.2);
      expect(TargetPhotometry.fromCatalog(majorArcmin: 3), isNull);
      final TargetPhotometry round = TargetPhotometry.fromCatalog(
        vmag: 9,
        majorArcmin: 4,
      )!;
      expect(round.minorArcmin, 4);
    });
  });

  group('Instrument', () {
    test('point-source gain: 5·log10(D/7) minus light loss', () {
      expect(eye.pointGainMag, 0);
      expect(scope200.pointGainMag, closeTo(5 * 1.45593 - 0.4, 1e-4));
      expect(eye.isNakedEye, isTrue);
      expect(scope80.isNakedEye, isFalse);
    });

    test('magnification range', () {
      expect(scope200.minMagnification, closeTo(200 / 7, 1e-9));
      expect(scope200.maxMagnification, 350);
      expect(scope80.maxMagnification, 160);
      expect(binoculars.minMagnification, 10);
      expect(binoculars.maxMagnification, 10);
    });

    test('rejects impossible apertures', () {
      expect(() => Instrument.telescope(apertureMm: 3), throwsArgumentError);
      expect(
        () => Instrument.binoculars(apertureMm: 5000, magnification: 10),
        throwsArgumentError,
      );
    });
  });

  // Anchors from observers' common experience (Bortle 2001; widely repeated
  // visibility reports). These fixed the threshold constants; see
  // docs/data/SCORING.md. A positive margin means "should be seen".
  group('visibility anchors', () {
    test('a 6th-magnitude star: naked eye at a dark site, not in a suburb', () {
      expect(margin(star6, eye, 2), greaterThan(0));
      expect(margin(star6, eye, 6), lessThan(0));
    });

    test('M31 by eye: easy at a dark site, gone under city skies', () {
      expect(margin(m31, eye, 2), greaterThan(1));
      expect(margin(m31, eye, 8), lessThan(0));
    });

    test('M33 by eye only from a very dark site', () {
      expect(margin(m33, eye, 2), greaterThan(0));
      expect(margin(m33, eye, 5), lessThan(0));
    });

    test('M13: faint naked-eye at a dark site, easy in binoculars', () {
      expect(margin(m13, eye, 2), greaterThan(0));
      expect(margin(m13, eye, 6), lessThan(0));
      expect(margin(m13, binoculars, 6), greaterThan(1));
    });

    test('M57: invisible to the eye, fine in a small scope from a suburb', () {
      expect(margin(m57, eye, 1), lessThan(-2));
      expect(margin(m57, scope80, 6), greaterThan(0.5));
    });

    test('M101: low surface brightness, needs a dark sky', () {
      expect(margin(m101, scope200, 2), greaterThan(0.5));
      expect(margin(m101, scope200, 8), lessThan(-1));
    });

    test('M51 in an 8-inch from a suburb, not in binoculars in a city', () {
      expect(margin(m51, scope200, 6), greaterThan(0));
      expect(margin(m51, binoculars, 8), lessThan(0));
    });

    test('a 14th-magnitude galaxy needs a large aperture and dark sky', () {
      expect(margin(faintGalaxy, scope200, 2), lessThan(0));
      expect(margin(faintGalaxy, scope400, 2), greaterThan(0));
    });
  });

  group('monotonicity', () {
    const List<TargetPhotometry> targets = <TargetPhotometry>[
      m31,
      m33,
      m13,
      m57,
      m101,
      m51,
      faintGalaxy,
      star6,
    ];

    test('more aperture never hurts', () {
      for (final TargetPhotometry t in targets) {
        for (final int b in <int>[1, 4, 7, 9]) {
          final double a = margin(t, scope80, b);
          final double c = margin(t, scope200, b);
          final double d = margin(t, scope400, b);
          expect(c, greaterThanOrEqualTo(a - 1e-9), reason: '$t B$b');
          expect(d, greaterThanOrEqualTo(c - 1e-9), reason: '$t B$b');
        }
      }
    });

    test('a brighter sky never helps', () {
      for (final TargetPhotometry t in targets) {
        for (final Instrument i in <Instrument>[eye, binoculars, scope200]) {
          double previous = double.infinity;
          for (int b = 1; b <= 9; b++) {
            final double m = margin(t, i, b);
            expect(m, lessThanOrEqualTo(previous + 1e-9));
            previous = m;
          }
        }
      }
    });

    test('lower altitude never helps', () {
      double previous = double.infinity;
      for (double alt = 90; alt > 0; alt -= 5) {
        final Observability o = ObservabilityModel.score(
          target: m51,
          altitudeDeg: alt,
          darkSky: SkyBrightness.fromBortle(4),
          sunAltitudeDeg: -30,
          instrument: scope200,
        );
        expect(o.score, lessThanOrEqualTo(previous + 1e-9));
        previous = o.score;
      }
    });
  });

  group('score', () {
    test('point source margin is limiting magnitude minus extincted mag', () {
      final SkyBrightness sky = SkyBrightness.fromBortle(4);
      final Observability o = ObservabilityModel.score(
        target: star6,
        altitudeDeg: 90,
        darkSky: sky,
        sunAltitudeDeg: -30,
        instrument: eye,
      );
      // Kasten–Young air mass at the zenith is 0.9997, not exactly 1.
      expect(o.sky!.mpsas, closeTo(sky.mpsas, 1e-9));
      expect(o.limitingMagnitude, closeTo(sky.nakedEyeLimitingMagnitude, 1e-9));
      expect(o.marginMag, closeTo(sky.nakedEyeLimitingMagnitude - 6, 1e-3));
    });

    test('0 below the horizon and below the minimum altitude', () {
      final Observability below = ObservabilityModel.score(
        target: m13,
        altitudeDeg: -5,
        darkSky: SkyBrightness.fromBortle(2),
        sunAltitudeDeg: -30,
        instrument: scope200,
      );
      expect(below.score, 0);
      expect(below.marginMag, isNull);
      expect(below.sky, isNull);
      expect(below.limitingFactor, LimitingFactor.altitude);

      final Observability low = ObservabilityModel.score(
        target: m13,
        altitudeDeg: 8,
        darkSky: SkyBrightness.fromBortle(2),
        sunAltitudeDeg: -30,
        instrument: scope200,
      );
      expect(low.score, 0);
      expect(low.marginMag, isNotNull);
      expect(low.limitingFactor, LimitingFactor.altitude);
    });

    test('a well-placed easy target scores near 100', () {
      final Observability o = ObservabilityModel.score(
        target: m13,
        altitudeDeg: 70,
        darkSky: SkyBrightness.fromBortle(3),
        sunAltitudeDeg: -30,
        instrument: scope200,
      );
      expect(o.score, greaterThan(95));
      expect(o.limitingFactor, LimitingFactor.none);
    });

    test('altitude factor: smoothstep from the minimum to 40°', () {
      expect(ObservabilityModel.altitudeFactor(10, 10), 0);
      expect(ObservabilityModel.altitudeFactor(25, 10), closeTo(0.5, 1e-12));
      expect(ObservabilityModel.altitudeFactor(40, 10), 1);
      expect(ObservabilityModel.altitudeFactor(80, 10), 1);
      expect(ObservabilityModel.altitudeFactor(25, 20), lessThan(0.5));
    });
  });

  group('limiting factor', () {
    Observability m101With({
      int bortle = 2,
      double sun = -30,
      MoonGeometry? moon,
      Instrument? instrument,
    }) => ObservabilityModel.score(
      target: m101,
      altitudeDeg: 60,
      darkSky: SkyBrightness.fromBortle(bortle),
      sunAltitudeDeg: sun,
      instrument: instrument ?? scope200,
      moon: moon,
    );

    test('twilight', () {
      final Observability o = m101With(sun: -8);
      expect(o.limitingFactor, LimitingFactor.twilight);
      expect(o.score, lessThan(5));
    });

    test('moonlight', () {
      final Observability dark = m101With();
      final Observability moonlit = m101With(
        moon: const MoonGeometry(
          altitudeDeg: 50,
          phaseAngleDeg: 10,
          separationDeg: 40,
        ),
      );
      expect(moonlit.limitingFactor, LimitingFactor.moonlight);
      expect(moonlit.score, lessThan(dark.score / 3));
      expect(moonlit.sky!.moonNl, greaterThan(moonlit.sky!.darkNl));
    });

    test('a Moon below the horizon changes nothing', () {
      final Observability dark = m101With();
      final Observability set = m101With(
        moon: const MoonGeometry(
          altitudeDeg: -10,
          phaseAngleDeg: 0,
          separationDeg: 70,
        ),
      );
      expect(set.score, closeTo(dark.score, 1e-9));
    });

    test('light pollution: a darker site would show it', () {
      expect(m101With(bortle: 8).limitingFactor, LimitingFactor.skyBrightness);
    });

    test('aperture: too faint even under a pristine sky', () {
      final Observability o = ObservabilityModel.score(
        target: faintGalaxy,
        altitudeDeg: 60,
        darkSky: SkyBrightness.fromBortle(1),
        sunAltitudeDeg: -30,
        instrument: scope80,
      );
      expect(o.limitingFactor, LimitingFactor.aperture);
    });
  });
}
