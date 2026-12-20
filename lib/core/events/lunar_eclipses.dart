// Lunar eclipses with local Moon altitude and visibility assessment.

import 'dart:math' as math;

import '../astro/astro_engine.dart';
import '../astro/types.dart';

/// A lunar eclipse together with local visibility from a specific observer.
class LunarEclipseEvent {
  const LunarEclipseEvent({
    required this.eclipse,
    required this.moonAltitudeAtPeakDeg,
    required this.maxMoonAltitudeDeg,
  });

  final LunarEclipse eclipse;

  /// Apparent altitude of the Moon at maximum eclipse.
  final double moonAltitudeAtPeakDeg;

  /// Maximum apparent altitude of the Moon across the eclipse contacts.
  final double maxMoonAltitudeDeg;

  /// True if the Moon is above the horizon for at least part of the eclipse.
  bool get isVisible => maxMoonAltitudeDeg > 0;
}

/// Searches for lunar eclipses within a time range and evaluates local
/// visibility.
abstract final class LunarEclipseCalculator {
  static List<LunarEclipseEvent> search(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    bool requireVisible = false,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start)) {
      return const <LunarEclipseEvent>[];
    }

    final List<LunarEclipseEvent> out = <LunarEclipseEvent>[];
    LunarEclipse current = AstroEngine.searchLunarEclipse(start);
    for (int iter = 0; iter < 30; iter++) {
      if (current.peak.isAfter(end)) {
        break;
      }
      if (!current.penumbralEnd.isBefore(start)) {
        final List<DateTime> contacts = <DateTime>[
          current.penumbralBegin,
          if (current.partialBegin != null) current.partialBegin!,
          current.peak,
          if (current.partialEnd != null) current.partialEnd!,
          current.penumbralEnd,
        ];
        final double peakAlt = AstroEngine.position(
          Body.moon,
          current.peak,
          observer,
        ).horizontal.altitudeDeg;
        double maxAlt = peakAlt;
        for (final DateTime t in contacts) {
          final double alt = AstroEngine.position(
            Body.moon,
            t,
            observer,
          ).horizontal.altitudeDeg;
          maxAlt = math.max(maxAlt, alt);
        }
        final LunarEclipseEvent ev = LunarEclipseEvent(
          eclipse: current,
          moonAltitudeAtPeakDeg: peakAlt,
          maxMoonAltitudeDeg: maxAlt,
        );
        if (!requireVisible || ev.isVisible) {
          out.add(ev);
        }
      }
      current = AstroEngine.nextLunarEclipse(current.peak);
    }
    return out;
  }
}
