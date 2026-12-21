import 'dart:math' as math;

import 'star_hop_models.dart';

/// Computes step-by-step star-hopping routes from a bright naked-eye anchor
/// star to a target using real catalog stars.
class StarHopPlanner {
  const StarHopPlanner._();

  static const double _minDistinctSepDeg = 0.02;
  static const int _maxGraphStars = 450;

  /// Plans an optimal star-hopping route to `(targetRaDeg, targetDecDeg)`.
  ///
  /// When [altitudeDegOf] is provided, starting anchor stars below
  /// [StarHopConfig.minAnchorAltitudeDeg] are excluded unless no candidate
  /// star is high enough (in which case [StarHopRoute.anchorLow] is set).
  ///
  /// Returns `null` only if [catalogStars] has no distinct stars available.
  static StarHopRoute? plan({
    required String targetLabel,
    required double targetRaDeg,
    required double targetDecDeg,
    required Iterable<HopStar> catalogStars,
    StarHopConfig config = const StarHopConfig(),
    double Function(HopStar star)? altitudeDegOf,
  }) {
    if (!config.finderFovDeg.isFinite || config.finderFovDeg <= 0) {
      throw ArgumentError.value(
        config.finderFovDeg,
        'config.finderFovDeg',
        'must be > 0',
      );
    }

    final ({double x, double y, double z}) targetVec =
        StarHopGeometry.toUnitVector(targetRaDeg, targetDecDeg);

    // Pre-compute unit vectors & separation from target for all stars.
    final List<_IndexedStar> allStars = <_IndexedStar>[];
    for (final HopStar star in catalogStars) {
      final ({double x, double y, double z}) vec = StarHopGeometry.toUnitVector(
        star.raDeg,
        star.decDeg,
      );
      final double sep = StarHopGeometry.separationFromVectorsDeg(
        vec,
        targetVec,
      );
      if (sep < _minDistinctSepDeg) {
        continue;
      }
      allStars.add(
        _IndexedStar(
          star: star,
          vec: vec,
          sepToTargetDeg: sep,
          altitudeDeg: altitudeDegOf?.call(star),
        ),
      );
    }

    if (allStars.isEmpty) {
      return null;
    }

    // Gather stars within search radius, expanding if the region is empty.
    double searchRadius = config.maxSearchRadiusDeg;
    List<_IndexedStar> nearby = _filterNearby(
      allStars,
      searchRadius,
      config.guideMaxMag,
    );
    if (nearby.isEmpty) {
      searchRadius = math.max(searchRadius * 1.8, 45.0);
      nearby = _filterNearby(allStars, searchRadius, config.guideMaxMag);
    }
    if (nearby.isEmpty) {
      // Fallback: include all catalog stars regardless of magnitude/radius.
      nearby = List<_IndexedStar>.of(allStars);
    }

    // When an observer altitude callback is provided, prefer anchor stars at
    // or above [config.minAnchorAltitudeDeg]. If every nearby star is lower,
    // fall back to ignoring altitude and flag [anchorLow].
    final bool hasAltitudeFilter = altitudeDegOf != null;
    final bool anyHighEnough =
        hasAltitudeFilter &&
        nearby.any(
          (_IndexedStar s) => s.meetsMinAltitude(config.minAnchorAltitudeDeg),
        );
    final bool enforceMinAlt = hasAltitudeFilter && anyHighEnough;
    final bool anchorLow = hasAltitudeFilter && !anyHighEnough;
    final double? minAnchorAlt = enforceMinAlt
        ? config.minAnchorAltitudeDeg
        : null;

    bool isEligibleAnchor(_IndexedStar s, double maxMag) =>
        s.star.mag <= maxMag &&
        (minAnchorAlt == null || s.meetsMinAltitude(minAnchorAlt));

    // Determine effective anchor magnitude threshold.
    double effectiveAnchorMaxMag = config.anchorMaxMag;
    bool anchorRelaxed = false;
    if (!nearby.any(
      (_IndexedStar s) => isEligibleAnchor(s, effectiveAnchorMaxMag),
    )) {
      anchorRelaxed = true;
      for (final double relaxed in <double>[4.5, 5.5, double.infinity]) {
        if (nearby.any((_IndexedStar s) => isEligibleAnchor(s, relaxed))) {
          effectiveAnchorMaxMag = relaxed;
          break;
        }
      }
    }
    final bool anchorRelaxedForAltitude =
        anchorRelaxed &&
        minAnchorAlt != null &&
        nearby.any(
          (_IndexedStar s) =>
              s.star.mag <= config.anchorMaxMag &&
              !s.meetsMinAltitude(minAnchorAlt),
        );

    // Cap graph size for guaranteed fast execution in dense Milky Way fields
    // while keeping anchor candidates and the brightest nearby guide stars.
    final List<_IndexedStar> graphStars = _selectGraphStars(
      nearby,
      effectiveAnchorMaxMag,
      minAnchorAltitudeDeg: minAnchorAlt,
    );

    // Try with preferred max step, then relaxed step, then unconstrained
    // direct fallback so a route is always found when stars exist.
    final double preferredStep = config.effectiveMaxStepDeg;
    final List<double> stepLimits = <double>[
      preferredStep,
      preferredStep * 1.6,
      double.infinity,
    ];

    List<int>? bestStarIndices;
    for (final double stepLimit in stepLimits) {
      final List<int>? found = _runBackwardsDijkstra(
        targetVec: targetVec,
        stars: graphStars,
        effectiveAnchorMaxMag: effectiveAnchorMaxMag,
        minAnchorAltitudeDeg: minAnchorAlt,
        finderFovDeg: config.finderFovDeg,
        maxStepDeg: stepLimit,
        maxHops: config.maxHops,
      );
      if (found != null && found.isNotEmpty) {
        bestStarIndices = found;
        break;
      }
    }

    if (bestStarIndices == null || bestStarIndices.isEmpty) {
      return null;
    }

    final List<HopWaypoint> waypoints = <HopWaypoint>[
      for (final int idx in bestStarIndices)
        HopWaypoint.star(graphStars[idx].star),
      HopWaypoint.target(
        label: targetLabel,
        raDeg: targetRaDeg,
        decDeg: targetDecDeg,
      ),
    ];

    final List<HopLeg> legs = <HopLeg>[];
    double totalDist = 0;
    for (int i = 0; i < waypoints.length - 1; i++) {
      final HopWaypoint from = waypoints[i];
      final HopWaypoint to = waypoints[i + 1];
      final double dist = StarHopGeometry.angularSeparationDeg(
        from.raDeg,
        from.decDeg,
        to.raDeg,
        to.decDeg,
      );
      final double pa = StarHopGeometry.positionAngleDeg(
        from.raDeg,
        from.decDeg,
        to.raDeg,
        to.decDeg,
      );
      totalDist += dist;
      legs.add(
        HopLeg(
          index: i + 1,
          from: from,
          to: to,
          distanceDeg: dist,
          positionAngleDeg: pa,
          cardinal: SkyCardinal.fromPositionAngleDeg(pa),
          finderFields: dist / config.finderFovDeg,
        ),
      );
    }

    final _IndexedStar anchorEntry = graphStars[bestStarIndices.first];
    final HopStar anchor = anchorEntry.star;
    final double? anchorAltitudeDeg =
        anchorEntry.altitudeDeg != null && anchorEntry.altitudeDeg!.isFinite
        ? anchorEntry.altitudeDeg
        : null;
    final double directDist = StarHopGeometry.angularSeparationDeg(
      anchor.raDeg,
      anchor.decDeg,
      targetRaDeg,
      targetDecDeg,
    );

    final ({double raDeg, double decDeg}) center =
        StarHopGeometry.sphericalCentroid(
          waypoints.map((HopWaypoint w) => (raDeg: w.raDeg, decDeg: w.decDeg)),
        );

    double maxWaypointRadius = 0;
    for (final HopWaypoint w in waypoints) {
      final double r = StarHopGeometry.angularSeparationDeg(
        center.raDeg,
        center.decDeg,
        w.raDeg,
        w.decDeg,
      );
      if (r > maxWaypointRadius) {
        maxWaypointRadius = r;
      }
    }

    final double minChartRadius = config.finderFovDeg * 0.9;
    final double chartRadiusDeg = math
        .max(
          maxWaypointRadius * 1.3 + config.finderFovDeg * 0.35,
          minChartRadius,
        )
        .clamp(1.5, 45.0);

    final ({double x, double y, double z}) centerVec =
        StarHopGeometry.toUnitVector(center.raDeg, center.decDeg);
    final double chartFilterLimit = chartRadiusDeg * 1.45;
    final List<HopStar> chartStars = <HopStar>[];
    for (final _IndexedStar s in allStars) {
      final double sep = StarHopGeometry.separationFromVectorsDeg(
        s.vec,
        centerVec,
      );
      if (sep <= chartFilterLimit) {
        chartStars.add(s.star);
      }
    }

    return StarHopRoute(
      targetLabel: targetLabel,
      targetRaDeg: targetRaDeg,
      targetDecDeg: targetDecDeg,
      anchor: anchor,
      legs: List<HopLeg>.unmodifiable(legs),
      totalDistanceDeg: totalDist,
      directDistanceDeg: directDist,
      finderFovDeg: config.finderFovDeg,
      anchorRelaxed: anchorRelaxed,
      anchorRelaxedForAltitude: anchorRelaxedForAltitude,
      anchorLow: anchorLow,
      anchorAltitudeDeg: anchorAltitudeDeg,
      chartCenterRaDeg: center.raDeg,
      chartCenterDecDeg: center.decDeg,
      chartRadiusDeg: chartRadiusDeg,
      chartStars: List<HopStar>.unmodifiable(chartStars),
    );
  }

