// Topocentric lunar occultations of bright zodiacal stars (月掩亮星).
//
// Geometry compares the Moon's topocentric astrometric J2000 coordinates
// (AstroEngine.j2000Astrometric, no annual aberration) against J2000 catalogue
// star coordinates so annual aberration cancels cleanly. Immersion and emersion
// are solved by bisection against the Moon's apparent topocentric semi-diameter.

import 'dart:math' as math;
import 'dart:typed_data';

import '../astro/astro_engine.dart';
import '../astro/types.dart';

/// A candidate star for lunar occultation search (J2000 catalogue coordinates).
class OccultationStar {
  const OccultationStar({
    required this.hip,
    required this.name,
    required this.bayer,
    required this.j2000,
    required this.magnitude,
    this.nameZh,
  });

  /// Hipparcos catalogue number.
  final int hip;

  /// Proper or catalogue name (English).
  final String name;

  /// Bayer / constellation designation (e.g. `Alp Tau`).
  final String bayer;

  /// J2000 equatorial coordinates.
  final Equatorial j2000;

  /// Visual magnitude (V).
  final double magnitude;

  /// Optional Traditional Chinese star name, if present in Star Note's catalog.
  final String? nameZh;

  /// Stable identifier (e.g. `HIP 21421`).
  String get id => 'HIP $hip';
}

