import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/ui/timeline/timeline.dart';

void main() {
  group('SparklineGeometry', () {
    test('handles empty, single-point, and all-below-horizon inputs', () {
      final SparklineGeometry empty = SparklineGeometry(
        altitudesDeg: const <double>[],
      );
      expect(empty.risesAboveHorizon, isFalse);
      expect(empty.maxAltitudeDeg, isNull);
      expect(empty.peakPoint, isNull);
      expect(empty.aboveHorizonContours(), isEmpty);

      final SparklineGeometry oneUp = SparklineGeometry(
        altitudesDeg: const <double>[45],
      );
      expect(oneUp.risesAboveHorizon, isTrue);
      expect(oneUp.peakPoint, const Offset(0.5, 0.5));
      expect(oneUp.aboveHorizonContours(), isEmpty);

      final SparklineGeometry below = SparklineGeometry(
        altitudesDeg: const <double>[-35, -10, 0, -4],
      );
      expect(below.risesAboveHorizon, isFalse);
      expect(below.peakPoint, isNull);
      expect(below.aboveHorizonContours(), isEmpty);
    });

    test('interpolates exact horizon crossings and peak time', () {
      final TimeSpan span = TimeSpan(
        DateTime.utc(2026, 12, 13, 12),
        DateTime.utc(2026, 12, 13, 20),
      );
      final SparklineGeometry g = SparklineGeometry(
        altitudesDeg: const <double>[-20, 20, 60, 20, -20],
        span: span,
      );
      expect(g.risesAboveHorizon, isTrue);
      expect(g.maxAltitudeDeg, 60);
      expect(g.peakFraction, 0.5);
      expect(g.peakTime, DateTime.utc(2026, 12, 13, 16));
      expect(g.peakPoint!.dx, closeTo(0.5, 1e-9));
      expect(g.peakPoint!.dy, closeTo(1 - 60 / 90, 1e-9));

      final List<List<Offset>> contours = g.aboveHorizonContours();
      expect(contours, hasLength(1));
      // Crossing between index 0 (-20°) and 1 (+20°) is halfway: x = 0.125.
      expect(contours.single.first.dx, closeTo(0.125, 1e-9));
      expect(contours.single.first.dy, closeTo(1.0, 1e-9));
      // Setting between index 3 (+20°) and 4 (-20°) is halfway: x = 0.875.
      expect(contours.single.last.dx, closeTo(0.875, 1e-9));
      expect(contours.single.last.dy, closeTo(1.0, 1e-9));
    });

    test('keeps disconnected dusk-set and dawn-rise arcs separate', () {
      final SparklineGeometry g = SparklineGeometry(
        altitudesDeg: const <double>[30, -30, -20, -30, 30],
      );
      final List<List<Offset>> contours = g.aboveHorizonContours();
      expect(contours, hasLength(2));
      expect(contours.first.first.dx, closeTo(0.0, 1e-9));
      expect(contours.first.last.dx, closeTo(0.125, 1e-9));
      expect(contours.first.last.dy, closeTo(1.0, 1e-9));

      expect(contours.last.first.dx, closeTo(0.875, 1e-9));
      expect(contours.last.first.dy, closeTo(1.0, 1e-9));
      expect(contours.last.last.dx, closeTo(1.0, 1e-9));
    });

    test('centres peak on a flat plateau and breaks contours on NaN/Inf', () {
      final SparklineGeometry plateau = SparklineGeometry(
        altitudesDeg: const <double>[10, 45, 45, 10],
      );
      expect(plateau.peakFraction, closeTo(0.5, 1e-9));

      final SparklineGeometry withNan = SparklineGeometry(
        altitudesDeg: const <double>[double.nan, 30, 60, double.infinity],
      );
      expect(withNan.maxAltitudeDeg, 60);
      final List<List<Offset>> contours = withNan.aboveHorizonContours();
      expect(contours, hasLength(1));
      expect(contours.single, hasLength(2));
      expect(contours.single.first.dx, closeTo(1 / 3, 1e-9));
      expect(contours.single.first.dy, closeTo(1 - 30 / 90, 1e-9));
      expect(contours.single.last.dx, closeTo(2 / 3, 1e-9));
      expect(contours.single.last.dy, closeTo(1 - 60 / 90, 1e-9));
    });

    test('handles exact 0° horizon touches at sample boundaries', () {
      final SparklineGeometry rising = SparklineGeometry(
        altitudesDeg: const <double>[-20, 0, 30],
      );
      expect(rising.aboveHorizonContours(), const <List<Offset>>[
        <Offset>[Offset(0.5, 1), Offset(1, 1 - 30 / 90)],
      ]);

      final SparklineGeometry setting = SparklineGeometry(
        altitudesDeg: const <double>[30, 0, -20],
      );
      expect(setting.aboveHorizonContours(), const <List<Offset>>[
        <Offset>[Offset(0, 1 - 30 / 90), Offset(0.5, 1)],
      ]);
    });

    test('clips highlightedContours at sub-sample scheduled boundaries', () {
      final TimeSpan span = TimeSpan(
        DateTime.utc(2026, 12, 13, 12),
        DateTime.utc(2026, 12, 13, 16),
      );
      // 4-hour span; highlight is 13:00..14:30 (x = 0.25..0.625), landing
      // midway between the 5 samples at x = 0, 0.25, 0.5, 0.75, 1.0.
      final SparklineGeometry g = SparklineGeometry(
        altitudesDeg: const <double>[0, 30, 60, 40, 10],
        span: span,
        highlightSpan: TimeSpan(
          DateTime.utc(2026, 12, 13, 13),
          DateTime.utc(2026, 12, 13, 14, 30),
        ),
      );
      final List<List<Offset>> hi = g.highlightedContours();
      expect(hi, hasLength(1));
      expect(hi.single.first.dx, closeTo(0.25, 1e-9));
      expect(hi.single.first.dy, closeTo(1 - 30 / 90, 1e-9));
      expect(hi.single.last.dx, closeTo(0.625, 1e-9));
      // Halfway between 60° (x=0.5) and 40° (x=0.75) is 50°.
      expect(hi.single.last.dy, closeTo(1 - 50 / 90, 1e-9));
    });
  });
}
