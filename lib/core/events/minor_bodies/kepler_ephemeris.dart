import 'dart:math' as math;
import 'dart:typed_data';

import '../../astro/astro_engine.dart';
import '../../astro/types.dart';
import 'mpc_elements.dart';

/// Instantaneous topocentric ephemeris of a comet or asteroid.
final class MinorBodyEphemeris {
  const MinorBodyEphemeris({
    required this.timeUtc,
    required this.j2000,
    required this.horizontal,
    required this.heliocentricAu,
    required this.geocentricAu,
    required this.phaseAngleDeg,
    required this.elongationDeg,
    required this.magnitude,
  });

  final DateTime timeUtc;

  /// Astrometric J2000 equatorial coordinates (light-time corrected).
  final Equatorial j2000;

  /// Topocentric horizontal coordinates (with atmospheric refraction).
  final Horizontal horizontal;

  /// Distance from the Sun in AU (r).
  final double heliocentricAu;

  /// Distance from the observer in AU (Δ).
  final double geocentricAu;

  /// Sun–Body–Observer phase angle in degrees [0, 180].
  final double phaseAngleDeg;

  /// Sun–Observer–Body angular separation in degrees [0, 180].
  final double elongationDeg;

  /// Estimated total visual magnitude.
  final double magnitude;

  /// Solar safety threshold: bodies within 20° of the Sun require a daylight /
  /// solar glare warning and must never be swept for with unfiltered optics.
  static const double nearSunElongationDeg = 20.0;

  bool get isNearSun => elongationDeg < nearSunElongationDeg;
}

/// Pure-Dart two-body Keplerian ephemeris solver for comets (elliptical,
/// parabolic, hyperbolic) and asteroids, paired with [AstroEngine] for Earth's
/// heliocentric position and J2000 → horizontal conversion.
abstract final class KeplerEphemeris {
  /// Gaussian gravitational constant k (rad / day).
  static const double kGauss = 0.01720209895;

  /// Speed of light in AU / day (exact IAU 2012 definition).
  static const double cAuPerDay = 173.1446326846693;

  /// Mean obliquity of the J2000 ecliptic in radians (84381.448″).
  static const double _eps2000Rad = 23.43929111111111 * math.pi / 180.0;
  static final double _cosEps = math.cos(_eps2000Rad);
  static final double _sinEps = math.sin(_eps2000Rad);

  static const double _deg2Rad = math.pi / 180.0;
  static const double _rad2Deg = 180.0 / math.pi;

  /// Computes the instantaneous ephemeris of [body] for [observer] at [timeUtc].
  static MinorBodyEphemeris compute(
    MinorBodyEntry body,
    DateTime timeUtc,
    Observer observer, {
    bool refraction = true,
  }) => body.comet != null
      ? computeComet(body.comet!, timeUtc, observer, refraction: refraction)
      : computeAsteroid(
          body.asteroid!,
          timeUtc,
          observer,
          refraction: refraction,
        );

  /// Computes the instantaneous ephemeris of a comet.
  static MinorBodyEphemeris computeComet(
    CometElements comet,
    DateTime timeUtc,
    Observer observer, {
    bool refraction = true,
  }) {
    final DateTime utc = timeUtc.toUtc();
    final double jdTt = MpcParser.dateTimeUtcToJdTt(utc);
    final ({double x, double y, double z, double distAu}) obsHelio =
        _observerHeliocentricJ2000(utc, observer);

    // 2 iterations of light-time correction (converges to < 0.001").
    double ltDays = 0.0;
    ({double x, double y, double z}) bodyHelio = (x: 0, y: 0, z: 0);
    double dx = 0;
    double dy = 0;
    double dz = 0;
    double deltaAu = 1.0;

    for (int iter = 0; iter < 3; iter++) {
      bodyHelio = cometHeliocentricJ2000(comet, jdTt - ltDays);
      dx = bodyHelio.x - obsHelio.x;
      dy = bodyHelio.y - obsHelio.y;
      dz = bodyHelio.z - obsHelio.z;
      deltaAu = math.sqrt(dx * dx + dy * dy + dz * dz);
      ltDays = deltaAu / cAuPerDay;
    }

    final double rAu = math.sqrt(
      bodyHelio.x * bodyHelio.x +
          bodyHelio.y * bodyHelio.y +
          bodyHelio.z * bodyHelio.z,
    );
    final double mag = cometMagnitude(
      absMagnitude: comet.absMagnitude,
      slopeParameter: comet.slopeParameter,
      heliocentricAu: rAu,
      geocentricAu: deltaAu,
    );
    return _assembleEphemeris(
      timeUtc: utc,
      observer: observer,
      obsHelio: obsHelio,
      bodyHelio: bodyHelio,
      dx: dx,
      dy: dy,
      dz: dz,
      rAu: rAu,
      deltaAu: deltaAu,
      magnitude: mag,
      refraction: refraction,
    );
  }