/// Curated bright zodiacal stars (V <= 3.8, |ecliptic latitude| <= 6.5°)
/// extracted from Star Note's bundled HYG 4.1 J2000 star catalogue.
abstract final class BrightZodiacalStars {
  static const List<OccultationStar> all = <OccultationStar>[
    OccultationStar(
      hip: 21421,
      name: 'Aldebaran',
      bayer: 'Alp Tau',
      j2000: Equatorial(4.5986773, 16.5093),
      magnitude: 0.87,
      nameZh: '畢宿五',
    ),
    OccultationStar(
      hip: 65474,
      name: 'Spica',
      bayer: 'Alp Vir',
      j2000: Equatorial(13.4198833, -11.16132),
      magnitude: 0.98,
      nameZh: '角宿一',
    ),
    OccultationStar(
      hip: 80763,
      name: 'Antares',
      bayer: 'Alp Sco',
      j2000: Equatorial(16.490128, -26.432),
      magnitude: 1.06,
      nameZh: '心宿二',
    ),
    OccultationStar(
      hip: 49669,
      name: 'Regulus',
      bayer: 'Alp Leo',
      j2000: Equatorial(10.139532, 11.96721),
      magnitude: 1.36,
      nameZh: '軒轅十四',
    ),
    OccultationStar(
      hip: 25428,
      name: 'Elnath',
      bayer: 'Bet Tau',
      j2000: Equatorial(5.438198, 28.60745),
      magnitude: 1.65,
      nameZh: '五車五',
    ),
    OccultationStar(
      hip: 92855,
      name: 'Nunki',
      bayer: 'Sig Sgr',
      j2000: Equatorial(18.92109, -26.29672),
      magnitude: 2.05,
      nameZh: '斗宿四',
    ),
    OccultationStar(
      hip: 78401,
      name: 'Dschubba',
      bayer: 'Del Sco',
      j2000: Equatorial(16.0055567, -22.62171),
      magnitude: 2.29,
    ),
    OccultationStar(
      hip: 78820,
      name: 'Acrab',
      bayer: 'Bet-1 Sco',
      j2000: Equatorial(16.09062, -19.80545),
      magnitude: 2.56,
    ),
    OccultationStar(
      hip: 89931,
      name: 'Kaus Media',
      bayer: 'Del Sgr',
      j2000: Equatorial(18.3499, -29.8281),
      magnitude: 2.72,
    ),
    OccultationStar(
      hip: 61941,
      name: 'Porrima',
      bayer: 'Gam Vir',
      j2000: Equatorial(12.6943453, -1.44938),
      magnitude: 2.74,
    ),
    OccultationStar(
      hip: 72622,
      name: 'Zubenelgenubi',
      bayer: 'Alp-2 Lib',
      j2000: Equatorial(14.8479767, -16.04178),
      magnitude: 2.75,
      nameZh: '氐宿一',
    ),
    OccultationStar(
      hip: 81266,
      name: 'Paikauhale',
      bayer: 'Tau Sco',
      j2000: Equatorial(16.5980433, -28.21602),
      magnitude: 2.82,
    ),
    OccultationStar(
      hip: 90496,
      name: 'Kaus Borealis',
      bayer: 'Lam Sgr',
      j2000: Equatorial(18.4661787, -25.4217),
      magnitude: 2.82,
    ),
    OccultationStar(
      hip: 17702,
      name: 'Alcyone',
      bayer: 'Eta Tau',
      j2000: Equatorial(3.79141, 24.10514),
      magnitude: 2.85,
    ),
    OccultationStar(
      hip: 107556,
      name: 'Deneb Algedi',
      bayer: 'Del Cap',
      j2000: Equatorial(21.7840107, -16.12729),
      magnitude: 2.85,
    ),
    OccultationStar(
      hip: 30343,
      name: 'Tejat',
      bayer: 'Mu Gem',
      j2000: Equatorial(6.3826727, 22.51359),
      magnitude: 2.87,
    ),
    OccultationStar(
      hip: 94141,
      name: 'Albaldah',
      bayer: 'Pi Sgr',
      j2000: Equatorial(19.1627313, -21.02361),
      magnitude: 2.88,
    ),
    OccultationStar(
      hip: 78265,
      name: 'Fang',
      bayer: 'Pi Sco',
      j2000: Equatorial(15.9808653, -26.1141),
      magnitude: 2.89,
    ),
    OccultationStar(
      hip: 80112,
      name: 'Alniyat',
      bayer: 'Sig Sco',
      j2000: Equatorial(16.3531433, -25.5928),
      magnitude: 2.9,
    ),
    OccultationStar(
      hip: 26451,
      name: 'Tianguan',
      bayer: 'Zet Tau',
      j2000: Equatorial(5.6274127, 21.14255),
      magnitude: 2.97,
    ),
    OccultationStar(
      hip: 100345,
      name: 'Dabih',
      bayer: 'Bet Cap',
      j2000: Equatorial(20.3501867, -14.78137),
      magnitude: 3.05,
    ),
    OccultationStar(
      hip: 32246,
      name: 'Mebsuta',
      bayer: 'Eps Gem',
      j2000: Equatorial(6.732202, 25.13112),
      magnitude: 3.06,
    ),
    OccultationStar(
      hip: 92041,
      name: 'Phi Sgr',
      bayer: 'Phi Sgr',
      j2000: Equatorial(18.76094, -26.99078),
      magnitude: 3.17,
    ),
    OccultationStar(
      hip: 84970,
      name: 'The Oph',
      bayer: 'The Oph',
      j2000: Equatorial(17.3668273, -24.99955),
      magnitude: 3.27,
    ),
    OccultationStar(
      hip: 29655,
      name: 'Propus',
      bayer: 'Eta Gem',
      j2000: Equatorial(6.2479607, 22.5068),
      magnitude: 3.31,
    ),
    OccultationStar(
      hip: 93864,
      name: 'Tau Sgr',
      bayer: 'Tau Sgr',
      j2000: Equatorial(19.11567, -27.67042),
      magnitude: 3.32,
    ),
    OccultationStar(
      hip: 20894,
      name: 'Chamukuy',
      bayer: 'The-2 Tau',
      j2000: Equatorial(4.4777053, 15.87088),
      magnitude: 3.4,
    ),
    OccultationStar(
      hip: 49583,
      name: 'Eta Leo',
      bayer: 'Eta Leo',
      j2000: Equatorial(10.1222087, 16.76266),
      magnitude: 3.48,
    ),
    OccultationStar(
      hip: 35550,
      name: 'Wasat',
      bayer: 'Del Gem',
      j2000: Equatorial(7.3353827, 21.98232),
      magnitude: 3.5,
    ),
    OccultationStar(
      hip: 47508,
      name: 'Subra',
      bayer: 'Omi Leo',
      j2000: Equatorial(9.6858427, 9.89231),
      magnitude: 3.52,
    ),
    OccultationStar(
      hip: 93085,
      name: 'Xi-2 Sgr',
      bayer: 'Xi-2 Sgr',
      j2000: Equatorial(18.9621667, -21.10665),
      magnitude: 3.52,
    ),
    OccultationStar(
      hip: 20889,
      name: 'Ain',
      bayer: 'Eps Tau',
      j2000: Equatorial(4.4769427, 19.18043),
      magnitude: 3.53,
    ),
    OccultationStar(
      hip: 37740,
      name: 'Kap Gem',
      bayer: 'Kap Gem',
      j2000: Equatorial(7.7407933, 24.39799),
      magnitude: 3.57,
    ),
    OccultationStar(
      hip: 35350,
      name: 'Lam Gem',
      bayer: 'Lam Gem',
      j2000: Equatorial(7.30155, 16.54038),
      magnitude: 3.58,
    ),
    OccultationStar(
      hip: 57757,
      name: 'Zavijava',
      bayer: 'Bet Vir',
      j2000: Equatorial(11.844922, 1.76472),
      magnitude: 3.59,
    ),
    OccultationStar(
      hip: 7097,
      name: 'Alpherg',
      bayer: 'Eta Psc',
      j2000: Equatorial(1.5247253, 15.34582),
      magnitude: 3.62,
    ),
    OccultationStar(
      hip: 17847,
      name: 'Atlas',
      bayer: '27 Tau',
      j2000: Equatorial(3.8193733, 24.05342),
      magnitude: 3.62,
    ),
    OccultationStar(
      hip: 20205,
      name: 'Prima Hyadum',
      bayer: 'Gam Tau',
      j2000: Equatorial(4.3298893, 15.62764),
      magnitude: 3.65,
    ),
    OccultationStar(
      hip: 106985,
      name: 'Nashira',
      bayer: 'Gam Cap',
      j2000: Equatorial(21.6681813, -16.66231),
      magnitude: 3.69,
    ),
    OccultationStar(
      hip: 17499,
      name: 'Electra',
      bayer: '17 Tau',
      j2000: Equatorial(3.7479267, 24.11334),
      magnitude: 3.72,
    ),
    OccultationStar(
      hip: 112961,
      name: 'Lam Aqr',
      bayer: 'Lam Aqr',
      j2000: Equatorial(22.87691, -7.5796),
      magnitude: 3.73,
    ),
    OccultationStar(
      hip: 93683,
      name: 'Omi Sgr',
      bayer: 'Omi Sgr',
      j2000: Equatorial(19.07805, -21.7415),
      magnitude: 3.76,
    ),
    OccultationStar(
      hip: 20455,
      name: 'Secunda Hyadum',
      bayer: 'Del-1 Tau',
      j2000: Equatorial(4.3822467, 17.54251),
      magnitude: 3.77,
    ),
    OccultationStar(
      hip: 36046,
      name: 'Iot Gem',
      bayer: 'Iot Gem',
      j2000: Equatorial(7.4287787, 27.79808),
      magnitude: 3.78,
    ),
  ];

