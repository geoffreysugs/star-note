/// What a small telescope shows on Jupiter and Saturn: the Galilean moons,
/// the Great Red Spot and the tilt of the rings. The Moon is in
/// moon_features.dart.
///
/// Every function takes the moment the light is seen; the light time back to
/// the body is applied here.
library;

import 'dart:math' as math;

import 'astro_engine.dart';
import 'types.dart';

const double _d2r = math.pi / 180;
const double _kmPerAu = 149597870.7;

/// Jupiter's IAU radii (the values Astronomy Engine uses).
const double jupiterEquatorialKm = 71492;
const double jupiterPolarKm = 66854;

/// Sky directions at [direction]: unit vectors towards celestial east and
/// north, in the J2000 equatorial frame.
({Vector3 east, Vector3 north}) skyAxes(Vector3 direction) {
  final Vector3 n = direction.unit;
  final Vector3 east = const Vector3(0, 0, 1).cross(n).unit;
  return (east: east, north: n.cross(east));
}

/// Planetocentric latitude and east longitude (0..360) of the direction [v]
/// on a body whose pole is [pole] and prime meridian angle is [wDeg].
({double latDeg, double eastLonDeg}) bodyCoordinates(
  Vector3 v,
  Vector3 pole,
  double wDeg,
) {
  final ({Vector3 prime, Vector3 ninety}) frame = bodyFrame(pole, wDeg);
  final Vector3 u = v.unit;
  return (
    latDeg: math.asin(u.dot(pole).clamp(-1.0, 1.0)) / _d2r,
    eastLonDeg:
        (math.atan2(u.dot(frame.ninety), u.dot(frame.prime)) / _d2r) % 360,
  );
}

/// The body-fixed equator axes at longitude 0° and 90° east.
({Vector3 prime, Vector3 ninety}) bodyFrame(Vector3 pole, double wDeg) {
  // Ascending node of the body's equator on the J2000 equator (IAU: W is
  // measured eastwards from here to the prime meridian).
  final Vector3 node = const Vector3(0, 0, 1).cross(pole).unit;
  final Vector3 ahead = pole.cross(node);
  final double w = wDeg * _d2r;
  final Vector3 prime = node * math.cos(w) + ahead * math.sin(w);
  return (prime: prime, ninety: pole.cross(prime));
}

/// The four Galilean moons, inner to outer.
enum GalileanMoon { io, europa, ganymede, callisto }

/// Where a moon is relative to Jupiter's disc.
enum MoonEvent {
  /// Clear of the disc and sunlit.
  clear,

  /// In front of the disc (transit).
  transit,

  /// Behind the disc (occultation): hidden.
  occulted,

  /// In Jupiter's shadow beside the disc: dark, so not seen.
  eclipsed,
}

class JupiterMoonPosition {
  const JupiterMoonPosition({
    required this.moon,
    required this.eastRadii,
    required this.northRadii,
    required this.nearer,
    required this.event,
  });

  final GalileanMoon moon;

  /// Offset from Jupiter's centre on the sky, in equatorial radii, positive
  /// towards celestial east and north.
  final double eastRadii;
  final double northRadii;

  /// True when the moon is nearer to the observer than Jupiter's centre.
  final bool nearer;

  final MoonEvent event;
}

/// The Jupiter system as seen at one moment.
class JupiterView {
  const JupiterView({
    required this.moons,
    required this.poleAngleDeg,
    required this.polarRatio,
    required this.angularRadiusArcsec,
  });

  /// Io, Europa, Ganymede, Callisto.
  final List<JupiterMoonPosition> moons;

  /// Position angle of Jupiter's north pole, from celestial north through
  /// east.
  final double poleAngleDeg;

  /// Apparent polar radius over equatorial radius.
  final double polarRatio;

  /// Apparent equatorial radius.
  final double angularRadiusArcsec;