  /// Computes the instantaneous ephemeris of an asteroid.
  static MinorBodyEphemeris computeAsteroid(
    AsteroidElements asteroid,
    DateTime timeUtc,
    Observer observer, {
    bool refraction = true,
  }) {
    final DateTime utc = timeUtc.toUtc();
    final double jdTt = MpcParser.dateTimeUtcToJdTt(utc);
    final ({double x, double y, double z, double distAu}) obsHelio =
        _observerHeliocentricJ2000(utc, observer);

    double ltDays = 0.0;
    ({double x, double y, double z}) bodyHelio = (x: 0, y: 0, z: 0);
    double dx = 0;
    double dy = 0;
    double dz = 0;
    double deltaAu = 1.0;

    for (int iter = 0; iter < 3; iter++) {
      bodyHelio = asteroidHeliocentricJ2000(asteroid, jdTt - ltDays);
      dx = bodyHelio.x - obsHelio.x;
      dy = bodyHelio.y - obsHelio.y;
      dz = bodyHelio.z - obsHelio.z;
      deltaAu = math.sqrt(dx * dx + dy * dy + dz * dz);
      ltDays = deltaAu / cAuPerDay;
    }

    final double rAu = math.sqrt(
      bodyHelio.x * bodyHelio.x +
          bodyHelio.y * bodyHelio.y +
          bodyHelio.z * bodyHelio.z,
    );
    final double phaseDeg = _phaseAngleDeg(
      bodyHelio: bodyHelio,
      dx: dx,
      dy: dy,
      dz: dz,
      rAu: rAu,
      deltaAu: deltaAu,
    );
    final double mag = asteroidMagnitude(
      absMagnitudeH: asteroid.absMagnitudeH,
      slopeG: asteroid.slopeG,
      heliocentricAu: rAu,
      geocentricAu: deltaAu,
      phaseAngleDeg: phaseDeg,
    );
    return _assembleEphemeris(
      timeUtc: utc,
      observer: observer,
      obsHelio: obsHelio,
      bodyHelio: bodyHelio,
      dx: dx,
      dy: dy,
      dz: dz,
      rAu: rAu,
      deltaAu: deltaAu,
      magnitude: mag,
      refraction: refraction,
      precomputedPhaseDeg: phaseDeg,
    );
  }

  /// Heliocentric J2000 equatorial rectangular coordinates (AU) of [comet] at
  /// [jdTt].
  static ({double x, double y, double z}) cometHeliocentricJ2000(
    CometElements comet,
    double jdTt,
  ) {
    final double dt = jdTt - comet.perihelionJdTt;
    final ({double xp, double yp}) perifocal = _perifocalFromPerihelion(
      q: comet.perihelionDistanceAu,
      e: comet.eccentricity,
      dtDays: dt,
    );
    return _perifocalToEquatorialJ2000(
      xp: perifocal.xp,
      yp: perifocal.yp,
      argPeriDeg: comet.argOfPerihelionDeg,
      nodeDeg: comet.ascendingNodeDeg,
      incDeg: comet.inclinationDeg,
    );
  }

  /// Heliocentric J2000 equatorial rectangular coordinates (AU) of [asteroid]
  /// at [jdTt].
  static ({double x, double y, double z}) asteroidHeliocentricJ2000(
    AsteroidElements asteroid,
    double jdTt,
  ) {
    final double a = asteroid.semiMajorAxisAu;
    final double e = asteroid.eccentricity;
    final double n = kGauss / math.pow(a, 1.5);
    final double m0Rad = asteroid.meanAnomalyDeg * _deg2Rad;
    final double mRad = _wrapMinusPiToPi(
      m0Rad + n * (jdTt - asteroid.epochJdTt),
    );
    final double eccAnom = solveEllipticalKepler(mRad, e);
    final double xp = a * (math.cos(eccAnom) - e);
    final double yp = a * math.sqrt(1.0 - e * e) * math.sin(eccAnom);
    return _perifocalToEquatorialJ2000(
      xp: xp,
      yp: yp,
      argPeriDeg: asteroid.argOfPerihelionDeg,
      nodeDeg: asteroid.ascendingNodeDeg,
      incDeg: asteroid.inclinationDeg,
    );
  }

