import 'dart:math' as math;

import '../../astro/types.dart';
import 'sgp4.dart';
import 'tle.dart';

/// Topocentric look angles from an [Observer] to an Earth-orbiting satellite.
final class TopocentricLookAngle {
  const TopocentricLookAngle({
    required this.azimuthDeg,
    required this.elevationDeg,
    required this.rangeKm,
    required this.rangeRateKmS,
  });

  /// Azimuth clockwise from true North in `[0, 360)`.
  final double azimuthDeg;

  /// Geometric elevation above the mathematical horizon in `[-90, 90]`.
  final double elevationDeg;

  /// Slant range from observer to satellite in kilometers.
  final double rangeKm;

  /// Line-of-sight range rate in km/s (negative approaching, positive receding).
  final double rangeRateKmS;
}

/// 3D Cartesian vector in kilometers (or km/s).
typedef Vec3 = ({double x, double y, double z});

/// Coordinate transforms, Earth shadow geometry, solar altitude, and visual
/// magnitude estimation for artificial satellites.
abstract final class SatelliteCoords {
  // WGS84 ellipsoid constants (matching Skyfield wgs84.latlon).
  static const double _wgs84A = 6378.137; // km
  static const double _wgs84F = 1.0 / 298.257223563;
  static const double _wgs84E2 = _wgs84F * (2.0 - _wgs84F);

  /// Mean Earth equatorial radius for shadow cylinder check (km).
  static const double _earthShadowRadiusKm = 6378.137;

  /// Earth sidereal rotation rate (rad/s).
  static const double _omegaEarth = 7.292115146706979e-5;

  /// One astronomical unit in kilometers.
  static const double _auKm = 149597870.7;

  static const double _deg2rad = math.pi / 180.0;
  static const double _rad2deg = 180.0 / math.pi;
  static const double _twoPi = 2.0 * math.pi;

  /// Greenwich Mean Sidereal Time (GMST) in radians in `[0, 2π)` using the
  /// IAU 1982 / Vallado `gstime` polynomial.
  static double gmstRad(DateTime utc) {
    final ({double jd, double jdFrac}) split = julianDateSplit(utc);
    final double tut1 = ((split.jd - 2451545.0) + split.jdFrac) / 36525.0;
    double temp =
        -6.2e-6 * tut1 * tut1 * tut1 +
        0.093104 * tut1 * tut1 +
        (876600.0 * 3600.0 + 8640184.812866) * tut1 +
        67310.54841;
    temp = (temp * _deg2rad / 240.0) % _twoPi;
    if (temp < 0.0) {
      temp += _twoPi;
    }
    return temp;
  }

  /// Observer position in ECEF (km) on the WGS84 ellipsoid.
  static Vec3 observerEcefKm(Observer observer) {
    final double lat = observer.latitudeDeg * _deg2rad;
    final double lon = observer.longitudeDeg * _deg2rad;
    final double altKm = observer.elevationM / 1000.0;
    final double sinLat = math.sin(lat);
    final double cosLat = math.cos(lat);
    final double n = _wgs84A / math.sqrt(1.0 - _wgs84E2 * sinLat * sinLat);
    return (
      x: (n + altKm) * cosLat * math.cos(lon),
      y: (n + altKm) * cosLat * math.sin(lon),
      z: (n * (1.0 - _wgs84E2) + altKm) * sinLat,
    );
  }

  /// Observer position in ECI/TEME (km) at [utc].
  static Vec3 observerEciKm(Observer observer, DateTime utc) {
    final Vec3 ecef = observerEcefKm(observer);
    final double gmst = gmstRad(utc);
    final double cosG = math.cos(gmst);
    final double sinG = math.sin(gmst);
    return (
      x: ecef.x * cosG - ecef.y * sinG,
      y: ecef.x * sinG + ecef.y * cosG,
      z: ecef.z,
    );
  }

