// Night schedule v1: puts a list of targets in observing order.
//
// Input is one score track per target (observability 0..100 and position
// sampled on a shared time grid, e.g. every 10 minutes from dusk to dawn —
// see observability.dart). Output is an ordered list of time slots.
//
// The scheduler works in two passes:
// 1. Greedy: at the current time, take the target with the best key —
//    its mean score over the slot, raised for targets whose good window is
//    about to close (so objects setting in the west come first), lowered for
//    time lost to slewing and waiting. A target whose slot is worth less
//    than the idle time it costs is not taken.
// 2. Local search: move one target to another position, insert a target
//    that did not fit, or drop one, while the total value of the night
//    improves.
// The model and its constants are described in docs/data/SCHEDULING.md.

import 'dart:math' as math;

import '../astro/types.dart' show Horizontal;

/// Time samples shared by all tracks: [count] samples, [step] apart, from
/// [start].
class NightGrid {
  NightGrid({required this.start, required this.step, required this.count}) {
    if (step <= Duration.zero) {
      throw ArgumentError.value(step, 'step', 'must be positive');
    }
    if (count < 2) throw ArgumentError.value(count, 'count', 'must be ≥ 2');
  }

  final DateTime start;
  final Duration step;
  final int count;

  DateTime get end => start.add(step * (count - 1));

  double get _stepMin => step.inMicroseconds / Duration.microsecondsPerMinute;
  double get _spanMin => _stepMin * (count - 1);
}

/// One target across the night.
class TargetTrack {
  TargetTrack({
    required this.id,
    required this.scores,
    required this.positions,
    this.dwell = const Duration(minutes: 15),
  }) {
    if (scores.length != positions.length) {
      throw ArgumentError('scores and positions differ in length');
    }
    if (dwell <= Duration.zero) {
      throw ArgumentError.value(dwell, 'dwell', 'must be positive');
    }
  }

  final String id;

  /// Observability score 0..100 at each grid sample.
  final List<double> scores;

  /// Apparent position at each grid sample.
  final List<Horizontal> positions;

  /// Time to spend on the target.
  final Duration dwell;
}

/// Tunable parameters. Defaults suit visual observing with a manual or GoTo
/// mount.
class ScheduleOptions {
  const ScheduleOptions({
    this.minScore = 40,
    this.settle = const Duration(minutes: 2),
    this.slewDegPerSecond = 3,
    this.urgencyWeight = 0.5,
    this.urgencyHorizon = const Duration(hours: 1),
    this.idleCostPerHour = 30,
    this.maxWait = const Duration(hours: 2),
    this.maxImprovementPasses = 8,
  });

  /// A target is only scheduled where its score stays at or above this
  /// throughout the slot.
  final double minScore;

  /// Fixed overhead between two targets: finding, centring, focusing.
  final Duration settle;

  /// Slew speed of the mount (or of the observer pushing the tube).
  final double slewDegPerSecond;

  /// Extra weight, up to this fraction of the mean score, for a target whose
  /// good window closes soon after its slot.
  final double urgencyWeight;

  /// How soon "soon" is: the bonus falls by 1/e for each [urgencyHorizon] of
  /// good time the target has left after its slot.
  final Duration urgencyHorizon;

  /// Score points per hour charged for time spent slewing or waiting.
  final double idleCostPerHour;

  /// A target that only becomes observable later than this is not taken
  /// now; another target can use the time in between.
  final Duration maxWait;

  /// Upper bound on local-search passes; each pass is O(n²) evaluations.
  final int maxImprovementPasses;
}

/// One slot of the schedule.
class ScheduledObservation {
  const ScheduledObservation({
    required this.id,
    required this.start,
    required this.end,
    required this.meanScore,
    required this.slew,
    required this.wait,
    required this.position,
  });

  final String id;
  final DateTime start;
  final DateTime end;

  /// Mean observability over the slot.
  final double meanScore;

  /// Settle + slew time spent before the slot (zero for the first target).
  final Duration slew;

  /// Time spent waiting for the target to become observable.
  final Duration wait;

  /// Position at the start of the slot.
  final Horizontal position;
}

