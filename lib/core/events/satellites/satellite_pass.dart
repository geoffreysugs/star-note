import 'dart:math' as math;

import '../../astro/types.dart';
import '../../geo/horizon_profile.dart';
import 'satellite_coords.dart';
import 'sgp4.dart';
import 'tle.dart';

/// A single sampled point along a satellite pass trajectory.
final class SatellitePassSample {
  const SatellitePassSample({
    required this.timeUtc,
    required this.azimuthDeg,
    required this.elevationDeg,
    required this.rangeKm,
    required this.sunlit,
    this.obstructed = false,
  });

  final DateTime timeUtc;
  final double azimuthDeg;
  final double elevationDeg;
  final double rangeKm;
  final bool sunlit;

  /// True when the satellite is below the observer's local [HorizonProfile]
  /// mask at this sample's azimuth.
  final bool obstructed;
}

/// A predicted pass of an Earth-orbiting satellite above an observer's horizon.
final class SatellitePass {
  const SatellitePass({
    required this.noradId,
    required this.name,
    required this.isStation,
    required this.riseTimeUtc,
    required this.riseAzimuthDeg,
    required this.maxTimeUtc,
    required this.maxAzimuthDeg,
    required this.maxElevationDeg,
    required this.maxRangeKm,
    required this.setTimeUtc,
    required this.setAzimuthDeg,
    required this.isVisible,
    required this.sunElevationAtPeakDeg,
    required this.tleAgeDays,
    this.visibleStartUtc,
    this.visibleEndUtc,
    this.peakMagnitude,
    this.samples = const <SatellitePassSample>[],
  });

  final int noradId;
  final String name;
  final bool isStation;

  /// Time when the satellite rises above the minimum elevation threshold.
  final DateTime riseTimeUtc;
  final double riseAzimuthDeg;

  /// Time of maximum elevation (culmination).
  final DateTime maxTimeUtc;
  final double maxAzimuthDeg;
  final double maxElevationDeg;

  /// Slant range at maximum elevation (km).
  final double maxRangeKm;

  /// Time when the satellite sets below the minimum elevation threshold.
  final DateTime setTimeUtc;
  final double setAzimuthDeg;

  /// Whether the pass is optically visible: at least one trajectory sample is
  /// simultaneously sunlit, with the observer's Sun below the twilight
  /// threshold, and above both the minimum elevation and local horizon mask.
  final bool isVisible;

  /// First UTC timestamp during the pass when the satellite is simultaneously
  /// sunlit, in dark-enough twilight/night, and unobstructed above the minimum
  /// elevation (null when never observable during the pass).
  final DateTime? visibleStartUtc;

  /// Last UTC timestamp during the pass when the satellite is simultaneously
  /// sunlit, in dark-enough twilight/night, and unobstructed above the minimum
  /// elevation (null when never observable during the pass).
  final DateTime? visibleEndUtc;

  /// Brightest estimated apparent visual magnitude during the observable
  /// portion of the pass (null when not observable).
  final double? peakMagnitude;

  /// Observer's Sun elevation at [maxTimeUtc] (deg).
  final double sunElevationAtPeakDeg;

  /// Age of the source TLE at [maxTimeUtc], in fractional days.
  final double tleAgeDays;

  /// Trajectory samples along the pass (for sky-track rendering).
  final List<SatellitePassSample> samples;

  /// Total pass duration above the minimum elevation threshold.
  Duration get duration => setTimeUtc.difference(riseTimeUtc);

  /// Visible (sunlit) duration, or `Duration.zero` if not visible.
  Duration get visibleDuration =>
      visibleStartUtc != null && visibleEndUtc != null
      ? visibleEndUtc!.difference(visibleStartUtc!)
      : Duration.zero;

  /// Stable identifier for UI expansion state.
  String get id => 'sat-$noradId-${maxTimeUtc.millisecondsSinceEpoch}';
}

/// Predicts upcoming satellite passes using pure-Dart SGP4 propagation.
abstract final class SatellitePassPredictor {
  /// Default minimum elevation for a pass to be reported (degrees).
  static const double defaultMinElevationDeg = 10.0;

  /// Default maximum Sun elevation at the observer for a pass to count as
  /// optically visible (civil twilight = -6°).
  static const double defaultMaxSunElevationDeg = -6.0;

