// Rough brightness of a catalogued variable star at a given time.
//
// VSX gives the range, the period and one epoch. That is enough to place a
// regular variable within its cycle, not to predict it: long-period stars
// drift by weeks and differ from cycle to cycle. Callers must present the
// result as an estimate, and [VariableEstimate.phased] says when there was no
// cycle to place it in.

import 'dart:math' as math;

/// How a star's light changes, as far as the estimate cares.
enum VariableBehaviour {
  /// Steady except for a dip once per period (eclipsing binaries).
  eclipsing,

  /// Rises and falls through the whole period (Miras, Cepheids, RR Lyrae).
  pulsating,

  /// No usable cycle (irregular, semi-regular, eruptive).
  irregular;

  /// Classifies a VSX type string such as `EA/SD`, `M` or `DCEPS`.
  static VariableBehaviour fromType(String type) {
    // Combined types (`EA+DSCT`) are dominated by their first part; a trailing
    // colon marks an uncertain classification.
    final String main = type.split(RegExp(r'[+/|]')).first.replaceAll(':', '');
    if (main == 'EA') return VariableBehaviour.eclipsing;
    if (const <String>{
          'M',
          'DCEP',
          'DCEPS',
          'CW',
          'CWA',
          'CWB',
        }.contains(main) ||
        main.startsWith('RR')) {
      return VariableBehaviour.pulsating;
    }
    return VariableBehaviour.irregular;
  }
}

/// Estimated magnitude at one instant.
class VariableEstimate {
  const VariableEstimate({
    required this.magnitude,
    required this.phased,
    this.phase,
  });

  final double magnitude;

  /// False when the value is only the middle of the range.
  final bool phased;

  /// `0..1` from the epoch (maximum, or mid-eclipse), when [phased].
  final double? phase;
}

/// Magnitude estimates for variables.
abstract final class VariableStarModel {
  /// Share of the period an eclipse is assumed to last. VSX has this per star
  /// (`eclipse duration`), but the packed catalogue does not.
  static const double eclipseShare = 0.12;

  static double julianDate(DateTime time) =>
      time.toUtc().millisecondsSinceEpoch / Duration.millisecondsPerDay +
      2440587.5;

  static VariableEstimate estimate({
    required String type,
    required double maxMagnitude,
    required double minMagnitude,
    required DateTime time,
    double? periodDays,
    double? epochJulian,
  }) {
    final VariableBehaviour behaviour = VariableBehaviour.fromType(type);
    if (behaviour == VariableBehaviour.irregular ||
        periodDays == null ||
        periodDays <= 0 ||
        epochJulian == null) {
      return VariableEstimate(
        magnitude: (maxMagnitude + minMagnitude) / 2,
        phased: false,
      );
    }
    // Dart's % is non-negative for a positive divisor.
    final double phase = ((julianDate(time) - epochJulian) / periodDays) % 1.0;
    final double range = minMagnitude - maxMagnitude;
    final double magnitude;
    if (behaviour == VariableBehaviour.eclipsing) {
      final double fromMid = math.min(phase, 1 - phase);
      final double depth = math.max(0, 1 - fromMid / (eclipseShare / 2));
      magnitude = maxMagnitude + range * depth;
    } else {
      magnitude =
          maxMagnitude + range * (1 - math.cos(2 * math.pi * phase)) / 2;
    }
    return VariableEstimate(magnitude: magnitude, phased: true, phase: phase);
  }
}
