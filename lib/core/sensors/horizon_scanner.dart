// Pure-Dart horizon scanning accumulator for T4.10.
//
// Consumes live [OrientationReading] samples as the observer sweeps their phone
// along the local skyline (trees, buildings, terrain) around 360° and builds a
// [HorizonProfile] (72 uniform 5° bins). Per-bin sliding-window medians reject
// hand-shake jitter while allowing sectors to be re-scanned, and short azimuth
// jumps during a continuous sweep are bridged across 355° → 0° north.

import '../geo/horizon_profile.dart';
import 'orientation_sensor.dart';

/// Coverage state of a single 5° azimuth bin during a horizon scan.
enum HorizonBinStatus {
  /// No reading has covered this bin yet.
  unscanned,

  /// Filled by linear interpolation between two nearby consecutive sweep
  /// samples when the observer turned slightly faster than one bin per event.
  interpolated,

  /// Directly measured by at least one sensor or manual sample.
  sampled,
}

/// Immutable snapshot of an in-progress [HorizonScanner] session for UI display.
class HorizonScanSnapshot {
  HorizonScanSnapshot({
    required List<double> altitudesDeg,
    required List<HorizonBinStatus> statuses,
    required this.sampledBinCount,
    required this.coveredBinCount,
    required this.sampleCount,
    required this.rejectedUnreliableCount,
    this.lastAzimuthDeg,
    this.lastAltitudeDeg,
  }) : assert(altitudesDeg.length == HorizonProfile.binCount),
       assert(statuses.length == HorizonProfile.binCount),
       altitudesDeg = List<double>.unmodifiable(altitudesDeg),
       statuses = List<HorizonBinStatus>.unmodifiable(statuses);

  /// Current display altitude in degrees for each of the 72 bins (`0°..355°`).
  ///
  /// Covered bins hold the scanned value; unscanned bins hold the base profile
  /// value (or `0°` when starting from a clear horizon).
  final List<double> altitudesDeg;

  /// Coverage status of each of the 72 bins.
  final List<HorizonBinStatus> statuses;

  /// Number of bins directly measured by at least one sample.
  final int sampledBinCount;

  /// Number of bins covered either directly or via continuous-sweep bridging.
  final int coveredBinCount;

  /// Total number of accepted samples recorded in this session.
  final int sampleCount;

  /// Number of readings skipped due to [OrientationAccuracy.unreliable].
  final int rejectedUnreliableCount;

  /// Most recently recorded azimuth in degrees, or `null` if none yet.
  final double? lastAzimuthDeg;

  /// Most recently recorded clamped altitude in degrees, or `null` if none yet.
  final double? lastAltitudeDeg;

  /// Fraction of the 360° horizon covered (`0.0..1.0`).
  double get coverageFraction => coveredBinCount / HorizonProfile.binCount;

  /// True when at least one bin has been covered.
  bool get hasSamples => coveredBinCount > 0;

  /// True when all 72 bins around 360° have been covered.
  bool get isComplete => coveredBinCount >= HorizonProfile.binCount;

  /// Number of 5° bins still uncovered.
  int get missingBinCount => HorizonProfile.binCount - coveredBinCount;

  /// Live [HorizonProfile] reflecting [altitudesDeg] without gap interpolation.
  HorizonProfile get rawProfile => HorizonProfile(altitudesDeg);
}

/// Accumulates orientation samples around 360° into a [HorizonProfile].
class HorizonScanner {
  HorizonScanner({
    this.baseProfile,
    this.windowSize = defaultWindowSize,
    this.maxBridgeDeg = defaultMaxBridgeDeg,
    this.maxBridgeGapMs = defaultMaxBridgeGapMs,
    this.maxGapFillBins = defaultMaxGapFillBins,
  }) : assert(windowSize >= 1),
       assert(maxBridgeDeg >= 0),
       assert(maxBridgeGapMs >= 0),
       assert(maxGapFillBins >= 0),
       _altitudes = List<double>.of(
         (baseProfile ?? HorizonProfile.clear()).altitudesDeg,
       ),
       _statuses = List<HorizonBinStatus>.filled(
         HorizonProfile.binCount,
         HorizonBinStatus.unscanned,
       ),
       _windows = List<List<double>>.generate(
         HorizonProfile.binCount,
         (_) => <double>[],
       );

  /// Default number of recent samples retained per bin for median filtering.
  static const int defaultWindowSize = 7;

  /// Maximum shortest-arc azimuth step between consecutive sweep readings that
  /// will bridge skipped intermediate 5° bins.
  static const double defaultMaxBridgeDeg = 25.0;

  /// Maximum elapsed time between consecutive timestamped readings that may
  /// still be treated as one continuous sweep.
  static const int defaultMaxBridgeGapMs = 1500;

