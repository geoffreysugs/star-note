import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Four top-level observing modules of Star Note v1.0.
enum AppSection { tonight, solar, spectrum, tutorials }

/// Minimal 1.5px-stroke geometric instrument glyphs for the four top-level
/// sections. Hand-drawn with [CustomPainter] rather than Unicode/emoji glyphs
/// so line weight stays uniform across Windows and Android and red-light mode
/// never leaks non-red pixels from system colour fonts.
class SectionGlyph extends StatelessWidget {
  const SectionGlyph({
    required this.section,
    required this.color,
    this.size = 18,
    super.key,
  });

  final AppSection section;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _SectionGlyphPainter(section: section, color: color),
    ),
  );
}

class _SectionGlyphPainter extends CustomPainter {
  const _SectionGlyphPainter({required this.section, required this.color});

  final AppSection section;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);

    switch (section) {
      case AppSection.tonight:
        // Crescent moon (classical observatory symbol, closed hairline stroke).
        final double r = math.min(w, h) * 0.40;
        final Offset topTip = Offset(
          center.dx + r * 0.18,
          center.dy - r * 0.94,
        );
        final Offset botTip = Offset(
          center.dx + r * 0.66,
          center.dy + r * 0.72,
        );
        final Path crescent = Path()
          ..moveTo(topTip.dx, topTip.dy)
          ..arcToPoint(
            botTip,
            radius: Radius.circular(r),
            largeArc: true,
            clockwise: false,
          )
          ..arcToPoint(topTip, radius: Radius.circular(r * 0.86))
          ..close();
        canvas.drawPath(crescent, stroke);

      case AppSection.solar:
        // Classical solar symbol ☉: outer circle with solid centre dot.
        final double r = math.min(w, h) * 0.38;
        canvas.drawCircle(center, r, stroke);
        canvas.drawCircle(center, 1.8, fill);

      case AppSection.spectrum:
        // Slit spectrograph band with three Fraunhofer absorption/emission lines.
        final Rect band = Rect.fromLTWH(w * 0.12, h * 0.26, w * 0.76, h * 0.48);
        canvas.drawRRect(
          RRect.fromRectAndRadius(band, const Radius.circular(1.5)),
          stroke,
        );
        final double yTop = band.top + 1;
        final double yBot = band.bottom - 1;
        canvas.drawLine(
          Offset(band.left + band.width * 0.28, yTop),
          Offset(band.left + band.width * 0.28, yBot),
          stroke,
        );
        canvas.drawLine(
          Offset(band.left + band.width * 0.54, yTop),
          Offset(band.left + band.width * 0.54, yBot),
          stroke,
        );
        canvas.drawLine(
          Offset(band.left + band.width * 0.78, yTop),
          Offset(band.left + band.width * 0.78, yBot),
          stroke,
        );

      case AppSection.tutorials:
        // Open observing notebook: two ruled leaves meeting at the spine.
        final double left = w * 0.12;
        final double right = w * 0.88;
        final double top = h * 0.20;
        final double bottom = h * 0.80;
        final double mid = w * 0.50;
        final Path book = Path()
          ..moveTo(mid, top + 1.5)
          ..lineTo(left, top)
          ..lineTo(left, bottom)
          ..lineTo(mid, bottom - 1.5)
          ..lineTo(right, bottom)
          ..lineTo(right, top)
          ..lineTo(mid, top + 1.5)
          ..lineTo(mid, bottom - 1.5);
        canvas.drawPath(book, stroke);
    }
  }

  @override
  bool shouldRepaint(_SectionGlyphPainter oldDelegate) =>
      oldDelegate.section != section || oldDelegate.color != color;
}
