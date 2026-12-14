import '../astro/astro_engine.dart';
import '../astro/time_span.dart';
import '../astro/types.dart';

/// Broad daytime condition for solar observing over a 24-hour local day.
enum SolarDaylight {
  /// The Sun rises above the horizon and reaches at least [SolarDayWindow.defaultOptimalAltitudeDeg].
  normal,

  /// The Sun rises above the horizon, but never reaches the optimal altitude threshold.
  lowSun,

  /// The Sun remains above the horizon for the entire 24-hour window (polar day).
  polarDay,

  /// The Sun remains below the horizon for the entire 24-hour window (polar night).
  polarNight,
}

/// One sampled point along the daytime solar altitude curve.
class SolarAltitudeSample {
  const SolarAltitudeSample({
    required this.time,
    required this.altitudeDeg,
    required this.azimuthDeg,
    required this.airmass,
  });

  /// Sample timestamp (UTC).
  final DateTime time;

  /// Apparent (refracted) solar altitude in degrees.
  final double altitudeDeg;

  /// Solar azimuth in degrees (from north through east).
  final double azimuthDeg;

  /// Relative air mass, or `null` when the Sun is at or below the horizon.
  final double? airmass;
}

/// Daytime solar observing timetable and altitude curve for one 24-hour day.
///
/// Pass the UTC instant of local midnight (`start`) so [start]..[end] spans
/// one local calendar day. Handles normal mid-latitude days, low winter sun,
/// polar day, polar night, and Southern Hemisphere seasons identically.
class SolarDayWindow {
  SolarDayWindow({
    required DateTime start,
    required DateTime end,
    required this.solarNoon,
    required this.maxAltitudeDeg,
    required this.minAltitudeDeg,
    required this.daylight,
    required this.optimalAltitudeThresholdDeg,
    required List<SolarAltitudeSample> samples,
    required List<TimeSpan> daylightSpans,
    required List<TimeSpan> optimalSpans,
    this.sunrise,
    this.sunset,
    this.daylightSpan,
  }) : start = start.toUtc(),
       end = end.toUtc(),
       samples = List<SolarAltitudeSample>.unmodifiable(samples),
       daylightSpans = List<TimeSpan>.unmodifiable(daylightSpans),
       optimalSpans = List<TimeSpan>.unmodifiable(optimalSpans);

  /// Standard minimum altitude for good solar seeing and low atmospheric
  /// dispersion (PROJECT_PLAN §4.5).
  static const double defaultOptimalAltitudeDeg = 20.0;

  /// Apparent (refracted) centre-of-Sun altitude at standard upper-limb
  /// sunrise/sunset (geometric -0.833° + standard horizon refraction ≈ -0.27°).
  static const double apparentHorizonThresholdDeg = -0.27;

  /// Default curve sampling step (10 minutes → 145 points per day).
  static const Duration defaultStep = Duration(minutes: 10);

  final DateTime start;
  final DateTime end;

  /// Upper culmination of the Sun inside `[start, end]`.
  final Culmination solarNoon;

  /// Maximum apparent (refracted) solar altitude reached in `[start, end]`.
  final double maxAltitudeDeg;

  /// Minimum apparent (refracted) solar altitude reached in `[start, end]`.
  final double minAltitudeDeg;

  final SolarDaylight daylight;

  /// Altitude threshold (degrees) used to derive [optimalSpans].
  final double optimalAltitudeThresholdDeg;

  /// Sunrise before solar noon (if any in `[start, end]`).
  final DateTime? sunrise;

  /// Sunset after solar noon (if any in `[start, end]`).
  final DateTime? sunset;

  /// Primary daylight interval inside `[start, end]` containing [solarNoon]
  /// (or the longest span if none contains noon), or `null` during polar night.
  final TimeSpan? daylightSpan;

  /// All daylight intervals inside `[start, end]` where the Sun is above the
  /// horizon. Near polar-day transitions (when solar midnight falls after local
  /// midnight, e.g. Tromsø in mid-May under DST), a single local day can have
  /// two daylight spans separated by a brief night around solar midnight.
  final List<TimeSpan> daylightSpans;

