// Local horizon obstruction profile for an observing site.
//
// Maps azimuth (0° = N, 90° = E, 180° = S, 270° = W) to the altitude in
// degrees below which the sky is blocked by buildings, trees, or terrain.
// Stored as 72 uniform 5° bins (0°, 5°, ..., 355°) with linear wrap-around
// interpolation so both freehand drawing (T4.8) and phone horizon scanning
// (T4.10) share one compact, isolate-safe representation.

import 'dart:convert' show jsonDecode, jsonEncode;

/// An azimuth-to-obstruction-altitude profile around the full 360° horizon.
class HorizonProfile {
  /// Creates a profile from [binCount] altitude samples (one every [stepDeg]
  /// starting at 0° north).
  HorizonProfile(List<double> altitudesDeg)
    : altitudesDeg = List<double>.unmodifiable(_validate(altitudesDeg));

  /// An unobstructed 0° horizon all around.
  factory HorizonProfile.clear() =>
      HorizonProfile(List<double>.filled(binCount, 0));

  /// A uniform obstruction at [altitudeDeg] (clamped to `[0, 90]`) all around.
  factory HorizonProfile.uniform(double altitudeDeg) {
    final double clamped = _clampAltitude(altitudeDeg);
    return HorizonProfile(List<double>.filled(binCount, clamped));
  }

  /// Builds a profile by linearly interpolating sorted `(azimuthDeg, altitudeDeg)`
  /// control points around the 360° circle onto the [binCount] uniform bins.
  factory HorizonProfile.fromPoints(
    List<({double azimuthDeg, double altitudeDeg})> points,
  ) {
    if (points.isEmpty) {
      return HorizonProfile.clear();
    }
    final List<({double az, double alt})> sorted = <({double az, double alt})>[
      for (final ({double azimuthDeg, double altitudeDeg}) p in points)
        (
          az: normalizeAzimuth(p.azimuthDeg),
          alt: _clampAltitude(p.altitudeDeg),
        ),
    ]..sort((a, b) => a.az.compareTo(b.az));

    if (sorted.length == 1) {
      return HorizonProfile.uniform(sorted.first.alt);
    }

    final List<double> bins = List<double>.filled(binCount, 0);
    for (int i = 0; i < binCount; i++) {
      final double az = i * stepDeg;
      bins[i] = _interpolateSortedPoints(sorted, az);
    }
    return HorizonProfile(bins);
  }