  /// Converts a satellite ECI TEME [state] at [utc] to topocentric look angles
  /// for [observer].
  static TopocentricLookAngle temeToTopocentric(
    Sgp4State state,
    Observer observer,
    DateTime utc,
  ) {
    final double gmst = gmstRad(utc);
    final double cosG = math.cos(gmst);
    final double sinG = math.sin(gmst);

    // Rotate TEME position to ECEF (PEF).
    final double satX = state.xKm * cosG + state.yKm * sinG;
    final double satY = -state.xKm * sinG + state.yKm * cosG;
    final double satZ = state.zKm;

    // Rotate TEME velocity to ECEF and subtract Earth rotation ω × r.
    final double vRotX = state.vxKmS * cosG + state.vyKmS * sinG;
    final double vRotY = -state.vxKmS * sinG + state.vyKmS * cosG;
    final double satVx = vRotX + _omegaEarth * satY;
    final double satVy = vRotY - _omegaEarth * satX;
    final double satVz = state.vzKmS;

    final Vec3 obs = observerEcefKm(observer);
    final double rx = satX - obs.x;
    final double ry = satY - obs.y;
    final double rz = satZ - obs.z;

    final double lat = observer.latitudeDeg * _deg2rad;
    final double lon = observer.longitudeDeg * _deg2rad;
    final double sinLat = math.sin(lat);
    final double cosLat = math.cos(lat);
    final double sinLon = math.sin(lon);
    final double cosLon = math.cos(lon);

    // Topocentric South-East-Zenith (SEZ) frame.
    final double south =
        sinLat * cosLon * rx + sinLat * sinLon * ry - cosLat * rz;
    final double east = -sinLon * rx + cosLon * ry;
    final double zenith =
        cosLat * cosLon * rx + cosLat * sinLon * ry + sinLat * rz;

    final double rangeKm = math.sqrt(
      south * south + east * east + zenith * zenith,
    );
    final double elevationRad = rangeKm > 0
        ? math.asin((zenith / rangeKm).clamp(-1.0, 1.0))
        : 0.0;
    double azimuthRad = math.atan2(east, -south);
    if (azimuthRad < 0.0) {
      azimuthRad += _twoPi;
    }

    final double rangeRateKmS = rangeKm > 0
        ? (rx * satVx + ry * satVy + rz * satVz) / rangeKm
        : 0.0;

    return TopocentricLookAngle(
      azimuthDeg: azimuthRad * _rad2deg,
      elevationDeg: elevationRad * _rad2deg,
      rangeKm: rangeKm,
      rangeRateKmS: rangeRateKmS,
    );
  }

  /// Low-precision geocentric Sun position vector in ECI (km) at [utc].
  ///
  /// Uses the Astronomical Almanac solar coordinates (accurate to ~0.01°),
  /// which is more than sufficient for Earth-shadow illumination, twilight
  /// gating, and satellite solar phase angle.
  static Vec3 sunEciKm(DateTime utc) {
    final ({double jd, double jdFrac}) split = julianDateSplit(utc);
    final double n = (split.jd - 2451545.0) + split.jdFrac;
    final double l = (280.460 + 0.9856474 * n) % 360.0;
    final double g = ((357.528 + 0.9856003 * n) % 360.0) * _deg2rad;
    final double lambda =
        (l + 1.915 * math.sin(g) + 0.020 * math.sin(2.0 * g)) * _deg2rad;
    final double eps = (23.439 - 0.0000004 * n) * _deg2rad;
    final double rAu =
        1.00014 - 0.01671 * math.cos(g) - 0.00014 * math.cos(2.0 * g);
    final double rKm = rAu * _auKm;
    final double sinLam = math.sin(lambda);
    return (
      x: rKm * math.cos(lambda),
      y: rKm * math.cos(eps) * sinLam,
      z: rKm * math.sin(eps) * sinLam,
    );
  }

  /// Returns `true` when the satellite at ECI [sat] is illuminated by the Sun
  /// (outside Earth's cylindrical shadow umbra).
  static bool isSatelliteSunlit(Sgp4State sat, DateTime utc, {Vec3? sunEci}) {
    final Vec3 sun = sunEci ?? sunEciKm(utc);
    final double sunMag = math.sqrt(
      sun.x * sun.x + sun.y * sun.y + sun.z * sun.z,
    );
    if (sunMag == 0) {
      return false;
    }
    // Unit vector from Earth toward Sun.
    final double ux = sun.x / sunMag;
    final double uy = sun.y / sunMag;
    final double uz = sun.z / sunMag;

    // Projection of satellite position onto Earth–Sun axis.
    final double proj = sat.xKm * ux + sat.yKm * uy + sat.zKm * uz;
    if (proj >= 0.0) {
      // On the sunward side of Earth.
      return true;
    }

    // Perpendicular distance from Earth–Sun line.
    final double r2 = sat.xKm * sat.xKm + sat.yKm * sat.yKm + sat.zKm * sat.zKm;
    final double perp2 = r2 - proj * proj;
    return perp2 > _earthShadowRadiusKm * _earthShadowRadiusKm;
  }

