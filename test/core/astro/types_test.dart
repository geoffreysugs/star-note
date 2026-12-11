import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';

void main() {
  group('airmass (Kasten & Young 1989)', () {
    test('zenith is 1, published table values', () {
      expect(airmass(90), closeTo(1.0, 1e-3));
      expect(airmass(30), closeTo(1.995, 5e-3));
      expect(airmass(10), closeTo(5.60, 0.02));
      // 1 / (0.50572 × 6.07995^-1.6364) at the true horizon.
      expect(airmass(0.0001), closeTo(37.92, 0.02));
    });

    test('undefined at or below the horizon', () {
      expect(airmass(0), isNull);
      expect(airmass(-5), isNull);
    });
  });

  group('angular separation', () {
    test('known pairs', () {
      // Pole to equator.
      expect(
        angularSeparationDeg(const Equatorial(0, 90), const Equatorial(7, 0)),
        closeTo(90, 1e-9),
      );
      // Antipodes stay exact.
      expect(
        angularSeparationDeg(const Equatorial(0, 0), const Equatorial(12, 0)),
        closeTo(180, 1e-9),
      );
      // Tiny separation: 1 arcsecond in declination.
      expect(
        angularSeparationDeg(
          const Equatorial(5, 10),
          const Equatorial(5, 10 + 1 / 3600),
        ),
        closeTo(1 / 3600, 1e-12),
      );
      // Alnitak to Mintaka (Orion's belt), about 2.74°.
      expect(
        angularSeparationDeg(
          const Equatorial(5.679313, -1.942572),
          const Equatorial(5.533445, -0.299092),
        ),
        closeTo(2.74, 0.02),
      );
    });
  });

  test('Moon state: full moon is lit, near 180°, waning after', () {
    const Observer taipei = Observer(latitudeDeg: 25.03, longitudeDeg: 121.57);
    final ({int quarter, DateTime time}) next = AstroEngine.nextMoonQuarter(
      DateTime.utc(2026, 12, 2),
    );
    DateTime full = next.time;
    int q = next.quarter;
    while (q != 2) {
      final ({int quarter, DateTime time}) n = AstroEngine.nextMoonQuarter(
        full.add(const Duration(hours: 1)),
      );
      q = n.quarter;
      full = n.time;
    }
    final MoonState m = MoonState.at(full, taipei);
    expect(m.phaseAngleDeg, closeTo(180, 0.01));
    expect(m.illuminatedFraction, greaterThan(0.99));
    final MoonState later = MoonState.at(
      full.add(const Duration(days: 2)),
      taipei,
    );
    expect(later.isWaxing, isFalse);
    // The Moon is 0° from itself.
    expect(m.separationFromDeg(m.position.j2000), closeTo(0, 1e-9));
  });

  test('bulk work runs inside a background isolate', () async {
    final double alt = await Isolate.run(() {
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
          AstroEngine.fixedHorizon(
            Float64List.fromList(<double>[2.530301]),
            Float64List.fromList(<double>[89.264109]),
            DateTime.utc(2026, 12, 21, 14),
            const Observer(latitudeDeg: 25.03, longitudeDeg: 121.57),
          );
      return h.altitudeDeg[0];
    });
    // Polaris sits near the observer's latitude.
    expect(alt, closeTo(25.03, 1.2));
  });

  test('polar day and polar night are recognised', () {
    const Observer svalbard = Observer(latitudeDeg: 78.22, longitudeDeg: 15.63);
    final NightWindow summer = NightWindow.compute(
      svalbard,
      DateTime.utc(2026, 6, 21, 11),
    );
    expect(summer.darkness, Darkness.polarDay);
    expect(summer.darkestPeriod, isNull);
    expect(summer.sunset, isNull);

    final NightWindow winter = NightWindow.compute(
      svalbard,
      DateTime.utc(2026, 12, 21, 11),
    );
    expect(winter.darkness, Darkness.astronomical);
    expect(winter.isPolarNight, isTrue);
    expect(winter.darkestPeriod, isNotNull);
  });
}
