import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../l10n/generated/app_localizations.dart';
import '../format/sky_format.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'twilight_segments.dart';

/// Normalized geometry (`x` in `0..1` across time, `y` in `0..1` from zenith
/// `90°` down to horizon `0°`) for an [AltitudeSparkline].
@immutable
class SparklineGeometry {
  SparklineGeometry({
    required this.altitudesDeg,
    this.span,
    this.highlightSpan,
  }) {
    double? best;
    int firstIdx = -1;
    int lastIdx = -1;
    for (int i = 0; i < altitudesDeg.length; i++) {
      final double v = altitudesDeg[i];
      if (!v.isFinite) {
        continue;
      }
      if (best == null || v > best) {
        best = v;
        firstIdx = i;
        lastIdx = i;
      } else if (v == best && i == lastIdx + 1) {
        lastIdx = i;
      }
    }
    maxAltitudeDeg = best;
    if (best != null && best > 0 && firstIdx >= 0) {
      final double midIndex = (firstIdx + lastIdx) / 2;
      final double fx = altitudesDeg.length <= 1
          ? 0.5
          : midIndex / (altitudesDeg.length - 1);
      peakFraction = fx;
      peakPoint = Offset(fx, yForAltitude(best));
    } else {
      peakFraction = null;
      peakPoint = null;
    }
  }

  final List<double> altitudesDeg;
  final TimeSpan? span;
  final TimeSpan? highlightSpan;

  /// Maximum finite altitude in [altitudesDeg], or `null` when empty.
  late final double? maxAltitudeDeg;

  /// Fractional x-position (`0..1`) of the peak when `maxAltitudeDeg > 0`.
  late final double? peakFraction;

  /// Normalized `(x, y)` of the highest point above the horizon, or `null`
  /// when the target never rises above `0°`.
  late final Offset? peakPoint;

  bool get risesAboveHorizon => (maxAltitudeDeg ?? 0) > 0;

  /// UTC instant of [peakPoint] when [span] is attached.
  DateTime? get peakTime {
    final TimeSpan? s = span;
    final double? f = peakFraction;
    if (s == null || f == null) {
      return null;
    }
    return s.start.add(
      Duration(microseconds: (s.duration.inMicroseconds * f).round()),
    );
  }

  /// Maps an altitude in `0°..90°` to normalized `y` (`1.0` at `0°` horizon,
  /// `0.0` at `90°` zenith).
  static double yForAltitude(double altitudeDeg) =>
      1.0 - (altitudeDeg.clamp(0.0, 90.0) / 90.0);

  /// Connected above-horizon polylines across the full `0..1` width, with
  /// exact linear interpolation where the curve crosses `0°`.
  ///
  /// Disconnected visibility windows (e.g. setting after dusk and rising again
  /// before dawn) return separate contours so no false line bridges them.
  List<List<Offset>> aboveHorizonContours() => contoursInWindow(0, 1);

  /// Above-horizon polylines clipped to [highlightSpan] (within [span]).
  List<List<Offset>> highlightedContours() {
    final TimeSpan? full = span;
    final TimeSpan? hi = highlightSpan;
    if (full == null || hi == null || full.isEmpty) {
      return const <List<Offset>>[];
    }
    final TimeSpan? overlap = hi.intersect(full);
    if (overlap == null) {
      return const <List<Offset>>[];
    }
    final double x0 = full.positionOf(overlap.start).clamp(0.0, 1.0);
    final double x1 = full.positionOf(overlap.end).clamp(0.0, 1.0);
    if (x1 <= x0) {
      return const <List<Offset>>[];
    }
    return contoursInWindow(x0, x1);
  }