  /// Geometric elevation of the Sun above [observer]'s horizon at [utc] (deg).
  static double sunElevationDeg(
    Observer observer,
    DateTime utc, {
    Vec3? sunEci,
  }) {
    final Vec3 sun = sunEci ?? sunEciKm(utc);
    final double gmst = gmstRad(utc);
    final double cosG = math.cos(gmst);
    final double sinG = math.sin(gmst);

    final double sx = sun.x * cosG + sun.y * sinG;
    final double sy = -sun.x * sinG + sun.y * cosG;
    final double sz = sun.z;

    final double lat = observer.latitudeDeg * _deg2rad;
    final double lon = observer.longitudeDeg * _deg2rad;
    final double zenith =
        math.cos(lat) * math.cos(lon) * sx +
        math.cos(lat) * math.sin(lon) * sy +
        math.sin(lat) * sz;
    final double r = math.sqrt(sx * sx + sy * sy + sz * sz);
    if (r == 0) {
      return 0.0;
    }
    return math.asin((zenith / r).clamp(-1.0, 1.0)) * _rad2deg;
  }

  /// Estimates apparent visual magnitude of a sunlit satellite using the
  /// standard diffuse-sphere phase function (McCants / Molczan convention)
  /// plus Kasten–Young atmospheric extinction.
  ///
  /// [standardMag] is the intrinsic visual magnitude at 1000 km slant range
  /// and 50% phase illumination (`phaseAngle = 90°`).
  static double estimateVisualMagnitude({
    required double standardMag,
    required double rangeKm,
    required double elevationDeg,
    required Sgp4State sat,
    required Observer observer,
    required DateTime utc,
    Vec3? sunEci,
  }) {
    if (rangeKm <= 0) {
      return standardMag;
    }
    final Vec3 sun = sunEci ?? sunEciKm(utc);
    final Vec3 obs = observerEciKm(observer, utc);

    // Vector from satellite to Sun, and satellite to observer.
    final double toSunX = sun.x - sat.xKm;
    final double toSunY = sun.y - sat.yKm;
    final double toSunZ = sun.z - sat.zKm;
    final double toObsX = obs.x - sat.xKm;
    final double toObsY = obs.y - sat.yKm;
    final double toObsZ = obs.z - sat.zKm;

    final double sunLen = math.sqrt(
      toSunX * toSunX + toSunY * toSunY + toSunZ * toSunZ,
    );
    final double obsLen = math.sqrt(
      toObsX * toObsX + toObsY * toObsY + toObsZ * toObsZ,
    );

    double phaseRad = math.pi / 2.0;
    if (sunLen > 0 && obsLen > 0) {
      final double cosPhi =
          ((toSunX * toObsX + toSunY * toObsY + toSunZ * toObsZ) /
                  (sunLen * obsLen))
              .clamp(-1.0, 1.0);
      phaseRad = math.acos(cosPhi);
    }

    // Diffuse sphere phase function f(phi) = (sin(phi) + (pi - phi)*cos(phi)) / pi.
    // Normalized relative to phi = pi/2 where f(pi/2) = 1 / pi.
    final double phaseFactor =
        (math.sin(phaseRad) + (math.pi - phaseRad) * math.cos(phaseRad)).clamp(
          1e-4,
          math.pi,
        );
    final double rangeTerm = 5.0 * (math.log(rangeKm / 1000.0) / math.ln10);
    final double phaseTerm = -2.5 * (math.log(phaseFactor) / math.ln10);

    final double? x = airmass(elevationDeg);
    final double extinction = x == null ? 0.0 : 0.12 * x;

    return standardMag + rangeTerm + phaseTerm + extinction;
  }
}