  /// Parses a profile from its JSON object representation.
  ///
  /// Throws [FormatException] when fields are missing, mistyped, or out of
  /// range.
  factory HorizonProfile.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('horizon profile is not an object');
    }
    final Object? version = json['version'];
    if (version is! int || version != formatVersion) {
      throw FormatException('unsupported horizon profile version $version');
    }
    final Object? raw = json['altitudesDeg'];
    if (raw is! List<Object?> || raw.length != binCount) {
      throw const FormatException(
        'horizon profile altitudesDeg must have $binCount entries',
      );
    }
    final List<double> values = <double>[];
    for (final Object? entry in raw) {
      if (entry is! num ||
          !entry.isFinite ||
          entry < minAltitudeDeg ||
          entry > maxAltitudeDeg) {
        throw const FormatException(
          'horizon profile altitude must be a finite number in 0..90',
        );
      }
      values.add(_roundTenth(entry.toDouble()));
    }
    return HorizonProfile(values);
  }

  /// Parses a profile from a JSON string.
  factory HorizonProfile.parseJsonString(String source) =>
      HorizonProfile.fromJson(jsonDecode(source));

  /// JSON format version written by [toJson].
  static const int formatVersion = 1;

  /// Angular spacing between adjacent samples, degrees.
  static const double stepDeg = 5.0;

  /// Number of azimuth samples covering `[0°, 360°)`.
  static const int binCount = 72;

  static const double minAltitudeDeg = 0.0;
  static const double maxAltitudeDeg = 90.0;

  /// Obstruction altitude in degrees at `0°, 5°, ..., 355°`.
  final List<double> altitudesDeg;

  /// True if any azimuth has a non-zero obstruction.
  bool get hasObstructions {
    for (final double a in altitudesDeg) {
      if (a > 0) {
        return true;
      }
    }
    return false;
  }

  /// Highest obstruction altitude across the full 360° horizon, degrees.
  double get maxObstructionDeg {
    double m = 0;
    for (final double a in altitudesDeg) {
      if (a > m) {
        m = a;
      }
    }
    return m;
  }

  /// Mean obstruction altitude across the full 360° horizon, degrees.
  double get meanObstructionDeg {
    double sum = 0;
    for (final double a in altitudesDeg) {
      sum += a;
    }
    return sum / binCount;
  }

  /// Fraction of the horizon (`0..1`) with an obstruction above 0°.
  double get obstructedFraction {
    int count = 0;
    for (final double a in altitudesDeg) {
      if (a > 0) {
        count++;
      }
    }
    return count / binCount;
  }

  /// Normalizes an azimuth angle in degrees into `[0, 360)`.
  static double normalizeAzimuth(double azimuthDeg) {
    if (!azimuthDeg.isFinite) {
      return 0;
    }
    final double wrapped = ((azimuthDeg % 360) + 360) % 360;
    return wrapped >= 360 ? 0 : wrapped;
  }

  /// Obstruction altitude at [azimuthDeg], linearly interpolated between the
  /// two nearest 5° bins (wrapping across 355° → 0°).
  double altitudeAt(double azimuthDeg) {
    final double az = normalizeAzimuth(azimuthDeg);
    final double f = az / stepDeg;
    final int i = f.floor() % binCount;
    final int j = (i + 1) % binCount;
    final double t = f - f.floor();
    return altitudesDeg[i] * (1 - t) + altitudesDeg[j] * t;
  }

  /// True when a target at ([azimuthDeg], [altitudeDeg]) is blocked by a
  /// non-zero local obstruction at that azimuth.
  bool isObstructed(double azimuthDeg, double altitudeDeg) {
    final double horizonAlt = altitudeAt(azimuthDeg);
    return horizonAlt > 0 && altitudeDeg <= horizonAlt;
  }

  /// Returns the bin index (`0..71`) closest to [azimuthDeg].
  static int nearestBin(double azimuthDeg) =>
      (normalizeAzimuth(azimuthDeg) / stepDeg).round() % binCount;

  /// Returns a copy with bin [index] (modulo [binCount]) set to [altitudeDeg].
  HorizonProfile withBin(int index, double altitudeDeg) {
    final List<double> next = List<double>.of(altitudesDeg);
    final int i = ((index % binCount) + binCount) % binCount;
    next[i] = _clampAltitude(altitudeDeg);
    return HorizonProfile(next);
  }

  /// Returns a copy with the bin closest to [azimuthDeg] set to [altitudeDeg].
  HorizonProfile withAzimuth(double azimuthDeg, double altitudeDeg) =>
      withBin(nearestBin(azimuthDeg), altitudeDeg);

  /// Returns a copy with a freehand stroke between two panoramic coordinates
  /// on `[0°, 360°]` painted onto every bin spanned by the segment.
  ///
  /// Both [fromAzimuthDeg] and [toAzimuthDeg] are clamped to `[0, 360]` so
  /// dragging across the panoramic chart never accidentally wraps the wrong
  /// way around the canvas. Setting `360°` updates bin `0` (`0°` north).
  HorizonProfile withPanoramicSegment({
    required double fromAzimuthDeg,
    required double fromAltitudeDeg,
    required double toAzimuthDeg,
    required double toAltitudeDeg,
  }) {
    final double az0 = fromAzimuthDeg.clamp(0.0, 360.0);
    final double az1 = toAzimuthDeg.clamp(0.0, 360.0);
    final double alt0 = _clampAltitude(fromAltitudeDeg);
    final double alt1 = _clampAltitude(toAltitudeDeg);

    final int b0 = (az0 / stepDeg).round().clamp(0, binCount);
    final int b1 = (az1 / stepDeg).round().clamp(0, binCount);

    final List<double> next = List<double>.of(altitudesDeg);
    if (b0 == b1) {
      next[b1 % binCount] = alt1;
      return HorizonProfile(next);
    }

    final int step = b1 > b0 ? 1 : -1;
    final int span = (b1 - b0).abs();
    for (int k = 0; k <= span; k++) {
      final int b = b0 + k * step;
      final double t = k / span;
      next[b % binCount] = _roundTenth(alt0 + (alt1 - alt0) * t);
    }
    return HorizonProfile(next);
  }

  /// Returns the altitude at one of the 8 compass sectors (`0`=N, `1`=NE, ...,
  /// `7`=NW).
  double compassSectorAltitude(int sectorIndex) {
    final int s = ((sectorIndex % 8) + 8) % 8;
    return altitudeAt(s * 45.0);
  }

  /// Sets all bins belonging to the 45° compass sector [sectorIndex]
  /// (`0`=N, `1`=NE, ..., `7`=NW) to [altitudeDeg].
  HorizonProfile withCompassSector(int sectorIndex, double altitudeDeg) {
    final int s = ((sectorIndex % 8) + 8) % 8;
    final double center = s * 45.0;
    final double clamped = _clampAltitude(altitudeDeg);
    final List<double> next = List<double>.of(altitudesDeg);
    for (int i = 0; i < binCount; i++) {
      final double az = i * stepDeg;
      final double diff = ((az - center + 540) % 360) - 180;
      if (diff.abs() <= 22.5) {
        next[i] = clamped;
      }
    }
    return HorizonProfile(next);
  }

  Map<String, Object> toJson() => <String, Object>{
    'version': formatVersion,
    'stepDeg': stepDeg,
    'altitudesDeg': <double>[
      for (final double a in altitudesDeg) _roundTenth(a),
    ],
  };

  String toJsonString() => jsonEncode(toJson());

  @override
  bool operator ==(Object other) {
    if (other is! HorizonProfile ||
        other.altitudesDeg.length != altitudesDeg.length) {
      return false;
    }
    for (int i = 0; i < altitudesDeg.length; i++) {
      if (other.altitudesDeg[i] != altitudesDeg[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(altitudesDeg);

  @override
  String toString() =>
      'HorizonProfile(max: ${maxObstructionDeg.toStringAsFixed(1)}°, '
      'mean: ${meanObstructionDeg.toStringAsFixed(1)}°)';

  static List<double> _validate(List<double> raw) {
    if (raw.length != binCount) {
      throw ArgumentError.value(
        raw.length,
        'altitudesDeg',
        'must have $binCount entries',
      );
    }
    final List<double> out = List<double>.filled(binCount, 0);
    for (int i = 0; i < binCount; i++) {
      final double v = raw[i];
      if (!v.isFinite || v < minAltitudeDeg || v > maxAltitudeDeg) {
        throw ArgumentError.value(v, 'altitudesDeg[$i]', 'must be in 0..90');
      }
      out[i] = _roundTenth(v);
    }
    return out;
  }

  static double _clampAltitude(double value) {
    if (!value.isFinite) {
      return 0;
    }
    return _roundTenth(value.clamp(minAltitudeDeg, maxAltitudeDeg));
  }

  static double _roundTenth(double value) => (value * 10).round() / 10.0;

  static double _interpolateSortedPoints(
    List<({double az, double alt})> sorted,
    double az,
  ) {
    final int n = sorted.length;
    for (int i = 0; i < n; i++) {
      final ({double az, double alt}) curr = sorted[i];
      final ({double az, double alt}) next = sorted[(i + 1) % n];
      final double segStart = curr.az;
      final double segEnd = i + 1 < n ? next.az : next.az + 360.0;
      final double query = az < sorted.first.az ? az + 360.0 : az;
      if (query >= segStart && query <= segEnd) {
        final double span = segEnd - segStart;
        if (span <= 1e-9) {
          return next.alt;
        }
        final double t = (query - segStart) / span;
        return _roundTenth(curr.alt + (next.alt - curr.alt) * t);
      }
    }
    return sorted.first.alt;
  }
}
