// Jupiter, Saturn and Moon details against independent sources.
//
// Largest differences measured when written: moons 1.03", System II 0.42°,
// System III 0.064°, ring tilt 0.005°, Moon sub-points 0.007°.
//
// * JPL Horizons (https://ssd.jpl.nasa.gov/horizons/, queried 2026-12-22,
//   ephemerides jup365/DE441): satellite offsets (quantity 6), visibility
//   codes (12), angular diameter (13), sub-observer (14) and sub-solar (15)
//   points. Topocentric, 121.565° E 25.033° N 10 m.
// * IMCCE JGRS (https://ssp.imcce.fr/webservices/vo-tools/jgrs/, queried
//   2026-12-22): "SEP long", the System II longitude facing the Earth.
// * Project Pluto's closed formula for the System II central meridian,
//   https://projectpluto.com/grs_form.htm.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/moon_features.dart';
import 'package:star_note/core/astro/planet_details.dart';
import 'package:star_note/core/astro/types.dart';

const Observer _taipei = Observer(
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  elevationM: 10,
);

const double _d2r = math.pi / 180;

/// Signed difference of two angles, -180..180.
double _turn(double a, double b) => (a - b + 540) % 360 - 180;

DateTime _utc(String s) => DateTime.parse('${s.replaceFirst(' ', 'T')}Z');

/// Horizons X, Y in arcseconds (east, north) and visibility code, per moon.
typedef _Sky = (double, double, String);

const Map<String, List<_Sky>> _moons = <String, List<_Sky>>{
  '2026-12-22 16:00': <_Sky>[
    (-26.401, 11.751, '*'),
    (-11.956, 8.189, 't'),
    (289.244, -118.810, '*'),
    (412.570, -169.718, '*'),
  ],
  '2027-01-05 18:00': <_Sky>[
    (-0.304, 1.224, 't'),
    (25.432, -6.693, '*'),
    (294.339, -120.402, '*'),
    (-10.463, -1.966, 'O'),
  ],
  '2027-01-05 20:00': <_Sky>[
    (-34.973, 15.218, '*'),
    (-2.077, 4.408, 't'),
    (297.909, -121.669, '*'),
    (6.066, -8.576, 'O'),
  ],
  '2027-01-06 14:00': <_Sky>[
    (-21.414, 7.573, 'u'),
    (-183.122, 74.475, '*'),
    (258.616, -104.006, '*'),
    (152.927, -67.024, '*'),
  ],
  '2027-01-06 16:00': <_Sky>[
    (13.378, -6.522, 'O'),
    (-187.622, 75.761, '*'),
    (246.710, -98.996, '*'),
    (168.749, -73.288, '*'),
  ],
  '2027-01-07 12:00': <_Sky>[
    (7.455, -1.909, 't'),
    (-32.072, 9.418, 'u'),
    (67.728, -25.100, '*'),
    (315.872, -131.159, '*'),
  ],
  '2027-03-15 14:00': <_Sky>[
    (50.675, -17.944, '*'),
    (-125.405, 43.550, '*'),
    (-232.422, 84.632, '*'),
    (421.843, -155.490, '*'),
  ],
};

/// Jupiter angular diameter (arcsec) from the same queries.
const Map<String, double> _diameter = <String, double>{
  '2026-12-22 16:00': 41.76065,
  '2027-01-05 18:00': 43.27683,
  '2027-01-05 20:00': 43.28496,
  '2027-01-06 14:00': 43.35744,
  '2027-01-06 16:00': 43.36561,
  '2027-01-07 12:00': 43.44475,
  '2027-03-15 14:00': 43.56598,
};

const Map<String, MoonEvent> _events = <String, MoonEvent>{
  '*': MoonEvent.clear,
  't': MoonEvent.transit,
  'O': MoonEvent.occulted,
  'u': MoonEvent.eclipsed,
};

