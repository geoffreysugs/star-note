import 'package:material_ui/material_ui.dart';

import '../../core/astro/time_span.dart';
import '../../core/solar/solar_day.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'solar_format.dart';

/// Real-data 24-hour daytime solar altitude chart with 20° seeing threshold,
/// highlighted optimal spans, solar noon culmination marker, and optional live
/// "now" hairline.
class SolarAltitudeChart extends StatelessWidget {
  const SolarAltitudeChart({
    required this.window,
    required this.timeZoneId,
    super.key,
    this.now,
    this.height = 148,
  });

  final SolarDayWindow window;
  final String timeZoneId;
  final DateTime? now;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextStyle monoMuted = sn.figures(size: 11, muted: true);
    final TextStyle monoAccent = sn.figures(size: 11).copyWith(color: p.accent);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SolarAltitudePainter(
          window: window,
          timeZoneId: timeZoneId,
          now: now,
          palette: p,
          monoMuted: monoMuted,
          monoAccent: monoAccent,
          thresholdLabel: l10n.solarChartThresholdLabel,
        ),
      ),
    );
  }
}

class _SolarAltitudePainter extends CustomPainter {
  _SolarAltitudePainter({
    required this.window,
    required this.timeZoneId,
    required this.now,
    required this.palette,
    required this.monoMuted,
    required this.monoAccent,
    required this.thresholdLabel,
  });

  final SolarDayWindow window;
  final String timeZoneId;
  final DateTime? now;
  final Palette palette;
  final TextStyle monoMuted;
  final TextStyle monoAccent;
  final String thresholdLabel;

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 32;
    const double rightPad = 8;
    const double topPad = 14;
    const double bottomPad = 22;

    final Rect plot = Rect.fromLTRB(
      leftPad,
      topPad,
      size.width - rightPad,
      size.height - bottomPad,
    );
    if (plot.width <= 10 || plot.height <= 10) {
      return;
    }

    final int totalMicros = window.end.difference(window.start).inMicroseconds;
    if (totalMicros <= 0) {
      return;
    }

    double xForTime(DateTime t) {
      final double frac =
          (t.toUtc().difference(window.start).inMicroseconds / totalMicros)
              .clamp(0.0, 1.0);
      return plot.left + frac * plot.width;
    }

    double yForAlt(double altDeg) {
      final double clamped = altDeg.clamp(0.0, 90.0);
      return plot.bottom - (clamped / 90.0) * plot.height;
    }

    // Plot background subtle frame.
    final Paint bgPaint = Paint()..color = palette.background;
    canvas.drawRect(plot, bgPaint);

    // Shaded optimal (>20°) vertical spans.
    if (window.optimalSpans.isNotEmpty) {
      final Paint bandPaint = Paint()
        ..color = palette.accent.withValues(alpha: 0.12);
      for (final TimeSpan span in window.optimalSpans) {
        final double x0 = xForTime(span.start);
        final double x1 = xForTime(span.end);
        if (x1 > x0) {
          canvas.drawRect(
            Rect.fromLTRB(x0, plot.top, x1, plot.bottom),
            bandPaint,
          );
        }
      }
    }

    // Horizontal reference grid: 0°, 45°, 90°.
    final Paint gridPaint = Paint()
      ..color = palette.rule
      ..strokeWidth = 0.75;
    for (final double alt in const <double>[0, 45, 90]) {
      final double y = yForAlt(alt);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
    }

    // Vertical 6-hour gridlines (00, 06, 12, 18, 24).
    for (int i = 0; i <= 4; i++) {
      final double x = plot.left + (i / 4) * plot.width;
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
    }

    // Dashed 20° optimal threshold line.
    final double thresholdAlt = window.optimalAltitudeThresholdDeg;
    final double yThresh = yForAlt(thresholdAlt);
    final Paint threshPaint = Paint()
      ..color = palette.accent.withValues(alpha: 0.65)
      ..strokeWidth = 1.0;
    const double dashW = 4;
    const double gapW = 4;
    double dx = plot.left;
    while (dx < plot.right) {
      final double endX = (dx + dashW).clamp(plot.left, plot.right);
      canvas.drawLine(Offset(dx, yThresh), Offset(endX, yThresh), threshPaint);
      dx += dashW + gapW;
    }

    // Threshold caption inside top-left of 20° line.
    _paintText(
      canvas,
      thresholdLabel,
      monoAccent,
      Offset(plot.left + 4, (yThresh - 14).clamp(plot.top + 2, plot.bottom)),
    );

