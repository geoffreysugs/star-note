// Observability score v1: how well a target can be seen right now, 0–100.
//
// Inputs: the target's altitude and photometry, the sky toward it (light
// pollution, moonlight, twilight — see sky_model.dart) and the instrument.
// Weather and personal preference are not part of v1.
//
// The visibility test is a margin in magnitudes, positive when the target
// should be seen:
// * point sources (stars, planets, objects < [pointSourceArcmin]): limiting
//   magnitude of the eye + instrument against the local sky, minus the
//   target's magnitude after extinction;
// * extended objects: the lesser of that and a contrast margin — the object's
//   surface brightness against the sky compared with the eye's threshold
//   contrast at the best magnification the instrument offers.
// The model and its constants are described in docs/data/SCORING.md.

import 'dart:math' as math;

import '../astro/types.dart' show airmass;
import 'double_star.dart';
import 'score_weights.dart';
import 'sky_brightness.dart';
import 'sky_model.dart';

/// Magnitude and size of a target.
class TargetPhotometry {
  const TargetPhotometry({
    required this.magnitude,
    this.majorArcmin,
    this.minorArcmin,
    this.positionAngleDeg,
  });

  /// From catalogue columns. V magnitude is preferred; without it, B − 0.8
  /// (a typical galaxy colour — most catalogue entries lacking V are
  /// galaxies). Returns `null` when neither is known; such targets cannot be
  /// scored.
  static TargetPhotometry? fromCatalog({
    double? vmag,
    double? bmag,
    double? majorArcmin,
    double? minorArcmin,
    double? positionAngleDeg,
  }) {
    final double? m = vmag ?? (bmag == null ? null : bmag - 0.8);
    if (m == null) return null;
    return TargetPhotometry(
      magnitude: m,
      majorArcmin: majorArcmin,
      minorArcmin: minorArcmin ?? majorArcmin,
      positionAngleDeg: positionAngleDeg,
    );
  }

  /// Integrated V magnitude.
  final double magnitude;

  /// Major and minor axis, arcminutes; `null` for point sources.
  final double? majorArcmin;
  final double? minorArcmin;

  /// Position angle in degrees East of North, or `null` when unknown.
  final double? positionAngleDeg;

  /// Objects smaller than this are treated as points.
  static const double pointSourceArcmin = 0.3;

  bool get isExtended => (majorArcmin ?? 0) >= pointSourceArcmin;

  /// Diameter of the circle with the object's area, arcminutes.
  double get equivalentDiameterArcmin {
    final double a = majorArcmin ?? 0;
    final double b = minorArcmin ?? a;
    return math.sqrt(a * b);
  }

  /// Mean surface brightness over the ellipse, mag/arcsec², above the
  /// atmosphere. Only meaningful when [isExtended].
  double get meanSurfaceBrightness {
    final double d = equivalentDiameterArcmin * 60;
    final double areaArcsec2 = math.pi / 4 * d * d;
    return magnitude + 2.5 * math.log(areaArcsec2) / math.ln10;
  }
}

/// What the observer looks through.
class Instrument {
  const Instrument._({
    required this.apertureMm,
    required this.minMagnification,
    required this.maxMagnification,
    required this.lightLossMag,
  });

  /// The unaided, dark-adapted eye.
  const Instrument.nakedEye()
    : this._(
        apertureMm: eyePupilMm,
        minMagnification: 1,
        maxMagnification: 1,
        lightLossMag: 0,
      );

  /// Binoculars: fixed magnification.
  factory Instrument.binoculars({
    required double apertureMm,
    required double magnification,
  }) {
    _checkAperture(apertureMm);
    return Instrument._(
      apertureMm: apertureMm,
      minMagnification: magnification,
      maxMagnification: magnification,
      lightLossMag: 0.3,
    );
  }