/// The night's observing order.
class NightSchedule {
  const NightSchedule({
    required this.entries,
    required this.unscheduled,
    required this.value,
  });

  final List<ScheduledObservation> entries;

  /// Targets that did not fit (never good enough, or no time left), in input
  /// order.
  final List<String> unscheduled;

  /// Sum of mean scores minus idle cost; what the scheduler maximises.
  final double value;
}

/// Night scheduler v1.
abstract final class NightScheduler {
  /// Orders [tracks] for observing from the start of [grid] (or from [from],
  /// if later). Deterministic: equal inputs give equal schedules.
  static NightSchedule plan({
    required NightGrid grid,
    required List<TargetTrack> tracks,
    ScheduleOptions options = const ScheduleOptions(),
    DateTime? from,
  }) {
    _validate(grid, tracks);
    final _Planner p = _Planner(grid, options, _startMin(grid, from));

    // Targets that never reach minScore can never have a slot; leaving them
    // out changes nothing but saves the probing in every simulation.
    final List<int> viable = <int>[
      for (int k = 0; k < tracks.length; k++)
        if (tracks[k].scores.any((double v) => v >= options.minScore)) k,
    ];

    _Run best = p.run(tracks, p.greedy(tracks, viable));
    List<int> order = best.order;

    for (int pass = 0; pass < options.maxImprovementPasses; pass++) {
      bool improved = false;
      void consider(List<int> cand) {
        final _Run r = p.run(tracks, cand);
        if (r.value > best.value + 1e-9) {
          best = r;
          improved = true;
        }
      }

      // Move one scheduled target to another position.
      for (int i = 0; i < order.length; i++) {
        for (int j = 0; j < order.length; j++) {
          if (i == j) continue;
          final List<int> cand = List<int>.of(order);
          final int x = cand.removeAt(i);
          cand.insert(j, x);
          consider(cand);
        }
        order = best.order;
      }
      // Insert a target that is not in the schedule.
      final Set<int> inOrder = order.toSet();
      for (final int k in viable) {
        if (inOrder.contains(k)) continue;
        for (int j = 0; j <= order.length; j++) {
          consider(List<int>.of(order)..insert(j, k));
        }
        order = best.order;
      }
      // Drop a target whose slot is worth less than the time it takes from
      // the targets after it.
      for (int i = order.length - 1; i >= 0; i--) {
        if (i >= order.length) continue;
        consider(List<int>.of(order)..removeAt(i));
        order = best.order;
      }
      if (!improved) break;
    }

    return _result(tracks, best);
  }

  /// Times [order] (track ids) exactly as given, with the same slot rules as
  /// [plan]: each target takes its earliest feasible slot after the previous
  /// one; a target with no slot when its turn comes is skipped and listed in
  /// [NightSchedule.unscheduled], as are tracks missing from [order]. For
  /// showing a hand-made order.
  static NightSchedule simulate({
    required NightGrid grid,
    required List<TargetTrack> tracks,
    required List<String> order,
    ScheduleOptions options = const ScheduleOptions(),
    DateTime? from,
  }) {
    _validate(grid, tracks);
    final Map<String, int> index = <String, int>{
      for (int k = 0; k < tracks.length; k++) tracks[k].id: k,
    };
    final Set<String> seen = <String>{};
    final List<int> ks = <int>[];
    for (final String id in order) {
      final int? k = index[id];
      if (k == null) throw ArgumentError('unknown track id $id in order');
      if (!seen.add(id)) throw ArgumentError('duplicate id $id in order');
      ks.add(k);
    }
    final _Planner p = _Planner(grid, options, _startMin(grid, from));
    return _result(tracks, p.run(tracks, ks));
  }

  static void _validate(NightGrid grid, List<TargetTrack> tracks) {
    final Set<String> ids = <String>{};
    for (final TargetTrack t in tracks) {
      if (t.scores.length != grid.count) {
        throw ArgumentError(
          'track ${t.id} has ${t.scores.length} samples, '
          'grid has ${grid.count}',
        );
      }
      if (!ids.add(t.id)) throw ArgumentError('duplicate track id ${t.id}');
    }
  }

