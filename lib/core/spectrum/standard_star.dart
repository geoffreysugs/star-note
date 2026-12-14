// A0V flux-calibration standard star pairing.
//
// In amateur spectroscopy, the observer records an A0V star at nearly the same
// altitude (airmass) as the science target to derive the instrument response
// curve and cancel atmospheric extinction.

import 'dart:typed_data';

import '../astro/astro_engine.dart';
import '../astro/types.dart';
import 'spectral_catalog.dart';

/// A matched A0V calibration standard star paired with a science target at its
/// observing time.
class CalibrationStandardMatch {
  const CalibrationStandardMatch({
    required this.star,
    required this.position,
    required this.airmassValue,
    required this.altitudeDiffDeg,
    required this.airmassDiff,
    required this.angularSeparationDeg,
  });

  final SpectralTargetSpec star;
  final Horizontal position;
  final double airmassValue;

  /// Absolute difference `|standardAlt - targetAlt|` in degrees.
  final double altitudeDiffDeg;

  /// Absolute difference `|standardAirmass - targetAirmass|`.
  final double airmassDiff;

  /// Angular distance on the sky between the target and the standard star.
  final double angularSeparationDeg;
}

/// Pairs science targets with the A0V calibration standard closest in altitude
/// at the target's observing instant.
abstract final class StandardStarMatcher {
  /// Minimum altitude for an A0V standard star to avoid severe low-altitude
  /// extinction uncertainty.
  static const double defaultMinAltitudeDeg = 15.0;

  /// Finds the best A0V standard star from [standards] for a target at
  /// [targetRaHours], [targetDecDeg], [targetAltitudeDeg] at [time] as seen
  /// from [observer].
  ///
  /// Excludes [excludeId] (so a target is never paired with itself), standards
  /// below [minAltitudeDeg], and standards fainter than [maxMagnitude].
  /// Selects the candidate with the smallest `|alt_standard - alt_target|`,
  /// breaking ties by brightness, smaller angular separation, and id.
  static CalibrationStandardMatch? match({
    required List<SpectralTargetSpec> standards,
    required Observer observer,
    required DateTime time,
    required double targetRaHours,
    required double targetDecDeg,
    required double targetAltitudeDeg,
    String? excludeId,
    double maxMagnitude = 5.5,
    double minAltitudeDeg = defaultMinAltitudeDeg,
  }) {
    if (standards.isEmpty) {
      return null;
    }
    final double? targetAirmass = airmass(targetAltitudeDeg);
    if (targetAirmass == null) {
      return null;
    }

    final List<SpectralTargetSpec> pool = <SpectralTargetSpec>[
      for (final SpectralTargetSpec s in standards)
        if (s.id != excludeId && s.magnitude <= maxMagnitude) s,
    ];
    if (pool.isEmpty) {
      return null;
    }

    final Float64List raArr = Float64List(pool.length);
    final Float64List decArr = Float64List(pool.length);
    for (int i = 0; i < pool.length; i++) {
      raArr[i] = pool[i].raHours;
      decArr[i] = pool[i].decDeg;
    }
    final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
        AstroEngine.fixedHorizon(raArr, decArr, time, observer);

    final Equatorial targetEq = Equatorial(targetRaHours, targetDecDeg);
    CalibrationStandardMatch? best;

    for (int i = 0; i < pool.length; i++) {
      final double alt = h.altitudeDeg[i];
      if (alt < minAltitudeDeg) {
        continue;
      }
      final double? stdAirmass = airmass(alt);
      if (stdAirmass == null) {
        continue;
      }
      final SpectralTargetSpec cand = pool[i];
      final double altDiff = (alt - targetAltitudeDeg).abs();
      final double sep = angularSeparationDeg(
        targetEq,
        Equatorial(cand.raHours, cand.decDeg),
      );
      final CalibrationStandardMatch current = CalibrationStandardMatch(
        star: cand,
        position: Horizontal(h.azimuthDeg[i], alt),
        airmassValue: stdAirmass,
        altitudeDiffDeg: altDiff,
        airmassDiff: (stdAirmass - targetAirmass).abs(),
        angularSeparationDeg: sep,
      );
      if (best == null || _isBetter(current, best)) {
        best = current;
      }
    }
    return best;
  }

  static bool _isBetter(
    CalibrationStandardMatch a,
    CalibrationStandardMatch b,
  ) {
    final int altCmp = a.altitudeDiffDeg.compareTo(b.altitudeDiffDeg);
    if (altCmp != 0) {
      return altCmp < 0;
    }
    final int magCmp = a.star.magnitude.compareTo(b.star.magnitude);
    if (magCmp != 0) {
      return magCmp < 0;
    }
    final int sepCmp = a.angularSeparationDeg.compareTo(b.angularSeparationDeg);
    if (sepCmp != 0) {
      return sepCmp < 0;
    }
    return a.star.id.compareTo(b.star.id) < 0;
  }
}