  /// MPC comet total magnitude formula:
  /// `m = H + 5 * log10(Delta) + 2.5 * K * log10(r)`.
  static double cometMagnitude({
    required double absMagnitude,
    required double slopeParameter,
    required double heliocentricAu,
    required double geocentricAu,
  }) {
    final double r = math.max(heliocentricAu, 1e-6);
    final double d = math.max(geocentricAu, 1e-6);
    return absMagnitude + 5.0 * _log10(d) + 2.5 * slopeParameter * _log10(r);
  }

  /// IAU H–G asteroid magnitude formula (Bowell et al. 1989).
  static double asteroidMagnitude({
    required double absMagnitudeH,
    required double slopeG,
    required double heliocentricAu,
    required double geocentricAu,
    required double phaseAngleDeg,
  }) {
    final double r = math.max(heliocentricAu, 1e-6);
    final double d = math.max(geocentricAu, 1e-6);
    final double betaRad = phaseAngleDeg.clamp(0.0, 179.9) * _deg2Rad;
    final double tanHalf = math.tan(0.5 * betaRad);
    final double phi1 = math.exp(-3.33 * math.pow(tanHalf, 0.63));
    final double phi2 = math.exp(-1.87 * math.pow(tanHalf, 1.22));
    final double phaseTerm = math.max(
      (1.0 - slopeG) * phi1 + slopeG * phi2,
      1e-12,
    );
    return absMagnitudeH + 5.0 * _log10(r * d) - 2.5 * _log10(phaseTerm);
  }

  /// Solves Kepler's equation `E - e * sin(E) = M` for `0 <= e < 1` using
  /// Halley's method (cubic convergence to `< 1e-13` rad).
  static double solveEllipticalKepler(double mRad, double e) {
    final double m = _wrapMinusPiToPi(mRad);
    if (e == 0.0) {
      return m;
    }
    double ecc = m + e * math.sin(m) + 0.5 * e * e * math.sin(2.0 * m);
    if (e > 0.8) {
      ecc = m >= 0 ? math.pi : -math.pi;
      // Danby's initial guess is safer for high eccentricity near perihelion.
      if (m.abs() < 0.5) {
        ecc = m + 0.85 * e * (m >= 0 ? 1.0 : -1.0);
      }
    }
    for (int i = 0; i < 30; i++) {
      final double s = math.sin(ecc);
      final double c = math.cos(ecc);
      final double f = ecc - e * s - m;
      if (f.abs() < 1e-13) {
        break;
      }
      final double fp = 1.0 - e * c;
      final double fpp = e * s;
      // Halley step with Newton fallback.
      final double denom = fp - 0.5 * f * fpp / fp;
      final double delta = denom.abs() > 1e-14 ? f / denom : f / fp;
      ecc -= delta;
      if (delta.abs() < 1e-13) {
        break;
      }
    }
    return ecc;
  }

  /// Solves hyperbolic Kepler's equation `e * sinh(H) - H = Mh` for `e > 1`.
  static double solveHyperbolicKepler(double mh, double e) {
    if (mh == 0.0) {
      return 0.0;
    }
    final double sign = mh >= 0 ? 1.0 : -1.0;
    final double absMh = mh.abs();
    double h = math.log(2.0 * absMh / e + 1.8) * sign;
    if (absMh < 1.0) {
      h = mh / (e - 1.0);
      if (h.abs() > 2.0) {
        h = 2.0 * sign;
      }
    }
    for (int i = 0; i < 40; i++) {
      final double sh = _sinh(h);
      final double ch = _cosh(h);
      final double f = e * sh - h - mh;
      if (f.abs() < 1e-13) {
        break;
      }
      final double fp = e * ch - 1.0;
      final double delta = f / fp;
      h -= delta;
      if (delta.abs() < 1e-13) {
        break;
      }
    }
    return h;
  }

  /// Perifocal coordinates `(xp, yp)` in AU from perihelion passage parameters
  /// `(q, e, dtDays)`. Handles elliptical, parabolic, near-parabolic, and
  /// hyperbolic orbits smoothly without singularity at `e = 1`.
  static ({double xp, double yp}) _perifocalFromPerihelion({
    required double q,
    required double e,
    required double dtDays,
  }) {
    if (dtDays == 0.0) {
      return (xp: q, yp: 0.0);
    }
    if ((e - 1.0).abs() <= 1e-4) {
      return _nearParabolicPerifocal(q: q, e: e, dtDays: dtDays);
    }
    if (e < 1.0) {
      final double a = q / (1.0 - e);
      final double n = kGauss / math.pow(a, 1.5);
      final double m = _wrapMinusPiToPi(n * dtDays);
      final double ecc = solveEllipticalKepler(m, e);
      return (
        xp: a * (math.cos(ecc) - e),
        yp: a * math.sqrt(1.0 - e * e) * math.sin(ecc),
      );
    }
    final double a = q / (e - 1.0);
    final double n = kGauss / math.pow(a, 1.5);
    final double mh = n * dtDays;
    final double h = solveHyperbolicKepler(mh, e);
    return (xp: a * (e - _cosh(h)), yp: a * math.sqrt(e * e - 1.0) * _sinh(h));
  }

