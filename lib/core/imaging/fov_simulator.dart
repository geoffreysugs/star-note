import 'dart:math' as math;

import '../data/catalog_database.dart';
import 'imaging_math.dart';

/// Display mode of the field-of-view simulator.
enum FovMode {
  /// Rectangular sensor framing overlay derived from [FieldOfView].
  camera,

  /// Circular true field of view derived from telescope + eyepiece optics.
  eyepiece,
}

/// Lightweight star entry used for plotting the simulated field of view.
class FovStar {
  const FovStar({
    required this.id,
    required this.raDeg,
    required this.decDeg,
    required this.mag,
    this.label,
  });

  factory FovStar.fromStarRow(StarRow row) => FovStar(
    id: row.id,
    raDeg: row.ra,
    decDeg: row.dec,
    mag: row.mag,
    label: row.name ?? row.bayer,
  );

  final int id;
  final double raDeg;
  final double decDeg;
  final double mag;
  final String? label;
}

/// Optional target angular extent rendered at the center of the chart.
class FovTargetShape {
  const FovTargetShape({
    required this.majorArcmin,
    double? minorArcmin,
    this.positionAngleDeg,
    this.label,
  }) : minorArcmin = minorArcmin ?? majorArcmin;

  final double majorArcmin;
  final double minorArcmin;

  /// Position angle in degrees East of North, or `null` when unknown.
  final double? positionAngleDeg;
  final String? label;
}

/// Eyepiece true field of view calculation.
class EyepieceFov {
  const EyepieceFov({
    required this.focalLengthMm,
    required this.eyepieceFocalLengthMm,
    required this.apparentFovDeg,
    required this.magnification,
    required this.trueFovArcmin,
  });

  /// Computes magnification (`f / f_ep`) and true field of view
  /// (`AFOV / magnification * 60` arcminutes).
  factory EyepieceFov.compute({
    required double focalLengthMm,
    required double eyepieceFocalLengthMm,
    required double apparentFovDeg,
  }) {
    if (!focalLengthMm.isFinite || focalLengthMm <= 0) {
      throw ArgumentError.value(focalLengthMm, 'focalLengthMm', 'must be > 0');
    }
    if (!eyepieceFocalLengthMm.isFinite || eyepieceFocalLengthMm <= 0) {
      throw ArgumentError.value(
        eyepieceFocalLengthMm,
        'eyepieceFocalLengthMm',
        'must be > 0',
      );
    }
    if (!apparentFovDeg.isFinite ||
        apparentFovDeg <= 0 ||
        apparentFovDeg > 140) {
      throw ArgumentError.value(
        apparentFovDeg,
        'apparentFovDeg',
        'must be in (0, 140]',
      );
    }
    final double magnification = focalLengthMm / eyepieceFocalLengthMm;
    final double trueFovArcmin = (apparentFovDeg / magnification) * 60;
    return EyepieceFov(
      focalLengthMm: focalLengthMm,
      eyepieceFocalLengthMm: eyepieceFocalLengthMm,
      apparentFovDeg: apparentFovDeg,
      magnification: magnification,
      trueFovArcmin: trueFovArcmin,
    );
  }

  final double focalLengthMm;
  final double eyepieceFocalLengthMm;
  final double apparentFovDeg;
  final double magnification;
  final double trueFovArcmin;

  double get trueFovDeg => trueFovArcmin / 60;
}

/// Tangent-plane projected coordinates in arcminutes.
///
/// With `rotationDeg == 0`: +X is West (standard sky chart orientation when
/// facing South so East is left, West is right) and +Y is North.
class ProjectedPoint {
  const ProjectedPoint({required this.xArcmin, required this.yArcmin});

  final double xArcmin;
  final double yArcmin;

  double get radiusArcmin => math.sqrt(xArcmin * xArcmin + yArcmin * yArcmin);
}

/// A catalog star projected onto the FOV tangent plane.
class ProjectedFovStar {
  const ProjectedFovStar({required this.star, required this.point});

  final FovStar star;
  final ProjectedPoint point;
}

/// Gnomonic (tangent-plane) projection centered on `(centerRaDeg, centerDecDeg)`.
class FovProjection {
  FovProjection({required this.centerRaDeg, required this.centerDecDeg})
    : _ra0Rad = _normalizeDeg(centerRaDeg) * math.pi / 180,
      _dec0Rad = centerDecDeg.clamp(-90.0, 90.0) * math.pi / 180 {
    _sinDec0 = math.sin(_dec0Rad);
    _cosDec0 = math.cos(_dec0Rad);
  }

