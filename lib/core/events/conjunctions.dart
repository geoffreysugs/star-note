// Lunar-planet (合月) and planet-planet (行星合相) close approaches computed
// topocentrically via AstroEngine with golden-section refinement.

import 'dart:math' as math;

import '../astro/astro_engine.dart';
import '../astro/types.dart';

/// Whether a conjunction involves the Moon and a planet or two planets.
enum ConjunctionKind { lunar, planetary }

/// A close angular approach between two solar-system bodies as seen by an
/// observer.
class ConjunctionEvent {
  ConjunctionEvent({
    required this.kind,
    required this.primary,
    required this.secondary,
    required DateTime closestApproachUtc,
    required this.separationDeg,
    required this.primaryAltitudeDeg,
    required this.secondaryAltitudeDeg,
    required this.sunAltitudeDeg,
    required this.sunElongationDeg,
    this.separationAtNightDeg,
  }) : closestApproachUtc = closestApproachUtc.toUtc();

  /// Solar elongation threshold (degrees) below which optical observation
  /// carries a daytime / twilight solar-safety risk.
  static const double sunSafetyWarningThresholdDeg = 15.0;

  final ConjunctionKind kind;

  /// For [ConjunctionKind.lunar], always [Body.moon]. For
  /// [ConjunctionKind.planetary], the inner/lower-index planet.
  final Body primary;
  final Body secondary;

  /// Exact UTC time of minimum topocentric angular separation.
  final DateTime closestApproachUtc;

  /// Minimum topocentric angular separation in degrees.
  final double separationDeg;

  /// Apparent refracted altitude of [primary] at closest approach.
  final double primaryAltitudeDeg;

  /// Apparent refracted altitude of [secondary] at closest approach.
  final double secondaryAltitudeDeg;

  /// Apparent refracted altitude of the Sun at closest approach.
  final double sunAltitudeDeg;

  /// Minimum angular distance from the Sun to either body at closest approach,
  /// in degrees. Very small values (< 10°) indicate solar glare.
  final double sunElongationDeg;

  /// Topocentric angular separation (degrees) evaluated at the observing
  /// night's darkest midpoint when returned by
  /// `CelestialEventsService.forNight`; `null` for general upcoming searches.
  final double? separationAtNightDeg;

  /// Both bodies above the horizon at closest approach.
  bool get isAboveHorizon => primaryAltitudeDeg > 0 && secondaryAltitudeDeg > 0;

  /// Both bodies above the horizon and Sun at least in civil twilight or deeper.
  bool get isObservableAtNight => isAboveHorizon && sunAltitudeDeg <= -6.0;

  /// True when the conjunction occurs close enough to the Sun
  /// (`< 15°`) that UI must display a solar-safety warning and link to the
  /// `solar-safety` tutorial.
  bool get needsSunSafetyWarning =>
      sunElongationDeg < sunSafetyWarningThresholdDeg;

  /// Returns a copy with [separationAtNightDeg] populated.
  ConjunctionEvent withSeparationAtNight(double separationAtNightDeg) =>
      ConjunctionEvent(
        kind: kind,
        primary: primary,
        secondary: secondary,
        closestApproachUtc: closestApproachUtc,
        separationDeg: separationDeg,
        primaryAltitudeDeg: primaryAltitudeDeg,
        secondaryAltitudeDeg: secondaryAltitudeDeg,
        sunAltitudeDeg: sunAltitudeDeg,
        sunElongationDeg: sunElongationDeg,
        separationAtNightDeg: separationAtNightDeg,
      );
}

/// Searches for Moon-planet and planet-planet close approaches.
abstract final class ConjunctionCalculator {
  static const double _phi = 0.6180339887498949; // (sqrt(5) - 1) / 2