  /// Universal-variable / Stumpff solver for parabolic and near-parabolic
  /// orbits (`|1 - e| <= 1e-4`), avoiding the `1/(1 - e)` singularity.
  static ({double xp, double yp}) _nearParabolicPerifocal({
    required double q,
    required double e,
    required double dtDays,
  }) {
    // Pure parabolic Barker's equation as exact solution for e == 1 and
    // excellent initial guess for |e - 1| <= 1e-4.
    final double w =
        3.0 * kGauss * dtDays / (2.0 * math.sqrt2 * math.pow(q, 1.5));
    final double y = _cbrt(w + math.sqrt(w * w + 1.0));
    final double s0 = y - 1.0 / y;
    if ((e - 1.0).abs() < 1e-12) {
      return (xp: q * (1.0 - s0 * s0), yp: 2.0 * q * s0);
    }
    // Universal anomaly χ where α = (1 - e) / q.
    // For perihelion start (r0 = q, r0·v0 = 0):
    //   k * dt = q * χ + (1 - α * q) * χ^3 * S(α * χ^2)
    //          = q * χ + e * χ^3 * S(z), where z = α * χ^2.
    final double alpha = (1.0 - e) / q;
    final double target = kGauss * dtDays;
    double chi = math.sqrt(2.0 * q) * s0;

    for (int i = 0; i < 30; i++) {
      final double z = alpha * chi * chi;
      final ({double c, double s}) cs = _stumpff(z);
      final double f = q * chi + e * chi * chi * chi * cs.s - target;
      if (f.abs() < 1e-13) {
        break;
      }
      final double r = q + e * chi * chi * cs.c;
      final double delta = f / r;
      chi -= delta;
      if (delta.abs() < 1e-13) {
        break;
      }
    }
    final double z = alpha * chi * chi;
    final ({double c, double s}) cs = _stumpff(z);
    // Lagrange f and g from perihelion (r0 = (q, 0), v0 = (0, sqrt(1+e)/sqrt(q))):
    final double xp = q - chi * chi * cs.c;
    final double yp = math.sqrt((1.0 + e) * q) * (chi - z * chi * cs.s);
    return (xp: xp, yp: yp);
  }

  /// Stumpff functions C(z) and S(z) via Taylor series for small |z| and exact
  /// trig/hyperbolic forms otherwise.
  static ({double c, double s}) _stumpff(double z) {
    if (z.abs() < 1e-2) {
      final double z2 = z * z;
      final double z3 = z2 * z;
      final double c = 0.5 - z / 24.0 + z2 / 720.0 - z3 / 40320.0;
      final double s = 1.0 / 6.0 - z / 120.0 + z2 / 5040.0 - z3 / 362880.0;
      return (c: c, s: s);
    }
    if (z > 0) {
      final double sz = math.sqrt(z);
      return (c: (1.0 - math.cos(sz)) / z, s: (sz - math.sin(sz)) / (sz * z));
    }
    final double sz = math.sqrt(-z);
    return (c: (_cosh(sz) - 1.0) / (-z), s: (_sinh(sz) - sz) / (sz * (-z)));
  }

  /// Rotates perifocal coordinates `(xp, yp)` via `(ω, Ω, i)` (J2000 ecliptic)
  /// and then rotates by the J2000 obliquity into J2000 equatorial.
  static ({double x, double y, double z}) _perifocalToEquatorialJ2000({
    required double xp,
    required double yp,
    required double argPeriDeg,
    required double nodeDeg,
    required double incDeg,
  }) {
    final double w = argPeriDeg * _deg2Rad;
    final double om = nodeDeg * _deg2Rad;
    final double inc = incDeg * _deg2Rad;

    final double cw = math.cos(w);
    final double sw = math.sin(w);
    final double com = math.cos(om);
    final double som = math.sin(om);
    final double ci = math.cos(inc);
    final double si = math.sin(inc);

    // Gauss P and Q vectors in J2000 ecliptic coordinates.
    final double px = com * cw - som * sw * ci;
    final double py = som * cw + com * sw * ci;
    final double pz = sw * si;

    final double qx = -com * sw - som * cw * ci;
    final double qy = -som * sw + com * cw * ci;
    final double qz = cw * si;

    final double xEcl = px * xp + qx * yp;
    final double yEcl = py * xp + qy * yp;
    final double zEcl = pz * xp + qz * yp;

    // Ecliptic J2000 → Equatorial J2000.
    return (
      x: xEcl,
      y: yEcl * _cosEps - zEcl * _sinEps,
      z: yEcl * _sinEps + zEcl * _cosEps,
    );
  }