  static List<_IndexedStar> _filterNearby(
    List<_IndexedStar> allStars,
    double radiusDeg,
    double maxMag,
  ) {
    final List<_IndexedStar> out = <_IndexedStar>[];
    for (final _IndexedStar s in allStars) {
      if (s.sepToTargetDeg <= radiusDeg && s.star.mag <= maxMag) {
        out.add(s);
      }
    }
    return out;
  }

  static List<_IndexedStar> _selectGraphStars(
    List<_IndexedStar> nearby,
    double anchorMaxMag, {
    double? minAnchorAltitudeDeg,
  }) {
    if (nearby.length <= _maxGraphStars) {
      return nearby;
    }
    bool isEligibleAnchor(_IndexedStar s) =>
        s.star.mag <= anchorMaxMag &&
        (minAnchorAltitudeDeg == null ||
            s.meetsMinAltitude(minAnchorAltitudeDeg));

    final List<_IndexedStar> sorted = List<_IndexedStar>.of(nearby)
      ..sort((_IndexedStar a, _IndexedStar b) {
        final bool aAnchor = isEligibleAnchor(a);
        final bool bAnchor = isEligibleAnchor(b);
        if (aAnchor != bAnchor) {
          return aAnchor ? -1 : 1;
        }
        final int magCmp = a.star.mag.compareTo(b.star.mag);
        if (magCmp != 0) {
          return magCmp;
        }
        return a.sepToTargetDeg.compareTo(b.sepToTargetDeg);
      });
    return sorted.sublist(0, _maxGraphStars);
  }

