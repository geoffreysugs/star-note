import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/plan/night_schedule.dart';
import '../../l10n/generated/app_localizations.dart';
import '../format/sky_format.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'twilight_segments.dart';

/// One target row on a [NightTimeline].
@immutable
class TimelineTrack {
  const TimelineTrack({
    required this.id,
    this.label,
    this.code,
    this.visibleSpans = const <TimeSpan>[],
    this.highlightSpans = const <TimeSpan>[],
    this.peakTime,
    this.emphasized = false,
    this.onTap,
  });

  /// Builds a timeline row directly from a sampled [TargetTrack] on [grid],
  /// marking intervals where `score >= minScore` as visible and an optional
  /// [scheduled] observation slot in brass.
  factory TimelineTrack.fromTargetTrack({
    required NightGrid grid,
    required TargetTrack track,
    double minScore = 40,
    ScheduledObservation? scheduled,
    String? label,
    String? code,
    bool emphasized = false,
    VoidCallback? onTap,
  }) {
    final List<TimeSpan> visible = TimeSpan.aboveThreshold(
      start: grid.start,
      step: grid.step,
      values: track.scores,
      threshold: minScore,
    );
    final List<TimeSpan> highlighted = scheduled == null
        ? const <TimeSpan>[]
        : <TimeSpan>[TimeSpan(scheduled.start, scheduled.end)];

    double bestAlt = 0;
    int firstIdx = -1;
    int lastIdx = -1;
    bool foundAboveMinScore = false;
    final int count = math.min(track.positions.length, grid.count);
    for (int i = 0; i < count; i++) {
      final double alt = track.positions[i].altitudeDeg;
      if (!alt.isFinite || alt <= 0) {
        continue;
      }
      final double score = track.scores[i];
      final bool good = score.isFinite && score >= minScore;
      if (good && !foundAboveMinScore) {
        foundAboveMinScore = true;
        bestAlt = alt;
        firstIdx = i;
        lastIdx = i;
      } else if (good == foundAboveMinScore) {
        if (alt > bestAlt) {
          bestAlt = alt;
          firstIdx = i;
          lastIdx = i;
        } else if (alt == bestAlt && i == lastIdx + 1) {
          lastIdx = i;
        }
      }
    }
    final DateTime? peak = firstIdx < 0
        ? null
        : grid.start.toUtc().add(
            Duration(
              microseconds:
                  (grid.step.inMicroseconds * ((firstIdx + lastIdx) / 2))
                      .round(),
            ),
          );

    return TimelineTrack(
      id: track.id,
      label: label,
      code: code,
      visibleSpans: visible,
      highlightSpans: highlighted,
      peakTime: peak,
      emphasized: emphasized,
      onTap: onTap,
    );
  }

  /// Builds a timeline row from uniformly sampled apparent altitudes, marking
  /// intervals where `altitudeDeg >= minAltitudeDeg` as visible.
  factory TimelineTrack.fromAltitudes({
    required String id,
    required DateTime start,
    required Duration step,
    required List<double> altitudesDeg,
    double minAltitudeDeg = 20,
    List<TimeSpan> highlightSpans = const <TimeSpan>[],
    String? label,
    String? code,
    bool emphasized = false,
    VoidCallback? onTap,
  }) {
    final List<TimeSpan> visible = TimeSpan.aboveThreshold(
      start: start,
      step: step,
      values: altitudesDeg,
      threshold: minAltitudeDeg,
    );

    double bestAlt = 0;
    int firstIdx = -1;
    int lastIdx = -1;
    for (int i = 0; i < altitudesDeg.length; i++) {
      final double alt = altitudesDeg[i];
      if (!alt.isFinite || alt <= 0) {
        continue;
      }
      if (firstIdx < 0 || alt > bestAlt) {
        bestAlt = alt;
        firstIdx = i;
        lastIdx = i;
      } else if (alt == bestAlt && i == lastIdx + 1) {
        lastIdx = i;
      }
    }
    final DateTime? peak = firstIdx < 0
        ? null
        : start.toUtc().add(
            Duration(
              microseconds: (step.inMicroseconds * ((firstIdx + lastIdx) / 2))
                  .round(),
            ),
          );

    return TimelineTrack(
      id: id,
      label: label,
      code: code,
      visibleSpans: visible,
      highlightSpans: highlightSpans,
      peakTime: peak,
      emphasized: emphasized,
      onTap: onTap,
    );
  }