  static ({double x, double y, double z, double distAu})
  _observerHeliocentricJ2000(DateTime utc, Observer observer) {
    final AstrometricPosition sun = AstroEngine.j2000Astrometric(
      Body.sun,
      utc,
      observer,
    );
    final double raRad = sun.j2000.raHours * 15.0 * _deg2Rad;
    final double decRad = sun.j2000.decDeg * _deg2Rad;
    final double d = sun.distanceAu;
    final double cosDec = math.cos(decRad);
    // Vector from observer to Sun is +sunVec; observer heliocentric is -sunVec.
    return (
      x: -d * cosDec * math.cos(raRad),
      y: -d * cosDec * math.sin(raRad),
      z: -d * math.sin(decRad),
      distAu: d,
    );
  }

  static MinorBodyEphemeris _assembleEphemeris({
    required DateTime timeUtc,
    required Observer observer,
    required ({double x, double y, double z, double distAu}) obsHelio,
    required ({double x, double y, double z}) bodyHelio,
    required double dx,
    required double dy,
    required double dz,
    required double rAu,
    required double deltaAu,
    required double magnitude,
    required bool refraction,
    double? precomputedPhaseDeg,
  }) {
    double raRad = math.atan2(dy, dx);
    if (raRad < 0) {
      raRad += 2.0 * math.pi;
    }
    final double raHours = raRad * _rad2Deg / 15.0;
    final double decDeg =
        math.asin((dz / math.max(deltaAu, 1e-12)).clamp(-1.0, 1.0)) * _rad2Deg;

    final ({Float64List azimuthDeg, Float64List altitudeDeg}) hor =
        AstroEngine.fixedHorizon(
          Float64List.fromList(<double>[raHours]),
          Float64List.fromList(<double>[decDeg]),
          timeUtc,
          observer,
          refraction: refraction,
        );

    final double phaseDeg =
        precomputedPhaseDeg ??
        _phaseAngleDeg(
          bodyHelio: bodyHelio,
          dx: dx,
          dy: dy,
          dz: dz,
          rAu: rAu,
          deltaAu: deltaAu,
        );

    // Solar elongation: angle between vector observer->Sun (-obsHelio) and
    // vector observer->Body (dx, dy, dz).
    final double dotElong =
        (-obsHelio.x * dx - obsHelio.y * dy - obsHelio.z * dz) /
        math.max(obsHelio.distAu * deltaAu, 1e-12);
    final double elongDeg = math.acos(dotElong.clamp(-1.0, 1.0)) * _rad2Deg;

    return MinorBodyEphemeris(
      timeUtc: timeUtc,
      j2000: Equatorial(raHours, decDeg),
      horizontal: Horizontal(hor.azimuthDeg[0], hor.altitudeDeg[0]),
      heliocentricAu: rAu,
      geocentricAu: deltaAu,
      phaseAngleDeg: phaseDeg,
      elongationDeg: elongDeg,
      magnitude: magnitude,
    );
  }

  static double _phaseAngleDeg({
    required ({double x, double y, double z}) bodyHelio,
    required double dx,
    required double dy,
    required double dz,
    required double rAu,
    required double deltaAu,
  }) {
    // Angle between vector body->Sun (-bodyHelio) and body->Observer (-delta).
    final double dot =
        (bodyHelio.x * dx + bodyHelio.y * dy + bodyHelio.z * dz) /
        math.max(rAu * deltaAu, 1e-12);
    return math.acos(dot.clamp(-1.0, 1.0)) * _rad2Deg;
  }

  static double _wrapMinusPiToPi(double rad) {
    double r = rad % (2.0 * math.pi);
    if (r > math.pi) {
      r -= 2.0 * math.pi;
    } else if (r < -math.pi) {
      r += 2.0 * math.pi;
    }
    return r;
  }

  static double _log10(double x) => math.log(x) / math.ln10;

  static double _sinh(double x) => 0.5 * (math.exp(x) - math.exp(-x));

  static double _cosh(double x) => 0.5 * (math.exp(x) + math.exp(-x));

  static double _cbrt(double x) => x >= 0
      ? math.pow(x, 1.0 / 3.0).toDouble()
      : -math.pow(-x, 1.0 / 3.0).toDouble();
}
