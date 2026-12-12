// Sky brightness conversions against published reference values.

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

void main() {
  group('luminance <-> mag/arcsec²', () {
    test('natural sky 22.0 mag/arcsec² is 0.171 mcd/m²', () {
      // L = 10.8e4 · 10^(−0.4 · 22) cd/m² = 1.7117e-4 cd/m².
      expect(SkyBrightness.mpsasToMcd(22.0), closeTo(0.17117, 1e-5));
      expect(SkyBrightness.mcdToMpsas(0.17117), closeTo(22.0, 1e-4));
    });

    test('round-trips', () {
      for (final double m in <double>[16, 18.5, 20, 21.3, 22]) {
        expect(
          SkyBrightness.mcdToMpsas(SkyBrightness.mpsasToMcd(m)),
          closeTo(m, 1e-9),
        );
      }
    });

    test('one magnitude is a factor 10^0.4', () {
      expect(
        SkyBrightness.mpsasToMcd(20) / SkyBrightness.mpsasToMcd(21),
        closeTo(2.5119, 1e-4),
      );
    });
  });

  group('from atlas ratio', () {
    test('no artificial light is the natural sky', () {
      final SkyBrightness s = SkyBrightness.fromArtificialRatio(0);
      expect(s.mpsas, 22.0);
      expect(s.artificialRatio, closeTo(0, 1e-12));
      expect(s.bortle, 1);
      expect(s.source, SkyBrightnessSource.atlas);
    });

    test('artificial equal to natural doubles the sky: 0.75 mag brighter', () {
      final SkyBrightness s = SkyBrightness.fromArtificialRatio(1);
      expect(s.mpsas, closeTo(22.0 - 0.7526, 1e-4));
      expect(s.artificialRatio, closeTo(1, 1e-9));
    });

    test('ratio 99 is 5 magnitudes brighter', () {
      expect(SkyBrightness.fromArtificialRatio(99).mpsas, closeTo(17.0, 1e-9));
    });

    test('rejects negative or NaN ratios', () {
      expect(
        () => SkyBrightness.fromArtificialRatio(-0.1),
        throwsArgumentError,
      );
      expect(
        () => SkyBrightness.fromArtificialRatio(double.nan),
        throwsArgumentError,
      );
    });
  });

  group('Bortle class', () {
    // SQM ranges listed with the Bortle scale (Wikipedia "Bortle scale").
    const List<(double, int)> cases = <(double, int)>[
      (22.0, 1),
      (21.99, 1),
      (21.95, 2),
      (21.89, 2),
      (21.8, 3),
      (21.69, 3),
      (21.0, 4),
      (20.49, 4),
      (20.0, 5),
      (19.5, 5),
      (19.2, 6),
      (18.94, 6),
      (18.6, 7),
      (18.38, 7),
      (18.0, 8),
      (17.8, 8),
      (17.0, 9),
    ];
    for (final (double mpsas, int expected) in cases) {
      test('$mpsas mag/arcsec² is class $expected', () {
        expect(SkyBrightness.fromSqm(mpsas).bortle, expected);
      });
    }

    test('a picked class maps back to itself', () {
      for (int c = 1; c <= 9; c++) {
        final SkyBrightness s = SkyBrightness.fromBortle(c);
        expect(s.bortle, c);
        expect(s.source, SkyBrightnessSource.userBortle);
      }
    });

    test('rejects classes outside 1..9', () {
      expect(() => SkyBrightness.fromBortle(0), throwsRangeError);
      expect(() => SkyBrightness.fromBortle(10), throwsRangeError);
    });
  });

  group('naked-eye limiting magnitude', () {
    // NELM = 7.93 − 5·log10(10^(4.316 − m/5) + 1), evaluated independently
    // (Python, double precision). Plausibility: ~6.6 under a pristine sky and
    // ~4 in a city, as the Bortle scale descriptions give.
    const List<(double, double)> cases = <(double, double)>[
      (22.0, 6.625),
      (21.0, 6.116),
      (20.0, 5.494),
      (19.0, 4.772),
      (18.0, 3.968),
    ];
    for (final (double mpsas, double nelm) in cases) {
      test('$mpsas mag/arcsec² -> NELM $nelm', () {
        expect(
          SkyBrightness.fromSqm(mpsas).nakedEyeLimitingMagnitude,
          closeTo(nelm, 0.001),
        );
      });
    }
  });

  test('SQM input outside a plausible range is rejected', () {
    expect(() => SkyBrightness.fromSqm(9), throwsArgumentError);
    expect(() => SkyBrightness.fromSqm(23.5), throwsArgumentError);
    expect(() => SkyBrightness.fromSqm(double.nan), throwsArgumentError);
  });
}
