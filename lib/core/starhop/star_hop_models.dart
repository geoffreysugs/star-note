import 'dart:math' as math;

import '../data/catalog_database.dart';

/// 8-point celestial cardinal direction (equatorial N/E/S/W).
enum SkyCardinal {
  north,
  northEast,
  east,
  southEast,
  south,
  southWest,
  west,
  northWest;

  /// Converts a position angle in degrees East of North (`0°` = N, `90°` = E)
  /// to the nearest 8-point cardinal direction.
  static SkyCardinal fromPositionAngleDeg(double paDeg) {
    final double norm = ((paDeg % 360.0) + 360.0) % 360.0;
    final int index = ((norm + 22.5) / 45.0).floor() % 8;
    return SkyCardinal.values[index];
  }
}

/// Catalog star used as an anchor, guide star, or background chart star
/// in star-hopping.
class HopStar {
  const HopStar({
    required this.id,
    required this.raDeg,
    required this.decDeg,
    required this.mag,
    this.name,
    this.zhName,
    this.bayer,
    this.flamsteed,
    this.constellation,
  });

  factory HopStar.fromStarRow(StarRow row) => HopStar(
    id: row.id,
    raDeg: row.ra,
    decDeg: row.dec,
    mag: row.mag,
    name: row.name,
    zhName: row.zh,
    bayer: row.bayer,
    flamsteed: row.flam,
    constellation: row.con,
  );

  final int id;
  final double raDeg;
  final double decDeg;
  final double mag;
  final String? name;
  final String? zhName;
  final String? bayer;
  final int? flamsteed;
  final String? constellation;

  /// Whether the star has a recognizable proper name or Bayer designation.
  bool get isNamedOrBayer =>
      (name != null && name!.isNotEmpty) ||
      (bayer != null && bayer!.isNotEmpty);

  /// Compact catalog designation (e.g. `β And`, `35 And`, or `HYG 1234`).
  String get catalogDesignation {
    final String con = constellation ?? '';
    if (bayer != null && bayer!.isNotEmpty) {
      return con.isEmpty ? bayer! : '$bayer $con';
    }
    if (flamsteed != null) {
      return con.isEmpty ? '$flamsteed' : '$flamsteed $con';
    }
    return 'HYG $id';
  }
}

/// A waypoint along a star-hopping route: either a catalog [star] or the
/// destination target (`star == null`).
class HopWaypoint {
  HopWaypoint.star(HopStar this.star)
    : raDeg = star.raDeg,
      decDeg = star.decDeg,
      targetLabel = null;

  const HopWaypoint.target({
    required String label,
    required this.raDeg,
    required this.decDeg,
  }) : star = null,
       targetLabel = label;

  final HopStar? star;
  final double raDeg;
  final double decDeg;
  final String? targetLabel;

  bool get isTarget => star == null;
}

/// A single jump from [from] to [to] along a star-hopping route.
class HopLeg {
  const HopLeg({
    required this.index,
    required this.from,
    required this.to,
    required this.distanceDeg,
    required this.positionAngleDeg,
    required this.cardinal,
    required this.finderFields,
  });

  /// 1-based step index.
  final int index;
  final HopWaypoint from;
  final HopWaypoint to;

  /// Great-circle angular separation in degrees.
  final double distanceDeg;

  /// Initial bearing in degrees East of North (`0°` = N, `90°` = E, `180°` = S,
  /// `270°` = W).
  final double positionAngleDeg;

  /// 8-point cardinal direction corresponding to [positionAngleDeg].
  final SkyCardinal cardinal;

  /// Distance expressed in units of the active finder field of view.
  final double finderFields;
}

/// Configuration for [StarHopPlanner].
class StarHopConfig {
  const StarHopConfig({
    this.finderFovDeg = 5.0,
    this.anchorMaxMag = 3.5,
    this.guideMaxMag = 6.2,
    this.maxStepDeg,
    this.maxSearchRadiusDeg = 25.0,
    this.maxHops = 6,
    this.minAnchorAltitudeDeg = 10.0,
  });

