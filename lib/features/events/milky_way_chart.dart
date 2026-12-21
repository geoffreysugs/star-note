import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/geo/time_zone_rules.dart';
import '../../core/plan/milky_way.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';

/// Custom-painted altitude chart for the galactic core across one night.
///
/// Uses only [Palette] tokens so red-light mode produces strictly zero green
/// or blue channel pixels.
class MilkyWayAltitudeChart extends StatelessWidget {
  const MilkyWayAltitudeChart({
    super.key,
    required this.plan,
    required this.zoneId,
    required this.semanticsLabel,
    required this.coreLegend,
    required this.thresholdLegend,
    this.height = 176,
  });

  final MilkyWayNightPlan plan;
  final String zoneId;
  final String semanticsLabel;
  final String coreLegend;
  final String thresholdLegend;
  final double height;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      label: semanticsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.surface,
                border: Border.all(color: p.rule, width: 1),
                borderRadius: BorderRadius.circular(2),
              ),
              child: CustomPaint(
                painter: _MilkyWayAltitudePainter(
                  plan: plan,
                  zoneId: zoneId,
                  palette: p,
                  labelStyle: (text.labelSmall ?? const TextStyle(fontSize: 12))
                      .copyWith(
                        color: p.muted,
                        fontFamily: 'IBMPlexMono',
                        fontSize: 11,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                ),
                size: Size.infinite,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: <Widget>[
              _LegendItem(
                color: p.accent,
                label: coreLegend,
                dashed: false,
                textColor: p.muted,
              ),
              _LegendItem(
                color: p.muted,
                label: thresholdLegend,
                dashed: true,
                textColor: p.muted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.dashed,
    required this.textColor,
  });

  final Color color;
  final String label;
  final bool dashed;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 18,
          height: 2,
          child: CustomPaint(
            painter: _SwatchLinePainter(color: color, dashed: dashed),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: textColor),
        ),
      ],
    );
  }
}

