import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/geo/time_zone_rules.dart';
import '../format/sky_format.dart';
import '../theme/palette.dart';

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

/// Closed UTC time interval `[start, end]` with `end >= start`.
@immutable
class TimeSpan {
  TimeSpan(DateTime start, DateTime end)
    : start = start.toUtc(),
      end = end.toUtc() {
    if (this.end.isBefore(this.start)) {
      throw ArgumentError('end ($end) must not precede start ($start)');
    }
  }

  final DateTime start;
  final DateTime end;

  Duration get duration => end.difference(start);

  bool get isEmpty => start.isAtSameMomentAs(end);

  /// Whether [instant] lies inside `[start, end]`.
  bool contains(DateTime instant) {
    final DateTime u = instant.toUtc();
    return !u.isBefore(start) && !u.isAfter(end);
  }

  /// Fractional position of [instant] relative to `[start, end]` (`0` at
  /// [start], `1` at [end]); may lie outside `0..1` when [instant] is outside
  /// the span.
  double positionOf(DateTime instant) {
    final int totalUs = duration.inMicroseconds;
    if (totalUs <= 0) {
      return 0.5;
    }
    return instant.toUtc().difference(start).inMicroseconds / totalUs;
  }

  /// Non-empty overlap of this span and [other], or `null` when disjoint or
  /// touching only at a single instant.
  TimeSpan? intersect(TimeSpan other) {
    final DateTime s = start.isAfter(other.start) ? start : other.start;
    final DateTime e = end.isBefore(other.end) ? end : other.end;
    if (!e.isAfter(s)) {
      return null;
    }
    return TimeSpan(s, e);
  }

  /// Extracts non-empty intervals where a uniformly sampled series stays at or
  /// above [threshold], linearly interpolating crossings between samples.
  static List<TimeSpan> aboveThreshold({
    required DateTime start,
    required Duration step,
    required List<double> values,
    required double threshold,
  }) {
    if (step <= Duration.zero) {
      throw ArgumentError.value(step, 'step', 'must be positive');
    }
    if (values.length < 2) {
      return const <TimeSpan>[];
    }
    final DateTime origin = start.toUtc();
    final double stepUs = step.inMicroseconds.toDouble();
    DateTime atUs(double us) => origin.add(Duration(microseconds: us.round()));

    bool above(double v) => v.isFinite && v >= threshold;

    final List<TimeSpan> spans = <TimeSpan>[];
    double? openUs = above(values.first) ? 0 : null;

    for (int i = 0; i < values.length - 1; i++) {
      final double a = values[i];
      final double b = values[i + 1];
      final bool aUp = above(a);
      final bool bUp = above(b);
      if (aUp == bUp) {
        continue;
      }
      final double f = (a.isFinite && b.isFinite && a != b)
          ? ((threshold - a) / (b - a)).clamp(0.0, 1.0)
          : (bUp ? 1.0 : 0.0);
      final double crossUs = (i + f) * stepUs;
      if (bUp) {
        openUs = crossUs;
      } else if (openUs != null) {
        if (crossUs > openUs + 0.5) {
          spans.add(TimeSpan(atUs(openUs), atUs(crossUs)));
        }
        openUs = null;
      }
    }

    if (openUs != null) {
      final double endUs = (values.length - 1) * stepUs;
      if (endUs > openUs + 0.5) {
        spans.add(TimeSpan(atUs(openUs), atUs(endUs)));
      }
    }
    return spans;
  }

  @override
  bool operator ==(Object other) =>
      other is TimeSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() =>
      'TimeSpan(${start.toIso8601String()} .. ${end.toIso8601String()})';
}

/// One contiguous twilight stage along a night timeline.
@immutable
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

/// One labelled tick along the horizontal clock axis of a timeline.
@immutable
class TimelineTick {
  const TimelineTick({
    required this.utc,
    required this.fraction,
    required this.label,
    required this.isMidnight,
  });

  final DateTime utc;

  /// Position across the viewport in `0..1`.
  final double fraction;

  /// Local 24-hour clock string, e.g. `22:00`.
  final String label;

  /// True when local wall-clock time is `00:00`.
  final bool isMidnight;

  @override
  bool operator ==(Object other) =>
      other is TimelineTick &&
      other.utc == utc &&
      other.fraction == fraction &&
      other.label == label &&
      other.isMidnight == isMidnight;

  @override
  int get hashCode => Object.hash(utc, fraction, label, isMidnight);

  @override
  String toString() => 'TimelineTick($label @ $fraction)';
}

/// Pure calculations turning a [NightWindow] into twilight bands, a sensible
/// default viewport, clock ticks, and palette-derived band colours.
abstract final class TwilightTimeline {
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