  static JupiterView at(DateTime time, Observer observer) {
    final ({Vector3 vector, Duration lightTime}) jupiter =
        AstroEngine.bodyVector(Body.jupiter, time, observer);
    final DateTime emitted = time.subtract(jupiter.lightTime);
    final RotationAxis axis = AstroEngine.rotationAxis(Body.jupiter, emitted);
    final ({Vector3 east, Vector3 north}) sky = skyAxes(jupiter.vector);
    final Vector3 line = jupiter.vector.unit;
    final Vector3 antiSun = AstroEngine.helioVector(Body.jupiter, emitted).unit;

    final double poleEast = axis.north.dot(sky.east);
    final double poleNorth = axis.north.dot(sky.north);
    final double poleSky = math.sqrt(
      poleEast * poleEast + poleNorth * poleNorth,
    );
    final double e = poleEast / poleSky;
    final double n = poleNorth / poleSky;

    const double flat = jupiterPolarKm / jupiterEquatorialKm;
    // Seen from latitude B the polar radius is foreshortened towards a circle.
    final double sinB = -line.dot(axis.north);
    final double polarRatio = math.sqrt(
      1 - (1 - flat * flat) * (1 - sinB * sinB),
    );
    const double radiusAu = jupiterEquatorialKm / _kmPerAu;

    // Stretching the polar direction turns the spheroid into a sphere, which
    // makes the shadow test a plain distance from a line.
    Vector3 round(Vector3 v) =>
        v + axis.north * (v.dot(axis.north) * (1 / flat - 1));
    final Vector3 shadow = round(antiSun).unit;

    final List<Vector3> moons = AstroEngine.jupiterMoons(emitted);
    final List<JupiterMoonPosition> result = <JupiterMoonPosition>[];
    for (final GalileanMoon moon in GalileanMoon.values) {
      final Vector3 rel = moons[moon.index];
      final Vector3 seen = jupiter.vector + rel;
      // Tangent-plane offsets: perspective matters at Callisto's distance by
      // under 0.1 %, but costs nothing to include.
      final double scale = jupiter.vector.length / seen.dot(line) / radiusAu;
      final double east = seen.dot(sky.east) * scale;
      final double north = seen.dot(sky.north) * scale;
      final bool nearer = rel.dot(line) < 0;

      final double alongPole = east * e + north * n;
      final double across = east * n - north * e;
      final bool overDisc =
          across * across + math.pow(alongPole / polarRatio, 2) < 1;

      MoonEvent event = MoonEvent.clear;
      if (overDisc) {
        event = nearer ? MoonEvent.transit : MoonEvent.occulted;
      } else {
        final Vector3 m = round(rel);
        final double along = m.dot(shadow);
        if (along > 0 && (m - shadow * along).length < radiusAu) {
          event = MoonEvent.eclipsed;
        }
      }
      result.add(
        JupiterMoonPosition(
          moon: moon,
          eastRadii: east,
          northRadii: north,
          nearer: nearer,
          event: event,
        ),
      );
    }
    return JupiterView(
      moons: result,
      poleAngleDeg: (math.atan2(poleEast, poleNorth) / _d2r) % 360,
      polarRatio: polarRatio,
      angularRadiusArcsec:
          math.asin(radiusAu / jupiter.vector.length) / _d2r * 3600,
    );
  }
}

/// Jupiter's System II prime meridian angle at J2000 and its daily rate
/// (IAU System II, as published by the IMCCE JGRS service: W = 43.3 + 870.27 d,
/// https://ssp.imcce.fr/webservices/vo-tools/jgrs/).
const double _systemIIAtJ2000 = 43.3;
const double _systemIIDegPerDay = 870.27;