  /// A telescope with eyepieces from the lowest useful power (exit pupil
  /// equal to the eye's) to about 2× the aperture in mm, capped at 350×.
  /// [lightLossMag] covers mirror/lens transmission and central obstruction.
  factory Instrument.telescope({
    required double apertureMm,
    double lightLossMag = 0.4,
  }) {
    _checkAperture(apertureMm);
    return Instrument._(
      apertureMm: apertureMm,
      minMagnification: apertureMm / eyePupilMm,
      maxMagnification: math.min(2 * apertureMm, 350),
      lightLossMag: lightLossMag,
    );
  }

  static void _checkAperture(double apertureMm) {
    if (!(apertureMm >= eyePupilMm && apertureMm <= 2000)) {
      throw ArgumentError.value(apertureMm, 'apertureMm', 'must be 7..2000');
    }
  }

  /// Dark-adapted eye pupil, mm. Older observers' pupils open less (5–6 mm);
  /// v1 uses one value for everyone.
  static const double eyePupilMm = 7;

  final double apertureMm;
  final double minMagnification;
  final double maxMagnification;
  final double lightLossMag;

  bool get isNakedEye => maxMagnification == 1 && apertureMm == eyePupilMm;

  /// Gain in limiting magnitude for point sources over the naked eye.
  double get pointGainMag =>
      5 * math.log(apertureMm / eyePupilMm) / math.ln10 - lightLossMag;
}

/// The main reason a target scores low.
enum LimitingFactor {
  /// Nothing in particular; the target is well placed and visible.
  none,

  /// Below the horizon or below the minimum altitude.
  altitude,

  /// Blocked by a local horizon obstruction (buildings, trees, terrain).
  horizon,

  /// Daylight or twilight dominates the sky.
  twilight,

  /// Moonlight dominates the sky.
  moonlight,

  /// Light pollution (or the natural sky) limits a faint target; a darker
  /// site would help.
  skyBrightness,

  /// The target is too faint for the instrument even under this sky; more
  /// aperture would help.
  aperture,

  /// Clouds, haze, or poor seeing degrade visibility.
  weather,

  /// The two stars of a double are too close to be split with this
  /// instrument (or in this seeing).
  resolution,
}

/// How strongly a target depends on seeing vs. transparency and clouds.
enum WeatherSensitivity {
  /// Galaxies, nebulae, and clusters: cloud cover and transparency dominate.
  deepSky,

  /// Planets and Moon: atmospheric steadiness (seeing) dominates.
  planetary,

  /// Bright stars: affected by clouds and moderately by transparency/seeing.
  star,
}

/// Normalized local weather inputs for [ObservabilityModel.score].
class WeatherCondition {
  const WeatherCondition({
    required this.effectiveCloudFraction,
    required this.transparency,
    required this.seeing,
  });

  /// Layer-weighted cloud obstruction in `0..1` (0 = clear, 1 = overcast).
  final double effectiveCloudFraction;

  /// Atmospheric transparency index in `0..1` (1 = crystal clear, dry).
  final double transparency;

  /// Atmospheric seeing index in `0..1` (1 = steady laminar air).
  final double seeing;
}

/// Result of scoring one target at one moment.
class Observability {
  const Observability({
    required this.score,
    required this.altitudeDeg,
    required this.marginMag,
    required this.sky,
    required this.limitingMagnitude,
    required this.limitingFactor,
    this.weatherFactor = 1.0,
  });

  /// 0..100.
  final double score;
  final double altitudeDeg;

  /// Visibility margin in magnitudes (positive: should be seen). `null` below
  /// the horizon.
  final double? marginMag;

  /// Sky toward the target; `null` below the horizon.
  final SkyAtTarget? sky;

  /// Faintest point source the instrument shows against this sky; `null`
  /// below the horizon.
  final double? limitingMagnitude;
  final LimitingFactor limitingFactor;

  /// Multiplicative weather attenuation in `0..1` (`1.0` when no weather is
  /// supplied).
  final double weatherFactor;
}

