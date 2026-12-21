import 'dart:math' as math;

import 'tle.dart';

/// Error codes returned by [Sgp4Propagator.propagate] (matching Vallado 2006).
enum Sgp4Error {
  none,

  /// Mean eccentricity outside `[0, 1)`.
  invalidEccentricity,

  /// Mean motion `<= 0`.
  invalidMeanMotion,

  /// Perturbed eccentricity outside `[0, 1)`.
  invalidPerturbedEccentricity,

  /// Semi-latus rectum `< 0`.
  invalidSemiLatusRectum,

  /// Satellite has decayed (radius `< 1.0` Earth radius).
  decayed,

  /// Deep-space orbit (`period >= 225 min`) not supported by near-Earth SGP4.
  deepSpaceUnsupported,
}

/// ECI TEME (True Equator, Mean Equinox) position & velocity produced by SGP4.
final class Sgp4State {
  const Sgp4State({
    required this.xKm,
    required this.yKm,
    required this.zKm,
    required this.vxKmS,
    required this.vyKmS,
    required this.vzKmS,
    this.error = Sgp4Error.none,
  });

  const Sgp4State.failed(this.error)
    : xKm = double.nan,
      yKm = double.nan,
      zKm = double.nan,
      vxKmS = double.nan,
      vyKmS = double.nan,
      vzKmS = double.nan;

  final double xKm;
  final double yKm;
  final double zKm;
  final double vxKmS;
  final double vyKmS;
  final double vzKmS;
  final Sgp4Error error;

  bool get isValid => error == Sgp4Error.none;
}

/// Pure-Dart implementation of Vallado's Revisiting Spacetrack Report #3
/// near-Earth SGP4 orbital propagator using WGS72 gravity constants (the
/// standard constants used to fit NORAD / CelesTrak TLEs).
///
/// Supports all near-Earth satellites (`period < 225 min`, altitude up to
/// ~5,870 km), which covers ISS, Tiangong, Hubble, and bright naked-eye LEO
/// satellites. Deep-space satellites (`period >= 225 min`) return
/// [Sgp4Error.deepSpaceUnsupported].
final class Sgp4Propagator {
  Sgp4Propagator._({
    required this.tle,
    required this.initError,
    required this.isDeepSpace,
    required this.isimp,
    required this.aycof,
    required this.con41,
    required this.cc1,
    required this.cc4,
    required this.cc5,
    required this.d2,
    required this.d3,
    required this.d4,
    required this.delmo,
    required this.eta,
    required this.argpdot,
    required this.omgcof,
    required this.sinmao,
    required this.t2cof,
    required this.t3cof,
    required this.t4cof,
    required this.t5cof,
    required this.x1mth2,
    required this.x7thm1,
    required this.mdot,
    required this.nodedot,
    required this.xlcof,
    required this.xmcof,
    required this.nodecf,
    required this.bstar,
    required this.inclo,
    required this.nodeo,
    required this.ecco,
    required this.argpo,
    required this.mo,
    required this.noUnkozai,
  });

