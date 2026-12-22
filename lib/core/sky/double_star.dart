// Can this instrument show a double star as two stars?
//
// The finest separation is the larger of three limits: the Dawes limit of the
// aperture, the blur of the atmosphere, and what the eye resolves at the
// highest useful magnification. Unequal pairs need more room, because the
// bright star's glare hides the faint one. See docs/data/SCORING.md.

import 'dart:math' as math;

import 'observability.dart' show Instrument;

/// Resolution model for visual double stars.
abstract final class DoubleStarResolution {
  /// Apparent angle the eye needs to see two points comfortably, arcseconds.
  static const double eyeResolutionArcsec = 240;

  /// Seeing blur assumed without a forecast, arcseconds.
  static const double typicalSeeingArcsec = 1.2;

  /// Extra room per magnitude of difference beyond the first, as a power of
  /// ten.
  static const double contrastSlope = 0.12;

  /// Atmospheric blur for a seeing index in `0..1` (1 is steady).
  static double seeingArcsec(double? seeing) => seeing == null
      ? typicalSeeingArcsec
      : 0.7 + 2.3 * (1 - seeing.clamp(0.0, 1.0));

  /// Smallest separation, arcseconds, at which the pair shows as two stars.
  static double requiredSeparationArcsec({
    required double deltaMagnitude,
    required Instrument instrument,
    double? seeing,
  }) {
    final double eye = eyeResolutionArcsec / instrument.maxMagnification;
    // The unaided eye is limited by itself; optics and air do not add to it.
    final double optics = instrument.isNakedEye
        ? eye
        : math.max(
            eye,
            math.max(116 / instrument.apertureMm, seeingArcsec(seeing)),
          );
    final double contrast = math
        .pow(10, contrastSlope * math.max(0, deltaMagnitude - 1))
        .toDouble();
    return optics * contrast;
  }

  /// `0..1`: 0 when the pair merges, 1 when it is comfortably split, with a
  /// smooth ramp between 0.8 and 1.4 times the required separation.
  static double factor({
    required double separationArcsec,
    required double deltaMagnitude,
    required Instrument instrument,
    double? seeing,
  }) {
    final double ratio =
        separationArcsec /
        requiredSeparationArcsec(
          deltaMagnitude: deltaMagnitude,
          instrument: instrument,
          seeing: seeing,
        );
    final double t = ((ratio - 0.8) / 0.6).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }
}