  static double _startMin(NightGrid grid, DateTime? from) =>
      from == null || !from.isAfter(grid.start)
      ? 0
      : from.difference(grid.start).inMicroseconds /
            Duration.microsecondsPerMinute;

  static NightSchedule _result(List<TargetTrack> tracks, _Run run) {
    final Set<int> done = run.order.toSet();
    return NightSchedule(
      entries: run.entries,
      unscheduled: <String>[
        for (int k = 0; k < tracks.length; k++)
          if (!done.contains(k)) tracks[k].id,
      ],
      value: run.value,
    );
  }

  /// Great-circle distance between two horizontal positions, degrees.
  static double separationDeg(Horizontal a, Horizontal b) {
    const double d2r = math.pi / 180;
    final double a1 = a.altitudeDeg * d2r;
    final double a2 = b.altitudeDeg * d2r;
    final double dz = (b.azimuthDeg - a.azimuthDeg) * d2r;
    final double x = math.cos(a2) * math.sin(dz);
    final double y =
        math.cos(a1) * math.sin(a2) -
        math.sin(a1) * math.cos(a2) * math.cos(dz);
    final double z =
        math.sin(a1) * math.sin(a2) +
        math.cos(a1) * math.cos(a2) * math.cos(dz);
    return math.atan2(math.sqrt(x * x + y * y), z) / d2r;
  }
}

/// A simulated schedule for a given order.
class _Run {
  _Run(this.order, this.entries, this.value);

  /// Indices of the targets that were scheduled, in order.
  final List<int> order;
  final List<ScheduledObservation> entries;
  final double value;
}

/// A feasible slot for one target.
class _Slot {
  _Slot(this.startMin, this.mean, this.slewMin, this.waitMin);

  final double startMin;
  final double mean;
  final double slewMin;
  final double waitMin;
}

class _Planner {
  _Planner(this.grid, this.o, this.startMin)
    : stepMin = grid._stepMin,
      spanMin = grid._spanMin;

  final NightGrid grid;
  final ScheduleOptions o;
  final double startMin;
  final double stepMin;
  final double spanMin;

  double get _settleMin =>
      o.settle.inMicroseconds / Duration.microsecondsPerMinute;
  double get _maxWaitMin =>
      o.maxWait.inMicroseconds / Duration.microsecondsPerMinute;
  double get _horizonMin =>
      o.urgencyHorizon.inMicroseconds / Duration.microsecondsPerMinute;

  static double _dwellMin(TargetTrack t) =>
      t.dwell.inMicroseconds / Duration.microsecondsPerMinute;

  /// Score at [m] minutes. Accepts the same rounding tolerance at the end
  /// of the night as [slotMean], so a slot ending exactly at dawn is not
  /// lost to floating-point error.
  double scoreAt(TargetTrack t, double m) {
    if (m < 0 || m > spanMin + 1e-9) return 0;
    final double f = math.min(m / stepMin, (grid.count - 1).toDouble());
    final int i = math.min(f.floor(), grid.count - 2);
    final double w = f - i;
    return t.scores[i] * (1 - w) + t.scores[i + 1] * w;
  }

  Horizontal positionAt(TargetTrack t, double m) {
    final double f = (m / stepMin).clamp(0, grid.count - 1).toDouble();
    final int i = math.min(f.floor(), grid.count - 2);
    final double w = f - i;
    final Horizontal a = t.positions[i];
    final Horizontal b = t.positions[i + 1];
    final double dAz = (b.azimuthDeg - a.azimuthDeg + 540) % 360 - 180;
    return Horizontal(
      (a.azimuthDeg + w * dAz) % 360,
      a.altitudeDeg * (1 - w) + b.altitudeDeg * w,
    );
  }

  /// Mean score over [s, s + dwell], or `null` if it dips below minScore or
  /// runs past the end of the night.
  double? slotMean(TargetTrack t, double s) {
    final double d = _dwellMin(t);
    if (s + d > spanMin + 1e-9) return null;
    final int n = math.max(2, (d / (stepMin / 2)).ceil());
    double sum = 0;
    for (int k = 0; k <= n; k++) {
      final double v = scoreAt(t, s + d * k / n);
      if (v < o.minScore) return null;
      sum += (k == 0 || k == n) ? v / 2 : v;
    }
    return sum / n;
  }

