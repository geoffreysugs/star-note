// Greatest eastern (evening) and western (morning) elongations of Mercury and
// Venus, with local sunset/sunrise altitude for observability assessment.

import '../astro/astro_engine.dart';
import '../astro/types.dart';

/// A greatest elongation event for Mercury or Venus.
class MaxElongationEvent {
  MaxElongationEvent({
    required this.body,
    required DateTime timeUtc,
    required this.side,
    required this.elongationDeg,
    required this.eclipticSeparationDeg,
    required this.magnitude,
    required this.illuminatedFraction,
    this.altitudeAtTwilightDeg,
  }) : timeUtc = timeUtc.toUtc();

  final Body body;

  /// Exact UTC time of greatest angular separation from the Sun.
  final DateTime timeUtc;

  /// [ElongationSide.eastern] (evening, after sunset) or
  /// [ElongationSide.western] (morning, before sunrise).
  final ElongationSide side;

  /// Angular separation between planet and Sun, in degrees.
  final double elongationDeg;

  /// Ecliptic longitude difference between planet and Sun, in degrees.
  final double eclipticSeparationDeg;

  /// Visual magnitude at greatest elongation.
  final double magnitude;

  /// Illuminated disc fraction (0..1) at greatest elongation.
  final double illuminatedFraction;

  /// Solar elongation threshold (degrees) below which a greatest elongation
  /// (typically tight Mercury elongations) occurs close enough to the Sun that
  /// UI must display a solar-safety warning.
  static const double sunSafetyWarningThresholdDeg = 20.0;

  /// Apparent altitude (degrees) of the planet at local sunset (for eastern)
  /// or local sunrise (for western) on the day of greatest elongation; `null`
  /// during polar day/night when the Sun does not rise/set.
  final double? altitudeAtTwilightDeg;

  /// True when the planet stays close enough to the Sun (`< 20°`) that UI must
  /// display a solar-safety warning and link to the `solar-safety` tutorial.
  bool get needsSunSafetyWarning =>
      elongationDeg < sunSafetyWarningThresholdDeg;
}

/// Searches for greatest elongations of Mercury and Venus.
abstract final class MaxElongationCalculator {
  static const List<Body> inferiorPlanets = <Body>[Body.mercury, Body.venus];

  /// Finds all greatest elongations of [planets] within `[fromUtc, toUtc]`,
  /// computing local twilight altitude for [observer].
  static List<MaxElongationEvent> search(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    List<Body> planets = inferiorPlanets,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start)) {
      return const <MaxElongationEvent>[];
    }

    final List<MaxElongationEvent> events = <MaxElongationEvent>[];

    for (final Body body in planets) {
      if (body != Body.mercury && body != Body.venus) {
        continue;
      }
      DateTime cursor = start;
      while (!cursor.isAfter(end)) {
        final MaxElongation elong = AstroEngine.searchMaxElongation(
          body,
          cursor,
        );
        if (elong.time.isAfter(end)) {
          break;
        }
        final Illumination illum = AstroEngine.illumination(body, elong.time);
        final double? twiAlt = _altitudeAtNearestTwilight(
          body,
          elong.time,
          elong.side,
          observer,
        );
        events.add(
          MaxElongationEvent(
            body: body,
            timeUtc: elong.time,
            side: elong.side,
            elongationDeg: elong.elongationDeg,
            eclipticSeparationDeg: elong.eclipticSeparationDeg,
            magnitude: illum.magnitude,
            illuminatedFraction: illum.illuminatedFraction,
            altitudeAtTwilightDeg: twiAlt,
          ),
        );
        // Mercury's half-synodic period is ~58 days; advancing 15 days safely
        // moves past the current elongation.
        cursor = elong.time.add(const Duration(days: 15));
      }
    }

    events.sort(
      (MaxElongationEvent a, MaxElongationEvent b) =>
          a.timeUtc.compareTo(b.timeUtc),
    );
    return events;
  }

  static double? _altitudeAtNearestTwilight(
    Body body,
    DateTime peakUtc,
    ElongationSide side,
    Observer observer,
  ) {
    final DateTime searchFrom = peakUtc.subtract(const Duration(hours: 12));
    final DateTime? twilight = side == ElongationSide.eastern
        ? AstroEngine.nextSet(Body.sun, observer, searchFrom, limitDays: 2)
        : AstroEngine.nextRise(Body.sun, observer, searchFrom, limitDays: 2);
    if (twilight == null) {
      return null;
    }
    return AstroEngine.position(
      body,
      twilight,
      observer,
    ).horizontal.altitudeDeg;
  }
}