  /// Uniformly sampled solar altitude/azimuth curve across `[start, end]`.
  final List<SolarAltitudeSample> samples;

  /// Intervals inside `[start, end]` where the Sun's apparent altitude is at
  /// or above [optimalAltitudeThresholdDeg] (default 20°).
  final List<TimeSpan> optimalSpans;

  /// Primary (longest) optimal observing interval, or `null` if the Sun never
  /// reaches [optimalAltitudeThresholdDeg].
  TimeSpan? get primaryOptimalSpan {
    if (optimalSpans.isEmpty) {
      return null;
    }
    TimeSpan best = optimalSpans.first;
    for (int i = 1; i < optimalSpans.length; i++) {
      if (optimalSpans[i].duration > best.duration) {
        best = optimalSpans[i];
      }
    }
    return best;
  }

  /// Total duration the Sun spends above the horizon during `[start, end]`.
  Duration get daylightDuration {
    Duration total = Duration.zero;
    for (final TimeSpan span in daylightSpans) {
      total += span.duration;
    }
    return total;
  }

  /// Total duration the Sun spends at or above [optimalAltitudeThresholdDeg].
  Duration get optimalDuration {
    Duration total = Duration.zero;
    for (final TimeSpan span in optimalSpans) {
      total += span.duration;
    }
    return total;
  }

  /// True when the Sun never rises during `[start, end]`.
  bool get isPolarNight => daylight == SolarDaylight.polarNight;

  /// True when the Sun never sets during `[start, end]`.
  bool get isPolarDay => daylight == SolarDaylight.polarDay;

