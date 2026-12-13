import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/astro/time_span.dart';
import '../../core/astro/twilight_phases.dart';
import '../../core/geo/time_zone_rules.dart';
import '../format/sky_format.dart';
import '../theme/palette.dart';

export '../../core/astro/time_span.dart';
export '../../core/astro/twilight_phases.dart';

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

/// Timeline helpers turning a [NightWindow] into twilight bands, a sensible
/// default viewport, clock ticks, and palette-derived band colours.
abstract final class TwilightTimeline {
  /// Splits [night] into contiguous, non-overlapping [TwilightSegment]s from
  /// `night.start` to `night.end` (clipped to [clip] when provided).
  static List<TwilightSegment> segmentsOf(
    NightWindow night, {
    TimeSpan? clip,
  }) => TwilightPhases.segmentsOf(night, clip: clip);

  /// Chooses a horizontal window around the night's twilight transitions.
  static TimeSpan defaultViewport(
    NightWindow night, {
    Duration daylightMargin = const Duration(minutes: 45),
    Duration minSpan = const Duration(hours: 3),
  }) => TwilightPhases.defaultViewport(
    night,
    daylightMargin: daylightMargin,
    minSpan: minSpan,
  );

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
}