  /// Above-horizon polylines clipped to normalized horizontal bounds
  /// `[xMin, xMax]`.
  List<List<Offset>> contoursInWindow(double xMin, double xMax) {
    final int n = altitudesDeg.length;
    if (n < 2 || xMax <= xMin) {
      return const <List<Offset>>[];
    }

    final List<List<Offset>> contours = <List<Offset>>[];
    List<Offset>? current;

    void flush() {
      if (current != null && current!.length >= 2) {
        contours.add(current!);
      }
      current = null;
    }

    for (int i = 0; i < n - 1; i++) {
      final double aa = altitudesDeg[i];
      final double ab = altitudesDeg[i + 1];
      if (!aa.isFinite || !ab.isFinite) {
        flush();
        continue;
      }

      final double xa = i / (n - 1);
      final double xb = (i + 1) / (n - 1);
      final double s0 = math.max(xa, xMin);
      final double s1 = math.min(xb, xMax);
      if (s1 <= s0) {
        continue;
      }

      final double dx = xb - xa;
      final double t0 = (s0 - xa) / dx;
      final double t1 = (s1 - xa) / dx;
      final double a0 = aa + (ab - aa) * t0;
      final double a1 = aa + (ab - aa) * t1;

      if (a0 <= 0 && a1 <= 0) {
        flush();
        continue;
      }

      if (a0 >= 0 && a1 >= 0) {
        if (a0 == 0 && a1 == 0) {
          flush();
          continue;
        }
        current ??= <Offset>[Offset(s0, yForAltitude(a0))];
        current!.add(Offset(s1, yForAltitude(a1)));
        continue;
      }

      if (a0 < 0 && a1 > 0) {
        flush();
        final double f = (-a0) / (a1 - a0);
        final double xCross = s0 + (s1 - s0) * f;
        current = <Offset>[Offset(xCross, 1), Offset(s1, yForAltitude(a1))];
        continue;
      }

      // a0 > 0 && a1 < 0: setting through the horizon.
      final double f = a0 / (a0 - a1);
      final double xCross = s0 + (s1 - s0) * f;
      current ??= <Offset>[Offset(s0, yForAltitude(a0))];
      current!.add(Offset(xCross, 1));
      flush();
    }

    flush();
    return contours;
  }
}

/// Compact inline altitude curve (`0°` horizon baseline to `90°` zenith) for
/// target rows and detail cards (`DESIGN.md §5`).
///
/// Uses a true `0°..90°` vertical scale rather than per-target auto-scaling so
/// a low-skimming target never masquerades as a zenith transit.
class AltitudeSparkline extends StatelessWidget {
  const AltitudeSparkline({
    required this.altitudesDeg,
    super.key,
    this.span,
    this.highlightSpan,
    this.now,
    this.thresholdDeg,
    this.utcOffset = Duration.zero,
    this.timeZoneId,
    this.emphasized = false,
    this.showPeak = true,
    this.width = 88,
    this.height = 28,
    this.semanticLabel,
  }) : assert(width > 0, 'width must be positive'),
       assert(height > 0, 'height must be positive');

  /// Builds a sparkline directly from horizontal coordinates (e.g.
  /// `TargetTrack.positions` or `AstroEngine.fixedHorizon`).
  factory AltitudeSparkline.fromPositions({
    required List<Horizontal> positions,
    Key? key,
    TimeSpan? span,
    TimeSpan? highlightSpan,
    DateTime? now,
    double? thresholdDeg,
    Duration utcOffset = Duration.zero,
    String? timeZoneId,
    bool emphasized = false,
    bool showPeak = true,
    double width = 88,
    double height = 28,
    String? semanticLabel,
  }) => AltitudeSparkline(
    key: key,
    altitudesDeg: <double>[for (final Horizontal p in positions) p.altitudeDeg],
    span: span,
    highlightSpan: highlightSpan,
    now: now,
    thresholdDeg: thresholdDeg,
    utcOffset: utcOffset,
    timeZoneId: timeZoneId,
    emphasized: emphasized,
    showPeak: showPeak,
    width: width,
    height: height,
    semanticLabel: semanticLabel,
  );

  /// Uniformly spaced apparent altitudes in degrees across [span].
  final List<double> altitudesDeg;

  /// Optional UTC time window covered by [altitudesDeg]; enables [highlightSpan],
  /// [now], and clock time in the accessibility description.
  final TimeSpan? span;

  /// Optional observable or scheduled sub-window overdrawn in brass.
  final TimeSpan? highlightSpan;

  /// Optional "now" vertical hairline marker (drawn when inside [span]).
  final DateTime? now;

  /// Optional minimum-altitude reference hairline in degrees (e.g. `30`),
  /// drawn when in `(0, 90)`.
  final double? thresholdDeg;

