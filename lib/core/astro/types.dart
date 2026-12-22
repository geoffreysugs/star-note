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

/// Which side of the Sun an inferior planet (Mercury or Venus) reaches maximum
/// elongation on.
enum ElongationSide {
  /// Greatest eastern elongation: planet trails the Sun, visible in the evening
  /// sky after sunset.
  eastern,

  /// Greatest western elongation: planet leads the Sun, visible in the morning
  /// sky before sunrise.
  western,
}

/// A greatest elongation event for Mercury or Venus.
class MaxElongation {
  const MaxElongation({
    required this.body,
    required this.time,
    required this.side,
    required this.elongationDeg,
    required this.eclipticSeparationDeg,
  });

  final Body body;
  final DateTime time;
  final ElongationSide side;

  /// Geocentric angular separation between the planet and Sun, in degrees.
  final double elongationDeg;

  /// Difference in ecliptic longitude between the planet and Sun, in degrees.
  final double eclipticSeparationDeg;
}

/// Classification of a lunar eclipse.
enum LunarEclipseKind { penumbral, partial, total }

/// A lunar eclipse event (geocentric timing; local visibility depends on the
/// Moon's altitude at the observer).
class LunarEclipse {
  const LunarEclipse({
    required this.kind,
    required this.obscuration,
    required this.peak,
    required this.penumbralSemiDurationMin,
    required this.partialSemiDurationMin,
    required this.totalSemiDurationMin,
  });

  final LunarEclipseKind kind;

  /// Fraction (0..1) of the Moon's apparent disc area covered by Earth's umbra
  /// at peak (0 for penumbral, 1 for total).
  final double obscuration;

  final DateTime peak;

  /// Half-duration of the penumbral phase in minutes.
  final double penumbralSemiDurationMin;

  /// Half-duration of the partial umbral phase in minutes (0 if penumbral).
  final double partialSemiDurationMin;

  /// Half-duration of totality in minutes (0 if not total).
  final double totalSemiDurationMin;

  DateTime get penumbralBegin => peak.subtract(
    Duration(milliseconds: (penumbralSemiDurationMin * 60000).round()),
  );

  DateTime get penumbralEnd => peak.add(
    Duration(milliseconds: (penumbralSemiDurationMin * 60000).round()),
  );

  DateTime? get partialBegin => partialSemiDurationMin > 0
      ? peak.subtract(
          Duration(milliseconds: (partialSemiDurationMin * 60000).round()),
        )
      : null;

  DateTime? get partialEnd => partialSemiDurationMin > 0
      ? peak.add(
          Duration(milliseconds: (partialSemiDurationMin * 60000).round()),
        )
      : null;

  DateTime? get totalBegin => totalSemiDurationMin > 0
      ? peak.subtract(
          Duration(milliseconds: (totalSemiDurationMin * 60000).round()),
        )
      : null;

  DateTime? get totalEnd => totalSemiDurationMin > 0
      ? peak.add(Duration(milliseconds: (totalSemiDurationMin * 60000).round()))
      : null;
}

/// Topocentric astrometric J2000 coordinates (no annual aberration) and
/// topocentric distance in AU.
class AstrometricPosition {
  const AstrometricPosition({required this.j2000, required this.distanceAu});

  final Equatorial j2000;
  final double distanceAu;
}

/// A Cartesian vector; the frame and unit are given by whoever returns it.
class Vector3 {
  const Vector3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  Vector3 operator +(Vector3 o) => Vector3(x + o.x, y + o.y, z + o.z);
  Vector3 operator -(Vector3 o) => Vector3(x - o.x, y - o.y, z - o.z);
  Vector3 operator -() => Vector3(-x, -y, -z);
  Vector3 operator *(double k) => Vector3(x * k, y * k, z * k);

  double dot(Vector3 o) => x * o.x + y * o.y + z * o.z;

  Vector3 cross(Vector3 o) =>
      Vector3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get length => math.sqrt(dot(this));

  Vector3 get unit => this * (1 / length);

  @override
  String toString() => 'Vector3($x, $y, $z)';
}

/// A body's IAU rotation state.
class RotationAxis {
  const RotationAxis({
    required this.north,
    required this.spinDeg,
    required this.ttDays,
  });

  /// Unit vector to the north pole, J2000 equatorial.
  final Vector3 north;

  /// Prime meridian angle W in degrees, not reduced to one turn.
  final double spinDeg;

  /// Terrestrial Time, days since J2000.
  final double ttDays;
}