  /// Diameter of the finder scope or low-power eyepiece field of view (deg).
  final double finderFovDeg;

  /// Preferred faintest visual magnitude for the naked-eye anchor star.
  final double anchorMaxMag;

  /// Faintest visual magnitude for intermediate guide stars.
  final double guideMaxMag;

  /// Maximum angular distance per hop (deg). Defaults to `finderFovDeg * 1.4`
  /// clamped to `[2.0, 9.0]`.
  final double? maxStepDeg;

  /// Search radius around the destination target (deg).
  final double maxSearchRadiusDeg;

  /// Maximum preferred number of legs.
  final int maxHops;

  /// Minimum altitude above the horizon (deg) preferred for the starting
  /// anchor star when an observer altitude lookup is provided.
  final double minAnchorAltitudeDeg;

  double get effectiveMaxStepDeg =>
      maxStepDeg ?? (finderFovDeg * 1.4).clamp(2.0, 9.0);
}

/// A computed star-hopping route from a bright naked-eye [anchor] star to
/// a destination target.
class StarHopRoute {
  const StarHopRoute({
    required this.targetLabel,
    required this.targetRaDeg,
    required this.targetDecDeg,
    required this.anchor,
    required this.legs,
    required this.totalDistanceDeg,
    required this.directDistanceDeg,
    required this.finderFovDeg,
    required this.anchorRelaxed,
    required this.chartCenterRaDeg,
    required this.chartCenterDecDeg,
    required this.chartRadiusDeg,
    required this.chartStars,
    this.anchorRelaxedForAltitude = false,
    this.anchorLow = false,
    this.anchorAltitudeDeg,
  });

  final String targetLabel;
  final double targetRaDeg;
  final double targetDecDeg;

  /// Starting bright star.
  final HopStar anchor;

  /// Ordered hops from [anchor] to the target.
  final List<HopLeg> legs;

  /// Sum of all leg distances in degrees.
  final double totalDistanceDeg;

  /// Direct great-circle distance from [anchor] to target in degrees.
  final double directDistanceDeg;

  /// Finder FOV diameter (degrees) used to plan this route.
  final double finderFovDeg;

  /// True when no bright star within [StarHopConfig.anchorMaxMag] was eligible
  /// nearby and the planner fell back to a fainter anchor star.
  final bool anchorRelaxed;

  /// True when [anchorRelaxed] occurred because nearby stars within
  /// [StarHopConfig.anchorMaxMag] were all below
  /// [StarHopConfig.minAnchorAltitudeDeg] rather than absent from the region.
  final bool anchorRelaxedForAltitude;

  /// True when an altitude lookup was provided but no candidate anchor star
  /// reached [StarHopConfig.minAnchorAltitudeDeg], forcing fallback to a low
  /// star.
  final bool anchorLow;

  /// Altitude of [anchor] in degrees at the reference time, when supplied.
  final double? anchorAltitudeDeg;

  /// Spherical midpoint of the route waypoints for tangent-plane charting.
  final double chartCenterRaDeg;
  final double chartCenterDecDeg;

  /// Recommended chart radius in degrees covering all waypoints with margin.
  final double chartRadiusDeg;

  /// Nearby catalog stars to plot on the finding chart.
  final List<HopStar> chartStars;

  /// All waypoints in order: anchor, intermediate guide stars, destination.
  List<HopWaypoint> get waypoints => <HopWaypoint>[
    if (legs.isNotEmpty) legs.first.from,
    for (final HopLeg leg in legs) leg.to,
  ];
}

/// Spherical geometry helpers for star-hopping.
class StarHopGeometry {
  const StarHopGeometry._();

  static const double _degToRad = math.pi / 180.0;
  static const double _radToDeg = 180.0 / math.pi;

