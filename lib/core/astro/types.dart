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

/// Classification of a solar eclipse.
enum SolarEclipseKind { partial, annular, total }

/// A contact instant of a local solar eclipse together with the Sun's refracted
/// altitude at that moment.
class SolarEclipseInstant {
  const SolarEclipseInstant({required this.time, required this.sunAltitudeDeg});

  final DateTime time;

  /// Refracted solar centre altitude in degrees. Negative means below horizon.
  final double sunAltitudeDeg;

  /// True when the Sun is above the geometric horizon at this contact.
  bool get isAboveHorizon => sunAltitudeDeg > 0;
}

/// A solar eclipse as seen from a specific [Observer].
class LocalSolarEclipse {
  const LocalSolarEclipse({
    required this.kind,
    required this.obscuration,
    required this.partialBegin,
    required this.peak,
    required this.partialEnd,
    this.centralBegin,
    this.centralEnd,
  });

  final SolarEclipseKind kind;

  /// Fraction (0..1) of the Sun's apparent disc area covered at peak.
  final double obscuration;

  final SolarEclipseInstant partialBegin;
  final SolarEclipseInstant? centralBegin;
  final SolarEclipseInstant peak;
  final SolarEclipseInstant? centralEnd;
  final SolarEclipseInstant partialEnd;

  /// True if at least one eclipse contact occurs with the Sun above the
  /// horizon at this location.
  bool get isVisible =>
      peak.isAboveHorizon ||
      partialBegin.isAboveHorizon ||
      partialEnd.isAboveHorizon;
}

/// A solar eclipse globally (time and peak shadow coordinates).
class GlobalSolarEclipse {
  const GlobalSolarEclipse({
    required this.kind,
    required this.peak,
    required this.distanceKm,
    this.obscuration,
    this.latitudeDeg,
    this.longitudeDeg,
  });

  final SolarEclipseKind kind;
  final DateTime peak;

  /// Distance in km between the Moon's shadow axis and the centre of the Earth.
  final double distanceKm;

  /// Peak obscuration (0..1) for annular and total eclipses; `null` for
  /// partial eclipses.
  final double? obscuration;

  /// Geographic latitude of the peak shadow centre (annular/total only).
  final double? latitudeDeg;

  /// Geographic longitude of the peak shadow centre (annular/total only).
  final double? longitudeDeg;
}

/// A geocentric transit of Mercury or Venus across the Sun's disc.
class PlanetaryTransit {
  const PlanetaryTransit({
    required this.body,
    required this.start,
    required this.peak,
    required this.finish,
    required this.separationArcmin,
  });

  final Body body;
  final DateTime start;
  final DateTime peak;
  final DateTime finish;

  /// Minimum angular separation between planet and Sun centres at [peak], in
  /// arcminutes.
  final double separationArcmin;
}