  /// Maximum width (in 5° bins) of an unscanned gap on a fresh scan that will
  /// be linearly interpolated between its two covered neighbours (6 bins = 30°).
  /// Wider gaps remain at `0°` (clear horizon).
  static const int defaultMaxGapFillBins = 6;

  /// Optional existing profile used as the fallback for unscanned bins.
  final HorizonProfile? baseProfile;

  /// Sliding-window size per bin for median smoothing.
  final int windowSize;

  /// Maximum angular gap (degrees) bridged between consecutive samples.
  final double maxBridgeDeg;

  /// Maximum time gap (milliseconds) bridged between consecutive samples.
  final int maxBridgeGapMs;

  /// Maximum unscanned gap width (in 5° bins) filled by [buildProfile].
  final int maxGapFillBins;

  final List<double> _altitudes;
  final List<HorizonBinStatus> _statuses;
  final List<List<double>> _windows;

  double? _lastAzDeg;
  double? _lastAltDeg;
  int? _lastBin;
  int? _lastTimestampMs;
  int _sampleCount = 0;
  int _rejectedUnreliableCount = 0;

  /// Records one [OrientationReading] from the device sensor.
  ///
  /// When [ignoreUnreliable] is true (default), readings with
  /// [OrientationAccuracy.unreliable] are skipped and sweep continuity is
  /// broken so uncalibrated compass jumps do not corrupt the skyline.
  bool recordReading(
    OrientationReading reading, {
    bool ignoreUnreliable = true,
  }) {
    if (ignoreUnreliable &&
        reading.accuracy == OrientationAccuracy.unreliable) {
      _rejectedUnreliableCount++;
      breakContinuity();
      return false;
    }
    return recordSample(
      azimuthDeg: reading.azimuthDeg,
      altitudeDeg: reading.altitudeDeg,
      timestampMs: reading.timestampMs,
    );
  }

  /// Records one `(azimuthDeg, altitudeDeg)` sample.
  ///
  /// Altitudes below `0°` are clamped to `0°` (clear horizon); values above
  /// `90°` are clamped to `90°`. Returns `false` if either angle is non-finite.
  bool recordSample({
    required double azimuthDeg,
    required double altitudeDeg,
    int timestampMs = 0,
    bool allowBridge = true,
  }) {
    if (!azimuthDeg.isFinite || !altitudeDeg.isFinite) {
      return false;
    }
    final double az = HorizonProfile.normalizeAzimuth(azimuthDeg);
    final double alt = _roundTenth(
      altitudeDeg.clamp(
        HorizonProfile.minAltitudeDeg,
        HorizonProfile.maxAltitudeDeg,
      ),
    );
    final int bin = HorizonProfile.nearestBin(az);

    if (allowBridge &&
        _lastAzDeg != null &&
        _lastAltDeg != null &&
        _lastBin != null &&
        bin != _lastBin) {
      final bool timeOk =
          timestampMs <= 0 ||
          _lastTimestampMs == null ||
          _lastTimestampMs! <= 0 ||
          (timestampMs >= _lastTimestampMs! &&
              timestampMs - _lastTimestampMs! <= maxBridgeGapMs);
      if (timeOk) {
        final double delta = SkyPointerMath.shortestDeltaAzimuth(
          _lastAzDeg!,
          az,
        );
        if (delta.abs() <= maxBridgeDeg) {
          _bridgeBins(
            fromBin: _lastBin!,
            fromAltDeg: _lastAltDeg!,
            toBin: bin,
            toAltDeg: alt,
            clockwise: delta >= 0,
          );
        }
      }
    }

    final List<double> window = _windows[bin];
    window.add(alt);
    if (window.length > windowSize) {
      window.removeAt(0);
    }
    _altitudes[bin] = _median(window);
    _statuses[bin] = HorizonBinStatus.sampled;

    _lastAzDeg = az;
    _lastAltDeg = alt;
    _lastBin = bin;
    _lastTimestampMs = timestampMs;
    _sampleCount++;
    return true;
  }

  /// Breaks sweep continuity (call when pausing scanning so resuming in a
  /// different direction does not bridge across the pause).
  void breakContinuity() {
    _lastAzDeg = null;
    _lastAltDeg = null;
    _lastBin = null;
    _lastTimestampMs = null;
  }

  /// Clears all recorded samples and resets bins back to [baseProfile] (or 0°).
  void reset() {
    final List<double> baseline =
        (baseProfile ?? HorizonProfile.clear()).altitudesDeg;
    for (int i = 0; i < HorizonProfile.binCount; i++) {
      _altitudes[i] = baseline[i];
      _statuses[i] = HorizonBinStatus.unscanned;
      _windows[i].clear();
    }
    breakContinuity();
    _sampleCount = 0;
    _rejectedUnreliableCount = 0;
  }

