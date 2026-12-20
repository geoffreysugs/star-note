import '../../core/plan/tonight_plan.dart' show LocalDate;

/// Seasonal phase of the annual Messier Marathon observing challenge.
enum MessierMarathonPhase {
  /// Mid-March through early April (peak northern-hemisphere window).
  primeWindow,

  /// Early March or mid-April shoulder window around the peak season.
  shoulderWindow,

  /// Outside the spring Messier Marathon window.
  offSeason,
}

/// Moon illumination rating for attempting a Messier Marathon.
enum MessierMarathonMoonRating { good, fair, bright }

/// Computed seasonal status for the Messier Marathon challenge.
class MessierMarathonStatus {
  const MessierMarathonStatus({
    required this.phase,
    required this.nextWindowStart,
    required this.daysUntilWindow,
    required this.isSouthernHemisphere,
    this.moonIlluminationFraction,
  });

  final MessierMarathonPhase phase;
  final LocalDate nextWindowStart;
  final int daysUntilWindow;
  final bool isSouthernHemisphere;
  final double? moonIlluminationFraction;

  MessierMarathonMoonRating? get moonRating {
    final double? f = moonIlluminationFraction;
    if (f == null) {
      return null;
    }
    if (f <= 0.15) {
      return MessierMarathonMoonRating.good;
    }
    if (f <= 0.40) {
      return MessierMarathonMoonRating.fair;
    }
    return MessierMarathonMoonRating.bright;
  }

  /// Evaluates the Messier Marathon window for [date] and observer [latitudeDeg].
  static MessierMarathonStatus evaluate(
    LocalDate date, {
    required double latitudeDeg,
    double? moonIlluminationFraction,
  }) {
    final DateTime current = DateTime.utc(date.year, date.month, date.day);
    final DateTime primeStart = DateTime.utc(date.year, 3, 15);
    final DateTime primeEnd = DateTime.utc(date.year, 4, 5);
    final DateTime shoulderStart = DateTime.utc(date.year, 3);
    final DateTime shoulderEnd = DateTime.utc(date.year, 4, 15);

    final MessierMarathonPhase phase;
    final DateTime nextStart;
    final int daysUntil;

    if (!current.isBefore(primeStart) && !current.isAfter(primeEnd)) {
      phase = MessierMarathonPhase.primeWindow;
      nextStart = primeStart;
      daysUntil = 0;
    } else if (!current.isBefore(shoulderStart) &&
        !current.isAfter(shoulderEnd)) {
      phase = MessierMarathonPhase.shoulderWindow;
      if (current.isBefore(primeStart)) {
        nextStart = primeStart;
        daysUntil = primeStart.difference(current).inDays;
      } else {
        nextStart = DateTime.utc(date.year + 1, 3, 15);
        daysUntil = nextStart.difference(current).inDays;
      }
    } else {
      phase = MessierMarathonPhase.offSeason;
      nextStart = current.isBefore(primeStart)
          ? primeStart
          : DateTime.utc(date.year + 1, 3, 15);
      daysUntil = nextStart.difference(current).inDays;
    }

    return MessierMarathonStatus(
      phase: phase,
      nextWindowStart: LocalDate(
        nextStart.year,
        nextStart.month,
        nextStart.day,
      ),
      daysUntilWindow: daysUntil,
      isSouthernHemisphere: latitudeDeg < -5.0,
      moonIlluminationFraction: moonIlluminationFraction,
    );
  }
}