  /// Stable identifier for widget keys and selection.
  final String id;

  /// Target display name (e.g. `Orion Nebula`). When every track leaves both
  /// [label] and [code] `null`, no label column is allocated.
  final String? label;

  /// Catalogue designation (e.g. `M42`), set in tabular monospace figures.
  final String? code;

  /// Intervals during which the target is observable.
  final List<TimeSpan> visibleSpans;

  /// Scheduled or prime sub-intervals highlighted in brass (`palette.accent`).
  final List<TimeSpan> highlightSpans;

  /// Optional transit or highest-altitude instant marked with a vertical tick.
  final DateTime? peakTime;

  /// Marks this row as active/selected with a left brass rule.
  final bool emphasized;

  /// Optional tap callback for opening or selecting the target.
  final VoidCallback? onTap;
}

/// Signature observatory timeline: horizontal clock scale, calculated
/// five-stage twilight band (`day` / `civil` / `nautical` / `astronomical` /
/// `night`), per-target visibility and scheduled bars, and an optional moving
/// "now" index line.
class NightTimeline extends StatefulWidget {
  const NightTimeline({
    required this.night,
    super.key,
    this.tracks = const <TimelineTrack>[],
    this.viewport,
    this.utcOffset = Duration.zero,
    this.timeZoneId,
    this.now,
    this.liveNow = false,
    this.showTimeAxis = true,
    this.bandHeight = 12,
    this.rowHeight = 36,
    this.labelColumnWidth,
  }) : assert(bandHeight >= 0, 'bandHeight must be non-negative'),
       assert(rowHeight >= 24, 'rowHeight must be at least 24');

  /// Calculated twilight timetable for the night.
  final NightWindow night;

  /// Target visibility rows; may be empty to show only the clock axis and
  /// twilight band (e.g. on a summary header).
  final List<TimelineTrack> tracks;

  /// Explicit horizontal time range. Defaults to
  /// [TwilightTimeline.defaultViewport].
  final TimeSpan? viewport;

  /// Fixed UTC offset used when [timeZoneId] is `null`.
  final Duration utcOffset;

  /// Optional IANA time zone (e.g. `Asia/Taipei`, `Australia/Sydney`); when
  /// given, local clock labels follow DST rules across the night.
  final String? timeZoneId;

  /// Pinned "now" instant for the vertical brass index pointer.
  final DateTime? now;

  /// When `true` and [now] is `null`, tracks `DateTime.now().toUtc()` every
  /// 30 seconds (`DESIGN.md §6`: the only continuous motion in the app).
  final bool liveNow;

  /// Whether to render the top `HH:MM` clock scale above the twilight strip.
  final bool showTimeAxis;

  /// Height of the dedicated twilight phase strip below the clock scale.
  final double bandHeight;

  /// Base height of each target row (grows automatically under large
  /// accessibility text scaling).
  final double rowHeight;

  /// Optional fixed width for the left target-name column when any track
  /// supplies a [TimelineTrack.label] or [TimelineTrack.code].
  final double? labelColumnWidth;

  @override
  State<NightTimeline> createState() => _NightTimelineState();
}

