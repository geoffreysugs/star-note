import 'dart:math' as math;

/// Days between the Unix epoch and the J2000 epoch (2000-01-01 12:00 UTC).
const int _j2000UnixMs = 946728000000;
const double _msPerDay = 86400000;

/// Converts a moment to Astronomy Engine "ut": days since J2000 (UTC).
double utFromDateTime(DateTime t) =>
    (t.toUtc().millisecondsSinceEpoch - _j2000UnixMs) / _msPerDay;

/// Inverse of [utFromDateTime]. Always returns a UTC [DateTime].
DateTime dateTimeFromUt(double ut) => DateTime.fromMillisecondsSinceEpoch(
  (_j2000UnixMs + ut * _msPerDay).round(),
  isUtc: true,
);

/// A place on Earth. Longitude is positive east.
class Observer {
  const Observer({
    required this.latitudeDeg,
    required this.longitudeDeg,
    this.elevationM = 0,
  }) : assert(latitudeDeg >= -90 && latitudeDeg <= 90, 'latitude'),
       assert(longitudeDeg >= -180 && longitudeDeg <= 180, 'longitude');

  final double latitudeDeg;
  final double longitudeDeg;

  /// Metres above sea level.
  final double elevationM;

  @override
  bool operator ==(Object other) =>
      other is Observer &&
      other.latitudeDeg == latitudeDeg &&
      other.longitudeDeg == longitudeDeg &&
      other.elevationM == elevationM;

  @override
  int get hashCode => Object.hash(latitudeDeg, longitudeDeg, elevationM);

  @override
  String toString() =>
      'Observer($latitudeDeg°, $longitudeDeg°, ${elevationM.round()} m)';
}

/// Solar-system bodies, with Astronomy Engine's numeric ids.
enum Body {
  mercury(0),
  venus(1),
  mars(3),
  jupiter(4),
  saturn(5),
  uranus(6),
  neptune(7),
  pluto(8),
  sun(9),
  moon(10);

  const Body(this.id);

  /// Astronomy Engine `astro_body_t` value.
  final int id;

  /// The planets usually shown in an observing list.
  static const List<Body> planets = <Body>[
    mercury,
    venus,
    mars,
    jupiter,
    saturn,
    uranus,
    neptune,
  ];
}

/// Equatorial coordinates. [raHours] in sidereal hours, [decDeg] in degrees.
class Equatorial {
  const Equatorial(this.raHours, this.decDeg);

  final double raHours;
  final double decDeg;

  @override
  String toString() =>
      'Equatorial(${raHours.toStringAsFixed(4)}h, ${decDeg.toStringAsFixed(3)}°)';
}

/// Horizontal coordinates. Azimuth from north through east.
class Horizontal {
  const Horizontal(this.azimuthDeg, this.altitudeDeg);

  final double azimuthDeg;
  final double altitudeDeg;

  @override
  String toString() =>
      'Horizontal(az ${azimuthDeg.toStringAsFixed(2)}°, alt ${altitudeDeg.toStringAsFixed(2)}°)';
}

/// Where a solar-system body is, seen from an observer.
class BodyPosition {
  const BodyPosition({
    required this.horizontal,
    required this.ofDate,
    required this.j2000,
    required this.distanceAu,
  });

  final Horizontal horizontal;

  /// Apparent equatorial coordinates of date (topocentric).
  final Equatorial ofDate;

  /// Topocentric equatorial coordinates referred to J2000, comparable with
  /// catalogue positions.
  final Equatorial j2000;

  final double distanceAu;
}

/// Brightness and phase of a body.
class Illumination {
  const Illumination({
    required this.magnitude,
    required this.phaseAngleDeg,
    required this.illuminatedFraction,
  });

  final double magnitude;
  final double phaseAngleDeg;

  /// 0 (dark) to 1 (fully lit).
  final double illuminatedFraction;
}

/// Upper culmination (meridian transit).
class Culmination {
  const Culmination(this.time, this.horizontal);

  final DateTime time;
  final Horizontal horizontal;
}

/// Angular separation between two equatorial positions, in degrees.
double angularSeparationDeg(Equatorial a, Equatorial b) {
  const double d2r = math.pi / 180;
  final double ra1 = a.raHours * 15 * d2r;
  final double ra2 = b.raHours * 15 * d2r;
  final double de1 = a.decDeg * d2r;
  final double de2 = b.decDeg * d2r;
  // Vincenty formula: stable for both tiny and near-180° separations.
  final double dra = ra2 - ra1;
  final double num1 = math.cos(de2) * math.sin(dra);
  final double num2 =
      math.cos(de1) * math.sin(de2) -
      math.sin(de1) * math.cos(de2) * math.cos(dra);
  final double den =
      math.sin(de1) * math.sin(de2) +
      math.cos(de1) * math.cos(de2) * math.cos(dra);
  return math.atan2(math.sqrt(num1 * num1 + num2 * num2), den) / d2r;
}

/// Relative air mass for an apparent altitude, Kasten & Young (1989).
///
/// Returns `null` at or below the horizon, where air mass is meaningless for
/// observing purposes.
double? airmass(double altitudeDeg) {
  if (altitudeDeg <= 0) {
    return null;
  }
  final double z = 90 - altitudeDeg;
  return 1 /
      (math.cos(z * math.pi / 180) + 0.50572 * math.pow(96.07995 - z, -1.6364));
}