  /// Converts equatorial J2000 coordinates `(raDeg, decDeg)` to a 3D unit
  /// vector on the celestial sphere.
  static ({double x, double y, double z}) toUnitVector(
    double raDeg,
    double decDeg,
  ) {
    final double ra = raDeg * _degToRad;
    final double dec = decDeg.clamp(-90.0, 90.0) * _degToRad;
    final double cosDec = math.cos(dec);
    return (
      x: cosDec * math.cos(ra),
      y: cosDec * math.sin(ra),
      z: math.sin(dec),
    );
  }

  /// Great-circle angular separation in degrees between two equatorial points.
  static double angularSeparationDeg(
    double ra1Deg,
    double dec1Deg,
    double ra2Deg,
    double dec2Deg,
  ) {
    final ({double x, double y, double z}) u = toUnitVector(ra1Deg, dec1Deg);
    final ({double x, double y, double z}) v = toUnitVector(ra2Deg, dec2Deg);
    return separationFromVectorsDeg(u, v);
  }

  /// Great-circle angular separation in degrees between two unit vectors.
  static double separationFromVectorsDeg(
    ({double x, double y, double z}) u,
    ({double x, double y, double z}) v,
  ) {
    // Use atan2(|u × v|, u · v) for numerical stability at small angles.
    final double dot = (u.x * v.x + u.y * v.y + u.z * v.z).clamp(-1.0, 1.0);
    final double cx = u.y * v.z - u.z * v.y;
    final double cy = u.z * v.x - u.x * v.z;
    final double cz = u.x * v.y - u.y * v.x;
    final double cross = math.sqrt(cx * cx + cy * cy + cz * cz);
    return math.atan2(cross, dot) * _radToDeg;
  }

  /// Initial position angle in degrees East of North (`0°` = N, `90°` = E)
  /// from `(ra1Deg, dec1Deg)` toward `(ra2Deg, dec2Deg)`.
  static double positionAngleDeg(
    double ra1Deg,
    double dec1Deg,
    double ra2Deg,
    double dec2Deg,
  ) {
    final double ra1 = ra1Deg * _degToRad;
    final double dec1 = dec1Deg.clamp(-90.0, 90.0) * _degToRad;
    final double ra2 = ra2Deg * _degToRad;
    final double dec2 = dec2Deg.clamp(-90.0, 90.0) * _degToRad;
    final double dRa = ra2 - ra1;
    final double y = math.sin(dRa) * math.cos(dec2);
    final double x =
        math.cos(dec1) * math.sin(dec2) -
        math.sin(dec1) * math.cos(dec2) * math.cos(dRa);
    if (x == 0 && y == 0) {
      return 0;
    }
    final double deg = math.atan2(y, x) * _radToDeg;
    return (deg + 360.0) % 360.0;
  }

  /// Computes the spherical centroid of a non-empty list of equatorial points.
  static ({double raDeg, double decDeg}) sphericalCentroid(
    Iterable<({double raDeg, double decDeg})> points,
  ) {
    double sx = 0;
    double sy = 0;
    double sz = 0;
    for (final ({double raDeg, double decDeg}) pt in points) {
      final ({double x, double y, double z}) u = toUnitVector(
        pt.raDeg,
        pt.decDeg,
      );
      sx += u.x;
      sy += u.y;
      sz += u.z;
    }
    final double norm = math.sqrt(sx * sx + sy * sy + sz * sz);
    if (norm < 1e-12) {
      final ({double raDeg, double decDeg}) first = points.first;
      return (raDeg: first.raDeg, decDeg: first.decDeg);
    }
    final double nx = sx / norm;
    final double ny = sy / norm;
    final double nz = (sz / norm).clamp(-1.0, 1.0);
    double ra = math.atan2(ny, nx) * _radToDeg;
    if (ra < 0) {
      ra += 360.0;
    }
    final double dec = math.asin(nz) * _radToDeg;
    return (raDeg: ra, decDeg: dec);
  }
}