/// Observability score v1.
abstract final class ObservabilityModel {
  /// Score fades in from [minAltitudeDeg] and is full from this altitude.
  static const double fullAltitudeDeg = 40;

  /// Slope of the logistic that turns the margin into a 0..1 factor; a
  /// margin of +1 mag gives 0.92, −1 mag gives 0.08.
  static const double marginSlope = 2.5;

  static Observability score({
    required TargetPhotometry target,
    required double altitudeDeg,
    required SkyBrightness darkSky,
    required double sunAltitudeDeg,
    required Instrument instrument,
    MoonGeometry? moon,
    double minAltitudeDeg = 10,
    double horizonAltitudeDeg = 0,
    double extinctionK = defaultExtinctionK,
    WeatherCondition? weather,
    WeatherSensitivity weatherSensitivity = WeatherSensitivity.deepSky,
    ScoreWeights weights = ScoreWeights.standard,
    bool preferred = false,
  }) {
    if (altitudeDeg <= 0) {
      return Observability(
        score: 0,
        altitudeDeg: altitudeDeg,
        marginMag: null,
        sky: null,
        limitingMagnitude: null,
        limitingFactor: LimitingFactor.altitude,
      );
    }
    if (horizonAltitudeDeg > 0 && altitudeDeg <= horizonAltitudeDeg) {
      return Observability(
        score: 0,
        altitudeDeg: altitudeDeg,
        marginMag: null,
        sky: null,
        limitingMagnitude: null,
        limitingFactor: LimitingFactor.horizon,
      );
    }
    final SkyAtTarget sky = SkyModel.atTarget(
      darkSky: darkSky,
      targetAltitudeDeg: altitudeDeg,
      sunAltitudeDeg: sunAltitudeDeg,
      moon: moon,
      extinctionK: extinctionK,
    );
    final double lm = limitingMagnitude(sky.mpsas, instrument);
    final double margin = visibilityMargin(
      target: target,
      altitudeDeg: altitudeDeg,
      skyMpsas: sky.mpsas,
      instrument: instrument,
      extinctionK: extinctionK,
    );

    final double visibility = 1 / (1 + math.exp(-marginSlope * margin));
    final double altFactor = altitudeFactor(altitudeDeg, minAltitudeDeg);
    final double wFactor = weather == null
        ? 1.0
        : weatherFactor(weather, sensitivity: weatherSensitivity);
    final LimitingFactor baseLimit = _limitingFactor(
      sky: sky,
      margin: margin,
      altFactor: altFactor,
      target: target,
      altitudeDeg: altitudeDeg,
      instrument: instrument,
      extinctionK: extinctionK,
    );
    final LimitingFactor effectiveLimit =
        weather != null &&
            wFactor < 0.6 &&
            altFactor >= 0.5 &&
            (baseLimit == LimitingFactor.none || visibility >= 0.5)
        ? LimitingFactor.weather
        : baseLimit;
    final double standardScore = 100 * visibility * altFactor * wFactor;
    final double modelScore = weights.modelIsDefault
        ? standardScore
        : _weightedScore(
            weights: weights,
            standardScore: standardScore,
            margin: margin,
            visibility: visibility,
            pristineMargin: _pristineMargin(
              target: target,
              altitudeDeg: altitudeDeg,
              instrument: instrument,
              extinctionK: extinctionK,
            ),
            altFactor: altFactor,
            wFactor: wFactor,
          );
    return Observability(
      score: preferred && margin >= 0
          ? _favoured(modelScore, weights)
          : modelScore,
      altitudeDeg: altitudeDeg,
      marginMag: margin,
      sky: sky,
      limitingMagnitude: lm,
      limitingFactor: effectiveLimit,
      weatherFactor: wFactor,
    );
  }