  /// Initializes an SGP4 propagator from [tle] (Vallado `sgp4init`).
  factory Sgp4Propagator.fromTle(Tle tle) {
    final double bstar = tle.bstar;
    final double inclo = tle.inclinationDeg * _deg2rad;
    final double nodeo = tle.raanDeg * _deg2rad;
    final double ecco = tle.eccentricity;
    final double argpo = tle.argPerigeeDeg * _deg2rad;
    final double mo = tle.meanAnomalyDeg * _deg2rad;
    final double noKozai = tle.meanMotionRevPerDay / _xpdotp;

    if (ecco < 0.0 || ecco >= 1.0) {
      return _failedInit(tle, Sgp4Error.invalidEccentricity);
    }
    if (noKozai <= 0.0) {
      return _failedInit(tle, Sgp4Error.invalidMeanMotion);
    }

    const double ss = 78.0 / _radiusearthkm + 1.0;
    const double qzms2ttemp = (120.0 - 78.0) / _radiusearthkm;
    const double qzms2t = qzms2ttemp * qzms2ttemp * qzms2ttemp * qzms2ttemp;

    // Recover original mean motion (no_unkozai) and semi-major axis (ao).
    final double cosio = math.cos(inclo);
    final double cosio2 = cosio * cosio;
    final double eccsq = ecco * ecco;
    final double omeosq = 1.0 - eccsq;
    final double rteosq = math.sqrt(omeosq);

    final double ak = math.pow(_xke / noKozai, _x2o3).toDouble();
    final double d1 = 0.75 * _j2 * (3.0 * cosio2 - 1.0) / (rteosq * omeosq);
    double del = d1 / (ak * ak);
    final double adel =
        ak * (1.0 - del * del - del * (1.0 / 3.0 + 134.0 * del * del / 81.0));
    del = d1 / (adel * adel);
    final double noUnkozai = noKozai / (1.0 + del);

    final double ao = math.pow(_xke / noUnkozai, _x2o3).toDouble();
    final double sinio = math.sin(inclo);
    final double po = ao * omeosq;
    final double con42 = 1.0 - 5.0 * cosio2;
    final double con41 = -con42 - cosio2 - cosio2;
    final double posq = po * po;
    final double rp = ao * (1.0 - ecco);

    // Check for deep-space orbit (period >= 225 minutes).
    if (_twoPi / noUnkozai >= 225.0) {
      return _failedInit(
        tle,
        Sgp4Error.deepSpaceUnsupported,
        isDeepSpace: true,
      );
    }
    if (rp < 1.0) {
      return _failedInit(tle, Sgp4Error.decayed);
    }

    int isimp = 0;
    if (ao * (1.0 - ecco) < (220.0 / _radiusearthkm + 1.0)) {
      isimp = 1;
    }

    double sfour = ss;
    double qzms24 = qzms2t;
    final double perige = (rp - 1.0) * _radiusearthkm;
    if (perige < 156.0) {
      sfour = perige - 78.0;
      if (perige < 98.0) {
        sfour = 20.0;
      }
      final double qzms24temp = (120.0 - sfour) / _radiusearthkm;
      qzms24 = qzms24temp * qzms24temp * qzms24temp * qzms24temp;
      sfour = sfour / _radiusearthkm + 1.0;
    }

    final double pinvsq = 1.0 / posq;
    final double tsi = 1.0 / (ao - sfour);
    final double eta = ao * ecco * tsi;
    final double etasq = eta * eta;
    final double eeta = ecco * eta;
    final double psisq = (1.0 - etasq).abs();
    final double coef = qzms24 * math.pow(tsi, 4.0).toDouble();
    final double coef1 = coef / math.pow(psisq, 3.5).toDouble();

    final double cc2 =
        coef1 *
        noUnkozai *
        (ao * (1.0 + 1.5 * etasq + eeta * (4.0 + etasq)) +
            0.375 *
                _j2 *
                tsi /
                psisq *
                con41 *
                (8.0 + 3.0 * etasq * (8.0 + etasq)));
    final double cc1 = bstar * cc2;

    double cc3 = 0.0;
    if (ecco > 1.0e-4) {
      cc3 = -2.0 * coef * tsi * _j3oj2 * noUnkozai * sinio / ecco;
    }

    final double x1mth2 = 1.0 - cosio2;
    final double cc4 =
        2.0 *
        noUnkozai *
        coef1 *
        ao *
        omeosq *
        (eta * (2.0 + 0.5 * etasq) +
            ecco * (0.5 + 2.0 * etasq) -
            _j2 *
                tsi /
                (ao * psisq) *
                (-3.0 *
                        con41 *
                        (1.0 - 2.0 * eeta + etasq * (1.5 - 0.5 * eeta)) +
                    0.75 *
                        x1mth2 *
                        (2.0 * etasq - eeta * (1.0 + etasq)) *
                        math.cos(2.0 * argpo)));

    final double cc5 =
        2.0 *
        coef1 *
        ao *
        omeosq *
        (1.0 + 2.75 * (etasq + eeta) + eeta * etasq);

    final double cosio4 = cosio2 * cosio2;
    final double temp1 = 1.5 * _j2 * pinvsq * noUnkozai;
    final double temp2 = 0.5 * temp1 * _j2 * pinvsq;
    final double temp3 = -0.46875 * _j4 * pinvsq * pinvsq * noUnkozai;

    final double mdot =
        noUnkozai +
        0.5 * temp1 * rteosq * con41 +
        0.0625 * temp2 * rteosq * (13.0 - 78.0 * cosio2 + 137.0 * cosio4);
    final double argpdot =
        -0.5 * temp1 * con42 +
        0.0625 * temp2 * (7.0 - 114.0 * cosio2 + 395.0 * cosio4) +
        temp3 * (3.0 - 36.0 * cosio2 + 49.0 * cosio4);
    final double xhdot1 = -temp1 * cosio;
    final double nodedot =
        xhdot1 +
        (0.5 * temp2 * (4.0 - 19.0 * cosio2) +
                2.0 * temp3 * (3.0 - 7.0 * cosio2)) *
            cosio;

    final double omgcof = bstar * cc3 * math.cos(argpo);
    double xmcof = 0.0;
    if (ecco > 1.0e-4) {
      xmcof = -_x2o3 * coef * bstar / eeta;
    }
    final double nodecf = 3.5 * omeosq * xhdot1 * cc1;
    final double t2cof = 1.5 * cc1;

    final double xlcof = (cosio + 1.0).abs() > 1.5e-12
        ? -0.25 * _j3oj2 * sinio * (3.0 + 5.0 * cosio) / (1.0 + cosio)
        : -0.25 * _j3oj2 * sinio * (3.0 + 5.0 * cosio) / 1.5e-12;

    final double aycof = -0.5 * _j3oj2 * sinio;
    final double delmotemp = 1.0 + eta * math.cos(mo);
    final double delmo = delmotemp * delmotemp * delmotemp;
    final double sinmao = math.sin(mo);
    final double x7thm1 = 7.0 * cosio2 - 1.0;

    double d2 = 0.0;
    double d3 = 0.0;
    double d4 = 0.0;
    double t3cof = 0.0;
    double t4cof = 0.0;
    double t5cof = 0.0;

    if (isimp != 1) {
      final double cc1sq = cc1 * cc1;
      d2 = 4.0 * ao * tsi * cc1sq;
      final double temp = d2 * tsi * cc1 / 3.0;
      d3 = (17.0 * ao + sfour) * temp;
      d4 = 0.5 * temp * ao * tsi * (221.0 * ao + 31.0 * sfour) * cc1;
      t3cof = d2 + 2.0 * cc1sq;
      t4cof = 0.25 * (3.0 * d3 + cc1 * (12.0 * d2 + 10.0 * cc1sq));
      t5cof =
          0.2 *
          (3.0 * d4 +
              12.0 * cc1 * d3 +
              6.0 * d2 * d2 +
              15.0 * cc1sq * (2.0 * d2 + cc1sq));
    }

    return Sgp4Propagator._(
      tle: tle,
      initError: Sgp4Error.none,
      isDeepSpace: false,
      isimp: isimp,
      aycof: aycof,
      con41: con41,
      cc1: cc1,
      cc4: cc4,
      cc5: cc5,
      d2: d2,
      d3: d3,
      d4: d4,
      delmo: delmo,
      eta: eta,
      argpdot: argpdot,
      omgcof: omgcof,
      sinmao: sinmao,
      t2cof: t2cof,
      t3cof: t3cof,
      t4cof: t4cof,
      t5cof: t5cof,
      x1mth2: x1mth2,
      x7thm1: x7thm1,
      mdot: mdot,
      nodedot: nodedot,
      xlcof: xlcof,
      xmcof: xmcof,
      nodecf: nodecf,
      bstar: bstar,
      inclo: inclo,
      nodeo: nodeo,
      ecco: ecco,
      argpo: argpo,
      mo: mo,
      noUnkozai: noUnkozai,
    );
  }