  /// Minutes of good time (score ≥ minScore) left after [m].
  double remainingAfter(TargetTrack t, double m) {
    final double probe = stepMin / 2;
    double x = m;
    while (x + probe <= spanMin && scoreAt(t, x + probe) >= o.minScore) {
      x += probe;
    }
    return x - m;
  }

  double slewMin(Horizontal? from, TargetTrack t, double now) {
    if (from == null) return 0;
    final double deg = NightScheduler.separationDeg(from, positionAt(t, now));
    return _settleMin + deg / o.slewDegPerSecond / 60;
  }

  /// Earliest slot for [t] when the previous target ended at [now] at
  /// position [from].
  _Slot? slot(TargetTrack t, double now, Horizontal? from) {
    final double sl = slewMin(from, t, now);
    final double ready = now + sl;
    final double probe = stepMin / 2;
    double s = ready;
    while (s - ready <= _maxWaitMin + 1e-9) {
      final double? mean = slotMean(t, s);
      if (mean != null) return _Slot(s, mean, sl, s - ready);
      // Next probe on the half-step lattice.
      s = ((s / probe).floor() + 1) * probe;
      if (s > spanMin) return null;
    }
    return null;
  }

  double idleCost(_Slot s) => o.idleCostPerHour * (s.slewMin + s.waitMin) / 60;

  double greedyKey(TargetTrack t, _Slot s) {
    final double left = remainingAfter(t, s.startMin + _dwellMin(t));
    final double decay = _horizonMin <= 0
        ? (left <= 0 ? 1 : 0)
        : math.exp(-left / _horizonMin);
    final double urgency = 1 + o.urgencyWeight * decay;
    return s.mean * urgency - idleCost(s);
  }

  /// Greedy order over the [candidates] (indices into [tracks]). Only takes
  /// a target whose slot adds to the night's value (mean score above the
  /// idle cost of reaching it); the urgency bonus does not count here.
  List<int> greedy(List<TargetTrack> tracks, List<int> candidates) {
    final List<int> order = <int>[];
    final Set<int> used = <int>{};
    double now = startMin;
    Horizontal? at;
    while (true) {
      int best = -1;
      _Slot? bestSlot;
      double bestKey = double.negativeInfinity;
      for (final int k in candidates) {
        if (used.contains(k)) continue;
        final _Slot? s = slot(tracks[k], now, at);
        if (s == null || s.mean - idleCost(s) <= 0) continue;
        final double key = greedyKey(tracks[k], s);
        if (key > bestKey) {
          bestKey = key;
          best = k;
          bestSlot = s;
        }
      }
      if (bestSlot == null) break;
      order.add(best);
      used.add(best);
      now = bestSlot.startMin + _dwellMin(tracks[best]);
      at = positionAt(tracks[best], now);
    }
    return order;
  }

  /// Simulates [order]; targets that have no slot when their turn comes are
  /// dropped.
  _Run run(List<TargetTrack> tracks, List<int> order) {
    final List<int> kept = <int>[];
    final List<ScheduledObservation> entries = <ScheduledObservation>[];
    double value = 0;
    double now = startMin;
    Horizontal? at;
    for (final int k in order) {
      final TargetTrack t = tracks[k];
      final _Slot? s = slot(t, now, at);
      if (s == null) continue;
      final double end = s.startMin + _dwellMin(t);
      kept.add(k);
      entries.add(
        ScheduledObservation(
          id: t.id,
          start: _time(s.startMin),
          end: _time(end),
          meanScore: s.mean,
          slew: _duration(s.slewMin),
          wait: _duration(s.waitMin),
          position: positionAt(t, s.startMin),
        ),
      );
      value += s.mean - idleCost(s);
      now = end;
      at = positionAt(t, end);
    }
    return _Run(kept, entries, value);
  }

  DateTime _time(double m) => grid.start.add(_duration(m));

  static Duration _duration(double m) =>
      Duration(microseconds: (m * Duration.microsecondsPerMinute).round());
}