  /// Predicts passes of a single satellite [tle] for [observer] within
  /// `[fromUtc, fromUtc + horizon]`.
  static List<SatellitePass> predictPasses(
    Tle tle,
    Observer observer,
    DateTime fromUtc, {
    Duration horizon = const Duration(days: 7),
    double minElevationDeg = defaultMinElevationDeg,
    bool visibleOnly = true,
    double maxSunElevationDeg = defaultMaxSunElevationDeg,
    HorizonProfile? horizonProfile,
    double? standardMag,
  }) {
    final Sgp4Propagator prop = Sgp4Propagator.fromTle(tle);
    if (prop.initError != Sgp4Error.none) {
      return const <SatellitePass>[];
    }

    final DateTime start = fromUtc.toUtc();
    final DateTime end = start.add(horizon);
    if (!end.isAfter(start)) {
      return const <SatellitePass>[];
    }

    final double stdMag =
        standardMag ?? BrightSatelliteCatalog.standardMagFor(tle.noradId);
    final bool isStation = BrightSatelliteCatalog.isStation(tle.noradId);

    const int stepSec = 30;
    final int totalSec = end.difference(start).inSeconds;
    final List<SatellitePass> passes = <SatellitePass>[];

    double elevAt(DateTime t) {
      final Sgp4State s = prop.propagateUtc(t);
      if (!s.isValid) {
        return -90.0;
      }
      return SatelliteCoords.temeToTopocentric(s, observer, t).elevationDeg;
    }

    bool inPass = false;
    DateTime? prevTime;
    double prevElev = -90.0;
    DateTime? passRise;
    DateTime? passMaxGuess;
    double passMaxElev = -90.0;

    int sec = 0;
    while (sec <= totalSec) {
      final DateTime t = start.add(Duration(seconds: sec));

      // Fast daylight skip when only visible passes are requested: if the Sun
      // is well above twilight, jump forward in 10-minute blocks.
      if (visibleOnly && !inPass) {
        final double sunAlt = SatelliteCoords.sunElevationDeg(observer, t);
        if (sunAlt > maxSunElevationDeg + 6.0) {
          prevTime = null;
          prevElev = -90.0;
          sec += 600;
          continue;
        }
      }

      final double elev = elevAt(t);
      final bool above = elev >= minElevationDeg;

      if (!inPass && above) {
        inPass = true;
        passRise = prevTime != null && prevElev < minElevationDeg
            ? _bisectCrossing(
                prevTime,
                t,
                minElevationDeg,
                rising: true,
                elevAt: elevAt,
              )
            : t;
        passMaxGuess = t;
        passMaxElev = elev;
      } else if (inPass && above) {
        if (elev > passMaxElev) {
          passMaxElev = elev;
          passMaxGuess = t;
        }
      } else if (inPass && !above) {
        final DateTime passSet = _bisectCrossing(
          prevTime!,
          t,
          minElevationDeg,
          rising: false,
          elevAt: elevAt,
        );
        final SatellitePass? built = _buildPass(
          tle: tle,
          prop: prop,
          observer: observer,
          riseUtc: passRise!,
          maxGuessUtc: passMaxGuess!,
          setUtc: passSet,
          minElevationDeg: minElevationDeg,
          visibleOnly: visibleOnly,
          maxSunElevationDeg: maxSunElevationDeg,
          horizonProfile: horizonProfile,
          stdMag: stdMag,
          isStation: isStation,
          elevAt: elevAt,
        );
        if (built != null) {
          passes.add(built);
        }
        inPass = false;
        passRise = null;
        passMaxGuess = null;
        passMaxElev = -90.0;
      }

      prevTime = t;
      prevElev = elev;
      sec += stepSec;
    }

    // Handle a pass still above the threshold at the end of the window.
    if (inPass && passRise != null && passMaxGuess != null) {
      final SatellitePass? built = _buildPass(
        tle: tle,
        prop: prop,
        observer: observer,
        riseUtc: passRise,
        maxGuessUtc: passMaxGuess,
        setUtc: end,
        minElevationDeg: minElevationDeg,
        visibleOnly: visibleOnly,
        maxSunElevationDeg: maxSunElevationDeg,
        horizonProfile: horizonProfile,
        stdMag: stdMag,
        isStation: isStation,
        elevAt: elevAt,
      );
      if (built != null) {
        passes.add(built);
      }
    }

    return passes;
  }

