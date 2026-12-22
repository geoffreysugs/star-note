// Topocentric lunar occultations of bright zodiacal stars (月掩亮星).
//
// Geometry compares the Moon's topocentric J2000 place with the star's J2000
// place shifted by aberration; the Moon's own place needs no shift. Immersion
// and emersion are solved by bisection against the Moon's apparent topocentric
// semi-diameter.

import 'dart:math' as math;
import 'dart:typed_data';

import '../astro/astro_engine.dart';
import '../astro/types.dart';

/// A candidate star for lunar occultation search (epoch J2000.0 catalogue
/// coordinates with proper motion).
class OccultationStar {
  const OccultationStar({
    required this.hip,
    required this.name,
    required this.bayer,
    required this.j2000,
    required this.magnitude,
    this.pmRaMasPerYr = 0.0,
    this.pmDecMasPerYr = 0.0,
    this.nameZh,
  });

  static final DateTime _j2000Utc = DateTime.utc(2000, 1, 1, 12);

  /// Hipparcos catalogue number.
  final int hip;

  /// Proper or catalogue name (English).
  final String name;

  /// Bayer / constellation designation (e.g. `Alp Tau`).
  final String bayer;

  /// J2000.0 (epoch 2000.0) equatorial coordinates.
  final Equatorial j2000;

  /// Visual magnitude (V).
  final double magnitude;

  /// Proper motion in right ascension (`μα* = μα·cos δ`), in mas/yr (HYG 4.1).
  final double pmRaMasPerYr;

  /// Proper motion in declination (`μδ`), in mas/yr (HYG 4.1).
  final double pmDecMasPerYr;

  /// Optional Traditional Chinese star name, if present in Star Note's catalog.
  final String? nameZh;

  /// Stable identifier (e.g. `HIP 21421`).
  String get id => 'HIP $hip';

