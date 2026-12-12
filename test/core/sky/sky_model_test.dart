import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/sky/sky_model.dart';

void main() {
  group('unit conversion (Krisciunas & Schaefer 1991 eq. 1)', () {
    test('a natural dark sky of 22.0 mag/arcsec² is ~54 nL, as K&S state', () {
      expect(SkyModel.mpsasToNl(22.0), closeTo(54.0, 0.5));
    });

    test('round trip', () {
      for (final double m in <double>[4, 12, 18.5, 21.3, 22]) {
        expect(SkyModel.nlToMpsas(SkyModel.mpsasToNl(m)), closeTo(m, 1e-9));
      }
    });

    test('5 magnitudes is a factor of 100', () {
      expect(
        SkyModel.mpsasToNl(17) / SkyModel.mpsasToNl(22),
        closeTo(100, 0.5),
      );
    });
  });

  group('scattering air mass (K&S eq. 3)', () {
    test('1 at the zenith, 5 at the horizon', () {
      expect(SkyModel.scatteringAirmass(90), closeTo(1, 1e-12));
      expect(SkyModel.scatteringAirmass(0), closeTo(5, 1e-12));
    });

    test('Z = 30°: (1 − 0.96·0.25)^−½', () {
      expect(SkyModel.scatteringAirmass(60), closeTo(1.14708, 1e-5));
    });
  });

  group('moon phase conversion', () {
    test('MoonState phase → K&S phase angle', () {
      expect(MoonGeometry.fromElongationPhase(180), 0); // full
      expect(MoonGeometry.fromElongationPhase(0), 180); // new
      expect(MoonGeometry.fromElongationPhase(90), 90); // first quarter
      expect(MoonGeometry.fromElongationPhase(270), 90); // last quarter
      expect(MoonGeometry.fromElongationPhase(359), 179);
    });
  });

  group('moonlight (K&S eqs. 15, 20, 21)', () {
    // Hand evaluation of the published equations, k = 0.172 (Mauna Kea):
    // full Moon at 60° altitude, target at 60° altitude, 60° apart.
    //   I*  = 10^(−0.4·3.84)                       = 0.029107
    //   f   = 10^5.36·(1.06 + 0.25) + 10^(6.15−1.5) = 344 772
    //   X   = 1.14708 for both; 10^(−0.4·0.172·X)    = 0.83394
    //   B   = f · I* · 0.83394 · (1 − 0.83394)       = 1 390 nL
    const MoonGeometry fullAt60 = MoonGeometry(
      altitudeDeg: 60,
      phaseAngleDeg: 0,
      separationDeg: 60,
    );

    test('matches a hand evaluation of the equations', () {
      final double b = SkyModel.moonlightNl(
        moon: fullAt60,
        targetAltitudeDeg: 60,
        extinctionK: 0.172,
      );
      expect(b, closeTo(1390, 3));
    });

    test('full Moon brightens a dark sky to ~18.5 mag/arcsec²', () {
      // Observers typically read 18–19 on an SQM under a high full Moon.
      final SkyAtTarget sky = SkyModel.atTarget(
        darkSky: SkyBrightness.fromBortle(1),
        targetAltitudeDeg: 60,
        sunAltitudeDeg: -40,
        moon: fullAt60,
        extinctionK: 0.172,
      );
      expect(sky.mpsas, inInclusiveRange(18.0, 19.0));
    });

    test('nothing when the Moon or the target is below the horizon', () {
      expect(
        SkyModel.moonlightNl(
          moon: const MoonGeometry(
            altitudeDeg: -1,
            phaseAngleDeg: 0,
            separationDeg: 60,
          ),
          targetAltitudeDeg: 60,
        ),
        0,
      );
      expect(
        SkyModel.moonlightNl(moon: fullAt60, targetAltitudeDeg: -5),
        0,
      );
    });

    test('a crescent is far fainter than a full Moon', () {
      final double full = SkyModel.moonlightNl(
        moon: fullAt60,
        targetAltitudeDeg: 60,
      );
      final double crescent = SkyModel.moonlightNl(
        moon: const MoonGeometry(
          altitudeDeg: 60,
          phaseAngleDeg: 140,
          separationDeg: 60,
        ),
        targetAltitudeDeg: 60,
      );
      expect(crescent, lessThan(full / 20));
    });

    test('brighter close to the Moon; clamped inside 10°', () {
      double at(double sep) => SkyModel.moonlightNl(
        moon: MoonGeometry(
          altitudeDeg: 50,
          phaseAngleDeg: 30,
          separationDeg: sep,
        ),
        targetAltitudeDeg: 50,
      );
      expect(at(20), greaterThan(at(45)));
      expect(at(45), greaterThan(at(90)));
      expect(at(2), at(10));
    });
  });

  group('dark sky toward the target (K&S eq. 2)', () {
    test('equals the zenith value at the zenith', () {
      expect(
        SkyModel.darkSkyNl(zenithMpsas: 21, altitudeDeg: 90),
        closeTo(SkyModel.mpsasToNl(21), 1e-9),
      );
    });

    test('brighter toward the horizon', () {
      final double z = SkyModel.darkSkyNl(zenithMpsas: 21, altitudeDeg: 90);
      final double low = SkyModel.darkSkyNl(zenithMpsas: 21, altitudeDeg: 20);
      expect(low, greaterThan(z * 1.5));
    });
  });

  group('twilight', () {
    test('none once the Sun is 18° down', () {
      expect(SkyModel.twilightZenithMpsas(-18), isNull);
      expect(SkyModel.twilightZenithMpsas(-30), isNull);
    });

    test('fades monotonically through the night', () {
      double previous = 0;
      for (double h = 10; h > -18; h -= 1) {
        final double m = SkyModel.twilightZenithMpsas(h)!;
        expect(m, greaterThanOrEqualTo(previous));
        previous = m;
      }
    });

    test('dominates the sky during civil twilight, negligible near −18°', () {
      final SkyAtTarget civil = SkyModel.atTarget(
        darkSky: SkyBrightness.fromBortle(2),
        targetAltitudeDeg: 60,
        sunAltitudeDeg: -4,
      );
      expect(civil.twilightNl, greaterThan(100 * civil.darkNl));
      final SkyAtTarget late = SkyModel.atTarget(
        darkSky: SkyBrightness.fromBortle(2),
        targetAltitudeDeg: 60,
        sunAltitudeDeg: -17.5,
      );
      expect(late.twilightNl, lessThan(late.darkNl));
    });
  });

  test('components add up', () {
    final SkyAtTarget s = SkyModel.atTarget(
      darkSky: SkyBrightness.fromBortle(5),
      targetAltitudeDeg: 45,
      sunAltitudeDeg: -12,
      moon: const MoonGeometry(
        altitudeDeg: 30,
        phaseAngleDeg: 60,
        separationDeg: 70,
      ),
    );
    expect(s.totalNl, closeTo(s.darkNl + s.moonNl + s.twilightNl, 1e-9));
    expect(s.mpsas, closeTo(SkyModel.nlToMpsas(s.totalNl), 1e-12));
  });
}
