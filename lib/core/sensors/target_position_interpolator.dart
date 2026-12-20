import '../astro/types.dart';
import '../plan/night_schedule.dart';
import '../plan/tonight_plan.dart';
import 'orientation_sensor.dart';

/// Interpolated horizontal coordinates for a target at a specific instant.
class InterpolatedTargetPosition {
  const InterpolatedTargetPosition({
    required this.position,
    required this.referenceTimeUtc,
    required this.isLiveInWindow,
  });

  final Horizontal position;
  final DateTime referenceTimeUtc;

  /// True when [referenceTimeUtc] fell inside the plan's computed night grid.
  final bool isLiveInWindow;

  bool get isBelowHorizon => position.altitudeDeg < 0;
}

/// Spherical interpolation helper deriving a target's `(azimuth, altitude)` at
/// any instant from a precomputed [TonightPlan] night track.
abstract final class TargetPositionInterpolator {
  /// Returns the interpolated position of [target] at [utcTime].
  ///
  /// When [utcTime] lies outside [plan]'s grid, falls back to the target's
  /// [PlannedTarget.effectivePosition] and marks [isLiveInWindow] as `false`.
  static InterpolatedTargetPosition at({
    required PlannedTarget target,
    required TonightPlan plan,
    required DateTime utcTime,
  }) {
    final DateTime t = utcTime.toUtc();
    final NightGrid grid = plan.grid;
    final List<Horizontal> positions = target.track.positions;
    if (positions.length != grid.count || grid.count == 0) {
      return InterpolatedTargetPosition(
        position: target.effectivePosition,
        referenceTimeUtc: target.effectiveTime.toUtc(),
        isLiveInWindow: false,
      );
    }

    final int tUs = t.microsecondsSinceEpoch;
    final int startUs = grid.start.toUtc().microsecondsSinceEpoch;
    final int stepUs = grid.step.inMicroseconds;
    final int endUs = startUs + stepUs * (grid.count - 1);

    if (tUs < startUs || tUs > endUs || stepUs <= 0) {
      return InterpolatedTargetPosition(
        position: target.effectivePosition,
        referenceTimeUtc: target.effectiveTime.toUtc(),
        isLiveInWindow: false,
      );
    }

    if (grid.count == 1 || tUs == startUs) {
      return InterpolatedTargetPosition(
        position: positions.first,
        referenceTimeUtc: grid.start.toUtc(),
        isLiveInWindow: true,
      );
    }
    if (tUs == endUs) {
      return InterpolatedTargetPosition(
        position: positions.last,
        referenceTimeUtc: grid.end.toUtc(),
        isLiveInWindow: true,
      );
    }

    final double exactIndex = (tUs - startUs) / stepUs;
    final int lo = exactIndex.floor().clamp(0, grid.count - 2);
    final int hi = lo + 1;
    final double frac = (exactIndex - lo).clamp(0.0, 1.0);

    final Horizontal p0 = positions[lo];
    final Horizontal p1 = positions[hi];
    final EnuVector v0 = EnuVector.fromHorizontal(
      azimuthDeg: p0.azimuthDeg,
      altitudeDeg: p0.altitudeDeg,
    );
    final EnuVector v1 = EnuVector.fromHorizontal(
      azimuthDeg: p1.azimuthDeg,
      altitudeDeg: p1.altitudeDeg,
    );
    final EnuVector blended = EnuVector(
      v0.east + (v1.east - v0.east) * frac,
      v0.north + (v1.north - v0.north) * frac,
      v0.up + (v1.up - v0.up) * frac,
    ).normalized();

    return InterpolatedTargetPosition(
      position: Horizontal(blended.azimuthDeg, blended.altitudeDeg),
      referenceTimeUtc: t,
      isLiveInWindow: true,
    );
  }
}
