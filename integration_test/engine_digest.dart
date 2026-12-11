// A fixed set of engine outputs used to show that every platform build
// (Windows x64 / MSVC, Android / clang, the Linux CI host) computes the same
// numbers. The golden values live in engine_digest_golden.dart and are
// regenerated with:
//
//   flutter test test/engine_digest_test.dart --dart-define=UPDATE_DIGEST=true
//
// Accuracy against an independent ephemeris is checked elsewhere
// (test/core/astro/reference_test.dart); this file only checks consistency.

import 'dart:typed_data';

import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/features/debug/ephemeris_report.dart';

/// What kind of quantity a digest entry is; decides its tolerance.
enum DigestKind {
  /// Degrees or hours of angle.
  angle,

  /// Seconds since the Unix epoch.
  time,

  /// Dimensionless (distance in AU, magnitude, fraction).
  scalar,
}

/// Allowed difference between platforms for each kind.
///
/// Far below what the app displays (0.1″, 1 s) yet loose enough for the
/// last-bit differences between compilers' maths libraries.
const Map<DigestKind, double> digestTolerance = <DigestKind, double>{
  DigestKind.angle: 1e-6, // 0.0036″ in degrees, 0.054″ in hours of RA.
  DigestKind.time: 1,
  DigestKind.scalar: 1e-7,
};

/// One named number. `value` is null when the event does not happen.
typedef DigestEntry = ({String key, DigestKind kind, double? value});

typedef _Site = ({String name, Observer observer, Duration offset});

const List<_Site> _sites = <_Site>[
  (
    name: 'taipei',
    observer: Observer(
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 10,
    ),
    offset: Duration(hours: 8),
  ),
  (
    name: 'sydney',
    observer: Observer(
      latitudeDeg: -33.868,
      longitudeDeg: 151.209,
      elevationM: 20,
    ),
    offset: Duration(hours: 11),
  ),
  (
    name: 'tromso',
    observer: Observer(
      latitudeDeg: 69.649,
      longitudeDeg: 18.956,
      elevationM: 10,
    ),
    offset: Duration(hours: 1),
  ),
];

final List<DateTime> _times = <DateTime>[
  DateTime.utc(2026, 12, 11, 13),
  DateTime.utc(2027, 6, 21, 2, 30),
];

/// A few bright stars and deep-sky objects (J2000 RA hours, Dec degrees).
const List<({String name, double ra, double dec})> _fixed =
    <({String name, double ra, double dec})>[
      (name: 'sirius', ra: 6.752477, dec: -16.716116),
      (name: 'vega', ra: 18.615649, dec: 38.783689),
      (name: 'polaris', ra: 2.530301, dec: 89.264109),
      (name: 'm42', ra: 5.588139, dec: -5.391111),
      (name: 'acrux', ra: 12.443311, dec: -63.099092),
    ];

double? _epoch(DateTime? t) =>
    t == null ? null : t.millisecondsSinceEpoch / 1000;