class _SwatchLinePainter extends CustomPainter {
  const _SwatchLinePainter({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final double y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    canvas.drawLine(Offset(0, y), Offset(5, y), paint);
    canvas.drawLine(Offset(8, y), Offset(13, y), paint);
    canvas.drawLine(Offset(16, y), Offset(size.width, y), paint);
  }

  @override
  bool shouldRepaint(covariant _SwatchLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.dashed != dashed;
}

class _MilkyWayAltitudePainter extends CustomPainter {
  const _MilkyWayAltitudePainter({
    required this.plan,
    required this.zoneId,
    required this.palette,
    required this.labelStyle,
  });

  final MilkyWayNightPlan plan;
  final String zoneId;
  final Palette palette;
  final TextStyle labelStyle;

  static const double _leftPad = 34;
  static const double _rightPad = 10;
  static const double _topPad = 12;
  static const double _bottomPad = 24;

  static const double _minAlt = -15;
  static const double _maxAlt = 90;

  @override
  void paint(Canvas canvas, Size size) {
    if (plan.samples.length < 2) {
      return;
    }
    final Rect plot = Rect.fromLTWH(
      _leftPad,
      _topPad,
      math.max(10, size.width - _leftPad - _rightPad),
      math.max(10, size.height - _topPad - _bottomPad),
    );

    final DateTime start = plan.night.start;
    final int totalMs = plan.night.end.difference(start).inMilliseconds;
    if (totalMs <= 0) {
      return;
    }

    double xOf(DateTime t) {
      final double f =
          t.difference(start).inMilliseconds.toDouble() / totalMs.toDouble();
      return plot.left + f.clamp(0.0, 1.0) * plot.width;
    }

    double yOf(double altDeg) {
      final double clamped = altDeg.clamp(_minAlt, _maxAlt);
      final double f = (clamped - _minAlt) / (_maxAlt - _minAlt);
      return plot.bottom - f * plot.height;
    }

    // Dark-sky band shading.
    final ({DateTime from, DateTime to})? darkest = plan.night.darkestPeriod;
    if (darkest != null) {
      final double x0 = xOf(darkest.from);
      final double x1 = xOf(darkest.to);
      canvas.drawRect(
        Rect.fromLTRB(x0, plot.top, x1, plot.bottom),
        Paint()..color = palette.background.withValues(alpha: 0.55),
      );
    }

    // Highlight best dark-sky core window.
    final MilkyWayCoreWindow? coreWin = plan.coreDarkWindow;
    if (coreWin != null) {
      final double x0 = xOf(coreWin.fromUtc);
      final double x1 = xOf(coreWin.toUtc);
      canvas.drawRect(
        Rect.fromLTRB(x0, plot.top, x1, plot.bottom),
        Paint()..color = palette.accent.withValues(alpha: 0.12),
      );
    }

    // Horizontal grid lines and altitude labels.
    final Paint gridPaint = Paint()
      ..color = palette.rule
      ..strokeWidth = 0.7;
    for (final double deg in const <double>[0, 30, 60, 90]) {
      final double y = yOf(deg);
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        deg == 0
            ? (Paint()
                ..color = palette.muted
                ..strokeWidth = 0.9)
            : gridPaint,
      );
      _drawLabel(
        canvas,
        '${deg.toInt()}°',
        Offset(plot.left - 4, y - 6),
        alignRight: true,
      );
    }

    // 10° usable threshold dashed line.
    final double y10 = yOf(MilkyWayGuide.defaultCoreMinAltDeg);
    final Paint thresholdPaint = Paint()
      ..color = palette.muted.withValues(alpha: 0.65)
      ..strokeWidth = 1.0;
    for (double x = plot.left; x < plot.right; x += 8) {
      canvas.drawLine(
        Offset(x, y10),
        Offset(math.min(x + 4, plot.right), y10),
        thresholdPaint,
      );
    }

    // Time ticks every 6 hours.
    for (int h = 0; h <= 24; h += 6) {
      final DateTime t = start.add(Duration(hours: h));
      final double x = xOf(t);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
      final String hh = _formatHour(t, zoneId);
      _drawLabel(
        canvas,
        hh,
        Offset(x, plot.bottom + 6),
        alignCenter: h > 0 && h < 24,
        alignRight: h == 24,
      );
    }

    // Draw altitude curve segment by segment so dark-sky visible parts stand
    // out in the accent color and other segments stay muted.
    final Paint mutedLine = Paint()
      ..color = palette.muted.withValues(alpha: 0.55)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final Paint accentLine = Paint()
      ..color = palette.accent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (int i = 1; i < plan.samples.length; i++) {
      final MilkyWaySample a = plan.samples[i - 1];
      final MilkyWaySample b = plan.samples[i];
      final Offset p0 = Offset(xOf(a.timeUtc), yOf(a.coreAltDeg));
      final Offset p1 = Offset(xOf(b.timeUtc), yOf(b.coreAltDeg));
      final bool highlighted = a.isCoreVisible || b.isCoreVisible;
      canvas.drawLine(p0, p1, highlighted ? accentLine : mutedLine);
    }

    // Peak marker during dark-sky core window (or overall transit if visible).
    if (coreWin != null) {
      final Offset peak = Offset(
        xOf(coreWin.peakTimeUtc),
        yOf(coreWin.peakAltDeg),
      );
      canvas.drawCircle(peak, 3.5, Paint()..color = palette.accent);
      canvas.drawCircle(
        peak,
        5.5,
        Paint()
          ..color = palette.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    } else if (plan.coreTransitUtc != null &&
        plan.coreTransitAltDeg != null &&
        plan.coreTransitAltDeg! >= 0) {
      final Offset peak = Offset(
        xOf(plan.coreTransitUtc!),
        yOf(plan.coreTransitAltDeg!),
      );
      canvas.drawCircle(peak, 3.0, Paint()..color = palette.muted);
    }
  }

  String _formatHour(DateTime utc, String zoneId) {
    final DateTime u = utc.toUtc();
    final DateTime local = u.add(TimeZoneRules.offsetAt(zoneId, u));
    final String h = local.hour.toString().padLeft(2, '0');
    final String m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset offset, {
    bool alignRight = false,
    bool alignCenter = false,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    double dx = offset.dx;
    if (alignRight) {
      dx -= tp.width;
    } else if (alignCenter) {
      dx -= tp.width / 2;
    }
    tp.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _MilkyWayAltitudePainter oldDelegate) =>
      oldDelegate.plan != plan ||
      oldDelegate.palette != palette ||
      oldDelegate.zoneId != zoneId;
}