void main() {
  test('Galilean moons match JPL Horizons', () {
    _moons.forEach((String when, List<_Sky> expected) {
      final JupiterView view = JupiterView.at(_utc(when), _taipei);
      final double radius = _diameter[when]! / 2;
      expect(view.angularRadiusArcsec, closeTo(radius, 0.05), reason: when);
      for (int i = 0; i < 4; i++) {
        final JupiterMoonPosition m = view.moons[i];
        final double dx = m.eastRadii * radius - expected[i].$1;
        final double dy = m.northRadii * radius - expected[i].$2;
        final double error = math.sqrt(dx * dx + dy * dy);
        // 1.5" is under a tenth of Jupiter's radius.
        expect(error, lessThan(1.5), reason: '$when ${m.moon.name}');
        expect(
          m.event,
          _events[expected[i].$3],
          reason: '$when ${m.moon.name}',
        );
      }
    });
  });

  test('System II central meridian matches the IMCCE', () {
    const Map<String, double> sep = <String, double>{
      '2024-12-01 12:00': 91.82,
      '2025-12-01 12:00': 181.16,
      '2026-03-01 12:00': 33.95,
      '2026-06-01 12:00': 163.09,
      '2026-09-01 12:00': 287.13,
      '2026-12-22 12:00': 191.71,
    };
    // Geocentre to surface changes this by under 0.001°.
    const Observer equator = Observer(latitudeDeg: 0, longitudeDeg: 0);
    sep.forEach((String when, double expected) {
      final double error = _turn(
        jupiterCentralMeridianII(_utc(when), equator),
        expected,
      );
      // 0.5° of longitude is 50 seconds of rotation.
      expect(error.abs(), lessThan(0.5), reason: when);
    });
  });

  test('System III central meridian matches JPL Horizons', () {
    // Checks the light time and body-fixed geometry System II shares.
    const Map<String, double> horizons = <String, double>{
      '2026-12-22 16:00': 319.442142,
      '2027-01-05 18:00': 341.078923,
      '2027-01-05 20:00': 53.634381,
      '2027-01-06 14:00': 346.631274,
      '2027-03-15 14:00': 150.993957,
    };
    horizons.forEach((String when, double expected) {
      final DateTime t = _utc(when);
      final ({Vector3 vector, Duration lightTime}) jupiter =
          AstroEngine.bodyVector(Body.jupiter, t, _taipei);
      final RotationAxis axis = AstroEngine.rotationAxis(
        Body.jupiter,
        t.subtract(jupiter.lightTime),
      );
      final double west = -bodyCoordinates(
        -jupiter.vector,
        axis.north,
        axis.spinDeg,
      ).eastLonDeg;
      final double error = _turn(west, expected).abs();
      // 0.1° is ten seconds of rotation.
      expect(error, lessThan(0.1), reason: when);
    });
  });

  test('Great Red Spot transits agree with an independent meridian', () {
    // Project Pluto: System II central meridian from the Julian Day (UT).
    double pluto(DateTime t) {
      final double jd =
          t.millisecondsSinceEpoch / Duration.millisecondsPerDay + 2440587.5;
      final double mean = (jd - 2455636.938) * 360 / 4332.89709;
      final double centre = 5.55 * math.sin(mean * _d2r);
      final double angle = (jd - 2451870.628) * 360 / 398.884 - centre;
      return (181.62 +
              870.1869147 * jd +
              11 * math.sin(angle * _d2r) +
              5 * math.cos(angle * _d2r) -
              1.25 * math.cos(mean * _d2r) -
              centre) %
          360;
    }

    final DateTime from = DateTime.utc(2026, 12, 22, 9);
    final List<DateTime> transits = GreatRedSpot.transits(
      from,
      from.add(const Duration(days: 2)),
      _taipei,
    );
    // A rotation takes 9 h 56 min: five transits in 48 h.
    expect(transits.length, inInclusiveRange(4, 5));
    for (final DateTime t in transits) {
      final double error = _turn(pluto(t), GreatRedSpot.longitudeDeg(t));
      // The formula itself strays up to 2.3° from the IMCCE values above;
      // 3° is five minutes of rotation.
      expect(error.abs(), lessThan(3), reason: '$t');
    }
    for (int i = 1; i < transits.length; i++) {
      expect(
        transits[i].difference(transits[i - 1]).inMinutes,
        inInclusiveRange(594, 598),
      );
    }
  });

  test('the spot drifts from its measured longitude and then expires', () {
    final DateTime epoch = GreatRedSpot.epoch;
    expect(GreatRedSpot.longitudeDeg(epoch), 87);
    expect(
      GreatRedSpot.longitudeDeg(epoch.add(const Duration(days: 300))),
      closeTo(104.5, 1e-6),
    );
    final DateTime late = epoch.add(const Duration(days: 400));
    expect(GreatRedSpot.isUsable(late), isFalse);
    expect(
      GreatRedSpot.transits(late, late.add(const Duration(days: 1)), _taipei),
      isEmpty,
    );
  });

  test('Saturn ring tilt matches JPL Horizons sub-observer latitude', () {
    // Horizons gives planetodetic latitude on a 60268 x 54364 km spheroid;
    // the ring-plane angle is the planetocentric one.
    const Map<String, double> detic = <String, double>{
      '2020-07-20 14:00': 26.063245,
      '2025-01-01 12:00': 5.204888,
      '2025-06-01 20:00': -3.834073,
      '2026-12-22 12:00': -7.596885,
      '2027-10-05 16:00': -16.177016,
      '2032-12-20 16:00': -31.131308,
    };
    const double ratio = 54364 / 60268;
    detic.forEach((String when, double lat) {
      final double centric =
          math.atan(ratio * ratio * math.tan(lat * _d2r)) / _d2r;
      final double error = saturnRingTiltDeg(_utc(when), _taipei) - centric;
      expect(error.abs(), lessThan(0.05), reason: when);
    });
  });

  // Sub-observer lon/lat then sub-solar lon/lat, east positive.
  const Map<String, (double, double, double, double)> horizonsMoon =
      <String, (double, double, double, double)>{
        '2026-12-18 12:00': (351.684931, -4.857412, 66.952882, -1.313600),
        '2026-12-22 14:00': (356.536416, -6.344899, 17.400353, -1.227465),
        '2027-01-15 11:00': (351.812305, -5.728572, 87.027977, -0.734791),
        '2027-03-28 20:00': (3.536390, 6.153443, 286.505175, 1.210365),
        '2027-06-12 12:00': (5.824790, 5.781102, 82.656615, 1.223532),
        '2027-09-08 11:00': (5.831613, 5.706558, 87.947432, -0.911797),
      };

  test('sub-observer and sub-solar points on the Moon match Horizons', () {
    horizonsMoon.forEach((String when, (double, double, double, double) h) {
      final MoonFace face = MoonFace.at(_utc(when), _taipei);
      for (final double error in <double>[
        _turn(face.earthLonDeg, h.$1),
        face.earthLatDeg - h.$2,
        _turn(face.sunLonDeg, h.$3),
        face.sunLatDeg - h.$4,
      ]) {
        // Horizons uses the DE mean-Earth frame, the engine the IAU series.
        expect(error.abs(), lessThan(0.05), reason: when);
      }
    });
  });

  test('terminator features are the ones Horizons puts in low sunlight', () {
    horizonsMoon.forEach((String when, (double, double, double, double) h) {
      double angle(MoonFeature f, double lon, double lat) =>
          math.acos(
            math.sin(f.latDeg * _d2r) * math.sin(lat * _d2r) +
                math.cos(f.latDeg * _d2r) *
                    math.cos(lat * _d2r) *
                    math.cos((f.lonDeg - lon) * _d2r),
          ) /
          _d2r;
      final Set<String> expected = <String>{
        for (final MoonFeature f in moonFeatures)
          if (90 - angle(f, h.$3, h.$4) > 0 &&
              90 - angle(f, h.$3, h.$4) <= 12 &&
              angle(f, h.$1, h.$2) <= 65)
            f.name,
      };
      final List<TerminatorFeature> found = featuresNearTerminator(
        MoonFace.at(_utc(when), _taipei),
        limit: 100,
      );
      expect(
        <String>{for (final TerminatorFeature t in found) t.feature.name},
        expected,
        reason: when,
      );
    });
  });

  test('morning and evening sides, and sky orientation', () {
    // Waxing (18 Dec 2026): the terminator features are at sunrise; after
    // full (28 Mar 2027) they are at sunset.
    const Map<String, bool> sunrise = <String, bool>{
      '2026-12-18 12:00': true,
      '2027-03-28 20:00': false,
    };
    sunrise.forEach((String when, bool morning) {
      final MoonFace face = MoonFace.at(_utc(when), _taipei);
      final List<TerminatorFeature> found = featuresNearTerminator(face);
      expect(found, isNotEmpty);
      expect(found.every((t) => t.morning == morning), isTrue, reason: when);
    });
    // Lunar east (towards Mare Crisium) faces celestial west.
    final MoonFace face = MoonFace.at(_utc('2026-12-18 12:00'), _taipei);
    expect(face.onSky(0, 60).east, lessThan(-0.5));
    expect(face.onSky(60, 0).north, greaterThan(0.5));
  });
}