  /// Builds the resulting [HorizonProfile] from recorded samples.
  ///
  /// - If no bins were covered, returns [baseProfile] or a clear horizon.
  /// - If [baseProfile] has existing obstructions, covered bins overwrite the
  ///   corresponding bins of [baseProfile] while unscanned bins keep their
  ///   existing values.
  /// - Otherwise (fresh scan), when [interpolateGaps] is true (default), only
  ///   contiguous unscanned gaps bounded by covered bins on both sides and at
  ///   most [maxGapFillBins] wide (default 6 bins = 30°) are linearly
  ///   interpolated around the 360° circle; wider gaps remain at `0°` (clear).
  ///   When only a single bin is covered or [interpolateGaps] is false, all
  ///   unscanned bins remain at `0°`.
  HorizonProfile buildProfile({bool interpolateGaps = true}) {
    const int n = HorizonProfile.binCount;
    int firstCovered = -1;
    int coveredCount = 0;
    for (int i = 0; i < n; i++) {
      if (_statuses[i] != HorizonBinStatus.unscanned) {
        if (firstCovered == -1) {
          firstCovered = i;
        }
        coveredCount++;
      }
    }
    if (coveredCount == 0) {
      return baseProfile ?? HorizonProfile.clear();
    }
    final HorizonProfile? base = baseProfile;
    if (base != null && base.hasObstructions) {
      final List<double> merged = List<double>.of(base.altitudesDeg);
      for (int i = 0; i < n; i++) {
        if (_statuses[i] != HorizonBinStatus.unscanned) {
          merged[i] = _altitudes[i];
        }
      }
      return HorizonProfile(merged);
    }

    final List<double> result = List<double>.filled(n, 0.0);
    for (int i = 0; i < n; i++) {
      if (_statuses[i] != HorizonBinStatus.unscanned) {
        result[i] = _altitudes[i];
      }
    }
    if (!interpolateGaps || coveredCount <= 1 || coveredCount == n) {
      return HorizonProfile(result);
    }

    int offset = 0;
    while (offset < n) {
      final int idx = (firstCovered + offset) % n;
      if (_statuses[idx] != HorizonBinStatus.unscanned) {
        offset++;
        continue;
      }
      final int leftIdx = (idx - 1 + n) % n;
      int gapLen = 0;
      while (offset + gapLen < n &&
          _statuses[(firstCovered + offset + gapLen) % n] ==
              HorizonBinStatus.unscanned) {
        gapLen++;
      }
      final int rightIdx = (firstCovered + offset + gapLen) % n;
      if (gapLen <= maxGapFillBins) {
        final double leftAlt = result[leftIdx];
        final double rightAlt = result[rightIdx];
        for (int k = 1; k <= gapLen; k++) {
          final double t = k / (gapLen + 1);
          result[(leftIdx + k) % n] = _roundTenth(
            leftAlt + (rightAlt - leftAlt) * t,
          );
        }
      }
      offset += gapLen;
    }
    return HorizonProfile(result);
  }

  /// Returns an immutable [HorizonScanSnapshot] of the current state.
  HorizonScanSnapshot snapshot() {
    int sampled = 0;
    int covered = 0;
    for (final HorizonBinStatus status in _statuses) {
      if (status == HorizonBinStatus.sampled) {
        sampled++;
        covered++;
      } else if (status == HorizonBinStatus.interpolated) {
        covered++;
      }
    }
    return HorizonScanSnapshot(
      altitudesDeg: _altitudes,
      statuses: _statuses,
      sampledBinCount: sampled,
      coveredBinCount: covered,
      sampleCount: _sampleCount,
      rejectedUnreliableCount: _rejectedUnreliableCount,
      lastAzimuthDeg: _lastAzDeg,
      lastAltitudeDeg: _lastAltDeg,
    );
  }

  void _bridgeBins({
    required int fromBin,
    required double fromAltDeg,
    required int toBin,
    required double toAltDeg,
    required bool clockwise,
  }) {
    const int n = HorizonProfile.binCount;
    final int step = clockwise ? 1 : -1;
    final int span = clockwise
        ? (toBin - fromBin + n) % n
        : (fromBin - toBin + n) % n;
    if (span <= 1 || span >= n ~/ 2) {
      return;
    }
    for (int k = 1; k < span; k++) {
      final int idx = (fromBin + k * step + n) % n;
      // Never overwrite a bin that already has direct measurements.
      if (_statuses[idx] == HorizonBinStatus.sampled) {
        continue;
      }
      final double t = k / span;
      _altitudes[idx] = _roundTenth(fromAltDeg + (toAltDeg - fromAltDeg) * t);
      _statuses[idx] = HorizonBinStatus.interpolated;
    }
  }

  static double _median(List<double> values) {
    if (values.length == 1) {
      return values.first;
    }
    final List<double> sorted = List<double>.of(values)..sort();
    final int mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) {
      return sorted[mid];
    }
    return _roundTenth((sorted[mid - 1] + sorted[mid]) * 0.5);
  }

  static double _roundTenth(double value) => (value * 10).round() / 10.0;
}