  // WGS72 constants (Vallado 2006, getgravconst('wgs72')).
  static const double _mu = 398600.8;
  static const double _radiusearthkm = 6378.135;
  static const double _j2 = 0.001082616;
  static const double _j3 = -0.00000253881;
  static const double _j4 = -0.00000165597;
  static const double _j3oj2 = _j3 / _j2;
  static const double _twoPi = 2.0 * math.pi;
  static const double _deg2rad = math.pi / 180.0;
  static const double _x2o3 = 2.0 / 3.0;
  static const double _xpdotp = 1440.0 / _twoPi;

  static final double _xke =
      60.0 / math.sqrt(_radiusearthkm * _radiusearthkm * _radiusearthkm / _mu);
  static final double _vkmpersec = _radiusearthkm * _xke / 60.0;

  final Tle tle;
  final Sgp4Error initError;
  final bool isDeepSpace;

  final int isimp;
  final double aycof;
  final double con41;
  final double cc1;
  final double cc4;
  final double cc5;
  final double d2;
  final double d3;
  final double d4;
  final double delmo;
  final double eta;
  final double argpdot;
  final double omgcof;
  final double sinmao;
  final double t2cof;
  final double t3cof;
  final double t4cof;
  final double t5cof;
  final double x1mth2;
  final double x7thm1;
  final double mdot;
  final double nodedot;
  final double xlcof;
  final double xmcof;
  final double nodecf;

