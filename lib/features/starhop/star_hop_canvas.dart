import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/imaging/fov_simulator.dart';
import '../../core/starhop/starhop.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/type_scale.dart';

/// Formats a [HopStar]'s primary display name for the active [locale].
String formatHopStarName(HopStar star, Locale locale) {
  final bool isZh = locale.languageCode == 'zh';
  if (isZh && star.zhName != null && star.zhName!.isNotEmpty) {
    return star.zhName!;
  }
  if (star.name != null && star.name!.isNotEmpty) {
    return star.name!;
  }
  return star.catalogDesignation;
}

/// Custom-painted observatory finding chart displaying a [StarHopRoute]
/// overlaid on real HYG catalog stars.
class StarHopCanvas extends StatelessWidget {
  const StarHopCanvas({
    required this.route,
    required this.locale,
    required this.northLabel,
    required this.eastLabel,
    required this.semanticsLabel,
    super.key,
    this.showFinderCircles = true,
    this.selectedLegIndex,
  });

  final StarHopRoute route;
  final Locale locale;
  final String northLabel;
  final String eastLabel;
  final String semanticsLabel;
  final bool showFinderCircles;

  /// Optional 0-based index into [StarHopRoute.legs] to highlight on the chart.
  final int? selectedLegIndex;

  @override
  Widget build(BuildContext context) {
    final Palette palette = StarNoteTheme.of(context).palette;

    return Semantics(
      label: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border.all(color: palette.rule),
          borderRadius: BorderRadius.circular(2),
        ),
        child: AspectRatio(
          aspectRatio: 1,
          child: ClipRect(
            child: CustomPaint(
              key: const ValueKey<String>('star-hop-canvas'),
              painter: _StarHopChartPainter(
                palette: palette,
                route: route,
                locale: locale,
                northLabel: northLabel,
                eastLabel: eastLabel,
                showFinderCircles: showFinderCircles,
                selectedLegIndex: selectedLegIndex,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarHopChartPainter extends CustomPainter {
  _StarHopChartPainter({
    required this.palette,
    required this.route,
    required this.locale,
    required this.northLabel,
    required this.eastLabel,
    required this.showFinderCircles,
    required this.selectedLegIndex,
  });

  final Palette palette;
  final StarHopRoute route;
  final Locale locale;
  final String northLabel;
  final String eastLabel;
  final bool showFinderCircles;
  final int? selectedLegIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double chartRadiusPx = math.min(size.width, size.height) / 2;
    final double displayRadiusArcmin = route.chartRadiusDeg * 60.0;
    final double pxPerArcmin = chartRadiusPx / displayRadiusArcmin;

    // Background strictly uses palette.surface (pure black in red light).
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.surface);

    // Subtle concentric reference rings.
    final Paint gridPaint = Paint()
      ..color = palette.rule
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75;
    canvas.drawCircle(center, chartRadiusPx * 0.5, gridPaint);
    canvas.drawCircle(center, chartRadiusPx * 0.96, gridPaint);

    // N / E orientation ticks (North up, East left).
    _paintCardinalLabel(canvas, Offset(center.dx, 14), northLabel);
    _paintCardinalLabel(canvas, Offset(14, center.dy), eastLabel);

    final FovProjection projection = FovProjection(
      centerRaDeg: route.chartCenterRaDeg,
      centerDecDeg: route.chartCenterDecDeg,
    );

    Offset? projectToCanvas(double raDeg, double decDeg) {
      final ProjectedPoint? pt = projection.project(raDeg, decDeg);
      if (pt == null) {
        return null;
      }
      return Offset(
        center.dx + pt.xArcmin * pxPerArcmin,
        center.dy - pt.yArcmin * pxPerArcmin,
      );
    }

    // Plot catalog stars (faintest first so brighter stars paint on top).
    final List<HopStar> sortedStars = List<HopStar>.of(route.chartStars)
      ..sort((HopStar a, HopStar b) => b.mag.compareTo(a.mag));
    final Paint brightStarPaint = Paint()..color = palette.text;
    final Paint faintStarPaint = Paint()..color = palette.muted;
    for (final HopStar star in sortedStars) {
      final Offset? pos = projectToCanvas(star.raDeg, star.decDeg);
      if (pos == null) {
        continue;
      }
      if (pos.dx < -8 ||
          pos.dx > size.width + 8 ||
          pos.dy < -8 ||
          pos.dy > size.height + 8) {
        continue;
      }
      final double radius = (4.5 - star.mag * 0.50).clamp(0.9, 4.4);
      canvas.drawCircle(
        pos,
        radius,
        star.mag <= 4.0 ? brightStarPaint : faintStarPaint,
      );
    }

    // Project all route waypoints.
    final List<HopWaypoint> waypoints = route.waypoints;
    final List<Offset?> wpOffsets = <Offset?>[
      for (final HopWaypoint wp in waypoints)
        projectToCanvas(wp.raDeg, wp.decDeg),
    ];

    // Optional finder FOV circles around waypoints.
    if (showFinderCircles) {
      final double finderRadiusPx =
          (route.finderFovDeg * 60.0 / 2.0) * pxPerArcmin;
      final Paint subtleCirclePaint = Paint()
        ..color = palette.rule
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85;
      for (int i = 0; i < wpOffsets.length; i++) {
        final Offset? pos = wpOffsets[i];
        if (pos == null) {
          continue;
        }
        canvas.drawCircle(pos, finderRadiusPx, subtleCirclePaint);
      }

      if (selectedLegIndex != null &&
          selectedLegIndex! >= 0 &&
          selectedLegIndex! < route.legs.length) {
        final Offset? fromPos = wpOffsets[selectedLegIndex!];
        if (fromPos != null) {
          final Paint activeCirclePaint = Paint()
            ..color = palette.accent.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.25;
          canvas.drawCircle(fromPos, finderRadiusPx, activeCirclePaint);
        }
      }
    }

    // Draw route segments with directional arrowheads and step numbers.
    for (int i = 0; i < route.legs.length; i++) {
      final Offset? from = wpOffsets[i];
      final Offset? to = wpOffsets[i + 1];
      if (from == null || to == null) {
        continue;
      }
      final bool isSelected = selectedLegIndex == i;
      final Paint linePaint = Paint()
        ..color = isSelected
            ? palette.accent
            : palette.accent.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2.2 : 1.35;

      canvas.drawLine(from, to, linePaint);

      final Offset delta = to - from;
      final double len = delta.distance;
      if (len >= 18) {
        final Offset dir = delta / len;
        final Offset perp = Offset(-dir.dy, dir.dx);
        // Arrowhead at 62% along the leg.
        final Offset tip = from + delta * 0.62;
        const double arrowLen = 7.5;
        const double arrowHalfWidth = 3.8;
        final Offset base = tip - dir * arrowLen;
        final Path arrow = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(
            base.dx + perp.dx * arrowHalfWidth,
            base.dy + perp.dy * arrowHalfWidth,
          )
          ..lineTo(
            base.dx - perp.dx * arrowHalfWidth,
            base.dy - perp.dy * arrowHalfWidth,
          )
          ..close();
        canvas.drawPath(
          arrow,
          Paint()
            ..color = isSelected
                ? palette.accent
                : palette.accent.withValues(alpha: 0.85),
        );

        // Step number neatly offset to one side of the segment midpoint.
        if (route.legs.length > 1) {
          final Offset labelPos = from + delta * 0.44 + perp * 11;
          _paintMonoText(
            canvas,
            labelPos,
            '${i + 1}',
            color: palette.accent,
            fontSize: 10.5,
            centered: true,
          );
        }
      }
    }

    // Draw waypoint markers and labels.
    final Paint ringPaint = Paint()
      ..color = palette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    for (int i = 0; i < waypoints.length; i++) {
      final Offset? pos = wpOffsets[i];
      if (pos == null) {
        continue;
      }
      final HopWaypoint wp = waypoints[i];
      if (i == 0 && wp.star != null) {
        // Anchor star: double brass ring.
        canvas.drawCircle(pos, 7.5, ringPaint);
        canvas.drawCircle(
          pos,
          11.0,
          Paint()
            ..color = palette.accent.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.85,
        );
        final String label =
            '${formatHopStarName(wp.star!, locale)} (${wp.star!.mag.toStringAsFixed(1)})';
        _paintChartLabel(canvas, size, pos, label, palette.text, offsetY: -15);
      } else if (wp.isTarget) {
        // Target: observatory crosshair reticle.
        canvas.drawCircle(pos, 6.5, ringPaint);
        canvas.drawLine(
          Offset(pos.dx - 11, pos.dy),
          Offset(pos.dx - 4, pos.dy),
          ringPaint,
        );
        canvas.drawLine(
          Offset(pos.dx + 4, pos.dy),
          Offset(pos.dx + 11, pos.dy),
          ringPaint,
        );
        canvas.drawLine(
          Offset(pos.dx, pos.dy - 11),
          Offset(pos.dx, pos.dy - 4),
          ringPaint,
        );
        canvas.drawLine(
          Offset(pos.dx, pos.dy + 4),
          Offset(pos.dx, pos.dy + 11),
          ringPaint,
        );
        _paintChartLabel(
          canvas,
          size,
          pos,
          wp.targetLabel ?? route.targetLabel,
          palette.accent,
          offsetY: 14,
        );
      } else if (wp.star != null) {
        // Intermediate guide star: single ring + compact name.
        canvas.drawCircle(pos, 5.5, ringPaint);
        _paintChartLabel(
          canvas,
          size,
          pos,
          formatHopStarName(wp.star!, locale),
          palette.muted,
          offsetY: -12,
        );
      }
    }

    // Bottom-left angular scale bar.
    _paintScaleBar(canvas, size, pxPerArcmin);
  }

  void _paintCardinalLabel(Canvas canvas, Offset pos, String label) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: Fonts.mono,
          fontFamilyFallback: Fonts.sansFallback,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: palette.muted,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  void _paintMonoText(
    Canvas canvas,
    Offset pos,
    String text, {
    required Color color,
    required double fontSize,
    bool centered = false,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: Fonts.mono,
          fontFamilyFallback: Fonts.sansFallback,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: color,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final Offset drawAt = centered
        ? pos - Offset(tp.width / 2, tp.height / 2)
        : pos;
    tp.paint(canvas, drawAt);
  }

  void _paintChartLabel(
    Canvas canvas,
    Size size,
    Offset anchorPos,
    String text,
    Color color, {
    required double offsetY,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: Fonts.sans,
          fontFamilyFallback: Fonts.sansFallback,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: size.width * 0.48);

    double x = anchorPos.dx - tp.width / 2;
    double y = offsetY < 0
        ? anchorPos.dy + offsetY - tp.height
        : anchorPos.dy + offsetY;

    // Keep label inside chart bounds.
    x = x.clamp(8.0, math.max(8.0, size.width - tp.width - 8.0));
    y = y.clamp(22.0, math.max(22.0, size.height - tp.height - 26.0));
    tp.paint(canvas, Offset(x, y));
  }

  void _paintScaleBar(Canvas canvas, Size size, double pxPerArcmin) {
    final double targetBarPx = size.width * 0.24;
    final double rawArcmin = targetBarPx / pxPerArcmin;
    final double barArcmin = _niceScaleArcmin(rawArcmin);
    final double barPx = barArcmin * pxPerArcmin;
    if (barPx < 20 || barPx > size.width * 0.55) {
      return;
    }

    const double left = 12;
    final double y = size.height - 14;
    final Paint barPaint = Paint()
      ..color = palette.muted
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(left, y), Offset(left + barPx, y), barPaint);
    canvas.drawLine(Offset(left, y - 4), Offset(left, y + 4), barPaint);
    canvas.drawLine(
      Offset(left + barPx, y - 4),
      Offset(left + barPx, y + 4),
      barPaint,
    );

    final String label = barArcmin >= 60
        ? '${(barArcmin / 60).toStringAsFixed(barArcmin % 60 == 0 ? 0 : 1)}°'
        : '${barArcmin.toStringAsFixed(0)}′';
    _paintMonoText(
      canvas,
      Offset(left, y - 18),
      label,
      color: palette.muted,
      fontSize: 11,
    );
  }

  double _niceScaleArcmin(double raw) {
    const List<double> steps = <double>[
      15,
      30,
      60,
      120,
      180,
      300,
      600,
      900,
      1200,
    ];
    for (final double step in steps) {
      if (raw <= step) {
        return step;
      }
    }
    return 1200;
  }

  @override
  bool shouldRepaint(covariant _StarHopChartPainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.route != route ||
      oldDelegate.locale != locale ||
      oldDelegate.northLabel != northLabel ||
      oldDelegate.eastLabel != eastLabel ||
      oldDelegate.showFinderCircles != showFinderCircles ||
      oldDelegate.selectedLegIndex != selectedLegIndex;
}