  /// Scores a double star: both components must be visible and far enough
  /// apart to be seen as two. Visibility is judged on the fainter component.
  static Observability scoreDoubleStar({
    required double primaryMagnitude,
    required double secondaryMagnitude,
    required double separationArcsec,
    required double altitudeDeg,
    required SkyBrightness darkSky,
    required double sunAltitudeDeg,
    required Instrument instrument,
    MoonGeometry? moon,
    double minAltitudeDeg = 10,
    double horizonAltitudeDeg = 0,
    double extinctionK = defaultExtinctionK,
    WeatherCondition? weather,
    ScoreWeights weights = ScoreWeights.standard,
    bool preferred = false,
  }) {
    Observability scoreFainter(ScoreWeights w) => score(
      target: TargetPhotometry(
        magnitude: math.max(primaryMagnitude, secondaryMagnitude),
      ),
      altitudeDeg: altitudeDeg,
      darkSky: darkSky,
      sunAltitudeDeg: sunAltitudeDeg,
      instrument: instrument,
      moon: moon,
      minAltitudeDeg: minAltitudeDeg,
      horizonAltitudeDeg: horizonAltitudeDeg,
      extinctionK: extinctionK,
      weather: weather,
      weatherSensitivity: WeatherSensitivity.star,
      weights: w,
    );
    final Observability base = scoreFainter(weights);
    // Below the horizon there is nothing to split.
    if (base.marginMag == null) return base;
    final double split = DoubleStarResolution.factor(
      separationArcsec: separationArcsec,
      deltaMagnitude: (secondaryMagnitude - primaryMagnitude).abs(),
      instrument: instrument,
      seeing: weather?.seeing,
    );
    final bool tooClose =
        split < 0.5 && base.limitingFactor == LimitingFactor.none;
    // A pair that cannot be split is beyond the instrument, so weights may
    // only lower it.
    final double baseScore = split < 0.5 && !weights.modelIsDefault
        ? math.min(base.score, scoreFainter(ScoreWeights.standard).score)
        : base.score;
    return Observability(
      score: preferred && split >= 0.5 && base.marginMag! >= 0
          ? _favoured(baseScore * split, weights)
          : baseScore * split,
      altitudeDeg: base.altitudeDeg,
      marginMag: base.marginMag,
      sky: base.sky,
      limitingMagnitude: base.limitingMagnitude,
      limitingFactor: tooClose
          ? LimitingFactor.resolution
          : base.limitingFactor,
      weatherFactor: base.weatherFactor,
    );
  }

  /// Scores below this are not favoured by a type preference, so liking a
  /// type never moves a target into the visible list.
  static const double preferenceFloor = 40;

  /// Raises an already visible [score] of a liked type. Never lowers it, keeps
  /// the order among liked targets and stays within 100.
  static double _favoured(double score, ScoreWeights weights) {
    if (score < preferenceFloor) return score;
    return score +
        0.25 *
            weights.preference *
            math.min(score - preferenceFloor, 100 - score);
  }

  /// The score under non-default [weights], 0..100.
  ///
  /// Visibility is split into what the instrument shows under an unpolluted,
  /// moonless sky and the share of that which tonight's sky leaves. A factor
  /// of exactly zero stays zero whatever its weight. When the target should
  /// not be seen ([margin] below zero) the weights can only lower the score.
  static double _weightedScore({
    required ScoreWeights weights,
    required double standardScore,
    required double margin,
    required double visibility,
    required double pristineMargin,
    required double altFactor,
    required double wFactor,
  }) {
    double weigh(double factor, double weight) =>
        factor <= 0 ? 0 : math.pow(factor, weight).toDouble();
    final double equipment = math.max(
      visibility,
      1 / (1 + math.exp(-marginSlope * pristineMargin)),
    );
    final double sky = equipment <= 0 ? 0 : visibility / equipment;
    final double ease = (margin / 2).clamp(0.0, 1.0);
    final double weighted =
        100 *
        weigh(equipment, weights.equipment) *
        weigh(sky, weights.skyBrightness) *
        weigh(altFactor, weights.altitude) *
        weigh(wFactor, weights.weather) *
        weigh(0.5 + 0.5 * ease, weights.difficulty);
    final double limited = margin < 0
        ? math.min(weighted, standardScore)
        : weighted;
    return limited.clamp(0.0, 100.0);
  }