  /// Computes the daytime solar observing window over `[start, start + 24h]`
  /// for [observer].
  static SolarDayWindow compute(
    Observer observer,
    DateTime start, {
    double optimalAltitudeThresholdDeg = defaultOptimalAltitudeDeg,
    Duration step = defaultStep,
  }) {
    if (step <= Duration.zero) {
      throw ArgumentError.value(step, 'step', 'must be positive');
    }
    final DateTime s = start.toUtc();
    final DateTime e = s.add(const Duration(days: 1));

    final Culmination noon = AstroEngine.nextCulmination(Body.sun, observer, s);
    final double toNoon = _days(s, noon.time);
    final double fromNoon = _days(noon.time, e);

    final DateTime? sunrise = toNoon > 0
        ? AstroEngine.nextRise(Body.sun, observer, s, limitDays: toNoon)
        : null;
    final DateTime? sunset = fromNoon > 0
        ? AstroEngine.nextSet(
            Body.sun,
            observer,
            noon.time,
            limitDays: fromNoon,
          )
        : null;

    final List<SolarAltitudeSample> samples = <SolarAltitudeSample>[];
    final List<double> altitudes = <double>[];
    double maxAlt = double.negativeInfinity;
    double minAlt = double.infinity;

    DateTime cursor = s;
    while (!cursor.isAfter(e)) {
      final Horizontal hor = AstroEngine.position(
        Body.sun,
        cursor,
        observer,
      ).horizontal;
      final double alt = hor.altitudeDeg;
      if (alt > maxAlt) {
        maxAlt = alt;
      }
      if (alt < minAlt) {
        minAlt = alt;
      }
      altitudes.add(alt);
      samples.add(
        SolarAltitudeSample(
          time: cursor,
          altitudeDeg: alt,
          azimuthDeg: hor.azimuthDeg,
          airmass: airmass(alt),
        ),
      );
      if (cursor.isAtSameMomentAs(e)) {
        break;
      }
      final DateTime next = cursor.add(step);
      cursor = next.isAfter(e) ? e : next;
    }

    // Include solar noon's exact altitude in maxAlt in case noon sits between
    // two sample points.
    final double noonAlt = noon.horizontal.altitudeDeg;
    if (noonAlt > maxAlt) {
      maxAlt = noonAlt;
    }

    // Derive all daylight spans from the apparent (refracted) altitude curve
    // using the standard upper-limb horizon threshold (~ -0.27° refracted
    // centre altitude), then refine interior crossings to the second with
    // AstroEngine.nextRise / nextSet.
    final List<TimeSpan> coarseDaylight = TimeSpan.aboveThreshold(
      start: s,
      step: step,
      values: altitudes,
      threshold: apparentHorizonThresholdDeg,
    );
    final Duration refineMargin = step > const Duration(minutes: 30)
        ? step
        : const Duration(minutes: 30);
    final List<TimeSpan> daylightSpans = <TimeSpan>[];
    for (final TimeSpan coarse in coarseDaylight) {
      DateTime spanStart = coarse.start;
      DateTime spanEnd = coarse.end;

      if (spanStart.isAfter(s)) {
        final DateTime searchFrom = spanStart.subtract(refineMargin).isBefore(s)
            ? s
            : spanStart.subtract(refineMargin);
        final DateTime searchTo = spanStart.add(refineMargin).isAfter(e)
            ? e
            : spanStart.add(refineMargin);
        final DateTime? exactRise = AstroEngine.nextRise(
          Body.sun,
          observer,
          searchFrom,
          limitDays: _days(searchFrom, searchTo),
        );
        if (exactRise != null &&
            !exactRise.isBefore(s) &&
            !exactRise.isAfter(e)) {
          spanStart = exactRise;
        }
      }

      if (spanEnd.isBefore(e)) {
        final DateTime searchFrom = spanEnd.subtract(refineMargin).isBefore(s)
            ? s
            : spanEnd.subtract(refineMargin);
        final DateTime searchTo = spanEnd.add(refineMargin).isAfter(e)
            ? e
            : spanEnd.add(refineMargin);
        final DateTime? exactSet = AstroEngine.nextSet(
          Body.sun,
          observer,
          searchFrom,
          limitDays: _days(searchFrom, searchTo),
        );
        if (exactSet != null && !exactSet.isBefore(s) && !exactSet.isAfter(e)) {
          spanEnd = exactSet;
        }
      }

      if (spanEnd.isAfter(spanStart)) {
        daylightSpans.add(TimeSpan(spanStart, spanEnd));
      }
    }

    final SolarDaylight daylight;
    final TimeSpan? daylightSpan;
    if (daylightSpans.isEmpty) {
      daylightSpan = null;
      daylight = SolarDaylight.polarNight;
    } else if (daylightSpans.length == 1 &&
        daylightSpans.first.start.isAtSameMomentAs(s) &&
        daylightSpans.first.end.isAtSameMomentAs(e)) {
      daylightSpan = daylightSpans.first;
      daylight = SolarDaylight.polarDay;
    } else {
      TimeSpan primary = daylightSpans.first;
      bool foundNoonSpan = false;
      for (final TimeSpan span in daylightSpans) {
        if (span.contains(noon.time)) {
          primary = span;
          foundNoonSpan = true;
          break;
        }
      }
      if (!foundNoonSpan) {
        for (int i = 1; i < daylightSpans.length; i++) {
          if (daylightSpans[i].duration > primary.duration) {
            primary = daylightSpans[i];
          }
        }
      }
      daylightSpan = primary;
      daylight = maxAlt >= optimalAltitudeThresholdDeg
          ? SolarDaylight.normal
          : SolarDaylight.lowSun;
    }

    final List<TimeSpan> optimalSpans = TimeSpan.aboveThreshold(
      start: s,
      step: step,
      values: altitudes,
      threshold: optimalAltitudeThresholdDeg,
    );

    return SolarDayWindow(
      start: s,
      end: e,
      solarNoon: noon,
      maxAltitudeDeg: maxAlt,
      minAltitudeDeg: minAlt,
      daylight: daylight,
      optimalAltitudeThresholdDeg: optimalAltitudeThresholdDeg,
      sunrise: sunrise,
      sunset: sunset,
      daylightSpan: daylightSpan,
      daylightSpans: daylightSpans,
      samples: samples,
      optimalSpans: optimalSpans,
    );
  }

  static double _days(DateTime a, DateTime b) =>
      b.difference(a).inMilliseconds / Duration.millisecondsPerDay;
}