  static OccultationStar? byHip(int hip) {
    for (final OccultationStar s in all) {
      if (s.hip == hip) {
        return s;
      }
    }
    return null;
  }
}

/// A topocentric lunar occultation of a bright star.
class LunarOccultationEvent {
  LunarOccultationEvent({
    required this.star,
    required DateTime immersionUtc,
    required DateTime closestApproachUtc,
    required DateTime emersionUtc,
    required this.closestSeparationArcmin,
    required this.moonSemiDiameterArcmin,
    required this.starAltitudeAtImmersionDeg,
    required this.starAltitudeAtEmersionDeg,
    required this.sunAltitudeAtImmersionDeg,
    required this.sunAltitudeAtEmersionDeg,
    required this.moonIlluminatedFraction,
    required this.moonPhaseAngleDeg,
  }) : immersionUtc = immersionUtc.toUtc(),
       closestApproachUtc = closestApproachUtc.toUtc(),
       emersionUtc = emersionUtc.toUtc();

  final OccultationStar star;

  /// UTC time the star disappears behind the Moon's leading (eastern) limb.
  final DateTime immersionUtc;

  /// UTC time of minimum angular separation between star and Moon centre.
  final DateTime closestApproachUtc;

  /// UTC time the star reappears from behind the Moon's trailing (western) limb.
  final DateTime emersionUtc;

  /// Minimum angular separation from the Moon's centre, in arcminutes.
  final double closestSeparationArcmin;

  /// Apparent topocentric lunar semi-diameter at closest approach, in
  /// arcminutes.
  final double moonSemiDiameterArcmin;

  final double starAltitudeAtImmersionDeg;
  final double starAltitudeAtEmersionDeg;
  final double sunAltitudeAtImmersionDeg;
  final double sunAltitudeAtEmersionDeg;

  /// Moon illuminated fraction (0..1) at closest approach.
  final double moonIlluminatedFraction;

  /// Moon phase angle (0 new, 90 first quarter, 180 full, 270 last quarter).
  final double moonPhaseAngleDeg;

  /// Duration the star spends behind the Moon's disc.
  Duration get duration => emersionUtc.difference(immersionUtc);

  /// True when the star passes close to the Moon's limb (> 90% of radius).
  bool get isGrazing => closestSeparationArcmin > 0.90 * moonSemiDiameterArcmin;