  /// Fixed UTC offset used for the peak clock time in screen-reader labels
  /// when [timeZoneId] is `null`.
  final Duration utcOffset;

  /// Optional IANA time zone for the screen-reader peak time.
  final String? timeZoneId;

  /// Draws the full curve in brass (`palette.accent`) instead of primary ink.
  final bool emphasized;

  /// Marks the culmination / maximum-altitude sample with a brass pinpoint.
  final bool showPeak;

  /// Preferred width when unconstrained by parent.
  final double width;

  /// Preferred height when unconstrained by parent.
  final double height;

  /// Explicit accessibility label; defaults to a localised peak summary.
  final String? semanticLabel;

  Duration _offsetAt(DateTime utc) => TwilightTimeline.resolveOffset(
    utc,
    timeZoneId: timeZoneId,
    utcOffset: utcOffset,
  );

  String _defaultSemantics(AppLocalizations l10n, SparklineGeometry geometry) {
    if (!geometry.risesAboveHorizon || geometry.maxAltitudeDeg == null) {
      return l10n.sparklineSemanticsBelowHorizon;
    }
    final String peakAlt = SkyFormat.signedDeg(geometry.maxAltitudeDeg!);
    final DateTime? peakInstant = geometry.peakTime;
    if (peakInstant != null) {
      final String clock = SkyFormat.clock(peakInstant, _offsetAt(peakInstant));
      return l10n.sparklineSemanticsPeakAt(peakAlt, clock);
    }
    return l10n.sparklineSemanticsPeak(peakAlt);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette palette = StarNoteTheme.of(context).palette;
    final SparklineGeometry geometry = SparklineGeometry(
      altitudesDeg: altitudesDeg,
      span: span,
      highlightSpan: highlightSpan,
    );

    final TimeSpan? s = span;
    final DateTime? rawNow = now?.toUtc();
    final double? nowFraction =
        (s != null && !s.isEmpty && rawNow != null && s.contains(rawNow))
        ? s.positionOf(rawNow).clamp(0.0, 1.0)
        : null;

    return Semantics(
      container: true,
      label: semanticLabel ?? _defaultSemantics(l10n, geometry),
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _AltitudeSparklinePainter(
            palette: palette,
            geometry: geometry,
            thresholdDeg: thresholdDeg,
            nowFraction: nowFraction,
            emphasized: emphasized,
            showPeak: showPeak,
          ),
        ),
      ),
    );
  }
}

class _AltitudeSparklinePainter extends CustomPainter {
  _AltitudeSparklinePainter({
    required this.palette,
    required this.geometry,
    required this.thresholdDeg,
    required this.nowFraction,
    required this.emphasized,
    required this.showPeak,
  });

  final Palette palette;
  final SparklineGeometry geometry;
  final double? thresholdDeg;
  final double? nowFraction;
  final bool emphasized;
  final bool showPeak;

  static const double _padTop = 3;
  static const double _padBottom = 2;
  static const double _padSide = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    final double left = size.width > _padSide * 2 ? _padSide : 0;
    final double right = size.width > _padSide * 2
        ? size.width - _padSide
        : size.width;
    final double top = size.height > (_padTop + _padBottom + 4) ? _padTop : 0;
    final double bottom = size.height > (_padTop + _padBottom + 4)
        ? size.height - _padBottom
        : size.height;
    final double plotWidth = math.max(1, right - left);
    final double plotHeight = math.max(1, bottom - top);

    Offset toCanvas(Offset norm) =>
        Offset(left + norm.dx * plotWidth, top + norm.dy * plotHeight);

    // 1. Horizon baseline (0°).
    final Paint rulePaint = Paint()
      ..color = palette.rule
      ..strokeWidth = AppTheme.hairline;
    canvas.drawLine(Offset(left, bottom), Offset(right, bottom), rulePaint);

