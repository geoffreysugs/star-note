import 'night.dart';
import 'time_span.dart';

/// Stages of sky illumination across a night, ordered from darkest to
/// brightest.
enum SkyPhase {
  /// Sun at or below −18°: full astronomical night.
  night,

  /// Sun between −18° and −12°: astronomical twilight.
  astronomical,

  /// Sun between −12° and −6°: nautical twilight.
  nautical,

  /// Sun between −6° and the horizon: civil twilight.
  civil,

  /// Sun above the horizon: daylight.
  day,
}

/// One contiguous twilight stage along a night timeline.
class TwilightSegment {
  const TwilightSegment(this.span, this.phase);

  final TimeSpan span;
  final SkyPhase phase;

  @override
  bool operator ==(Object other) =>
      other is TwilightSegment && other.span == span && other.phase == phase;

  @override
  int get hashCode => Object.hash(span, phase);

  @override
  String toString() => 'TwilightSegment($phase, $span)';
}

/// Pure calculations turning a [NightWindow] into twilight phase segments and a
/// sensible default observing viewport.
abstract final class TwilightPhases {
  /// Splits [night] into contiguous, non-overlapping [TwilightSegment]s from
  /// `night.start` to `night.end` (clipped to [clip] when provided).
  ///
  /// Works outward from `night.solarMidnight` so high-latitude white nights,
  /// polar day, partial polar night (twilight at noon without sunrise), deep
  /// 24-hour polar night, and asymmetric solstice/equinox nights all resolve
  /// to the exact sky phases reached.
  static List<TwilightSegment> segmentsOf(NightWindow night, {TimeSpan? clip}) {
    final DateTime start = night.start.toUtc();
    final DateTime end = night.end.toUtc();
    if (!end.isAfter(start)) {
      return const <TwilightSegment>[];
    }

    final DateTime midnight = _clampTime(
      night.solarMidnight.toUtc(),
      start,
      end,
    );
    final SkyPhase midnightPhase = _midnightPhase(night);

    // Evening half: step backward from solar midnight to start.
    final List<TwilightSegment> eveningReversed = <TwilightSegment>[];
    DateTime cursor = midnight;
    SkyPhase current = midnightPhase;

    void stepBack(DateTime? event, SkyPhase phaseBefore) {
      if (event == null) {
        return;
      }
      final DateTime t = _clampTime(event.toUtc(), start, cursor);
      if (cursor.isAfter(t)) {
        eveningReversed.add(TwilightSegment(TimeSpan(t, cursor), current));
      }
      cursor = t;
      current = phaseBefore;
    }

    stepBack(night.astronomicalDusk, SkyPhase.astronomical);
    stepBack(night.nauticalDusk, SkyPhase.nautical);
    stepBack(night.civilDusk, SkyPhase.civil);
    stepBack(night.sunset, SkyPhase.day);
    if (cursor.isAfter(start)) {
      eveningReversed.add(TwilightSegment(TimeSpan(start, cursor), current));
    }

    // Morning half: step forward from solar midnight to end.
    final List<TwilightSegment> morning = <TwilightSegment>[];
    cursor = midnight;
    current = midnightPhase;

    void stepForward(DateTime? event, SkyPhase phaseAfter) {
      if (event == null) {
        return;
      }
      final DateTime t = _clampTime(event.toUtc(), cursor, end);
      if (t.isAfter(cursor)) {
        morning.add(TwilightSegment(TimeSpan(cursor, t), current));
      }
      cursor = t;
      current = phaseAfter;
    }

    stepForward(night.astronomicalDawn, SkyPhase.astronomical);
    stepForward(night.nauticalDawn, SkyPhase.nautical);
    stepForward(night.civilDawn, SkyPhase.civil);
    stepForward(night.sunrise, SkyPhase.day);
    if (end.isAfter(cursor)) {
      morning.add(TwilightSegment(TimeSpan(cursor, end), current));
    }

    // Merge contiguous segments that share the same phase (notably across
    // solar midnight) and clip if requested.
    final List<TwilightSegment> merged = <TwilightSegment>[];
    for (final TwilightSegment seg in <TwilightSegment>[
      ...eveningReversed.reversed,
      ...morning,
    ]) {
      final TimeSpan? clipped = clip == null
          ? seg.span
          : seg.span.intersect(clip);
      if (clipped == null || clipped.isEmpty) {
        continue;
      }
      if (merged.isNotEmpty &&
          merged.last.phase == seg.phase &&
          merged.last.span.end.isAtSameMomentAs(clipped.start)) {
        final TwilightSegment prev = merged.removeLast();
        merged.add(
          TwilightSegment(TimeSpan(prev.span.start, clipped.end), seg.phase),
        );
      } else {
        merged.add(TwilightSegment(clipped, seg.phase));
      }
    }
    return merged;
  }

  /// Chooses a horizontal window around the night's twilight transitions,
  /// leaving [daylightMargin] outside sunset/sunrise (or the outermost
  /// twilight crossing during partial polar night) and falling back to the
  /// full 24-hour window during uninterrupted polar day or polar night.
  static TimeSpan defaultViewport(
    NightWindow night, {
    Duration daylightMargin = const Duration(minutes: 45),
    Duration minSpan = const Duration(hours: 3),
  }) {
    final DateTime start = night.start.toUtc();
    final DateTime end = night.end.toUtc();
    if (!end.isAfter(start)) {
      return TimeSpan(start, start);
    }

    final List<DateTime> events = <DateTime>[
      ?night.sunset,
      ?night.civilDusk,
      ?night.nauticalDusk,
      ?night.astronomicalDusk,
      ?night.astronomicalDawn,
      ?night.nauticalDawn,
      ?night.civilDawn,
      ?night.sunrise,
    ];
    if (events.isEmpty) {
      return TimeSpan(start, end);
    }

    DateTime earliest = events.first.toUtc();
    DateTime latest = earliest;
    for (final DateTime raw in events) {
      final DateTime t = raw.toUtc();
      if (t.isBefore(earliest)) {
        earliest = t;
      }
      if (t.isAfter(latest)) {
        latest = t;
      }
    }

    DateTime from = earliest.subtract(daylightMargin);
    DateTime to = latest.add(daylightMargin);
    final Duration span = to.difference(from);
    if (span < minSpan) {
      final Duration extra = (minSpan - span) ~/ 2;
      from = from.subtract(extra);
      to = to.add(extra);
    }
    from = _clampTime(from, start, end);
    to = _clampTime(to, start, end);
    if (!to.isAfter(from)) {
      return TimeSpan(start, end);
    }
    return TimeSpan(from, to);
  }

  static SkyPhase _midnightPhase(NightWindow night) {
    if (night.astronomicalDusk != null ||
        night.astronomicalDawn != null ||
        night.darkness == Darkness.astronomical) {
      return SkyPhase.night;
    }
    if (night.nauticalDusk != null ||
        night.nauticalDawn != null ||
        night.darkness == Darkness.nautical) {
      return SkyPhase.astronomical;
    }
    if (night.civilDusk != null ||
        night.civilDawn != null ||
        night.darkness == Darkness.civil) {
      return SkyPhase.nautical;
    }
    if (night.sunset != null ||
        night.sunrise != null ||
        night.darkness == Darkness.bright) {
      return SkyPhase.civil;
    }
    return SkyPhase.day;
  }

  static DateTime _clampTime(DateTime t, DateTime min, DateTime max) {
    if (t.isBefore(min)) {
      return min;
    }
    if (t.isAfter(max)) {
      return max;
    }
    return t;
  }
}