  /// True when immersion occurs at the Moon's unlit limb (waxing Moon: the
  /// leading eastern limb is dark, making disappearance crisp and easy to time).
  bool get isDarkLimbImmersion => moonPhaseAngleDeg < 180.0;

  /// True when the star is above the horizon at either immersion or emersion.
  bool get isAboveHorizon =>
      starAltitudeAtImmersionDeg > 0 || starAltitudeAtEmersionDeg > 0;

  /// True when either immersion or emersion happens with the Sun at least in
  /// civil twilight (-6°) or deeper.
  bool get isNighttime =>
      sunAltitudeAtImmersionDeg <= -6.0 || sunAltitudeAtEmersionDeg <= -6.0;
}

/// Searches for topocentric lunar occultations of bright stars.
abstract final class LunarOccultationCalculator {
  static const double _moonRadiusKm = 1737.4;
  static const double _auKm = 149597870.7;
  static const double _phi = 0.6180339887498949;

  /// Computes the Moon's apparent topocentric angular semi-diameter in degrees
  /// from its topocentric distance in AU.
  static double moonSemiDiameterDeg(double distanceAu) {
    final double ratio = (_moonRadiusKm / (distanceAu * _auKm)).clamp(0.0, 1.0);
    return math.asin(ratio) * 180.0 / math.pi;
  }