/// System II longitude of the central meridian seen at [time] (0..360).
double jupiterCentralMeridianII(DateTime time, Observer observer) {
  final ({Vector3 vector, Duration lightTime}) jupiter = AstroEngine.bodyVector(
    Body.jupiter,
    time,
    observer,
  );
  final RotationAxis axis = AstroEngine.rotationAxis(
    Body.jupiter,
    time.subtract(jupiter.lightTime),
  );
  final double w = _systemIIAtJ2000 + _systemIIDegPerDay * axis.ttDays;
  // Jupiter's longitudes count westwards.
  return (-bodyCoordinates(-jupiter.vector, axis.north, w).eastLonDeg) % 360;
}

/// Where the Great Red Spot is in System II, as a measurement plus a drift.
///
/// The spot wanders, so these must be refreshed from time to time.
///
/// * Longitude: 87° (±0.5°) measured on 2026-05-08 20:16 UTC, Sharnbrook
///   Observatory, https://www.petergarbett.com/ (read 2026-12-22).
/// * Drift: +1.75° per 30 days, the rate reported for Sky & Telescope's transit
///   calculator. Its page refused automated reading, so this was read from
///   search results and from https://tools.davidastro.com/en/tools/jupiter-grs-transit-calculator
///   (2026-12-22). The two measurements here (79° to 87°, 158 days) give
///   +1.5°, and Project Pluto's table uses about +1.3°
///   (https://projectpluto.com/grs_lon.txt).
/// * Cross-check: BAA Jupiter Section report 2025/26 no.4 (JUPOS and ALPO-Japan
///   measurements) gives 79° on 2025-12-01,
///   https://britastro.org/wp-content/uploads/2025/12/Jup_2025dec_Report-no-4.pdf
///
/// Other current extrapolations differ by up to about 5° (8 minutes).
abstract final class GreatRedSpot {
  static final DateTime epoch = DateTime.utc(2026, 5, 8, 20, 16);
  static const double longitudeAtEpochDeg = 87;
  static const double driftDegPer30Days = 1.75;

  /// Further than this from [epoch] the drift is too uncertain to use.
  static const Duration validity = Duration(days: 365);

  static bool isUsable(DateTime time) =>
      time.difference(epoch).abs() <= validity;

  static double longitudeDeg(DateTime time) =>
      (longitudeAtEpochDeg +
          driftDegPer30Days *
              time.difference(epoch).inMinutes /
              (30 * Duration.minutesPerDay)) %
      360;

  /// Moments in `[from, to]` when the spot is on the central meridian. Empty
  /// when the reference longitude is out of date.
  static List<DateTime> transits(
    DateTime from,
    DateTime to,
    Observer observer,
  ) {
    if (!isUsable(from)) return const <DateTime>[];
    // The central meridian gains this much on the spot per day (the light
    // time changes far too slowly to matter here).
    const double rate = _systemIIDegPerDay - driftDegPer30Days / 30;
    double behind(DateTime t) =>
        (longitudeDeg(t) - jupiterCentralMeridianII(t, observer)) % 360;
    Duration forDegrees(double deg) => Duration(
      milliseconds: (deg / rate * Duration.millisecondsPerDay).round(),
    );

    final List<DateTime> result = <DateTime>[];
    DateTime t = from.toUtc().add(forDegrees(behind(from.toUtc())));
    while (true) {
      // One correction removes the small change in the Earth's direction.
      final double error = (behind(t) + 180) % 360 - 180;
      t = t.add(forDegrees(error));
      if (t.isAfter(to)) return result;
      if (!t.isBefore(from)) result.add(t);
      t = t.add(forDegrees(360));
    }
  }
}

/// Latitude of the observer above Saturn's ring plane, in degrees. Positive
/// shows the north face of the rings.
double saturnRingTiltDeg(DateTime time, Observer observer) {
  final ({Vector3 vector, Duration lightTime}) saturn = AstroEngine.bodyVector(
    Body.saturn,
    time,
    observer,
  );
  final Vector3 pole = AstroEngine.rotationAxis(
    Body.saturn,
    time.subtract(saturn.lightTime),
  ).north;
  return math.asin((-saturn.vector.unit).dot(pole)) / _d2r;
}