  final double centerRaDeg;
  final double centerDecDeg;
  final double _ra0Rad;
  final double _dec0Rad;
  late final double _sinDec0;
  late final double _cosDec0;

  static const double _radToArcmin = 180 / math.pi * 60;

  /// Projects an equatorial J2000 coordinate `(raDeg, decDeg)` onto the tangent
  /// plane in arcminutes.
  ///
  /// Returns `null` if the point lies on or behind the opposite hemisphere
  /// (`cos(c) <= 0.05`) where gnomonic projection diverges.
  ///
  /// [rotationDeg] rotates the sky plane counter-clockwise as viewed on screen.
  ProjectedPoint? project(
    double raDeg,
    double decDeg, {
    double rotationDeg = 0,
  }) {
    final double raRad = _normalizeDeg(raDeg) * math.pi / 180;
    final double decRad = decDeg.clamp(-90.0, 90.0) * math.pi / 180;
    final double deltaRa = raRad - _ra0Rad;
    final double sinDec = math.sin(decRad);
    final double cosDec = math.cos(decRad);
    final double cosDeltaRa = math.cos(deltaRa);

    final double cosC = _sinDec0 * sinDec + _cosDec0 * cosDec * cosDeltaRa;
    if (cosC <= 0.05) {
      return null;
    }

    // Standard celestial chart orientation: East to the left (-X), West (+X),
    // North up (+Y).
    final double xiRad = -(cosDec * math.sin(deltaRa)) / cosC;
    final double etaRad =
        (_cosDec0 * sinDec - _sinDec0 * cosDec * cosDeltaRa) / cosC;

    double x = xiRad * _radToArcmin;
    double y = etaRad * _radToArcmin;

    if (rotationDeg != 0) {
      final double rotRad = rotationDeg * math.pi / 180;
      final double cosR = math.cos(rotRad);
      final double sinR = math.sin(rotRad);
      final double rx = x * cosR - y * sinR;
      final double ry = x * sinR + y * cosR;
      x = rx;
      y = ry;
    }

    return ProjectedPoint(xArcmin: x, yArcmin: y);
  }

  /// Projects and returns stars within [radiusArcmin] of the center,
  /// sorted faintest-first so brighter stars paint cleanly on top.
  List<ProjectedFovStar> filterStars(
    Iterable<FovStar> stars, {
    required double radiusArcmin,
    double rotationDeg = 0,
    int maxStars = 600,
  }) {
    final List<ProjectedFovStar> inside = <ProjectedFovStar>[];
    for (final FovStar star in stars) {
      final ProjectedPoint? point = project(
        star.raDeg,
        star.decDeg,
        rotationDeg: rotationDeg,
      );
      if (point == null || point.radiusArcmin > radiusArcmin) {
        continue;
      }
      inside.add(ProjectedFovStar(star: star, point: point));
    }

    // Keep brightest stars if the region is dense.
    inside.sort(
      (ProjectedFovStar a, ProjectedFovStar b) =>
          a.star.mag.compareTo(b.star.mag),
    );
    final List<ProjectedFovStar> kept = inside.length > maxStars
        ? inside.sublist(0, maxStars)
        : inside;

    // Reverse to faintest-first so bright stars draw over faint ones.
    return kept.reversed.toList(growable: false);
  }

  /// Computes a comfortable chart display radius in arcminutes that frames
  /// either the camera rectangle or eyepiece circle with breathing room.
  static double displayRadiusArcmin({
    required FovMode mode,
    FieldOfView? cameraFov,
    EyepieceFov? eyepieceFov,
    FovTargetShape? target,
    double fallbackArcmin = 120,
  }) {
    double baseRadius = fallbackArcmin;
    if (mode == FovMode.camera && cameraFov != null) {
      baseRadius = (cameraFov.diagonalArcmin / 2) * 1.35;
    } else if (mode == FovMode.eyepiece && eyepieceFov != null) {
      baseRadius = (eyepieceFov.trueFovArcmin / 2) * 1.35;
    }
    if (target != null) {
      final double targetRadius = (target.majorArcmin / 2) * 1.25;
      if (targetRadius > baseRadius) {
        baseRadius = targetRadius;
      }
    }
    return baseRadius.clamp(10.0, 900.0);
  }

  static double _normalizeDeg(double deg) {
    final double wrapped = deg % 360.0;
    return wrapped < 0 ? wrapped + 360.0 : wrapped;
  }
}