  final double bstar;
  final double inclo;
  final double nodeo;
  final double ecco;
  final double argpo;
  final double mo;
  final double noUnkozai;

  static Sgp4Propagator _failedInit(
    Tle tle,
    Sgp4Error error, {
    bool isDeepSpace = false,
  }) => Sgp4Propagator._(
    tle: tle,
    initError: error,
    isDeepSpace: isDeepSpace,
    isimp: 0,
    aycof: 0,
    con41: 0,
    cc1: 0,
    cc4: 0,
    cc5: 0,
    d2: 0,
    d3: 0,
    d4: 0,
    delmo: 0,
    eta: 0,
    argpdot: 0,
    omgcof: 0,
    sinmao: 0,
    t2cof: 0,
    t3cof: 0,
    t4cof: 0,
    t5cof: 0,
    x1mth2: 0,
    x7thm1: 0,
    mdot: 0,
    nodedot: 0,
    xlcof: 0,
    xmcof: 0,
    nodecf: 0,
    bstar: 0,
    inclo: 0,
    nodeo: 0,
    ecco: 0,
    argpo: 0,
    mo: 0,
    noUnkozai: 0,
  );

  /// Propagates the satellite to [timeUtc] (UTC).
  Sgp4State propagateUtc(DateTime timeUtc) {
    final ({double jd, double jdFrac}) target = julianDateSplit(timeUtc);
    final double tsinceMin =
        ((target.jd - tle.epochJd) + (target.jdFrac - tle.epochJdFrac)) *
        1440.0;
    return propagateTsince(tsinceMin);
  }