  /// [visibilityMargin] under a natural sky with no Moon or twilight.
  static double _pristineMargin({
    required TargetPhotometry target,
    required double altitudeDeg,
    required Instrument instrument,
    required double extinctionK,
  }) => visibilityMargin(
    target: target,
    altitudeDeg: altitudeDeg,
    skyMpsas: SkyModel.nlToMpsas(
      SkyModel.darkSkyNl(
        zenithMpsas: SkyBrightness.naturalMpsas,
        altitudeDeg: altitudeDeg,
        extinctionK: extinctionK,
      ),
    ),
    instrument: instrument,
    extinctionK: extinctionK,
  );

  /// Multiplicative attenuation in `0..1` from [weather] according to
  /// [sensitivity].
  ///
  /// Planets prioritize seeing (steadiness) and tolerate thin high clouds
  /// slightly better than faint deep-sky objects; deep-sky targets prioritize
  /// clear skies and transparency.
  static double weatherFactor(
    WeatherCondition weather, {
    WeatherSensitivity sensitivity = WeatherSensitivity.deepSky,
  }) {
    final double c = weather.effectiveCloudFraction.clamp(0.0, 1.0);
    final double t = weather.transparency.clamp(0.0, 1.0);
    final double s = weather.seeing.clamp(0.0, 1.0);
    final double clear = 1.0 - c;
    return switch (sensitivity) {
      WeatherSensitivity.deepSky =>
        (math.pow(clear, 1.4).toDouble() *
                (0.82 * (0.20 + 0.80 * t) + 0.18 * (0.50 + 0.50 * s)))
            .clamp(0.0, 1.0),
      WeatherSensitivity.planetary =>
        (clear * (0.78 * (0.20 + 0.80 * s) + 0.22 * (0.40 + 0.60 * t))).clamp(
          0.0,
          1.0,
        ),
      WeatherSensitivity.star =>
        (math.pow(clear, 1.1).toDouble() *
                (0.60 * (0.30 + 0.70 * t) + 0.40 * (0.40 + 0.60 * s)))
            .clamp(0.0, 1.0),
    };
  }

  /// Faintest point source visible through [instrument] against a sky of
  /// [skyMpsas], before extinction toward the target.
  static double limitingMagnitude(double skyMpsas, Instrument instrument) =>
      SkyBrightness.nelmFromMpsas(skyMpsas) + instrument.pointGainMag;

  /// Visibility margin in magnitudes for a target above the horizon.
  static double visibilityMargin({
    required TargetPhotometry target,
    required double altitudeDeg,
    required double skyMpsas,
    required Instrument instrument,
    double extinctionK = defaultExtinctionK,
  }) {
    final double x = airmass(altitudeDeg)!;
    // The NELM relation is empirical at the zenith, so it already includes
    // one air mass of extinction.
    final double pointMargin =
        limitingMagnitude(skyMpsas, instrument) -
        (target.magnitude + extinctionK * (x - 1));
    if (!target.isExtended) return pointMargin;
    return math.min(
      pointMargin,
      contrastMargin(
        surfaceBrightness: target.meanSurfaceBrightness + extinctionK * x,
        diameterArcmin: target.equivalentDiameterArcmin,
        skyMpsas: skyMpsas,
        instrument: instrument,
      ),
    );
  }