  /// Predicts passes across a list of satellites, sorted chronologically by
  /// [SatellitePass.riseTimeUtc].
  static List<SatellitePass> predictCatalogPasses(
    List<Tle> catalog,
    Observer observer,
    DateTime fromUtc, {
    Duration horizon = const Duration(days: 7),
    double minElevationDeg = defaultMinElevationDeg,
    bool visibleOnly = true,
    double maxSunElevationDeg = defaultMaxSunElevationDeg,
    HorizonProfile? horizonProfile,
  }) {
    final List<SatellitePass> all = <SatellitePass>[];
    for (final Tle tle in catalog) {
      if (!tle.isNearEarth) {
        continue;
      }
      all.addAll(
        predictPasses(
          tle,
          observer,
          fromUtc,
          horizon: horizon,
          minElevationDeg: minElevationDeg,
          visibleOnly: visibleOnly,
          maxSunElevationDeg: maxSunElevationDeg,
          horizonProfile: horizonProfile,
        ),
      );
    }
    all.sort(
      (SatellitePass a, SatellitePass b) =>
          a.riseTimeUtc.compareTo(b.riseTimeUtc),
    );
    return all;
  }

  static SatellitePass? _buildPass({
    required Tle tle,
    required Sgp4Propagator prop,
    required Observer observer,
    required DateTime riseUtc,
    required DateTime maxGuessUtc,
    required DateTime setUtc,
    required double minElevationDeg,
    required bool visibleOnly,
    required double maxSunElevationDeg,
    required HorizonProfile? horizonProfile,
    required double stdMag,
    required bool isStation,
    required double Function(DateTime) elevAt,
  }) {
    // Refine maximum elevation time using golden-section search within ±30s.
    final DateTime lo = maxGuessUtc.subtract(const Duration(seconds: 30));
    final DateTime hi = maxGuessUtc.add(const Duration(seconds: 30));
    final DateTime clampLo = lo.isBefore(riseUtc) ? riseUtc : lo;
    final DateTime clampHi = hi.isAfter(setUtc) ? setUtc : hi;
    final DateTime maxUtc = _goldenMax(clampLo, clampHi, elevAt);

    final Sgp4State riseState = prop.propagateUtc(riseUtc);
    final Sgp4State maxState = prop.propagateUtc(maxUtc);
    final Sgp4State setState = prop.propagateUtc(setUtc);
    if (!riseState.isValid || !maxState.isValid || !setState.isValid) {
      return null;
    }

    final TopocentricLookAngle riseLook = SatelliteCoords.temeToTopocentric(
      riseState,
      observer,
      riseUtc,
    );
    final TopocentricLookAngle maxLook = SatelliteCoords.temeToTopocentric(
      maxState,
      observer,
      maxUtc,
    );
    final TopocentricLookAngle setLook = SatelliteCoords.temeToTopocentric(
      setState,
      observer,
      setUtc,
    );

    if (maxLook.elevationDeg < minElevationDeg) {
      return null;
    }

    // When non-visible passes are also requested, preserve the peak-elevation
    // horizon mask check so passes completely below the local horizon at peak
    // are skipped. For visibleOnly passes, obstruction is enforced per sample
    // simultaneously with sunlight and twilight darkness below.
    if (!visibleOnly && horizonProfile != null) {
      final double maskDeg = horizonProfile.altitudeAt(maxLook.azimuthDeg);
      if (maxLook.elevationDeg < maskDeg) {
        return null;
      }
    }

    final Vec3 peakSun = SatelliteCoords.sunEciKm(maxUtc);
    final double sunAltAtPeak = SatelliteCoords.sunElevationDeg(
      observer,
      maxUtc,
      sunEci: peakSun,
    );

    // Sample the pass for trajectory plot, observable window, and brightest
    // magnitude. A sample is observable only when sunlit, observer twilight is
    // dark enough, and the satellite is above both minElevationDeg and any
    // local horizon mask at that sample's azimuth.
    final int durSec = math.max(1, setUtc.difference(riseUtc).inSeconds);
    const int sampleCount = 24;
    final List<SatellitePassSample> samples = <SatellitePassSample>[];
    DateTime? visStart;
    DateTime? visEnd;
    double? bestMag;

    for (int i = 0; i <= sampleCount; i++) {
      final DateTime st = riseUtc.add(
        Duration(milliseconds: (durSec * 1000 * i) ~/ sampleCount),
      );
      final Sgp4State state = prop.propagateUtc(st);
      if (!state.isValid) {
        continue;
      }
      final TopocentricLookAngle look = SatelliteCoords.temeToTopocentric(
        state,
        observer,
        st,
      );
      final bool sunlit = SatelliteCoords.isSatelliteSunlit(
        state,
        st,
        sunEci: peakSun,
      );
      final double maskDeg = horizonProfile?.altitudeAt(look.azimuthDeg) ?? 0.0;
      final bool obstructed =
          horizonProfile != null && look.elevationDeg < maskDeg;
      final double minRequiredElev = math.max(minElevationDeg, maskDeg);
      final double sunAlt = SatelliteCoords.sunElevationDeg(
        observer,
        st,
        sunEci: peakSun,
      );
      final bool observable =
          sunlit &&
          sunAlt <= maxSunElevationDeg &&
          look.elevationDeg >= minRequiredElev;

      samples.add(
        SatellitePassSample(
          timeUtc: st,
          azimuthDeg: look.azimuthDeg,
          elevationDeg: look.elevationDeg,
          rangeKm: look.rangeKm,
          sunlit: sunlit,
          obstructed: obstructed,
        ),
      );
      if (observable) {
        visStart ??= st;
        visEnd = st;
        final double mag = SatelliteCoords.estimateVisualMagnitude(
          standardMag: stdMag,
          rangeKm: look.rangeKm,
          elevationDeg: look.elevationDeg,
          sat: state,
          observer: observer,
          utc: st,
          sunEci: peakSun,
        );
        if (bestMag == null || mag < bestMag) {
          bestMag = mag;
        }
      }
    }

    final bool isVisible = visStart != null && visEnd != null;
    if (visibleOnly && !isVisible) {
      return null;
    }

    return SatellitePass(
      noradId: tle.noradId,
      name: tle.name,
      isStation: isStation,
      riseTimeUtc: riseUtc,
      riseAzimuthDeg: riseLook.azimuthDeg,
      maxTimeUtc: maxUtc,
      maxAzimuthDeg: maxLook.azimuthDeg,
      maxElevationDeg: maxLook.elevationDeg,
      maxRangeKm: maxLook.rangeKm,
      setTimeUtc: setUtc,
      setAzimuthDeg: setLook.azimuthDeg,
      isVisible: isVisible,
      visibleStartUtc: visStart,
      visibleEndUtc: visEnd,
      peakMagnitude: bestMag,
      sunElevationAtPeakDeg: sunAltAtPeak,
      tleAgeDays: tle.ageDaysAt(maxUtc),
      samples: List<SatellitePassSample>.unmodifiable(samples),
    );
  }