class _NightTimelineState extends State<NightTimeline> {
  Timer? _clockTimer;
  DateTime? _liveInstant;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(NightTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveNow != widget.liveNow || oldWidget.now != widget.now) {
      _syncTimer();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _syncTimer() {
    _clockTimer?.cancel();
    _clockTimer = null;
    if (widget.now == null && widget.liveNow) {
      _liveInstant = DateTime.now().toUtc();
      _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) {
          setState(() {
            _liveInstant = DateTime.now().toUtc();
          });
        }
      });
    } else {
      _liveInstant = null;
    }
  }

  Duration _offsetAt(DateTime utc) => TwilightTimeline.resolveOffset(
    utc,
    timeZoneId: widget.timeZoneId,
    utcOffset: widget.utcOffset,
  );

  String _formatSpan(TimeSpan span) {
    final String from = SkyFormat.clock(span.start, _offsetAt(span.start));
    final String to = SkyFormat.clock(span.end, _offsetAt(span.end));
    return '$from–$to';
  }

  String _trackSemantics(
    AppLocalizations l10n,
    TimelineTrack track,
    TimeSpan view,
  ) {
    final String name = <String>[
      if (track.code != null && track.code!.isNotEmpty) track.code!,
      if (track.label != null && track.label!.isNotEmpty) track.label!,
    ].join(' ');
    final String title = name.isEmpty ? track.id : name;

    final List<TimeSpan> visible = <TimeSpan>[
      for (final TimeSpan s in track.visibleSpans) ?s.intersect(view),
    ];
    final List<TimeSpan> scheduled = <TimeSpan>[
      for (final TimeSpan s in track.highlightSpans) ?s.intersect(view),
    ];

    if (visible.isEmpty && scheduled.isEmpty) {
      return l10n.timelineTrackNotVisible(title);
    }
    final String visibleText = (visible.isEmpty ? scheduled : visible)
        .map(_formatSpan)
        .join(l10n.listSeparator);
    if (scheduled.isNotEmpty) {
      final String scheduledText = scheduled
          .map(_formatSpan)
          .join(l10n.listSeparator);
      return l10n.timelineTrackScheduled(title, visibleText, scheduledText);
    }
    return l10n.timelineTrackVisible(title, visibleText);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette palette = sn.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final TextScaler textScaler = MediaQuery.textScalerOf(context);

    final TimeSpan view =
        widget.viewport ?? TwilightTimeline.defaultViewport(widget.night);
    final List<TwilightSegment> segments = TwilightTimeline.segmentsOf(
      widget.night,
      clip: view,
    );

    final bool hasLabels = widget.tracks.any(
      (TimelineTrack t) =>
          (t.label != null && t.label!.isNotEmpty) ||
          (t.code != null && t.code!.isNotEmpty),
    );

    final TextStyle tickStyle = sn.figures(size: 12, muted: true);
    final TextStyle midnightTickStyle = sn.figures(size: 12);
    final Size tickMetrics = _measureTickBox(tickStyle, textScaler);
    final double axisHeight = widget.showTimeAxis ? tickMetrics.height + 6 : 0;
    final double minTickSpacing = math.max(56, tickMetrics.width + 12);
    final double headerHeight = axisHeight + widget.bandHeight;

    final double bodyLineHeight = _measureLineHeight(
      textTheme.bodyMedium ?? tickStyle,
      textScaler,
    );
    final double effectiveRowHeight = math.max(
      widget.rowHeight,
      bodyLineHeight + 12,
    );

    final DateTime? rawNow = widget.now?.toUtc() ?? _liveInstant;
    final double? nowFraction = (rawNow != null && view.contains(rawNow))
        ? view.positionOf(rawNow).clamp(0.0, 1.0)
        : null;

    final DateTime solarMidnight = widget.night.solarMidnight.toUtc();
    final double? solarMidnightFraction = view.contains(solarMidnight)
        ? view.positionOf(solarMidnight).clamp(0.0, 1.0)
        : null;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double totalWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 360;
        final double labelWidth = !hasLabels
            ? 0
            : (widget.labelColumnWidth != null
                  ? math.min(widget.labelColumnWidth!, totalWidth * 0.45)
                  : _autoLabelWidth(totalWidth));
        final double chartWidth = math.max(1.0, totalWidth - labelWidth);

        final List<TimelineTick> ticks = TwilightTimeline.computeHourTicks(
          viewport: view,
          widthPx: chartWidth,
          utcOffset: widget.utcOffset,
          timeZoneId: widget.timeZoneId,
          minTickSpacingPx: minTickSpacing,
        );

        final String headerSummary = l10n.timelineSemanticsTitle(
          SkyFormat.clock(view.start, _offsetAt(view.start)),
          SkyFormat.clock(view.end, _offsetAt(view.end)),
        );

        return Stack(
          children: <Widget>[
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (headerHeight > 0)
                  Semantics(
                    container: true,
                    label: headerSummary,
                    excludeSemantics: true,
                    child: SizedBox(
                      height: headerHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (labelWidth > 0)
                            SizedBox(
                              width: labelWidth,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  height: widget.bandHeight,
                                  decoration: BoxDecoration(
                                    border: Border(
                                      top: widget.bandHeight > 0
                                          ? BorderSide(color: palette.rule)
                                          : BorderSide.none,
                                      bottom: BorderSide(color: palette.rule),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            child: CustomPaint(
                              painter: _TimelineHeaderPainter(
                                palette: palette,
                                viewport: view,
                                segments: segments,
                                ticks: ticks,
                                tickStyle: tickStyle,
                                midnightTickStyle: midnightTickStyle,
                                textScaler: textScaler,
                                axisHeight: axisHeight,
                                bandHeight: widget.bandHeight,
                                solarMidnightFraction: solarMidnightFraction,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (int i = 0; i < widget.tracks.length; i++)
                  _buildTrackRow(
                    context: context,
                    l10n: l10n,
                    sn: sn,
                    palette: palette,
                    textTheme: textTheme,
                    track: widget.tracks[i],
                    view: view,
                    segments: segments,
                    ticks: ticks,
                    labelWidth: labelWidth,
                    rowHeight: effectiveRowHeight,
                    singleTrack: widget.tracks.length == 1,
                    drawTopBorder: headerHeight == 0 && i == 0,
                  ),
              ],
            ),
            if (nowFraction != null &&
                (widget.bandHeight > 0 || widget.tracks.isNotEmpty))
              Positioned(
                left: labelWidth,
                right: 0,
                top: axisHeight,
                bottom: 0,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _NowPointerPainter(
                      color: palette.accent,
                      fraction: nowFraction,
                      showPip: widget.bandHeight > 0 || widget.showTimeAxis,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildTrackRow({
    required BuildContext context,
    required AppLocalizations l10n,
    required StarNoteTheme sn,
    required Palette palette,
    required TextTheme textTheme,
    required TimelineTrack track,
    required TimeSpan view,
    required List<TwilightSegment> segments,
    required List<TimelineTick> ticks,
    required double labelWidth,
    required double rowHeight,
    required bool singleTrack,
    required bool drawTopBorder,
  }) {
    final Widget rowContent = SizedBox(
      height: rowHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (labelWidth > 0)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: track.emphasized
                        ? palette.accent
                        : palette.background.withValues(alpha: 0),
                    width: 2.5,
                  ),
                ),
              ),
              child: SizedBox(
                width: labelWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _TrackLabel(
                      code: track.code,
                      label: track.label,
                      emphasized: track.emphasized,
                      sn: sn,
                      palette: palette,
                      textTheme: textTheme,
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: CustomPaint(
              painter: _TimelineTrackPainter(
                palette: palette,
                viewport: view,
                segments: segments,
                ticks: ticks,
                track: track,
                singleTrack: singleTrack,
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      key: ValueKey<String>('timeline-track-${track.id}'),
      container: true,
      button: track.onTap != null,
      selected: track.emphasized,
      label: _trackSemantics(l10n, track, view),
      excludeSemantics: true,
      onTap: track.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: drawTopBorder
                ? BorderSide(color: palette.rule)
                : BorderSide.none,
            bottom: BorderSide(color: palette.rule),
          ),
        ),
        child: track.onTap == null
            ? rowContent
            : InkWell(onTap: track.onTap, child: rowContent),
      ),
    );
  }

  static double _autoLabelWidth(double totalWidth) {
    if (totalWidth < 220) {
      return (totalWidth * 0.40).roundToDouble();
    }
    return math.min(144, math.max(92, (totalWidth * 0.30).roundToDouble()));
  }

  static Size _measureTickBox(TextStyle style, TextScaler scaler) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: '00:00', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final Size box = Size(
      tp.width.ceilToDouble(),
      math.max(14, tp.height.ceilToDouble()),
    );
    tp.dispose();
    return box;
  }

  static double _measureLineHeight(TextStyle style, TextScaler scaler) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: 'M42', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final double h = tp.height;
    tp.dispose();
    return h.ceilToDouble();
  }
}

class _TrackLabel extends StatelessWidget {
  const _TrackLabel({
    required this.code,
    required this.label,
    required this.emphasized,
    required this.sn,
    required this.palette,
    required this.textTheme,
  });

  final String? code;
  final String? label;
  final bool emphasized;
  final StarNoteTheme sn;
  final Palette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final bool hasCode = code != null && code!.isNotEmpty;
    final bool hasLabel = label != null && label!.isNotEmpty;
    final TextStyle? nameStyle =
        (emphasized ? textTheme.titleSmall : textTheme.bodyMedium)?.copyWith(
          color: palette.text,
        );

    if (hasCode && hasLabel) {
      // One paragraph so a long designation (e.g. `Caldwell 14`) in a narrow
      // column ellipsizes instead of overflowing; the code always leads.
      return Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: code,
              style: sn.figures(size: 12, muted: !emphasized),
            ),
            const TextSpan(text: '\u2002'),
            TextSpan(text: label, style: nameStyle),
          ],
        ),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      );
    }
    if (hasCode) {
      return Text(
        code!,
        style: sn.figures(size: 12, muted: !emphasized),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    if (hasLabel) {
      return Text(
        label!,
        style: nameStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    return const SizedBox.shrink();
  }
}

class _TimelineHeaderPainter extends CustomPainter {
  _TimelineHeaderPainter({
    required this.palette,
    required this.viewport,
    required this.segments,
    required this.ticks,
    required this.tickStyle,
    required this.midnightTickStyle,
    required this.textScaler,
    required this.axisHeight,
    required this.bandHeight,
    required this.solarMidnightFraction,
  });

  final Palette palette;
  final TimeSpan viewport;
  final List<TwilightSegment> segments;
  final List<TimelineTick> ticks;
  final TextStyle tickStyle;
  final TextStyle midnightTickStyle;
  final TextScaler textScaler;
  final double axisHeight;
  final double bandHeight;
  final double? solarMidnightFraction;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    final Paint rulePaint = Paint()
      ..color = palette.rule
      ..strokeWidth = AppTheme.hairline
      ..style = PaintingStyle.stroke;

    // 1. Clock scale labels and tick marks.
    if (axisHeight > 0) {
      double lastRightEdge = double.negativeInfinity;
      for (final TimelineTick tick in ticks) {
        final double x = tick.fraction * size.width;
        final Paint tickMarkPaint = Paint()
          ..color = tick.isMidnight ? palette.muted : palette.rule
          ..strokeWidth = AppTheme.hairline;
        canvas.drawLine(
          Offset(x, math.max(0, axisHeight - 4)),
          Offset(x, axisHeight),
          tickMarkPaint,
        );

        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: tick.label,
            style: tick.isMidnight ? midnightTickStyle : tickStyle,
          ),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout();

        final double labelX = (x - tp.width / 2).clamp(
          0.0,
          math.max(0.0, size.width - tp.width),
        );
        if (labelX >= lastRightEdge + 4) {
          tp.paint(canvas, Offset(labelX, 0));
          lastRightEdge = labelX + tp.width;
        }
        tp.dispose();
      }
    }

    // 2. Five-stage twilight strip.
    if (bandHeight > 0) {
      final double top = axisHeight;
      final double bottom = axisHeight + bandHeight;
      final Paint fillPaint = Paint()..style = PaintingStyle.fill;

      for (int i = 0; i < segments.length; i++) {
        final TwilightSegment seg = segments[i];
        final double x0 = (viewport.positionOf(seg.span.start) * size.width)
            .clamp(0.0, size.width);
        final double x1 = (viewport.positionOf(seg.span.end) * size.width)
            .clamp(0.0, size.width);
        if (x1 <= x0) {
          continue;
        }
        fillPaint.color = TwilightTimeline.bandColor(palette, seg.phase);
        canvas.drawRect(Rect.fromLTRB(x0, top, x1, bottom), fillPaint);

        if (i > 0 && x0 > 0.5 && x0 < size.width - 0.5) {
          canvas.drawLine(Offset(x0, top), Offset(x0, bottom), rulePaint);
        }
      }

      if (solarMidnightFraction != null) {
        final double xm = solarMidnightFraction! * size.width;
        final Paint midnightPaint = Paint()
          ..color = palette.muted
          ..strokeWidth = AppTheme.hairline;
        canvas.drawLine(
          Offset(xm, top),
          Offset(xm, top + math.min(4, bandHeight * 0.4)),
          midnightPaint,
        );
        canvas.drawLine(
          Offset(xm, bottom - math.min(4, bandHeight * 0.4)),
          Offset(xm, bottom),
          midnightPaint,
        );
      }

      // Crisp 1px frame around the twilight strip.
      if (size.width > 1 && bandHeight > 1) {
        canvas.drawRect(
          Rect.fromLTRB(0.5, top + 0.5, size.width - 0.5, bottom - 0.5),
          rulePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TimelineHeaderPainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.viewport != viewport ||
      oldDelegate.axisHeight != axisHeight ||
      oldDelegate.bandHeight != bandHeight ||
      oldDelegate.solarMidnightFraction != solarMidnightFraction ||
      oldDelegate.textScaler != textScaler ||
      oldDelegate.tickStyle != tickStyle ||
      oldDelegate.midnightTickStyle != midnightTickStyle ||
      !listEquals(oldDelegate.segments, segments) ||
      !listEquals(oldDelegate.ticks, ticks);
}

class _TimelineTrackPainter extends CustomPainter {
  _TimelineTrackPainter({
    required this.palette,
    required this.viewport,
    required this.segments,
    required this.ticks,
    required this.track,
    required this.singleTrack,
  });

  final Palette palette;
  final TimeSpan viewport;
  final List<TwilightSegment> segments;
  final List<TimelineTick> ticks;
  final TimelineTrack track;
  final bool singleTrack;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    // 1. Subtle vertical twilight backdrop columns so target intervals align
    // visually with dusk, astronomical night, and dawn.
    final Paint bandPaint = Paint()..style = PaintingStyle.fill;
    for (final TwilightSegment seg in segments) {
      final double x0 = (viewport.positionOf(seg.span.start) * size.width)
          .clamp(0.0, size.width);
      final double x1 = (viewport.positionOf(seg.span.end) * size.width).clamp(
        0.0,
        size.width,
      );
      if (x1 > x0) {
        bandPaint.color = TwilightTimeline.rowBandColor(palette, seg.phase);
        canvas.drawRect(Rect.fromLTRB(x0, 0, x1, size.height), bandPaint);
      }
    }

    // 2. Vertical hour grid lines and left/right chart frame rules.
    final Paint gridPaint = Paint()
      ..color = Color.lerp(palette.background, palette.rule, 0.55)!
      ..strokeWidth = AppTheme.hairline;
    for (final TimelineTick tick in ticks) {
      final double x = tick.fraction * size.width;
      if (x > 0.5 && x < size.width - 0.5) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
    }

    final Paint framePaint = Paint()
      ..color = palette.rule
      ..strokeWidth = AppTheme.hairline;
    canvas.drawLine(const Offset(0.5, 0), Offset(0.5, size.height), framePaint);
    canvas.drawLine(
      Offset(size.width - 0.5, 0),
      Offset(size.width - 0.5, size.height),
      framePaint,
    );

    // 3. Visible intervals.
    final List<TimeSpan> clippedHighlights = <TimeSpan>[
      for (final TimeSpan s in track.highlightSpans) ?s.intersect(viewport),
    ];
    final bool hasHighlight = clippedHighlights.isNotEmpty;
    final bool useAccentForVisible =
        !hasHighlight && (track.emphasized || singleTrack);

    final double midY = size.height / 2;
    const Radius barRadius = Radius.circular(2.5);

    final double visibleBarHeight = useAccentForVisible ? 10 : 8;
    final Paint visibleFill = Paint()
      ..style = PaintingStyle.fill
      ..color = useAccentForVisible
          ? Color.lerp(palette.background, palette.accent, 0.34)!
          : Color.lerp(palette.background, palette.text, 0.22)!;
    final Paint visibleStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppTheme.hairline
      ..color = useAccentForVisible
          ? palette.accent
          : (hasHighlight ? palette.muted : palette.text);

    for (final TimeSpan raw in track.visibleSpans) {
      final TimeSpan? span = raw.intersect(viewport);
      if (span == null) {
        continue;
      }
      final RRect rrect = _barRect(
        span: span,
        width: size.width,
        midY: midY,
        barHeight: visibleBarHeight,
        minWidth: 2,
        radius: barRadius,
      );
      canvas.drawRRect(rrect, visibleFill);
      canvas.drawRRect(rrect, visibleStroke);
    }

    // 4. Scheduled / prime intervals in solid brass (the single accent).
    if (hasHighlight) {
      final Paint highlightPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = palette.accent;
      for (final TimeSpan span in clippedHighlights) {
        final RRect rrect = _barRect(
          span: span,
          width: size.width,
          midY: midY,
          barHeight: 10,
          minWidth: 3,
          radius: barRadius,
        );
        canvas.drawRRect(rrect, highlightPaint);
      }
    }

    // 5. Optional peak / transit tick.
    final DateTime? peak = track.peakTime?.toUtc();
    if (peak != null && viewport.contains(peak)) {
      final double xp = (viewport.positionOf(peak) * size.width).clamp(
        1.0,
        math.max(1.0, size.width - 1.0),
      );
      final bool insideHighlight = clippedHighlights.any(
        (TimeSpan s) => s.contains(peak),
      );
      const double halfOuter = 7.5;
      final Paint outerTick = Paint()
        ..color = palette.accent
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(xp, midY - halfOuter),
        Offset(xp, midY + halfOuter),
        outerTick,
      );
      if (insideHighlight) {
        final Paint innerTick = Paint()
          ..color = palette.onAccent
          ..strokeWidth = 1.5;
        canvas.drawLine(Offset(xp, midY - 4), Offset(xp, midY + 4), innerTick);
      }
    }
  }

  RRect _barRect({
    required TimeSpan span,
    required double width,
    required double midY,
    required double barHeight,
    required double minWidth,
    required Radius radius,
  }) {
    double x0 = (viewport.positionOf(span.start) * width).clamp(0.0, width);
    double x1 = (viewport.positionOf(span.end) * width).clamp(0.0, width);
    if (x1 - x0 < minWidth) {
      final double c = (x0 + x1) / 2;
      x0 = (c - minWidth / 2).clamp(0.0, math.max(0.0, width - minWidth));
      x1 = math.min(width, x0 + minWidth);
    }
    return RRect.fromRectAndRadius(
      Rect.fromLTRB(x0, midY - barHeight / 2, x1, midY + barHeight / 2),
      radius,
    );
  }

  static bool _samePaintedTrack(TimelineTrack a, TimelineTrack b) =>
      a.emphasized == b.emphasized &&
      a.peakTime == b.peakTime &&
      listEquals(a.visibleSpans, b.visibleSpans) &&
      listEquals(a.highlightSpans, b.highlightSpans);

  @override
  bool shouldRepaint(_TimelineTrackPainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.viewport != viewport ||
      !_samePaintedTrack(oldDelegate.track, track) ||
      oldDelegate.singleTrack != singleTrack ||
      !listEquals(oldDelegate.segments, segments) ||
      !listEquals(oldDelegate.ticks, ticks);
}

class _NowPointerPainter extends CustomPainter {
  const _NowPointerPainter({
    required this.color,
    required this.fraction,
    required this.showPip,
  });

  final Color color;
  final double fraction;
  final bool showPip;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    final double x = (fraction * size.width).clamp(
      0.75,
      math.max(0.75, size.width - 0.75),
    );
    final Paint linePaint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);

    if (showPip) {
      const double halfBase = 3.5;
      const double pipHeight = 4.5;
      final Path pip = Path()
        ..moveTo(x - halfBase, 0)
        ..lineTo(x + halfBase, 0)
        ..lineTo(x, pipHeight)
        ..close();
      canvas.drawPath(
        pip,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(_NowPointerPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.fraction != fraction ||
      oldDelegate.showPip != showPip;
}