/// Computes every digest entry. Deterministic and Flutter-free.
List<DigestEntry> computeEngineDigest() {
  final List<DigestEntry> out = <DigestEntry>[];
  void add(String key, DigestKind kind, double? value) =>
      out.add((key: key, kind: kind, value: value));

  for (final _Site s in _sites) {
    for (final DateTime t in _times) {
      final String p = '${s.name}@${t.toIso8601String()}';
      final EphemerisReport r = EphemerisReport.compute(
        s.observer,
        t,
        s.offset,
      );
      for (final EphemerisRow row in r.rows) {
        final String b = '$p/${row.body.name}';
        add('$b/ra', DigestKind.angle, row.position.ofDate.raHours);
        add('$b/dec', DigestKind.angle, row.position.ofDate.decDeg);
        add('$b/az', DigestKind.angle, row.position.horizontal.azimuthDeg);
        add('$b/alt', DigestKind.angle, row.position.horizontal.altitudeDeg);
        add('$b/dist', DigestKind.scalar, row.position.distanceAu);
        add('$b/mag', DigestKind.scalar, row.magnitude);
        add('$b/illum', DigestKind.scalar, row.illuminatedFraction);
        add('$b/rise', DigestKind.time, _epoch(row.nextRise));
        add('$b/transit', DigestKind.time, _epoch(row.nextTransit.time));
        add('$b/set', DigestKind.time, _epoch(row.nextSet));
      }
      final NightWindow n = r.night;
      final Map<String, DateTime?> events = <String, DateTime?>{
        'sunset': n.sunset,
        'civilDusk': n.civilDusk,
        'nauticalDusk': n.nauticalDusk,
        'astronomicalDusk': n.astronomicalDusk,
        'solarMidnight': n.solarMidnight,
        'astronomicalDawn': n.astronomicalDawn,
        'nauticalDawn': n.nauticalDawn,
        'civilDawn': n.civilDawn,
        'sunrise': n.sunrise,
      };
      for (final MapEntry<String, DateTime?> e in events.entries) {
        add('$p/night/${e.key}', DigestKind.time, _epoch(e.value));
      }
      add('$p/night/sunLowest', DigestKind.angle, n.sunAltitudeAtMidnightDeg);
      add('$p/lunar/phase', DigestKind.angle, r.moon.phaseAngleDeg);
      add('$p/lunar/illum', DigestKind.scalar, r.moon.illuminatedFraction);
      add('$p/lunar/nextQuarter', DigestKind.time, _epoch(r.nextQuarter.time));

      final ({Float64List azimuthDeg, Float64List altitudeDeg})
      h = AstroEngine.fixedHorizon(
        Float64List.fromList(<double>[
          for (final ({String name, double ra, double dec}) f in _fixed) f.ra,
        ]),
        Float64List.fromList(<double>[
          for (final ({String name, double ra, double dec}) f in _fixed) f.dec,
        ]),
        t,
        s.observer,
      );
      for (int i = 0; i < _fixed.length; i++) {
        add('$p/${_fixed[i].name}/az', DigestKind.angle, h.azimuthDeg[i]);
        add('$p/${_fixed[i].name}/alt', DigestKind.angle, h.altitudeDeg[i]);
      }
    }
  }
  return out;
}

/// Differences between [digest] and [golden], one line each; empty when
/// every entry is within [digestTolerance].
List<String> compareEngineDigest(
  List<DigestEntry> digest,
  Map<String, double?> golden,
) {
  final List<String> problems = <String>[];
  final Set<String> seen = <String>{};
  for (final DigestEntry e in digest) {
    seen.add(e.key);
    if (!golden.containsKey(e.key)) {
      problems.add('${e.key}: not in golden');
      continue;
    }
    final double? want = golden[e.key];
    final double? got = e.value;
    if (want == null || got == null) {
      if (want != got) {
        problems.add('${e.key}: golden $want, got $got');
      }
      continue;
    }
    final double diff = (got - want).abs();
    if (!(diff <= digestTolerance[e.kind]!)) {
      problems.add('${e.key}: golden $want, got $got (Δ $diff)');
    }
  }
  for (final String k in golden.keys) {
    if (!seen.contains(k)) {
      problems.add('$k: missing from digest');
    }
  }
  return problems;
}

/// Largest difference per kind, for the device report.
Map<String, double> worstDigestDifference(
  List<DigestEntry> digest,
  Map<String, double?> golden,
) {
  final Map<String, double> worst = <String, double>{
    for (final DigestKind k in DigestKind.values) k.name: 0,
  };
  for (final DigestEntry e in digest) {
    final double? want = golden[e.key];
    final double? got = e.value;
    if (want == null || got == null) {
      continue;
    }
    final double d = (got - want).abs();
    if (d > worst[e.kind.name]!) {
      worst[e.kind.name] = d;
    }
  }
  return worst;
}

/// Dart source for engine_digest_golden.dart.
String engineDigestGoldenSource(List<DigestEntry> digest) {
  final StringBuffer b = StringBuffer()
    ..writeln('// GENERATED by test/engine_digest_test.dart with')
    ..writeln('// --dart-define=UPDATE_DIGEST=true. Do not edit by hand.')
    ..writeln()
    ..writeln('const Map<String, double?> engineDigestGolden =')
    ..writeln('    <String, double?>{');
  for (final DigestEntry e in digest) {
    b.writeln("      '${e.key}': ${e.value},");
  }
  b.writeln('    };');
  return b.toString();
}
