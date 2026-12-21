import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/imaging/imaging.dart';

void main() {
  group('EyepieceFov', () {
    test('computes magnification and true FOV accurately', () {
      // 1000 mm scope + 25 mm eyepiece (40x) with 68° AFOV -> 1.7° = 102′.
      final EyepieceFov fov = EyepieceFov.compute(
        focalLengthMm: 1000,
        eyepieceFocalLengthMm: 25,
        apparentFovDeg: 68,
      );
      expect(fov.magnification, closeTo(40.0, 1e-9));
      expect(fov.trueFovDeg, closeTo(1.7, 1e-9));
      expect(fov.trueFovArcmin, closeTo(102.0, 1e-9));
    });

    test('rejects invalid optical inputs', () {
      expect(
        () => EyepieceFov.compute(
          focalLengthMm: 0,
          eyepieceFocalLengthMm: 25,
          apparentFovDeg: 68,
        ),
        throwsArgumentError,
      );
      expect(
        () => EyepieceFov.compute(
          focalLengthMm: 500,
          eyepieceFocalLengthMm: -5,
          apparentFovDeg: 68,
        ),
        throwsArgumentError,
      );
      expect(
        () => EyepieceFov.compute(
          focalLengthMm: 500,
          eyepieceFocalLengthMm: 10,
          apparentFovDeg: 180,
        ),
        throwsArgumentError,
      );
    });
  });

  group('FovProjection', () {
    test('center projects to origin', () {
      final FovProjection proj = FovProjection(
        centerRaDeg: 83.82,
        centerDecDeg: -5.39,
      );
      final ProjectedPoint? p = proj.project(83.82, -5.39);
      expect(p, isNotNull);
      expect(p!.xArcmin, closeTo(0, 1e-9));
      expect(p.yArcmin, closeTo(0, 1e-9));
    });

    test('places North at +Y and East at -X on unrotated chart', () {
      final FovProjection proj = FovProjection(
        centerRaDeg: 10.0,
        centerDecDeg: 0.0,
      );
      final ProjectedPoint? north = proj.project(10.0, 1.0);
      final ProjectedPoint? east = proj.project(11.0, 0.0);
      expect(north!.xArcmin, closeTo(0, 1e-6));
      expect(north.yArcmin, closeTo(60.0, 0.05));
      expect(east!.xArcmin, closeTo(-60.0, 0.05));
      expect(east.yArcmin, closeTo(0, 1e-6));
    });

    test('handles RA wraparound across 0/360 degrees', () {
      final FovProjection proj = FovProjection(
        centerRaDeg: 359.5,
        centerDecDeg: 0.0,
      );
      final ProjectedPoint? p = proj.project(0.5, 0.0);
      expect(p, isNotNull);
      expect(p!.xArcmin, closeTo(-60.0, 0.05));
      expect(p.yArcmin, closeTo(0, 1e-6));
    });

    test('rotation preserves radial distance', () {
      final FovProjection proj = FovProjection(
        centerRaDeg: 83.82,
        centerDecDeg: -5.39,
      );
      final ProjectedPoint? base = proj.project(84.5, -4.8);
      final ProjectedPoint? rotated = proj.project(
        84.5,
        -4.8,
        rotationDeg: 37.5,
      );
      expect(base, isNotNull);
      expect(rotated, isNotNull);
      expect(rotated!.radiusArcmin, closeTo(base!.radiusArcmin, 1e-9));
    });

    test('returns null for opposite hemisphere', () {
      final FovProjection proj = FovProjection(centerRaDeg: 0, centerDecDeg: 0);
      expect(proj.project(180, 0), isNull);
    });

    test('handles celestial pole without NaN', () {
      final FovProjection proj = FovProjection(
        centerRaDeg: 0,
        centerDecDeg: 90,
      );
      final ProjectedPoint? p = proj.project(45, 89);
      expect(p, isNotNull);
      expect(p!.xArcmin.isFinite, isTrue);
      expect(p.yArcmin.isFinite, isTrue);
      expect(p.radiusArcmin, closeTo(60.0, 0.1));
    });

    test('filterStars sorts faintest-first and respects radius', () {
      final FovProjection proj = FovProjection(centerRaDeg: 0, centerDecDeg: 0);
      final List<FovStar> stars = <FovStar>[
        const FovStar(id: 1, raDeg: 0.1, decDeg: 0.0, mag: 1.5),
        const FovStar(id: 2, raDeg: 0.2, decDeg: 0.0, mag: 5.5),
        const FovStar(id: 3, raDeg: 0.3, decDeg: 0.0, mag: 3.2),
        const FovStar(id: 4, raDeg: 10.0, decDeg: 0.0, mag: 0.5),
      ];
      final List<ProjectedFovStar> kept = proj.filterStars(
        stars,
        radiusArcmin: 30,
      );
      expect(kept.map((ProjectedFovStar s) => s.star.id), <int>[2, 3, 1]);
    });

    test('displayRadiusArcmin frames camera, eyepiece, and large targets', () {
      final FieldOfView cam = FieldOfView.fromOptics(
        focalLengthMm: 400,
        apertureMm: 80,
        sensorWidthMm: 36,
        sensorHeightMm: 24,
        pixelSizeUm: 5.9,
      );
      final EyepieceFov ep = EyepieceFov.compute(
        focalLengthMm: 400,
        eyepieceFocalLengthMm: 25,
        apparentFovDeg: 68,
      );

      final double camRadius = FovProjection.displayRadiusArcmin(
        mode: FovMode.camera,
        cameraFov: cam,
      );
      expect(camRadius, greaterThan(cam.diagonalArcmin / 2));

      final double epRadius = FovProjection.displayRadiusArcmin(
        mode: FovMode.eyepiece,
        eyepieceFov: ep,
      );
      expect(epRadius, greaterThan(ep.trueFovArcmin / 2));

      final double largeTargetRadius = FovProjection.displayRadiusArcmin(
        mode: FovMode.camera,
        cameraFov: cam,
        target: const FovTargetShape(majorArcmin: 500),
      );
      expect(largeTargetRadius, greaterThanOrEqualTo(math.min(900, 500 * 0.5)));
    });
  });
}