  /// Backwards Dijkstra from node `0` (Target) to star nodes `1..N`.
  ///
  /// Returns the 0-based indices into [stars] from the chosen anchor star
  /// to the last guide star before the target.
  static List<int>? _runBackwardsDijkstra({
    required ({double x, double y, double z}) targetVec,
    required List<_IndexedStar> stars,
    required double effectiveAnchorMaxMag,
    required double finderFovDeg,
    required double maxStepDeg,
    required int maxHops,
    double? minAnchorAltitudeDeg,
  }) {
    final int n = stars.length;
    final int totalNodes = n + 1; // 0 = target, 1..n = stars[i - 1]
    final List<double> dist = List<double>.filled(totalNodes, double.infinity);
    final List<int> nextNode = List<int>.filled(totalNodes, -1);
    final List<int> hopCount = List<int>.filled(totalNodes, 0);
    final List<bool> visited = List<bool>.filled(totalNodes, false);

    dist[0] = 0;

    for (int iter = 0; iter < totalNodes; iter++) {
      // Find unvisited node with minimum distance.
      int u = -1;
      double best = double.infinity;
      for (int i = 0; i < totalNodes; i++) {
        if (!visited[i] && dist[i] < best) {
          best = dist[i];
          u = i;
        }
      }
      if (u == -1) {
        break;
      }
      visited[u] = true;

      final ({double x, double y, double z}) uVec = u == 0
          ? targetVec
          : stars[u - 1].vec;
      final int nextHops = hopCount[u] + 1;

      // Penalty for passing through node u when u is an intermediate guide star.
      double intermediatePenalty = 0;
      if (u > 0) {
        final HopStar guide = stars[u - 1].star;
        intermediatePenalty =
            math.max(0.0, guide.mag - 3.5) * 0.85 +
            (guide.isNamedOrBayer ? 0.0 : 0.35);
      }
      final double hopOverflowPenalty = nextHops > maxHops ? 5.0 : 0.0;

      // Relax edges from every unvisited star v -> u.
      for (int v = 1; v <= n; v++) {
        if (visited[v]) {
          continue;
        }
        final double sep = u == 0
            ? stars[v - 1].sepToTargetDeg
            : StarHopGeometry.separationFromVectorsDeg(stars[v - 1].vec, uVec);
        if (sep < _minDistinctSepDeg || sep > maxStepDeg) {
          continue;
        }

        final double overshoot = sep > finderFovDeg
            ? (sep - finderFovDeg) * 1.6
            : 0.0;
        final double edgeCost =
            sep + 1.25 + overshoot + intermediatePenalty + hopOverflowPenalty;
        final double candidate = dist[u] + edgeCost;

        if (candidate < dist[v]) {
          dist[v] = candidate;
          nextNode[v] = u;
          hopCount[v] = nextHops;
        }
      }
    }

    // Select the best reachable anchor star.
    int bestAnchorNode = -1;
    double bestAnchorScore = double.infinity;
    for (int v = 1; v <= n; v++) {
      if (!dist[v].isFinite) {
        continue;
      }
      final _IndexedStar entry = stars[v - 1];
      final HopStar star = entry.star;
      if (star.mag > effectiveAnchorMaxMag) {
        continue;
      }
      if (minAnchorAltitudeDeg != null &&
          !entry.meetsMinAltitude(minAnchorAltitudeDeg)) {
        continue;
      }
      final double anchorBias =
          (star.mag.clamp(-1.5, 6.5) + 1.5) * 1.35 +
          (star.isNamedOrBayer ? 0.0 : 0.8);
      final double score = dist[v] + anchorBias;

      if (score < bestAnchorScore - 1e-9 ||
          ((score - bestAnchorScore).abs() <= 1e-9 &&
              bestAnchorNode != -1 &&
              _anchorTieBreak(star, stars[bestAnchorNode - 1].star) < 0)) {
        bestAnchorScore = score;
        bestAnchorNode = v;
      }
    }

    if (bestAnchorNode == -1) {
      return null;
    }

    // Reconstruct path from bestAnchorNode to 0 (Target).
    final List<int> path = <int>[];
    int cur = bestAnchorNode;
    int guard = 0;
    while (cur != 0 && cur != -1 && guard <= totalNodes) {
      path.add(cur - 1);
      cur = nextNode[cur];
      guard++;
    }
    if (cur != 0) {
      return null;
    }
    return path;
  }

  static int _anchorTieBreak(HopStar a, HopStar b) {
    final int magCmp = a.mag.compareTo(b.mag);
    if (magCmp != 0) {
      return magCmp;
    }
    return a.id.compareTo(b.id);
  }
}

class _IndexedStar {
  const _IndexedStar({
    required this.star,
    required this.vec,
    required this.sepToTargetDeg,
    this.altitudeDeg,
  });

  final HopStar star;
  final ({double x, double y, double z}) vec;
  final double sepToTargetDeg;
  final double? altitudeDeg;

  bool meetsMinAltitude(double minAltDeg) =>
      altitudeDeg != null && altitudeDeg!.isFinite && altitudeDeg! >= minAltDeg;
}