  /// Finds topocentric Moon-planet close approaches in `[fromUtc, toUtc]`
  /// whose minimum separation is at most [maxSeparationDeg] and whose angular
  /// distance from the Sun is at least [minSunElongationDeg].
  static List<ConjunctionEvent> searchLunar(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    double maxSeparationDeg = 6.0,
    double minSunElongationDeg = 10.0,
    List<Body> planets = Body.planets,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start)) {
      return const <ConjunctionEvent>[];
    }
    final List<ConjunctionEvent> events = <ConjunctionEvent>[];
    const Duration step = Duration(hours: 6);
    // Moon moves ~3.3° in 6 hours; add generous margin to the coarse filter.
    final double coarseLimit = maxSeparationDeg + 5.0;

    for (final Body planet in planets) {
      if (planet == Body.moon || planet == Body.sun) {
        continue;
      }
      events.addAll(
        _searchPair(
          kind: ConjunctionKind.lunar,
          primary: Body.moon,
          secondary: planet,
          observer: observer,
          start: start,
          end: end,
          step: step,
          coarseLimitDeg: coarseLimit,
          maxSeparationDeg: maxSeparationDeg,
          minSunElongationDeg: minSunElongationDeg,
        ),
      );
    }

    events.sort(
      (ConjunctionEvent a, ConjunctionEvent b) =>
          a.closestApproachUtc.compareTo(b.closestApproachUtc),
    );
    return events;
  }

  /// Finds topocentric planet-planet close approaches in `[fromUtc, toUtc]`
  /// whose minimum separation is at most [maxSeparationDeg] and whose angular
  /// distance from the Sun is at least [minSunElongationDeg].
  static List<ConjunctionEvent> searchPlanetary(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    double maxSeparationDeg = 3.0,
    double minSunElongationDeg = 10.0,
    List<Body> planets = Body.planets,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start)) {
      return const <ConjunctionEvent>[];
    }
    final List<ConjunctionEvent> events = <ConjunctionEvent>[];
    const Duration step = Duration(days: 1);
    final double coarseLimit = maxSeparationDeg + 4.0;

    for (int i = 0; i < planets.length; i++) {
      final Body a = planets[i];
      if (a == Body.sun || a == Body.moon) continue;
      for (int j = i + 1; j < planets.length; j++) {
        final Body b = planets[j];
        if (b == Body.sun || b == Body.moon) continue;
        events.addAll(
          _searchPair(
            kind: ConjunctionKind.planetary,
            primary: a,
            secondary: b,
            observer: observer,
            start: start,
            end: end,
            step: step,
            coarseLimitDeg: coarseLimit,
            maxSeparationDeg: maxSeparationDeg,
            minSunElongationDeg: minSunElongationDeg,
          ),
        );
      }
    }

    events.sort(
      (ConjunctionEvent a, ConjunctionEvent b) =>
          a.closestApproachUtc.compareTo(b.closestApproachUtc),
    );
    return events;
  }

  static List<ConjunctionEvent> _searchPair({
    required ConjunctionKind kind,
    required Body primary,
    required Body secondary,
    required Observer observer,
    required DateTime start,
    required DateTime end,
    required Duration step,
    required double coarseLimitDeg,
    required double maxSeparationDeg,
    required double minSunElongationDeg,
  }) {
    double sepAt(DateTime t) {
      final BodyPosition p1 = AstroEngine.position(primary, t, observer);
      final BodyPosition p2 = AstroEngine.position(secondary, t, observer);
      return angularSeparationDeg(p1.ofDate, p2.ofDate);
    }

    // Pad one step before start and after end so minima right near boundaries
    // are bracketed cleanly.
    final DateTime scanStart = start.subtract(step);
    final DateTime scanEnd = end.add(step);
    final List<DateTime> times = <DateTime>[];
    final List<double> seps = <double>[];

    for (DateTime t = scanStart; !t.isAfter(scanEnd); t = t.add(step)) {
      times.add(t);
      seps.add(sepAt(t));
    }

    final List<ConjunctionEvent> out = <ConjunctionEvent>[];
    for (int i = 1; i < seps.length - 1; i++) {
      if (seps[i] <= seps[i - 1] &&
          seps[i] <= seps[i + 1] &&
          seps[i] <= coarseLimitDeg) {
        final ({DateTime time, double value}) minRes = _goldenMin(
          sepAt,
          times[i - 1],
          times[i + 1],
        );
        if (minRes.time.isBefore(start) || minRes.time.isAfter(end)) {
          continue;
        }
        if (minRes.value > maxSeparationDeg) {
          continue;
        }
        // Deduplicate flat minima across adjacent grid points.
        if (out.isNotEmpty &&
            minRes.time
                    .difference(out.last.closestApproachUtc)
                    .abs()
                    .inMinutes <
                60) {
          continue;
        }

        final BodyPosition p1 = AstroEngine.position(
          primary,
          minRes.time,
          observer,
        );
        final BodyPosition p2 = AstroEngine.position(
          secondary,
          minRes.time,
          observer,
        );
        final BodyPosition sunPos = AstroEngine.position(
          Body.sun,
          minRes.time,
          observer,
        );
        final double sunElong = math.min(
          angularSeparationDeg(p1.ofDate, sunPos.ofDate),
          angularSeparationDeg(p2.ofDate, sunPos.ofDate),
        );
        if (sunElong < minSunElongationDeg) {
          continue;
        }

        out.add(
          ConjunctionEvent(
            kind: kind,
            primary: primary,
            secondary: secondary,
            closestApproachUtc: minRes.time,
            separationDeg: minRes.value,
            primaryAltitudeDeg: p1.horizontal.altitudeDeg,
            secondaryAltitudeDeg: p2.horizontal.altitudeDeg,
            sunAltitudeDeg: sunPos.horizontal.altitudeDeg,
            sunElongationDeg: sunElong,
          ),
        );
      }
    }
    return out;
  }

  static ({DateTime time, double value}) _goldenMin(
    double Function(DateTime) f,
    DateTime aDt,
    DateTime bDt, {
    int toleranceMs = 5000,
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
}