    // Draw altitude curve segmented by above/below threshold.
    final List<SolarAltitudeSample> samples = window.samples;
    if (samples.length >= 2) {
      final Paint normalCurve = Paint()
        ..color = palette.text
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final Paint optimalCurve = Paint()
        ..color = palette.accent
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < samples.length - 1; i++) {
        final SolarAltitudeSample a = samples[i];
        final SolarAltitudeSample b = samples[i + 1];
        if (a.altitudeDeg <= 0 && b.altitudeDeg <= 0) {
          continue;
        }
        double xA = xForTime(a.time);
        double altA = a.altitudeDeg;
        double xB = xForTime(b.time);
        double altB = b.altitudeDeg;

        // Clip segment at horizon 0°.
        if (altA < 0 && altB > 0) {
          final double t = (0 - altA) / (altB - altA);
          xA = xA + (xB - xA) * t;
          altA = 0;
        } else if (altA > 0 && altB < 0) {
          final double t = (0 - altA) / (altB - altA);
          xB = xA + (xB - xA) * t;
          altB = 0;
        }

        // Split segment at thresholdAlt if it crosses 20°.
        if ((altA < thresholdAlt && altB >= thresholdAlt) ||
            (altA >= thresholdAlt && altB < thresholdAlt)) {
          final double t = (thresholdAlt - altA) / (altB - altA);
          final double xMid = xA + (xB - xA) * t;
          canvas.drawLine(
            Offset(xA, yForAlt(altA)),
            Offset(xMid, yThresh),
            altA >= thresholdAlt ? optimalCurve : normalCurve,
          );
          canvas.drawLine(
            Offset(xMid, yThresh),
            Offset(xB, yForAlt(altB)),
            altB >= thresholdAlt ? optimalCurve : normalCurve,
          );
        } else {
          final bool above = altA >= thresholdAlt && altB >= thresholdAlt;
          canvas.drawLine(
            Offset(xA, yForAlt(altA)),
            Offset(xB, yForAlt(altB)),
            above ? optimalCurve : normalCurve,
          );
        }
      }
    }

    // Solar noon marker when the Sun rises above 0°.
    if (window.maxAltitudeDeg > 0) {
      final double xNoon = xForTime(window.solarNoon.time);
      final double yNoon = yForAlt(window.maxAltitudeDeg);
      final Color noonColor = window.maxAltitudeDeg >= thresholdAlt
          ? palette.accent
          : palette.text;
      final Paint noonLine = Paint()
        ..color = noonColor.withValues(alpha: 0.45)
        ..strokeWidth = 0.75;
      canvas.drawLine(
        Offset(xNoon, yNoon),
        Offset(xNoon, plot.bottom),
        noonLine,
      );
      canvas.drawCircle(Offset(xNoon, yNoon), 3.0, Paint()..color = noonColor);

      final String peakText = SolarFormat.altitude(window.maxAltitudeDeg);
      final TextPainter tp = _layoutText(peakText, monoAccent);
      final double labelX = (xNoon - tp.width / 2).clamp(
        plot.left + 2,
        plot.right - tp.width - 2,
      );
      final double labelY = (yNoon - tp.height - 4).clamp(
        2.0,
        plot.bottom - tp.height,
      );
      tp.paint(canvas, Offset(labelX, labelY));
    }

    // Live "now" hairline if inside the 24h day window.
    if (now != null) {
      final DateTime nowUtc = now!.toUtc();
      if (!nowUtc.isBefore(window.start) && !nowUtc.isAfter(window.end)) {
        final double xNow = xForTime(nowUtc);
        final Paint nowPaint = Paint()
          ..color = palette.signal
          ..strokeWidth = 1.0;
        canvas.drawLine(
          Offset(xNow, plot.top),
          Offset(xNow, plot.bottom),
          nowPaint,
        );
      }
    }

    // Y-axis labels (90°, 20°, 0°).
    for (final double alt in <double>[90, thresholdAlt, 0]) {
      final String label = '${alt.round()}°';
      final TextPainter tp = _layoutText(label, monoMuted);
      final double y = yForAlt(alt) - tp.height / 2;
      tp.paint(canvas, Offset(plot.left - tp.width - 5, y));
    }

    // X-axis local clock labels (00, 06, 12, 18, 24).
    const List<String> hourLabels = <String>['00', '06', '12', '18', '24'];
    for (int i = 0; i < hourLabels.length; i++) {
      final double x = plot.left + (i / 4) * plot.width;
      final TextPainter tp = _layoutText(hourLabels[i], monoMuted);
      final double dxLabel = (x - tp.width / 2).clamp(
        plot.left,
        plot.right - tp.width,
      );
      tp.paint(canvas, Offset(dxLabel, plot.bottom + 5));
    }
  }

  TextPainter _layoutText(String text, TextStyle style) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return tp;
  }

  void _paintText(Canvas canvas, String text, TextStyle style, Offset offset) {
    _layoutText(text, style).paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _SolarAltitudePainter oldDelegate) =>
      oldDelegate.window != window ||
      oldDelegate.timeZoneId != timeZoneId ||
      oldDelegate.now != now ||
      oldDelegate.palette != palette ||
      oldDelegate.thresholdLabel != thresholdLabel;
}
