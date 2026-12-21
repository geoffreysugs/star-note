import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/imaging/imaging.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/type_scale.dart';

/// Custom-painted observatory finding chart showing catalog stars, optional
/// target extent, N/E orientation ticks, and a rotatable camera rectangle or
/// eyepiece circular field stop.
class FovCanvas extends StatelessWidget {
  const FovCanvas({
    required this.mode,
    required this.displayRadiusArcmin,
    required this.projectedStars,
    required this.rotationDeg,
    required this.semanticsLabel,
    required this.northLabel,
    required this.eastLabel,
    super.key,
    this.cameraFov,
    this.eyepieceFov,
    this.targetShape,
    this.onRotationDeltaDeg,
  });

  final FovMode mode;
  final double displayRadiusArcmin;
  final List<ProjectedFovStar> projectedStars;
  final double rotationDeg;
  final FieldOfView? cameraFov;
  final EyepieceFov? eyepieceFov;
  final FovTargetShape? targetShape;
  final String semanticsLabel;
  final String northLabel;
  final String eastLabel;

  /// Optional drag callback delivering horizontal rotation delta in degrees.
  final ValueChanged<double>? onRotationDeltaDeg;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette palette = sn.palette;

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
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: onRotationDeltaDeg == null
                  ? null
                  : (DragUpdateDetails details) {
                      onRotationDeltaDeg!(details.delta.dx * 0.5);
                    },
              child: CustomPaint(
                key: const ValueKey<String>('fov-simulator-canvas'),
                painter: _FovChartPainter(
                  palette: palette,
                  mode: mode,
                  displayRadiusArcmin: displayRadiusArcmin,
                  projectedStars: projectedStars,
                  rotationDeg: rotationDeg,
                  cameraFov: cameraFov,
                  eyepieceFov: eyepieceFov,
                  targetShape: targetShape,
                  northLabel: northLabel,
                  eastLabel: eastLabel,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FovChartPainter extends CustomPainter {
  _FovChartPainter({
    required this.palette,
    required this.mode,
    required this.displayRadiusArcmin,
    required this.projectedStars,
    required this.rotationDeg,
    required this.cameraFov,
    required this.eyepieceFov,
    required this.targetShape,
    required this.northLabel,
    required this.eastLabel,
  });

  final Palette palette;
  final FovMode mode;
  final double displayRadiusArcmin;
  final List<ProjectedFovStar> projectedStars;
  final double rotationDeg;
  final FieldOfView? cameraFov;
  final EyepieceFov? eyepieceFov;
  final FovTargetShape? targetShape;
  final String northLabel;
  final String eastLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double chartRadiusPx = math.min(size.width, size.height) / 2;
    final double pxPerArcmin = chartRadiusPx / displayRadiusArcmin;

    // Background strictly uses palette.surface (pure black in red light).
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.surface);

    // Subtle concentric angular grid rings (50% and 100% of display radius).
    final Paint gridPaint = Paint()
      ..color = palette.rule
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75;
    canvas.drawCircle(center, chartRadiusPx * 0.5, gridPaint);
    canvas.drawCircle(center, chartRadiusPx * 0.96, gridPaint);

    // Subtle center crosshair ticks.
    canvas.drawLine(
      Offset(center.dx - 10, center.dy),
      Offset(center.dx + 10, center.dy),
      gridPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 10),
      Offset(center.dx, center.dy + 10),
      gridPaint,
    );

    // Cardinal direction indicators (N and E) rotated with sky plane.
    _paintCardinalTick(canvas, center, chartRadiusPx - 14, 0, northLabel);
    _paintCardinalTick(canvas, center, chartRadiusPx - 14, -90, eastLabel);

    // Plot catalog stars (faintest first).
    final Paint brightStarPaint = Paint()..color = palette.text;
    final Paint faintStarPaint = Paint()..color = palette.muted;
    for (final ProjectedFovStar entry in projectedStars) {
      final double dx = entry.point.xArcmin * pxPerArcmin;
      final double dy = -entry.point.yArcmin * pxPerArcmin;
      final Offset pos = Offset(center.dx + dx, center.dy + dy);
      if (pos.dx < -8 ||
          pos.dx > size.width + 8 ||
          pos.dy < -8 ||
          pos.dy > size.height + 8) {
        continue;
      }
      final double mag = entry.star.mag;
      final double radius = (4.6 - mag * 0.52).clamp(0.9, 4.4);
      canvas.drawCircle(
        pos,
        radius,
        mag <= 4.2 ? brightStarPaint : faintStarPaint,
      );
    }

    // Optional target angular extent (ellipse when PA is known, circle of
    // major-axis diameter when PA is unknown) rotated with sky.
    final FovTargetShape? target = targetShape;
    if (target != null && target.majorArcmin > 0) {
      final double majorPx = math.max(2.0, target.majorArcmin * pxPerArcmin);
      final Paint targetPaint = Paint()
        ..color = palette.accent.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;
      final double? pa = target.positionAngleDeg;
      if (pa == null) {
        canvas.drawCircle(center, majorPx / 2, targetPaint);
      } else {
        final double minorPx = math.max(2.0, target.minorArcmin * pxPerArcmin);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        // PA is East of North; on chart East is left (-X), so
        // counter-clockwise from North corresponds to negative canvas rotation
        // relative to +rotation.
        final double angleRad = -(pa + rotationDeg) * math.pi / 180;
        canvas.rotate(angleRad);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: minorPx, height: majorPx),
          targetPaint,
        );
        canvas.restore();
      }
    }

    // Active framing overlay (camera rectangle or eyepiece field stop).
    final Paint framePaint = Paint()
      ..color = palette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    if (mode == FovMode.camera && cameraFov != null) {
      final double wPx = cameraFov!.widthArcmin * pxPerArcmin;
      final double hPx = cameraFov!.heightArcmin * pxPerArcmin;
      final Rect rect = Rect.fromCenter(
        center: center,
        width: wPx,
        height: hPx,
      );
      canvas.drawRect(rect, framePaint);

      // Corner brass tick marks for an observatory-plate feel.
      final double tick = math.min(12.0, math.min(wPx, hPx) * 0.22);
      final Paint tickPaint = Paint()
        ..color = palette.accent
        ..strokeWidth = 2.2;
      // Top-left
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(tick, 0), tickPaint);
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(0, tick), tickPaint);
      // Top-right
      canvas.drawLine(
        rect.topRight,
        rect.topRight + Offset(-tick, 0),
        tickPaint,
      );
      canvas.drawLine(
        rect.topRight,
        rect.topRight + Offset(0, tick),
        tickPaint,
      );
      // Bottom-left
      canvas.drawLine(
        rect.bottomLeft,
        rect.bottomLeft + Offset(tick, 0),
        tickPaint,
      );
      canvas.drawLine(
        rect.bottomLeft,
        rect.bottomLeft + Offset(0, -tick),
        tickPaint,
      );
      // Bottom-right
      canvas.drawLine(
        rect.bottomRight,
        rect.bottomRight + Offset(-tick, 0),
        tickPaint,
      );
      canvas.drawLine(
        rect.bottomRight,
        rect.bottomRight + Offset(0, -tick),
        tickPaint,
      );
    } else if (mode == FovMode.eyepiece && eyepieceFov != null) {
      final double fieldRadiusPx =
          (eyepieceFov!.trueFovArcmin / 2) * pxPerArcmin;
      canvas.drawCircle(center, fieldRadiusPx, framePaint);
      // Subtle inner tick marks at N/E/S/W of field stop.
      for (int i = 0; i < 4; i++) {
        final double a = i * math.pi / 2;
        final Offset outer = Offset(
          center.dx + math.cos(a) * fieldRadiusPx,
          center.dy + math.sin(a) * fieldRadiusPx,
        );
        final Offset inner = Offset(
          center.dx + math.cos(a) * (fieldRadiusPx - 6),
          center.dy + math.sin(a) * (fieldRadiusPx - 6),
        );
        canvas.drawLine(outer, inner, framePaint);
      }
    }

    // Bottom-left angular scale bar.
    _paintScaleBar(canvas, size, pxPerArcmin);
  }

  void _paintCardinalTick(
    Canvas canvas,
    Offset center,
    double radiusPx,
    double baseAngleDegFromNorth,
    String label,
  ) {
    // baseAngleDegFromNorth: 0 = North (+Y), -90 = East (-X).
    final double totalDeg = baseAngleDegFromNorth - rotationDeg;
    final double rad = totalDeg * math.pi / 180;
    final Offset pos = Offset(
      center.dx + math.sin(rad) * radiusPx,
      center.dy - math.cos(rad) * radiusPx,
    );
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: Fonts.mono,
          fontFamilyFallback: Fonts.sansFallback,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: palette.muted,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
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
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: Fonts.mono,
          fontSize: 11,
          color: palette.muted,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(left, y - tp.height - 5));
  }

  double _niceScaleArcmin(double raw) {
    const List<double> steps = <double>[
      5,
      10,
      15,
      20,
      30,
      60,
      120,
      180,
      300,
      600,
    ];
    for (final double step in steps) {
      if (raw <= step) {
        return step;
      }
    }
    return 600;
  }

  @override
  bool shouldRepaint(covariant _FovChartPainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.mode != mode ||
      oldDelegate.displayRadiusArcmin != displayRadiusArcmin ||
      oldDelegate.rotationDeg != rotationDeg ||
      oldDelegate.cameraFov != cameraFov ||
      oldDelegate.eyepieceFov != eyepieceFov ||
      oldDelegate.targetShape != targetShape ||
      oldDelegate.projectedStars != projectedStars ||
      oldDelegate.northLabel != northLabel ||
      oldDelegate.eastLabel != eastLabel;
}