  /// Searches `[fromUtc, toUtc]` for topocentric lunar occultations of [stars]
  /// as seen from [observer].
  ///
  /// When [requireAboveHorizon] is `true` (default), events where the star is
  /// below the horizon for both immersion and emersion are omitted.
  static List<LunarOccultationEvent> search(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    List<OccultationStar> stars = BrightZodiacalStars.all,
    bool requireAboveHorizon = true,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start) || stars.isEmpty) {
      return const <LunarOccultationEvent>[];
    }

    // Coarse 4-hour sampling of Moon's topocentric astrometric J2000 position.
    // Pad by 4 hours on each side so every local minimum inside [start, end] is
    // strictly bracketed by [gridTimes[i - 1], gridTimes[i + 1]].
    const Duration step = Duration(hours: 4);
    final DateTime scanStart = start.subtract(step);
    final DateTime scanEnd = end.add(step);

    final List<DateTime> gridTimes = <DateTime>[];
    final List<Equatorial> moonJ2000 = <Equatorial>[];
    for (DateTime t = scanStart; !t.isAfter(scanEnd); t = t.add(step)) {
      gridTimes.add(t);
      moonJ2000.add(AstroEngine.j2000Astrometric(Body.moon, t, observer).j2000);
    }

    final List<LunarOccultationEvent> events = <LunarOccultationEvent>[];

    for (final OccultationStar star in stars) {
      final List<double> seps = <double>[
        for (final Equatorial m in moonJ2000)
          angularSeparationDeg(m, star.j2000),
      ];

      ({double sepDeg, double sdDeg}) evalAt(DateTime t) {
        final AstrometricPosition pos = AstroEngine.j2000Astrometric(
          Body.moon,
          t,
          observer,
        );
        return (
          sepDeg: angularSeparationDeg(pos.j2000, star.j2000),
          sdDeg: moonSemiDiameterDeg(pos.distanceAu),
        );
      }

      DateTime? lastHitForStar;

      for (int i = 1; i < seps.length - 1; i++) {
        if (seps[i] > seps[i - 1] || seps[i] > seps[i + 1] || seps[i] > 4.0) {
          continue;
        }
        final ({DateTime time, double value}) minRes = _goldenMin(
          (DateTime t) => evalAt(t).sepDeg,
          gridTimes[i - 1],
          gridTimes[i + 1],
        );
        final ({double sepDeg, double sdDeg}) atMin = evalAt(minRes.time);
        if (atMin.sepDeg >= atMin.sdDeg) {
          continue;
        }
        if (lastHitForStar != null &&
            minRes.time.difference(lastHitForStar).abs().inMinutes < 120) {
          continue;
        }
        lastHitForStar = minRes.time;

        // Solve immersion and emersion by bisection on [tMin - 90m, tMin] and
        // [tMin, tMin + 90m].
        final DateTime imm = _bisectLimb(
          (DateTime t) {
            final ({double sepDeg, double sdDeg}) r = evalAt(t);
            return r.sepDeg - r.sdDeg;
          },
          minRes.time.subtract(const Duration(minutes: 90)),
          minRes.time,
        );
        final DateTime em = _bisectLimb(
          (DateTime t) {
            final ({double sepDeg, double sdDeg}) r = evalAt(t);
            return r.sepDeg - r.sdDeg;
          },
          minRes.time,
          minRes.time.add(const Duration(minutes: 90)),
        );

        if (em.isBefore(start) || imm.isAfter(end)) {
          continue;
        }

        final Float64List raArr = Float64List.fromList(<double>[
          star.j2000.raHours,
        ]);
        final Float64List decArr = Float64List.fromList(<double>[
          star.j2000.decDeg,
        ]);
        final double altImm = AstroEngine.fixedHorizon(
          raArr,
          decArr,
          imm,
          observer,
        ).altitudeDeg[0];
        final double altEm = AstroEngine.fixedHorizon(
          raArr,
          decArr,
          em,
          observer,
        ).altitudeDeg[0];

        if (requireAboveHorizon && altImm <= 0 && altEm <= 0) {
          continue;
        }

        final double sunAltImm = AstroEngine.position(
          Body.sun,
          imm,
          observer,
        ).horizontal.altitudeDeg;
        final double sunAltEm = AstroEngine.position(
          Body.sun,
          em,
          observer,
        ).horizontal.altitudeDeg;
        final double moonIllum = AstroEngine.illumination(
          Body.moon,
          minRes.time,
        ).illuminatedFraction;
        final double moonPhase = AstroEngine.moonPhaseDeg(minRes.time);

        events.add(
          LunarOccultationEvent(
            star: star,
            immersionUtc: imm,
            closestApproachUtc: minRes.time,
            emersionUtc: em,
            closestSeparationArcmin: atMin.sepDeg * 60.0,
            moonSemiDiameterArcmin: atMin.sdDeg * 60.0,
            starAltitudeAtImmersionDeg: altImm,
            starAltitudeAtEmersionDeg: altEm,
            sunAltitudeAtImmersionDeg: sunAltImm,
            sunAltitudeAtEmersionDeg: sunAltEm,
            moonIlluminatedFraction: moonIllum,
            moonPhaseAngleDeg: moonPhase,
          ),
        );
      }
    }

    events.sort(
      (LunarOccultationEvent a, LunarOccultationEvent b) =>
          a.closestApproachUtc.compareTo(b.closestApproachUtc),
    );
    return events;
  }

  static ({DateTime time, double value}) _goldenMin(
    double Function(DateTime) f,
    DateTime aDt,
    DateTime bDt, {
    int toleranceMs = 1000,
  }) {
    double a = aDt.millisecondsSinceEpoch.toDouble();
    double b = bDt.millisecondsSinceEpoch.toDouble();
    double c = b - _phi * (b - a);
    double d = a + _phi * (b - a);
    double fc = f(DateTime.fromMillisecondsSinceEpoch(c.round(), isUtc: true));
    double fd = f(DateTime.fromMillisecondsSinceEpoch(d.round(), isUtc: true));
    while ((b - a) > toleranceMs) {
      if (fc < fd) {
        b = d;
        d = c;
        fd = fc;
        c = b - _phi * (b - a);
        fc = f(DateTime.fromMillisecondsSinceEpoch(c.round(), isUtc: true));
      } else {
        a = c;
        c = d;
        fc = fd;
        d = a + _phi * (b - a);
        fd = f(DateTime.fromMillisecondsSinceEpoch(d.round(), isUtc: true));
      }
    }
    final DateTime mid = DateTime.fromMillisecondsSinceEpoch(
      ((a + b) / 2).round(),
      isUtc: true,
    );
    return (time: mid, value: f(mid));
  }

  static DateTime _bisectLimb(
    double Function(DateTime) f,
    DateTime aDt,
    DateTime bDt, {
    int toleranceMs = 500,
  }) {
    double a = aDt.millisecondsSinceEpoch.toDouble();
    double b = bDt.millisecondsSinceEpoch.toDouble();
    double fa = f(DateTime.fromMillisecondsSinceEpoch(a.round(), isUtc: true));
    while ((b - a) > toleranceMs) {
      final double m = (a + b) / 2.0;
      final double fm = f(
        DateTime.fromMillisecondsSinceEpoch(m.round(), isUtc: true),
      );
      if ((fa <= 0 && fm <= 0) || (fa >= 0 && fm >= 0)) {
        a = m;
        fa = fm;
      } else {
        b = m;
      }
    }
    return DateTime.fromMillisecondsSinceEpoch(
      ((a + b) / 2).round(),
      isUtc: true,
    );
  }
}
