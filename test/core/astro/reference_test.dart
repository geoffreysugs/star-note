// Compares the engine with an independent implementation (Skyfield + JPL
// DE421, see tool/astro_reference/generate.py). Acceptance criteria from
// docs/PROJECT_PLAN.md P0: positions within 1 arcminute, Sun rise/set and
// twilight within 1 minute.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';

const double _arcminDeg = 1 / 60;
const Duration _eventTolerance = Duration(minutes: 1);

/// Great-circle distance between two horizontal positions, in degrees.
double _skyDistance(double az1, double alt1, double az2, double alt2) =>
    angularSeparationDeg(
      Equatorial(az1 / 15, alt1),
      Equatorial(az2 / 15, alt2),
    );

Map<String, Object?> _load() {
  final File f = File('test/fixtures/astro_reference.json');
  return jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
}

Observer _observer(Map<String, Object?> c) => Observer(
  latitudeDeg: (c['lat']! as num).toDouble(),
  longitudeDeg: (c['lon']! as num).toDouble(),
  elevationM: (c['elev']! as num).toDouble(),
);

void main() {
  final Map<String, Object?> data = _load();
  final List<Map<String, Object?>> cases = (data['cases']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final List<Map<String, Object?>> nights = (data['nights']! as List<Object?>)
      .cast<Map<String, Object?>>();

  test('solar-system bodies within 1 arcminute (${cases.length} cases)', () {
    double worst = 0;
    String worstWhere = '';
    for (final Map<String, Object?> c in cases) {
      final Observer o = _observer(c);
      final DateTime t = DateTime.parse(c['time']! as String);
      final Map<String, Object?> bodies = c['bodies']! as Map<String, Object?>;
      for (final MapEntry<String, Object?> e in bodies.entries) {
        final Map<String, Object?> ref = e.value! as Map<String, Object?>;
        final Horizontal h = AstroEngine.position(
          Body.values.byName(e.key),
          t,
          o,
          refraction: false,
        ).horizontal;
        final double err = _skyDistance(
          h.azimuthDeg,
          h.altitudeDeg,
          (ref['az']! as num).toDouble(),
          (ref['alt']! as num).toDouble(),
        );
        if (err > worst) {
          worst = err;
          worstWhere = '${e.key} @ ${c['site']} ${c['time']}';
        }
      }
    }
    // ignore: avoid_print
    print('bodies: worst ${(worst * 3600).toStringAsFixed(1)}" ($worstWhere)');
    expect(worst, lessThan(_arcminDeg), reason: worstWhere);
  });

  test('catalogue objects within 1 arcminute', () {
    double worst = 0;
    String worstWhere = '';
    for (final Map<String, Object?> c in cases) {
      final List<Map<String, Object?>> stars = (c['stars']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
          AstroEngine.fixedHorizon(
            Float64List.fromList(<double>[
              for (final Map<String, Object?> s in stars)
                (s['ra']! as num).toDouble(),
            ]),
            Float64List.fromList(<double>[
              for (final Map<String, Object?> s in stars)
                (s['dec']! as num).toDouble(),
            ]),
            DateTime.parse(c['time']! as String),
            _observer(c),
            refraction: false,
          );
      for (int i = 0; i < stars.length; i++) {
        final double err = _skyDistance(
          h.azimuthDeg[i],
          h.altitudeDeg[i],
          (stars[i]['az']! as num).toDouble(),
          (stars[i]['alt']! as num).toDouble(),
        );
        if (err > worst) {
          worst = err;
          worstWhere = '${stars[i]['name']} @ ${c['site']} ${c['time']}';
        }
      }
    }
    // ignore: avoid_print
    print('stars: worst ${(worst * 3600).toStringAsFixed(1)}" ($worstWhere)');
    expect(worst, lessThan(_arcminDeg), reason: worstWhere);
  });

  test('moon phase within 0.05°', () {
    for (final Map<String, Object?> c in cases) {
      final double ours = AstroEngine.moonPhaseDeg(
        DateTime.parse(c['time']! as String),
      );
      final double ref = (c['moon_phase']! as num).toDouble();
      double d = (ours - ref).abs() % 360;
      d = math.min(d, 360 - d);
      expect(d, lessThan(0.05), reason: '${c['site']} ${c['time']}');
    }
  });

  test(
    'sunset, twilight and sunrise within 1 minute (${nights.length} nights)',
    () {
      const Map<String, String> fields = <String, String>{
        'sunset': 'sunset',
        'civil_dusk': 'civilDusk',
        'nautical_dusk': 'nauticalDusk',
        'astronomical_dusk': 'astronomicalDusk',
        'astronomical_dawn': 'astronomicalDawn',
        'nautical_dawn': 'nauticalDawn',
        'civil_dawn': 'civilDawn',
        'sunrise': 'sunrise',
      };
      Duration worst = Duration.zero;
      String worstWhere = '';
      final List<String> failures = <String>[];
      for (final Map<String, Object?> n in nights) {
        final NightWindow w = NightWindow.compute(
          _observer(n),
          DateTime.parse(n['start']! as String),
        );
        final Map<String, DateTime?> ours = <String, DateTime?>{
          'sunset': w.sunset,
          'civilDusk': w.civilDusk,
          'nauticalDusk': w.nauticalDusk,
          'astronomicalDusk': w.astronomicalDusk,
          'astronomicalDawn': w.astronomicalDawn,
          'nauticalDawn': w.nauticalDawn,
          'civilDawn': w.civilDawn,
          'sunrise': w.sunrise,
        };
        for (final MapEntry<String, String> f in fields.entries) {
          final String? refIso = n[f.key] as String?;
          final DateTime? mine = ours[f.value];
          final String where = '${n['site']} ${n['start']} ${f.key}';
          if (refIso == null || mine == null) {
            if (refIso != mine?.toIso8601String()) {
              failures.add('$where: reference=$refIso ours=$mine');
            }
            continue;
          }
          final Duration d = mine.difference(DateTime.parse(refIso)).abs();
          if (d > worst) {
            worst = d;
            worstWhere = where;
          }
        }
      }
      // ignore: avoid_print
      print('nights: worst ${worst.inSeconds}s ($worstWhere)');
      expect(failures, isEmpty);
      expect(worst, lessThan(_eventTolerance), reason: worstWhere);
    },
  );

  test('darkness classification matches the events that exist', () {
    for (final Map<String, Object?> n in nights) {
      final NightWindow w = NightWindow.compute(
        _observer(n),
        DateTime.parse(n['start']! as String),
      );
      final bool refHasAstroNight = n['astronomical_dusk'] != null;
      expect(
        w.darkness == Darkness.astronomical,
        refHasAstroNight,
        reason: '${n['site']} ${n['start']}',
      );
    }
  });
}