    // 2. Optional dashed minimum-altitude reference rule.
    final double? thresh = thresholdDeg;
    if (thresh != null && thresh > 0 && thresh < 90) {
      final double yThresh =
          top + SparklineGeometry.yForAltitude(thresh) * plotHeight;
      const double dash = 3;
      const double gap = 3;
      double x = left;
      while (x < right) {
        canvas.drawLine(
          Offset(x, yThresh),
          Offset(math.min(x + dash, right), yThresh),
          rulePaint,
        );
        x += dash + gap;
      }
    }

    final List<List<Offset>> baseContours = geometry.aboveHorizonContours();
    final List<List<Offset>> hiContours = geometry.highlightedContours();
    final bool hasHighlight = geometry.highlightSpan != null;

    // 3. Base above-horizon curve (and subtle area wash when unhighlighted).
    if (baseContours.isNotEmpty) {
      final Color baseColor = hasHighlight
          ? Color.lerp(palette.rule, palette.muted, 0.78)!
          : (emphasized ? palette.accent : palette.text);
      if (!hasHighlight) {
        _drawFill(
          canvas: canvas,
          contours: baseContours,
          toCanvas: toCanvas,
          baselineY: bottom,
          color: baseColor.withValues(alpha: emphasized ? 0.14 : 0.08),
        );
      }
      _drawStroke(
        canvas: canvas,
        contours: baseContours,
        toCanvas: toCanvas,
        color: baseColor,
        strokeWidth: 1.5,
      );
    }

    // 4. Highlighted / scheduled window in brass.
    if (hiContours.isNotEmpty) {
      _drawFill(
        canvas: canvas,
        contours: hiContours,
        toCanvas: toCanvas,
        baselineY: bottom,
        color: palette.accent.withValues(alpha: 0.16),
      );
      _drawStroke(
        canvas: canvas,
        contours: hiContours,
        toCanvas: toCanvas,
        color: palette.accent,
        strokeWidth: 1.75,
      );
    }

    // 5. Optional "now" vertical hairline.
    if (nowFraction != null) {
      final double xNow = left + nowFraction! * plotWidth;
      canvas.drawLine(
        Offset(xNow, top),
        Offset(xNow, bottom),
        Paint()
          ..color = palette.accent
          ..strokeWidth = AppTheme.hairline,
      );
    }

    // 6. Peak altitude pinpoint.
    final Offset? peak = geometry.peakPoint;
    if (showPeak && peak != null) {
      canvas.drawCircle(
        toCanvas(peak),
        2.2,
        Paint()
          ..color = palette.accent
          ..style = PaintingStyle.fill,
      );
    }
  }

  void _drawStroke({
    required Canvas canvas,
    required List<List<Offset>> contours,
    required Offset Function(Offset) toCanvas,
    required Color color,
    required double strokeWidth,
  }) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final List<Offset> pts in contours) {
      if (pts.length < 2) {
        continue;
      }
      final Path path = Path();
      final Offset first = toCanvas(pts.first);
      path.moveTo(first.dx, first.dy);
      for (int i = 1; i < pts.length; i++) {
        final Offset p = toCanvas(pts[i]);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  void _drawFill({
    required Canvas canvas,
    required List<List<Offset>> contours,
    required Offset Function(Offset) toCanvas,
    required double baselineY,
    required Color color,
  }) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (final List<Offset> pts in contours) {
      if (pts.length < 2) {
        continue;
      }
      final Offset first = toCanvas(pts.first);
      final Offset last = toCanvas(pts.last);
      final Path area = Path()
        ..moveTo(first.dx, baselineY)
        ..lineTo(first.dx, first.dy);
      for (int i = 1; i < pts.length; i++) {
        final Offset p = toCanvas(pts[i]);
        area.lineTo(p.dx, p.dy);
      }
      area
        ..lineTo(last.dx, baselineY)
        ..close();
      canvas.drawPath(area, paint);
    }
  }

  @override
  bool shouldRepaint(_AltitudeSparklinePainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.thresholdDeg != thresholdDeg ||
      oldDelegate.nowFraction != nowFraction ||
      oldDelegate.emphasized != emphasized ||
      oldDelegate.showPeak != showPeak ||
      !listEquals(oldDelegate.geometry.altitudesDeg, geometry.altitudesDeg) ||
      oldDelegate.geometry.span != geometry.span ||
      oldDelegate.geometry.highlightSpan != geometry.highlightSpan;
}