  /// Maps [phase] to an opaque colour derived strictly from [palette] tokens
  /// (so red-light mode emits zero green and zero blue, and grayscale contrast
  /// stays monotonic across all five stages).
  static Color bandColor(Palette palette, SkyPhase phase) {
    if (palette.brightness == Brightness.dark) {
      return switch (phase) {
        SkyPhase.night => palette.background,
        SkyPhase.astronomical => Color.lerp(
          palette.background,
          palette.rule,
          0.36,
        )!,
        SkyPhase.nautical => Color.lerp(
          palette.background,
          palette.rule,
          0.72,
        )!,
        SkyPhase.civil => Color.lerp(palette.rule, palette.muted, 0.20)!,
        SkyPhase.day => Color.lerp(palette.rule, palette.muted, 0.40)!,
      };
    }
    // Paper mode: daylight is unshaded paper; progressively darker washes
    // mark deepening twilight, capped at palette.rule so brass and ink target
    // bars retain ≥ 3.8:1 graphical contrast on every band.
    return switch (phase) {
      SkyPhase.day => palette.background,
      SkyPhase.civil => Color.lerp(palette.background, palette.rule, 0.26)!,
      SkyPhase.nautical => Color.lerp(palette.background, palette.rule, 0.52)!,
      SkyPhase.astronomical => Color.lerp(
        palette.background,
        palette.rule,
        0.78,
      )!,
      SkyPhase.night => palette.rule,
    };
  }

  /// Softer backdrop wash for twilight columns behind target rows, keeping the
  /// dedicated header strip crisp while preserving phase alignment below it.
  static Color rowBandColor(Palette palette, SkyPhase phase) =>
      Color.lerp(palette.background, bandColor(palette, phase), 0.58)!;

  /// Resolves the local UTC offset at [utc], using IANA rules when
  /// [timeZoneId] is a known zone and falling back to [utcOffset] otherwise.
  static Duration resolveOffset(
    DateTime utc, {
    String? timeZoneId,
    Duration utcOffset = Duration.zero,
  }) => timeZoneId != null && TimeZoneRules.isKnown(timeZoneId)
      ? TimeZoneRules.offsetAt(timeZoneId, utc.toUtc())
      : utcOffset;

  /// Generates local top-of-the-hour ticks across [viewport] spaced at least
  /// [minTickSpacingPx] apart for a chart [widthPx] pixels wide.
  ///
  /// Uses IANA rules via [timeZoneId] when provided (handling half-hour zones
  /// and DST transitions), or fixed [utcOffset] otherwise.
  static List<TimelineTick> computeHourTicks({
    required TimeSpan viewport,
    required double widthPx,
    Duration utcOffset = Duration.zero,
    String? timeZoneId,
    double minTickSpacingPx = 56,
  }) {
    if (viewport.isEmpty || widthPx <= 0) {
      return const <TimelineTick>[];
    }
    final double totalHours =
        viewport.duration.inMicroseconds / Duration.microsecondsPerHour;
    if (totalHours <= 0) {
      return const <TimelineTick>[];
    }

    int stride = 12;
    for (final int candidate in const <int>[1, 2, 3, 4, 6, 12]) {
      if ((candidate / totalHours) * widthPx >= minTickSpacingPx) {
        stride = candidate;
        break;
      }
    }

    final bool useZone =
        timeZoneId != null && TimeZoneRules.isKnown(timeZoneId);
    Duration offsetOf(DateTime utc) =>
        useZone ? TimeZoneRules.offsetAt(timeZoneId, utc) : utcOffset;

    final List<TimelineTick> ticks = <TimelineTick>[];

    void maybeEmit(DateTime utc) {
      if (utc.isBefore(viewport.start) || utc.isAfter(viewport.end)) {
        return;
      }
      final Duration off = offsetOf(utc);
      final DateTime local = utc.add(off);
      if (local.minute != 0 ||
          local.second != 0 ||
          local.millisecond != 0 ||
          local.microsecond != 0) {
        return;
      }
      if (local.hour % stride != 0) {
        return;
      }
      final double fraction = viewport.positionOf(utc).clamp(0.0, 1.0);
      if (ticks.isNotEmpty &&
          (fraction - ticks.last.fraction) * widthPx <
              minTickSpacingPx * 0.75) {
        return;
      }
      ticks.add(
        TimelineTick(
          utc: utc,
          fraction: fraction,
          label: SkyFormat.clock(utc, off),
          isMidnight: local.hour == 0,
        ),
      );
    }

    maybeEmit(viewport.start);

    DateTime cursor = viewport.start;
    int guard = 0;
    while (cursor.isBefore(viewport.end) && guard < 96) {
      guard++;
      final Duration off1 = offsetOf(cursor);
      final DateTime local1 = cursor.add(off1);
      final DateTime nextWall = DateTime.utc(
        local1.year,
        local1.month,
        local1.day,
        local1.hour,
      ).add(const Duration(hours: 1));
      DateTime cand = nextWall.subtract(off1);

      final Duration off2 = offsetOf(cand);
      if (off2 != off1) {
        final DateTime local2 = cand.add(off2);
        if (local2.minute != 0 ||
            local2.second != 0 ||
            local2.millisecond != 0 ||
            local2.microsecond != 0) {
          final DateTime adjusted = DateTime.utc(
            local2.year,
            local2.month,
            local2.day,
            local2.hour,
          ).add(const Duration(hours: 1)).subtract(off2);
          if (adjusted.isAfter(cursor)) {
            cand = adjusted;
          }
        }
      }

      if (!cand.isAfter(cursor)) {
        cand = cursor.add(const Duration(minutes: 15));
      }
      cursor = cand;
      maybeEmit(cursor);
    }

    return ticks;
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