  /// Propagates [j2000] to the epoch of [utc] in the J2000.0 ICRS frame using
  /// linear proper motion.
  Equatorial positionAtEpoch(DateTime utc) {
    if (pmRaMasPerYr == 0.0 && pmDecMasPerYr == 0.0) {
      return j2000;
    }
    final double years =
        (utc.toUtc().millisecondsSinceEpoch -
            _j2000Utc.millisecondsSinceEpoch) /
        (365.25 * Duration.millisecondsPerDay);
    final double decDeg = (j2000.decDeg + pmDecMasPerYr * years / 3.6e6).clamp(
      -90.0,
      90.0,
    );
    final double cosDec = math.cos(decDeg * math.pi / 180.0);
    final double dRaHours = cosDec.abs() < 1e-6
        ? 0.0
        : (pmRaMasPerYr * years / 3.6e6) / cosDec / 15.0;
    final double rawRa = (j2000.raHours + dRaHours) % 24.0;
    final double raHours = rawRa < 0 ? rawRa + 24.0 : rawRa;
    return Equatorial(raHours, decDeg);
  }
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
      pmRaMasPerYr: 62.78,
      pmDecMasPerYr: -189.36,
      nameZh: '畢宿五',
    ),
    OccultationStar(
      hip: 65474,
      name: 'Spica',
      bayer: 'Alp Vir',
      j2000: Equatorial(13.4198833, -11.16132),
      magnitude: 0.98,
      pmRaMasPerYr: -42.5,
      pmDecMasPerYr: -31.73,
      nameZh: '角宿一',
    ),
    OccultationStar(
      hip: 80763,
      name: 'Antares',
      bayer: 'Alp Sco',
      j2000: Equatorial(16.490128, -26.432),
      magnitude: 1.06,
      pmRaMasPerYr: -10.16,
      pmDecMasPerYr: -23.21,
      nameZh: '心宿二',
    ),
    OccultationStar(
      hip: 49669,
      name: 'Regulus',
      bayer: 'Alp Leo',
      j2000: Equatorial(10.139532, 11.96721),
      magnitude: 1.36,
      pmRaMasPerYr: -249.4,
      pmDecMasPerYr: 4.91,
      nameZh: '軒轅十四',
    ),
    OccultationStar(
      hip: 25428,
      name: 'Elnath',
      bayer: 'Bet Tau',
      j2000: Equatorial(5.438198, 28.60745),
      magnitude: 1.65,
      pmRaMasPerYr: 23.28,
      pmDecMasPerYr: -174.22,
      nameZh: '五車五',
    ),
    OccultationStar(
      hip: 92855,
      name: 'Nunki',
      bayer: 'Sig Sgr',
      j2000: Equatorial(18.92109, -26.29672),
      magnitude: 2.05,
      pmRaMasPerYr: 13.87,
      pmDecMasPerYr: -52.65,
      nameZh: '斗宿四',
    ),
    OccultationStar(
      hip: 78401,
      name: 'Dschubba',
      bayer: 'Del Sco',
      j2000: Equatorial(16.0055567, -22.62171),
      magnitude: 2.29,
      pmRaMasPerYr: -8.67,
      pmDecMasPerYr: -36.9,
    ),
    OccultationStar(
      hip: 78820,
      name: 'Acrab',
      bayer: 'Bet-1 Sco',
      j2000: Equatorial(16.09062, -19.80545),
      magnitude: 2.56,
      pmRaMasPerYr: -6.75,
      pmDecMasPerYr: -24.89,
    ),
    OccultationStar(
      hip: 89931,
      name: 'Kaus Media',
      bayer: 'Del Sgr',
      j2000: Equatorial(18.3499, -29.8281),
      magnitude: 2.72,
      pmRaMasPerYr: 29.96,
      pmDecMasPerYr: -26.38,
    ),
    OccultationStar(
      hip: 61941,
      name: 'Porrima',
      bayer: 'Gam Vir',
      j2000: Equatorial(12.6943453, -1.44938),
      magnitude: 2.74,
      pmRaMasPerYr: -616.66,
      pmDecMasPerYr: 60.66,
    ),
    OccultationStar(
      hip: 72622,
      name: 'Zubenelgenubi',
      bayer: 'Alp-2 Lib',
      j2000: Equatorial(14.8479767, -16.04178),
      magnitude: 2.75,
      pmRaMasPerYr: -105.69,
      pmDecMasPerYr: -69.0,
      nameZh: '氐宿一',
    ),
    OccultationStar(
      hip: 81266,
      name: 'Paikauhale',
      bayer: 'Tau Sco',
      j2000: Equatorial(16.5980433, -28.21602),
      magnitude: 2.82,
      pmRaMasPerYr: -8.59,
      pmDecMasPerYr: -22.5,
    ),
    OccultationStar(
      hip: 90496,
      name: 'Kaus Borealis',
      bayer: 'Lam Sgr',
      j2000: Equatorial(18.4661787, -25.4217),
      magnitude: 2.82,
      pmRaMasPerYr: -44.81,
      pmDecMasPerYr: -186.29,
    ),
    OccultationStar(
      hip: 17702,
      name: 'Alcyone',
      bayer: 'Eta Tau',
      j2000: Equatorial(3.79141, 24.10514),
      magnitude: 2.85,
      pmRaMasPerYr: 19.35,
      pmDecMasPerYr: -43.11,
    ),
    OccultationStar(
      hip: 107556,
      name: 'Deneb Algedi',
      bayer: 'Del Cap',
      j2000: Equatorial(21.7840107, -16.12729),
      magnitude: 2.85,
      pmRaMasPerYr: 263.26,
      pmDecMasPerYr: -296.23,
    ),
    OccultationStar(
      hip: 30343,
      name: 'Tejat',
      bayer: 'Mu Gem',
      j2000: Equatorial(6.3826727, 22.51359),
      magnitude: 2.87,
      pmRaMasPerYr: 56.84,
      pmDecMasPerYr: -108.79,
    ),
    OccultationStar(
      hip: 94141,
      name: 'Albaldah',
      bayer: 'Pi Sgr',
      j2000: Equatorial(19.1627313, -21.02361),
      magnitude: 2.88,
      pmRaMasPerYr: -1.17,
      pmDecMasPerYr: -36.83,
    ),
    OccultationStar(
      hip: 78265,
      name: 'Fang',
      bayer: 'Pi Sco',
      j2000: Equatorial(15.9808653, -26.1141),
      magnitude: 2.89,
      pmRaMasPerYr: -12.0,
      pmDecMasPerYr: -25.71,
    ),
    OccultationStar(
      hip: 80112,
      name: 'Alniyat',
      bayer: 'Sig Sco',
      j2000: Equatorial(16.3531433, -25.5928),
      magnitude: 2.9,
      pmRaMasPerYr: -10.03,
      pmDecMasPerYr: -18.03,
    ),
    OccultationStar(
      hip: 26451,
      name: 'Tianguan',
      bayer: 'Zet Tau',
      j2000: Equatorial(5.6274127, 21.14255),
      magnitude: 2.97,
      pmRaMasPerYr: 2.39,
      pmDecMasPerYr: -18.04,
    ),
    OccultationStar(
      hip: 100345,
      name: 'Dabih',
      bayer: 'Bet Cap',
      j2000: Equatorial(20.3501867, -14.78137),
      magnitude: 3.05,
      pmRaMasPerYr: 48.42,
      pmDecMasPerYr: 14.0,
    ),
    OccultationStar(
      hip: 32246,
      name: 'Mebsuta',
      bayer: 'Eps Gem',
      j2000: Equatorial(6.732202, 25.13112),
      magnitude: 3.06,
      pmRaMasPerYr: -5.93,
      pmDecMasPerYr: -12.81,
    ),
    OccultationStar(
      hip: 92041,
      name: 'Phi Sgr',
      bayer: 'Phi Sgr',
      j2000: Equatorial(18.76094, -26.99078),
      magnitude: 3.17,
      pmRaMasPerYr: 51.15,
      pmDecMasPerYr: 0.45,
    ),
    OccultationStar(
      hip: 84970,
      name: 'The Oph',
      bayer: 'The Oph',
      j2000: Equatorial(17.3668273, -24.99955),
      magnitude: 3.27,
      pmRaMasPerYr: -8.84,
      pmDecMasPerYr: -23.64,
    ),
    OccultationStar(
      hip: 29655,
      name: 'Propus',
      bayer: 'Eta Gem',
      j2000: Equatorial(6.2479607, 22.5068),
      magnitude: 3.31,
      pmRaMasPerYr: -62.53,
      pmDecMasPerYr: -10.24,
    ),
    OccultationStar(
      hip: 93864,
      name: 'Tau Sgr',
      bayer: 'Tau Sgr',
      j2000: Equatorial(19.11567, -27.67042),
      magnitude: 3.32,
      pmRaMasPerYr: -50.79,
      pmDecMasPerYr: -250.51,
    ),
    OccultationStar(
      hip: 20894,
      name: 'Chamukuy',
      bayer: 'The-2 Tau',
      j2000: Equatorial(4.4777053, 15.87088),
      magnitude: 3.4,
      pmRaMasPerYr: 108.66,
      pmDecMasPerYr: -26.39,
    ),
    OccultationStar(
      hip: 49583,
      name: 'Eta Leo',
      bayer: 'Eta Leo',
      j2000: Equatorial(10.1222087, 16.76266),
      magnitude: 3.48,
      pmRaMasPerYr: -1.94,
      pmDecMasPerYr: -0.53,
    ),
    OccultationStar(
      hip: 35550,
      name: 'Wasat',
      bayer: 'Del Gem',
      j2000: Equatorial(7.3353827, 21.98232),
      magnitude: 3.5,
      pmRaMasPerYr: -18.72,
      pmDecMasPerYr: -7.76,
    ),
    OccultationStar(
      hip: 47508,
      name: 'Subra',
      bayer: 'Omi Leo',
      j2000: Equatorial(9.6858427, 9.89231),
      magnitude: 3.52,
      pmRaMasPerYr: -143.67,
      pmDecMasPerYr: -37.45,
    ),
    OccultationStar(
      hip: 93085,
      name: 'Xi-2 Sgr',
      bayer: 'Xi-2 Sgr',
      j2000: Equatorial(18.9621667, -21.10665),
      magnitude: 3.52,
      pmRaMasPerYr: 34.91,
      pmDecMasPerYr: -12.33,
    ),
    OccultationStar(
      hip: 20889,
      name: 'Ain',
      bayer: 'Eps Tau',
      j2000: Equatorial(4.4769427, 19.18043),
      magnitude: 3.53,
      pmRaMasPerYr: 107.23,
      pmDecMasPerYr: -36.77,
    ),
    OccultationStar(
      hip: 37740,
      name: 'Kap Gem',
      bayer: 'Kap Gem',
      j2000: Equatorial(7.7407933, 24.39799),
      magnitude: 3.57,
      pmRaMasPerYr: -22.45,
      pmDecMasPerYr: -56.24,
    ),
    OccultationStar(
      hip: 35350,
      name: 'Lam Gem',
      bayer: 'Lam Gem',
      j2000: Equatorial(7.30155, 16.54038),
      magnitude: 3.58,
      pmRaMasPerYr: -46.09,
      pmDecMasPerYr: -37.9,
    ),
    OccultationStar(
      hip: 57757,
      name: 'Zavijava',
      bayer: 'Bet Vir',
      j2000: Equatorial(11.844922, 1.76472),
      magnitude: 3.59,
      pmRaMasPerYr: 740.96,
      pmDecMasPerYr: -271.18,
    ),
    OccultationStar(
      hip: 7097,
      name: 'Alpherg',
      bayer: 'Eta Psc',
      j2000: Equatorial(1.5247253, 15.34582),
      magnitude: 3.62,
      pmRaMasPerYr: 25.73,
      pmDecMasPerYr: -3.29,
    ),
    OccultationStar(
      hip: 17847,
      name: 'Atlas',
      bayer: '27 Tau',
      j2000: Equatorial(3.8193733, 24.05342),
      magnitude: 3.62,
      pmRaMasPerYr: 17.77,
      pmDecMasPerYr: -44.7,
    ),
    OccultationStar(
      hip: 20205,
      name: 'Prima Hyadum',
      bayer: 'Gam Tau',
      j2000: Equatorial(4.3298893, 15.62764),
      magnitude: 3.65,
      pmRaMasPerYr: 115.29,
      pmDecMasPerYr: -23.86,
    ),
    OccultationStar(
      hip: 106985,
      name: 'Nashira',
      bayer: 'Gam Cap',
      j2000: Equatorial(21.6681813, -16.66231),
      magnitude: 3.69,
      pmRaMasPerYr: 187.39,
      pmDecMasPerYr: -22.33,
    ),
    OccultationStar(
      hip: 17499,
      name: 'Electra',
      bayer: '17 Tau',
      j2000: Equatorial(3.7479267, 24.11334),
      magnitude: 3.72,
      pmRaMasPerYr: 21.55,
      pmDecMasPerYr: -44.92,
    ),
    OccultationStar(
      hip: 112961,
      name: 'Lam Aqr',
      bayer: 'Lam Aqr',
      j2000: Equatorial(22.87691, -7.5796),
      magnitude: 3.73,
      pmRaMasPerYr: 19.51,
      pmDecMasPerYr: 32.71,
    ),
    OccultationStar(
      hip: 93683,
      name: 'Omi Sgr',
      bayer: 'Omi Sgr',
      j2000: Equatorial(19.07805, -21.7415),
      magnitude: 3.76,
      pmRaMasPerYr: 76.26,
      pmDecMasPerYr: -58.08,
    ),
    OccultationStar(
      hip: 20455,
      name: 'Secunda Hyadum',
      bayer: 'Del-1 Tau',
      j2000: Equatorial(4.3822467, 17.54251),
      magnitude: 3.77,
      pmRaMasPerYr: 107.75,
      pmDecMasPerYr: -28.84,
    ),
    OccultationStar(
      hip: 36046,
      name: 'Iot Gem',
      bayer: 'Iot Gem',
      j2000: Equatorial(7.4287787, 27.79808),
      magnitude: 3.78,
      pmRaMasPerYr: -121.28,
      pmDecMasPerYr: -84.43,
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

  /// Shifts a catalogue place by the aberration of light, up to 20.5" (about
  /// 40 s of Moon motion). The Moon needs no such shift: it travels round the
  /// Sun with the Earth, so its geometric and apparent places agree.
  static Equatorial withAberration(
    Equatorial star,
    DateTime time,
    Observer observer,
  ) {
    const double lightAuPerDay = 173.1446;
    ({double x, double y, double z}) sun(DateTime t) {
      final BodyPosition p = AstroEngine.position(Body.sun, t, observer);
      final double ra = p.j2000.raHours * math.pi / 12;
      final double dec = p.j2000.decDeg * math.pi / 180;
      return (
        x: p.distanceAu * math.cos(dec) * math.cos(ra),
        y: p.distanceAu * math.cos(dec) * math.sin(ra),
        z: p.distanceAu * math.sin(dec),
      );
    }

    // The Earth moves opposite to the way the Sun seems to; two hours apart.
    final ({double x, double y, double z}) a = sun(
      time.subtract(const Duration(hours: 1)),
    );
    final ({double x, double y, double z}) b = sun(
      time.add(const Duration(hours: 1)),
    );
    const double scale = 12 / lightAuPerDay;
    final double ra = star.raHours * math.pi / 12;
    final double dec = star.decDeg * math.pi / 180;
    final double x = math.cos(dec) * math.cos(ra) + (a.x - b.x) * scale;
    final double y = math.cos(dec) * math.sin(ra) + (a.y - b.y) * scale;
    final double z = math.sin(dec) + (a.z - b.z) * scale;
    return Equatorial(
      (math.atan2(y, x) * 12 / math.pi) % 24,
      math.atan2(z, math.sqrt(x * x + y * y)) * 180 / math.pi,
    );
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

    final DateTime epochMid = DateTime.fromMillisecondsSinceEpoch(
      ((start.millisecondsSinceEpoch + end.millisecondsSinceEpoch) / 2).round(),
      isUtc: true,
    );

    final List<LunarOccultationEvent> events = <LunarOccultationEvent>[];

    for (final OccultationStar star in stars) {
      // Propagate epoch J2000.0 catalogue coordinates to the search window
      // midpoint (proper motion change over a single year is < 1").
      final Equatorial starPos = star.positionAtEpoch(epochMid);
      final List<double> seps = <double>[
        for (final Equatorial m in moonJ2000) angularSeparationDeg(m, starPos),
      ];

      // The star's apparent place near the approach being solved; the coarse
      // scan above does not need the 20" difference.
      Equatorial apparent = starPos;
      ({double sepDeg, double sdDeg}) evalAt(DateTime t) {
        final AstrometricPosition pos = AstroEngine.j2000Astrometric(
          Body.moon,
          t,
          observer,
        );
        return (
          sepDeg: angularSeparationDeg(pos.j2000, apparent),
          sdDeg: moonSemiDiameterDeg(pos.distanceAu),
        );
      }

      DateTime? lastHitForStar;

      for (int i = 1; i < seps.length - 1; i++) {
        if (seps[i] > seps[i - 1] || seps[i] > seps[i + 1] || seps[i] > 4.0) {
          continue;
        }
        apparent = withAberration(starPos, gridTimes[i], observer);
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
          starPos.raHours,
        ]);
        final Float64List decArr = Float64List.fromList(<double>[
          starPos.decDeg,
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

/// A topocentric lunar occultation of a naked-eye planet (月掩行星).
///
/// A planet is a disc, not a point, so it takes a while to disappear and to
/// come back: [immersionStartUtc] is when the Moon's limb first touches the
/// planet, [immersionEndUtc] when the planet is completely gone,
/// [emersionStartUtc] when it starts to reappear and [emersionEndUtc] when it
/// is whole again. When only part of the disc is ever covered ([isPartial])
/// the two inner times are `null`. Saturn's rings are not included: the times
/// are for the globe.
class PlanetOccultationEvent {
  PlanetOccultationEvent({
    required this.planet,
    required DateTime immersionStartUtc,
    required DateTime? immersionEndUtc,
    required DateTime closestApproachUtc,
    required DateTime? emersionStartUtc,
    required DateTime emersionEndUtc,
    required this.closestSeparationArcmin,
    required this.moonSemiDiameterArcmin,
    required this.planetSemiDiameterArcsec,
    required this.magnitude,
    required this.planetAltitudeAtImmersionDeg,
    required this.planetAltitudeAtEmersionDeg,
    required this.sunAltitudeAtImmersionDeg,
    required this.sunAltitudeAtEmersionDeg,
    required this.sunElongationDeg,
    required this.moonIlluminatedFraction,
    required this.moonPhaseAngleDeg,
  }) : immersionStartUtc = immersionStartUtc.toUtc(),
       immersionEndUtc = immersionEndUtc?.toUtc(),
       closestApproachUtc = closestApproachUtc.toUtc(),
       emersionStartUtc = emersionStartUtc?.toUtc(),
       emersionEndUtc = emersionEndUtc.toUtc();

  final Body planet;
  final DateTime immersionStartUtc;
  final DateTime? immersionEndUtc;
  final DateTime closestApproachUtc;
  final DateTime? emersionStartUtc;
  final DateTime emersionEndUtc;
  final double closestSeparationArcmin;
  final double moonSemiDiameterArcmin;
  final double planetSemiDiameterArcsec;

  /// Visual magnitude of the planet.
  final double magnitude;
  final double planetAltitudeAtImmersionDeg;
  final double planetAltitudeAtEmersionDeg;
  final double sunAltitudeAtImmersionDeg;
  final double sunAltitudeAtEmersionDeg;

  /// Angle between the planet and the Sun at closest approach.
  final double sunElongationDeg;
  final double moonIlluminatedFraction;
  final double moonPhaseAngleDeg;

  /// Only part of the disc is covered, at most.
  bool get isPartial => immersionEndUtc == null || emersionStartUtc == null;

  /// From first to last contact.
  Duration get duration => emersionEndUtc.difference(immersionStartUtc);

  /// The planet disappears at the Moon's unlit limb (waxing Moon).
  bool get isDarkLimbImmersion => moonPhaseAngleDeg < 180.0;

  bool get isAboveHorizon =>
      planetAltitudeAtImmersionDeg > 0 || planetAltitudeAtEmersionDeg > 0;

  /// Disappearance or reappearance happens with the Sun at least 6° down.
  bool get isNighttime =>
      sunAltitudeAtImmersionDeg <= -6.0 || sunAltitudeAtEmersionDeg <= -6.0;

  /// The Sun is up at disappearance or reappearance.
  bool get isDaytime =>
      sunAltitudeAtImmersionDeg > 0 || sunAltitudeAtEmersionDeg > 0;
}

/// Searches for lunar occultations of the planets visible to the naked eye.
abstract final class PlanetOccultationCalculator {
  static const List<Body> nakedEyePlanets = <Body>[
    Body.mercury,
    Body.venus,
    Body.mars,
    Body.jupiter,
    Body.saturn,
  ];

  static const double _auKm = 149597870.7;

  /// Equatorial radii in km (IAU). Saturn's is the globe without rings.
  static double _radiusKm(Body planet) => switch (planet) {
    Body.mercury => 2439.7,
    Body.venus => 6051.8,
    Body.mars => 3396.2,
    Body.jupiter => 71492,
    Body.saturn => 60268,
    _ => throw ArgumentError.value(planet, 'planet', 'not a naked-eye planet'),
  };

  static double planetSemiDiameterDeg(Body planet, double distanceAu) =>
      math.asin((_radiusKm(planet) / (distanceAu * _auKm)).clamp(0.0, 1.0)) *
      180.0 /
      math.pi;

  /// Searches `[fromUtc, toUtc]` for occultations of [planets] seen from
  /// [observer].
  ///
  /// Events closer to the Sun than [minSunElongationDeg] are left out: the
  /// planet cannot be seen there and looking for it is dangerous.
  static List<PlanetOccultationEvent> search(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    List<Body> planets = nakedEyePlanets,
    bool requireAboveHorizon = true,
    double minSunElongationDeg = 10.0,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start) || planets.isEmpty) {
      return const <PlanetOccultationEvent>[];
    }

    const Duration step = Duration(hours: 4);
    final List<DateTime> grid = <DateTime>[];
    final List<Equatorial> moon = <Equatorial>[];

    // Apparent places, with aberration: the planet's light left long ago and
    // the Earth has moved since, so the astrometric place used for stars is
    // some 20" (40 s of Moon motion) off here.
    BodyPosition place(Body body, DateTime t) =>
        AstroEngine.position(body, t, observer);
    for (
      DateTime t = start.subtract(step);
      !t.isAfter(end.add(step));
      t = t.add(step)
    ) {
      grid.add(t);
      moon.add(place(Body.moon, t).j2000);
    }

    final List<PlanetOccultationEvent> events = <PlanetOccultationEvent>[];
    for (final Body planet in planets) {
      ({double sep, double moonSd, double planetSd}) at(DateTime t) {
        final BodyPosition m = place(Body.moon, t);
        final BodyPosition p = place(planet, t);
        return (
          sep: angularSeparationDeg(m.j2000, p.j2000),
          moonSd: LunarOccultationCalculator.moonSemiDiameterDeg(m.distanceAu),
          planetSd: planetSemiDiameterDeg(planet, p.distanceAu),
        );
      }

      final List<double> seps = <double>[
        for (int i = 0; i < grid.length; i++)
          angularSeparationDeg(moon[i], place(planet, grid[i]).j2000),
      ];
      DateTime? previous;

      for (int i = 1; i < seps.length - 1; i++) {
        if (seps[i] > seps[i - 1] || seps[i] > seps[i + 1] || seps[i] > 4.0) {
          continue;
        }
        final DateTime closest = LunarOccultationCalculator._goldenMin(
          (DateTime t) => at(t).sep,
          grid[i - 1],
          grid[i + 1],
        ).time;
        final ({double sep, double moonSd, double planetSd}) c = at(closest);
        if (c.sep >= c.moonSd + c.planetSd ||
            (previous != null &&
                closest.difference(previous).abs().inMinutes < 120)) {
          continue;
        }
        previous = closest;

        // Distance outside the outer (first/last contact) and inner (disc
        // completely hidden) limits.
        double outer(DateTime t) {
          final ({double sep, double moonSd, double planetSd}) r = at(t);
          return r.sep - (r.moonSd + r.planetSd);
        }

        double inner(DateTime t) {
          final ({double sep, double moonSd, double planetSd}) r = at(t);
          return r.sep - (r.moonSd - r.planetSd);
        }

        const Duration reach = Duration(minutes: 90);
        DateTime limb(double Function(DateTime) f, {required bool before}) =>
            LunarOccultationCalculator._bisectLimb(
              f,
              before ? closest.subtract(reach) : closest,
              before ? closest : closest.add(reach),
            );
        final DateTime first = limb(outer, before: true);
        final DateTime last = limb(outer, before: false);
        if (last.isBefore(start) || first.isAfter(end)) {
          continue;
        }
        final bool total = inner(closest) < 0;

        double altitude(Body body, DateTime t) =>
            place(body, t).horizontal.altitudeDeg;
        final double altFirst = altitude(planet, first);
        final double altLast = altitude(planet, last);
        if (requireAboveHorizon && altFirst <= 0 && altLast <= 0) {
          continue;
        }
        final double elongation = angularSeparationDeg(
          place(Body.sun, closest).j2000,
          place(planet, closest).j2000,
        );
        if (elongation < minSunElongationDeg) {
          continue;
        }

        events.add(
          PlanetOccultationEvent(
            planet: planet,
            immersionStartUtc: first,
            immersionEndUtc: total ? limb(inner, before: true) : null,
            closestApproachUtc: closest,
            emersionStartUtc: total ? limb(inner, before: false) : null,
            emersionEndUtc: last,
            closestSeparationArcmin: c.sep * 60.0,
            moonSemiDiameterArcmin: c.moonSd * 60.0,
            planetSemiDiameterArcsec: c.planetSd * 3600.0,
            magnitude: AstroEngine.illumination(planet, closest).magnitude,
            planetAltitudeAtImmersionDeg: altFirst,
            planetAltitudeAtEmersionDeg: altLast,
            sunAltitudeAtImmersionDeg: altitude(Body.sun, first),
            sunAltitudeAtEmersionDeg: altitude(Body.sun, last),
            sunElongationDeg: elongation,
            moonIlluminatedFraction: AstroEngine.illumination(
              Body.moon,
              closest,
            ).illuminatedFraction,
            moonPhaseAngleDeg: AstroEngine.moonPhaseDeg(closest),
          ),
        );
      }
    }

    events.sort(
      (PlanetOccultationEvent a, PlanetOccultationEvent b) =>
          a.closestApproachUtc.compareTo(b.closestApproachUtc),
    );
    return events;
  }
}