  /// 0 at or below [minAltitudeDeg], 1 from [fullAltitudeDeg], smoothstep in
  /// between. Low targets suffer from seeing, haze and obstructions that the
  /// extinction term alone does not capture.
  static double altitudeFactor(double altitudeDeg, double minAltitudeDeg) {
    if (altitudeDeg <= minAltitudeDeg) return 0;
    if (altitudeDeg >= fullAltitudeDeg) return 1;
    final double t =
        (altitudeDeg - minAltitudeDeg) / (fullAltitudeDeg - minAltitudeDeg);
    return t * t * (3 - 2 * t);
  }

  /// Margin, in magnitudes, by which an extended object's contrast exceeds
  /// the eye's threshold, at the most favourable magnification available.
  ///
  /// Object/sky contrast C = 10^(−0.4(SB − S)) does not change with
  /// magnification, but the threshold does: magnifying makes the object
  /// larger (lower threshold, spatial summation below [riccoArcmin]) and the
  /// background darker (higher threshold). Threshold model:
  /// log10 Cth = [cthAt17] + [cthSlope] · (B_eye − 17)
  ///             + log10(1 + (θr/θ)^[sizeExponent]),
  /// where B_eye is the background the eye sees and θ the apparent size.
  static double contrastMargin({
    required double surfaceBrightness,
    required double diameterArcmin,
    required double skyMpsas,
    required Instrument instrument,
  }) {
    final double logC = -0.4 * (surfaceBrightness - skyMpsas);
    double best = double.negativeInfinity;
    const int steps = 16;
    final double lo = math.log(instrument.minMagnification);
    final double hi = math.log(instrument.maxMagnification);
    for (int i = 0; i <= steps; i++) {
      final double mag = math.exp(lo + (hi - lo) * i / steps);
      final double exitPupil = math.min(
        instrument.apertureMm / mag,
        Instrument.eyePupilMm,
      );
      // Background at the eye dims with the square of the exit pupil.
      final double bEye =
          skyMpsas +
          instrument.lightLossMag +
          5 * math.log(Instrument.eyePupilMm / exitPupil) / math.ln10;
      final double theta = diameterArcmin * mag;
      final double logCth =
          cthAt17 +
          cthSlope * (bEye - 17) +
          math.log(1 + math.pow(riccoArcmin / theta, sizeExponent)) / math.ln10;
      final double m = 2.5 * (logC - logCth);
      if (m > best) best = m;
      if (hi == lo) break;
    }
    return best;
  }

  /// log10 of the threshold contrast for a large target on a 17 mag/arcsec²
  /// background, and its change per mag/arcsec² of darker background.
  /// Chosen so the test anchors in test/core/sky/observability_test.dart
  /// (observers' common experience) hold; see docs/data/SCORING.md.
  static const double cthAt17 = -2.0;
  static const double cthSlope = 0.12;

  /// Apparent size below which a larger image lowers the threshold,
  /// arcminutes.
  static const double riccoArcmin = 300;

  /// Slope of the size term below [riccoArcmin]: 2 is complete summation
  /// (Ricco), 1 is Piper's law, which fits large faint targets better.
  static const double sizeExponent = 1;

  static LimitingFactor _limitingFactor({
    required SkyAtTarget sky,
    required double margin,
    required double altFactor,
    required TargetPhotometry target,
    required double altitudeDeg,
    required Instrument instrument,
    required double extinctionK,
  }) {
    if (altFactor < 0.5) return LimitingFactor.altitude;
    if (margin >= 1) return LimitingFactor.none;
    if (sky.twilightNl > sky.darkNl + sky.moonNl) {
      return LimitingFactor.twilight;
    }
    if (sky.moonNl > sky.darkNl) return LimitingFactor.moonlight;
    // Would a pristine sky make it reasonably visible (score factor ≥ ~0.78)?
    // Then the sky is the problem; otherwise the instrument is.
    final double darkMargin = _pristineMargin(
      target: target,
      altitudeDeg: altitudeDeg,
      instrument: instrument,
      extinctionK: extinctionK,
    );
    return darkMargin >= 0.5
        ? LimitingFactor.skyBrightness
        : LimitingFactor.aperture;
  }
}