  static DateTime _bisectCrossing(
    DateTime a,
    DateTime b,
    double thresholdDeg, {
    required bool rising,
    required double Function(DateTime) elevAt,
  }) {
    int loMs = a.millisecondsSinceEpoch;
    int hiMs = b.millisecondsSinceEpoch;
    for (int i = 0; i < 16 && hiMs - loMs > 500; i++) {
      final int midMs = (loMs + hiMs) ~/ 2;
      final double e = elevAt(
        DateTime.fromMillisecondsSinceEpoch(midMs, isUtc: true),
      );
      final bool above = e >= thresholdDeg;
      if (rising ? above : !above) {
        hiMs = midMs;
      } else {
        loMs = midMs;
      }
    }
    return DateTime.fromMillisecondsSinceEpoch((loMs + hiMs) ~/ 2, isUtc: true);
  }

  static DateTime _goldenMax(
    DateTime a,
    DateTime b,
    double Function(DateTime) elevAt,
  ) {
    const double invPhi = 0.6180339887498949;
    double lo = a.millisecondsSinceEpoch.toDouble();
    double hi = b.millisecondsSinceEpoch.toDouble();
    if (hi <= lo) {
      return a;
    }
    double c = hi - invPhi * (hi - lo);
    double d = lo + invPhi * (hi - lo);
    double fc = elevAt(
      DateTime.fromMillisecondsSinceEpoch(c.round(), isUtc: true),
    );
    double fd = elevAt(
      DateTime.fromMillisecondsSinceEpoch(d.round(), isUtc: true),
    );
    for (int i = 0; i < 18 && (hi - lo) > 500.0; i++) {
      if (fc < fd) {
        lo = c;
        c = d;
        fc = fd;
        d = lo + invPhi * (hi - lo);
        fd = elevAt(
          DateTime.fromMillisecondsSinceEpoch(d.round(), isUtc: true),
        );
      } else {
        hi = d;
        d = c;
        fd = fc;
        c = hi - invPhi * (hi - lo);
        fc = elevAt(
          DateTime.fromMillisecondsSinceEpoch(c.round(), isUtc: true),
        );
      }
    }
    return DateTime.fromMillisecondsSinceEpoch(
      ((lo + hi) * 0.5).round(),
      isUtc: true,
    );
  }
}
