/// Closed UTC time interval `[start, end]` with `end >= start`.
class TimeSpan {
  TimeSpan(DateTime start, DateTime end)
    : start = start.toUtc(),
      end = end.toUtc() {
    if (this.end.isBefore(this.start)) {
      throw ArgumentError('end ($end) must not precede start ($start)');
    }
  }

  final DateTime start;
  final DateTime end;

  Duration get duration => end.difference(start);

  bool get isEmpty => start.isAtSameMomentAs(end);

  /// Whether [instant] lies inside `[start, end]`.
  bool contains(DateTime instant) {
    final DateTime u = instant.toUtc();
    return !u.isBefore(start) && !u.isAfter(end);
  }

  /// Fractional position of [instant] relative to `[start, end]` (`0` at
  /// [start], `1` at [end]); may lie outside `0..1` when [instant] is outside
  /// the span.
  double positionOf(DateTime instant) {
    final int totalUs = duration.inMicroseconds;
    if (totalUs <= 0) {
      return 0.5;
    }
    return instant.toUtc().difference(start).inMicroseconds / totalUs;
  }

  /// Non-empty overlap of this span and [other], or `null` when disjoint or
  /// touching only at a single instant.
  TimeSpan? intersect(TimeSpan other) {
    final DateTime s = start.isAfter(other.start) ? start : other.start;
    final DateTime e = end.isBefore(other.end) ? end : other.end;
    if (!e.isAfter(s)) {
      return null;
    }
    return TimeSpan(s, e);
  }

  /// Extracts non-empty intervals where a uniformly sampled series stays at or
  /// above [threshold], linearly interpolating crossings between samples.
  static List<TimeSpan> aboveThreshold({
    required DateTime start,
    required Duration step,
    required List<double> values,
    required double threshold,
  }) {
    if (step <= Duration.zero) {
      throw ArgumentError.value(step, 'step', 'must be positive');
    }
    if (values.length < 2) {
      return const <TimeSpan>[];
    }
    final DateTime origin = start.toUtc();
    final double stepUs = step.inMicroseconds.toDouble();
    DateTime atUs(double us) => origin.add(Duration(microseconds: us.round()));

    bool above(double v) => v.isFinite && v >= threshold;

    final List<TimeSpan> spans = <TimeSpan>[];
    double? openUs = above(values.first) ? 0 : null;

    for (int i = 0; i < values.length - 1; i++) {
      final double a = values[i];
      final double b = values[i + 1];
      final bool aUp = above(a);
      final bool bUp = above(b);
      if (aUp == bUp) {
        continue;
      }
      final double f = (a.isFinite && b.isFinite && a != b)
          ? ((threshold - a) / (b - a)).clamp(0.0, 1.0)
          : (bUp ? 1.0 : 0.0);
      final double crossUs = (i + f) * stepUs;
      if (bUp) {
        openUs = crossUs;
      } else if (openUs != null) {
        if (crossUs > openUs + 0.5) {
          spans.add(TimeSpan(atUs(openUs), atUs(crossUs)));
        }
        openUs = null;
      }
    }

    if (openUs != null) {
      final double endUs = (values.length - 1) * stepUs;
      if (endUs > openUs + 0.5) {
        spans.add(TimeSpan(atUs(openUs), atUs(endUs)));
      }
    }
    return spans;
  }

  @override
  bool operator ==(Object other) =>
      other is TimeSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() =>
      'TimeSpan(${start.toIso8601String()} .. ${end.toIso8601String()})';
}