  /// Propagates the satellite by [tsinceMin] minutes since the TLE epoch
  /// (Vallado `sgp4`).
  Sgp4State propagateTsince(double tsinceMin) {
    if (initError != Sgp4Error.none) {
      return Sgp4State.failed(initError);
    }

    final double t = tsinceMin;

    // Update for secular gravity and atmospheric drag.
    final double xmdf = mo + mdot * t;
    final double argpdf = argpo + argpdot * t;
    final double nodedf = nodeo + nodedot * t;
    double argpm = argpdf;
    double mm = xmdf;
    final double t2 = t * t;
    final double nodem = nodedf + nodecf * t2;
    double tempa = 1.0 - cc1 * t;
    double tempe = bstar * cc4 * t;
    double templ = t2cof * t2;

    if (isimp != 1) {
      final double delomg = omgcof * t;
      final double delmtemp = 1.0 + eta * math.cos(xmdf);
      final double delm = xmcof * (delmtemp * delmtemp * delmtemp - delmo);
      final double temp = delomg + delm;
      mm = xmdf + temp;
      argpm = argpdf - temp;
      final double t3 = t2 * t;
      final double t4 = t3 * t;
      tempa = tempa - d2 * t2 - d3 * t3 - d4 * t4;
      tempe = tempe + bstar * cc5 * (math.sin(mm) - sinmao);
      templ = templ + t3cof * t3 + t4 * (t4cof + t * t5cof);
    }

    final double nm = noUnkozai;
    if (nm <= 0.0) {
      return const Sgp4State.failed(Sgp4Error.invalidMeanMotion);
    }
    final double am = math.pow(_xke / nm, _x2o3).toDouble() * tempa * tempa;
    double em = ecco - tempe;
    if (em >= 1.0 || em < -0.001) {
      return const Sgp4State.failed(Sgp4Error.invalidEccentricity);
    }
    if (em < 1.0e-6) {
      em = 1.0e-6;
    }

    mm = mm + noUnkozai * templ;
    double xlm = mm + argpm + nodem;
    double nodemNorm = nodem % _twoPi;
    if (nodemNorm < 0.0) {
      nodemNorm += _twoPi;
    }
    argpm = argpm % _twoPi;
    xlm = xlm % _twoPi;
    mm = (xlm - argpm - nodemNorm) % _twoPi;

    // Long period periodics.
    final double sinim = math.sin(inclo);
    final double cosim = math.cos(inclo);
    final double axnl = em * math.cos(argpm);
    final double tempInv = 1.0 / (am * (1.0 - em * em));
    final double aynl = em * math.sin(argpm) + tempInv * aycof;
    final double xl = mm + argpm + nodemNorm + tempInv * xlcof * axnl;

    // Solve Kepler's equation iteratively.
    final double u = (xl - nodemNorm) % _twoPi;
    double eo1 = u;
    double tem5 = 9999.9;
    double sineo1 = 0.0;
    double coseo1 = 0.0;
    int ktr = 1;
    while (tem5.abs() >= 1.0e-12 && ktr <= 10) {
      sineo1 = math.sin(eo1);
      coseo1 = math.cos(eo1);
      tem5 = 1.0 - coseo1 * axnl - sineo1 * aynl;
      tem5 = (u - aynl * coseo1 + axnl * sineo1 - eo1) / tem5;
      if (tem5.abs() >= 0.95) {
        tem5 = tem5 > 0.0 ? 0.95 : -0.95;
      }
      eo1 += tem5;
      ktr += 1;
    }

    // Short period preliminary quantities.
    final double ecose = axnl * coseo1 + aynl * sineo1;
    final double esine = axnl * sineo1 - aynl * coseo1;
    final double el2 = axnl * axnl + aynl * aynl;
    final double pl = am * (1.0 - el2);
    if (pl < 0.0) {
      return const Sgp4State.failed(Sgp4Error.invalidSemiLatusRectum);
    }

    final double rl = am * (1.0 - ecose);
    final double rdotl = math.sqrt(am) * esine / rl;
    final double rvdotl = math.sqrt(pl) / rl;
    final double betal = math.sqrt(1.0 - el2);
    final double temp = esine / (1.0 + betal);
    final double sinu = am / rl * (sineo1 - aynl - axnl * temp);
    final double cosu = am / rl * (coseo1 - axnl + aynl * temp);
    final double su = math.atan2(sinu, cosu);
    final double sin2u = (cosu + cosu) * sinu;
    final double cos2u = 1.0 - 2.0 * sinu * sinu;
    final double invPl = 1.0 / pl;
    final double temp1 = 0.5 * _j2 * invPl;
    final double temp2 = temp1 * invPl;

    // Update for short period periodics.
    final double mrt =
        rl * (1.0 - 1.5 * temp2 * betal * con41) + 0.5 * temp1 * x1mth2 * cos2u;
    if (mrt < 1.0) {
      return const Sgp4State.failed(Sgp4Error.decayed);
    }
    final double suCorr = su - 0.25 * temp2 * x7thm1 * sin2u;
    final double xnode = nodemNorm + 1.5 * temp2 * cosim * sin2u;
    final double xinc = inclo + 1.5 * temp2 * cosim * sinim * cos2u;
    final double mvt = rdotl - nm * temp1 * x1mth2 * sin2u / _xke;
    final double rvdot =
        rvdotl + nm * temp1 * (x1mth2 * cos2u + 1.5 * con41) / _xke;

    // Orientation vectors.
    final double sinsu = math.sin(suCorr);
    final double cossu = math.cos(suCorr);
    final double snod = math.sin(xnode);
    final double cnod = math.cos(xnode);
    final double sini = math.sin(xinc);
    final double cosi = math.cos(xinc);
    final double xmx = -snod * cosi;
    final double xmy = cnod * cosi;
    final double ux = xmx * sinsu + cnod * cossu;
    final double uy = xmy * sinsu + snod * cossu;
    final double uz = sini * sinsu;
    final double vx = xmx * cossu - cnod * sinsu;
    final double vy = xmy * cossu - snod * sinsu;
    final double vz = sini * cossu;

    // Position (km) and velocity (km/s) in TEME frame.
    final double rScale = mrt * _radiusearthkm;
    return Sgp4State(
      xKm: rScale * ux,
      yKm: rScale * uy,
      zKm: rScale * uz,
      vxKmS: (mvt * ux + rvdot * vx) * _vkmpersec,
      vyKmS: (mvt * uy + rvdot * vy) * _vkmpersec,
      vzKmS: (mvt * uz + rvdot * vz) * _vkmpersec,
    );
  }
}
