import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/sensors/orientation_sensor.dart';
import '../../ui/theme/palette.dart';

/// Precision observatory reticle drawn with hairlines and a single directional
/// arrow guiding the observer toward a sky target.
class SkyPointerReticle extends StatelessWidget {
  const SkyPointerReticle({
    required this.guidance,
    required this.palette,
    required this.semanticLabel,
    super.key,
    this.size = 240,
  });

  final SkyPointerGuidance? guidance;
  final Palette palette;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _SkyPointerReticlePainter(
            guidance: guidance,
            palette: palette,
          ),
        ),
      ),
    );
  }
}

class _SkyPointerReticlePainter extends CustomPainter {
  _SkyPointerReticlePainter({required this.guidance, required this.palette});

  final SkyPointerGuidance? guidance;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 12;
    if (radius <= 12) return;

    final SkyPointerGuidance? g = guidance;
    final bool onTarget = g?.isOnTarget ?? false;
    final Color activeColor = onTarget ? palette.good : palette.accent;

    // Outer hairline ring.
    final Paint ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = palette.rule;
    canvas.drawCircle(center, radius, ringPaint);

    // Mid reference ring (30° field marker).
    canvas.drawCircle(
      center,
      radius * 0.56,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = palette.rule.withValues(alpha: 0.7),
    );

    // Inner lock-on ring (5° tolerance zone).
    canvas.drawCircle(
      center,
      radius * 0.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = onTarget ? 1.5 : 1.0
        ..color = onTarget
            ? palette.good
            : palette.muted.withValues(alpha: 0.7),
    );

    // Degree tick marks every 15°, longer every 90°.
    final Paint tickPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = palette.muted.withValues(alpha: 0.65);
    for (int deg = 0; deg < 360; deg += 15) {
      final double rad = deg * math.pi / 180.0;
      final bool major = deg % 90 == 0;
      final double inner = radius - (major ? 10 : 5);
      final Offset p0 = Offset(
        center.dx + math.sin(rad) * inner,
        center.dy - math.cos(rad) * inner,
      );
      final Offset p1 = Offset(
        center.dx + math.sin(rad) * radius,
        center.dy - math.cos(rad) * radius,
      );
      canvas.drawLine(p0, p1, tickPaint);
    }

    // Fine center crosshair with an open central gap.
    final Paint crossPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = onTarget ? 1.5 : 1.0
      ..color = onTarget ? palette.good : palette.text.withValues(alpha: 0.75);
    const double gap = 6.0;
    final double arm = radius * 0.3;
    canvas.drawLine(
      Offset(center.dx - arm, center.dy),
      Offset(center.dx - gap, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx + gap, center.dy),
      Offset(center.dx + arm, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - arm),
      Offset(center.dx, center.dy - gap),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy + gap),
      Offset(center.dx, center.dy + arm),
      crossPaint,
    );

    // Center dot.
    canvas.drawCircle(
      center,
      onTarget ? 3.5 : 2.0,
      Paint()
        ..style = PaintingStyle.fill
        ..color = activeColor,
    );

    if (g == null) {
      return;
    }

    // When within 30° of the target, plot a small target indicator inside the
    // reticle proportional to angular separation so fine alignment feels calm.
    if (g.separationDeg <= 30.0) {
      final double normDist = (g.separationDeg / 30.0).clamp(0.0, 1.0);
      final double markerDist = normDist * (radius * 0.78);
      final Offset marker = Offset(
        center.dx + math.sin(g.screenArrowAngleRad) * markerDist,
        center.dy - math.cos(g.screenArrowAngleRad) * markerDist,
      );
      canvas.drawCircle(
        marker,
        5.0,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = activeColor,
      );
    }

    // Outer directional arrow pointing toward the target on the screen plane.
    if (!onTarget) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(g.screenArrowAngleRad);

      final double tipY = -radius + 2;
      final double baseY = -radius + 28;
      final Path arrow = Path()
        ..moveTo(0, tipY)
        ..lineTo(10, baseY)
        ..lineTo(0, baseY - 6)
        ..lineTo(-10, baseY)
        ..close();

      if (g.isBehindObserver) {
        // Hollow chevron signals "turn around".
        canvas.drawPath(
          arrow,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.75
            ..color = palette.signal,
        );
      } else {
        canvas.drawPath(
          arrow,
          Paint()
            ..style = PaintingStyle.fill
            ..color = palette.accent,
        );
      }

      // Subtle connecting radial tick from outer edge toward the arrow base.
      canvas.drawLine(
        Offset(0, baseY + 2),
        Offset(0, -radius * 0.62),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = (g.isBehindObserver ? palette.signal : palette.accent)
              .withValues(alpha: 0.45),
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SkyPointerReticlePainter oldDelegate) {
    final SkyPointerGuidance? prev = oldDelegate.guidance;
    final SkyPointerGuidance? curr = guidance;
    if (oldDelegate.palette != palette) return true;
    if (prev == null && curr == null) return false;
    if (prev == null || curr == null) return true;
    return (prev.separationDeg - curr.separationDeg).abs() > 0.05 ||
        (prev.screenArrowAngleRad - curr.screenArrowAngleRad).abs() > 0.005 ||
        prev.isOnTarget != curr.isOnTarget ||
        prev.isBehindObserver != curr.isBehindObserver;
  }
}
