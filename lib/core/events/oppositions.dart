// Superior planet oppositions (衝日) computed via Astronomy Engine's relative
// ecliptic longitude solver.

import 'dart:math' as math;

import '../astro/astro_engine.dart';
import '../astro/types.dart';

/// A planetary opposition event (Mars, Jupiter, Saturn, Uranus, or Neptune).
class OppositionEvent {
  OppositionEvent({
    required this.body,
    required DateTime timeUtc,
    required this.distanceAu,
    required this.magnitude,
    required this.apparentDiameterArcsec,
  }) : timeUtc = timeUtc.toUtc();

  final Body body;

  /// Exact UTC instant of ecliptic opposition (relative longitude = 0°).
  final DateTime timeUtc;

  /// Earth–planet distance in AU at opposition.
  final double distanceAu;

  /// Visual magnitude at opposition.
  final double magnitude;

  /// Apparent equatorial angular diameter of the planet's disc in arcseconds.
  final double apparentDiameterArcsec;
}

/// Computes upcoming oppositions of the superior planets.
abstract final class OppositionCalculator {
  /// Superior planets observable at opposition.
  static const List<Body> superiorPlanets = <Body>[
    Body.mars,
    Body.jupiter,
    Body.saturn,
    Body.uranus,
    Body.neptune,
  ];

  static const double _auKm = 149597870.7;

  // IAU equatorial radii in km (Archinal et al. 2018).
  static const Map<Body, double> _equatorialRadiusKm = <Body, double>{
    Body.mars: 3396.19,
    Body.jupiter: 71492.0,
    Body.saturn: 60268.0,
    Body.uranus: 25559.0,
    Body.neptune: 24764.0,
    Body.pluto: 1188.3,
  };

  /// Finds all oppositions of [planets] occurring within `[fromUtc, toUtc]`.
  static List<OppositionEvent> search(
    DateTime fromUtc,
    DateTime toUtc, {
    List<Body> planets = superiorPlanets,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start)) {
      return const <OppositionEvent>[];
    }

    // Geocentric distance is almost identical to topocentric for outer planets
    // (< 0.0001 AU); use equator/prime-meridian observer for position distance.
    const Observer refObserver = Observer(latitudeDeg: 0, longitudeDeg: 0);
    final List<OppositionEvent> events = <OppositionEvent>[];

    for (final Body body in planets) {
      if (!superiorPlanets.contains(body) && body != Body.pluto) {
        continue;
      }
      DateTime cursor = start;
      while (!cursor.isAfter(end)) {
        final DateTime oppTime = AstroEngine.searchRelativeLongitude(
          body,
          0.0,
          cursor,
        );
        if (oppTime.isAfter(end)) {
          break;
        }
        final BodyPosition pos = AstroEngine.position(
          body,
          oppTime,
          refObserver,
          refraction: false,
        );
        final Illumination illum = AstroEngine.illumination(body, oppTime);
        final double radiusKm = _equatorialRadiusKm[body] ?? 0.0;
        final double diamArcsec = radiusKm > 0 && pos.distanceAu > 0
            ? 2.0 *
                  math.asin(radiusKm / (pos.distanceAu * _auKm)) *
                  (180.0 / math.pi) *
                  3600.0
            : 0.0;

        events.add(
          OppositionEvent(
            body: body,
            timeUtc: oppTime,
            distanceAu: pos.distanceAu,
            magnitude: illum.magnitude,
            apparentDiameterArcsec: diamArcsec,
          ),
        );
        // Synodic period of Mars is ~780 d, outer planets ~366–399 d.
        // Stepping 30 days safely clears the current opposition.
        cursor = oppTime.add(const Duration(days: 30));
      }
    }

    events.sort(
      (OppositionEvent a, OppositionEvent b) => a.timeUtc.compareTo(b.timeUtc),
    );
    return events;
  }
}
