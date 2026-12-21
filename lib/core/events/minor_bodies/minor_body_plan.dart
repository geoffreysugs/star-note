import 'dart:math' as math;
import 'dart:typed_data';

import '../../astro/astro_engine.dart';
import '../../astro/night.dart';
import '../../astro/twilight_phases.dart';
import '../../astro/types.dart';
import '../../geo/observing_site.dart';
import '../../geo/time_zone_rules.dart';
import '../../plan/tonight_plan.dart' show LocalDate;
import 'kepler_ephemeris.dart';
import 'mpc_elements.dart';

/// Nightly observability summary for one comet or asteroid.
final class MinorBodyNightSummary {
  const MinorBodyNightSummary({
    required this.entry,
    required this.ephemeris,
    required this.peakAltitudeDeg,
    required this.peakAzimuthDeg,
    required this.bestTimeUtc,
    required this.visibleHours,
    required this.aboveHorizon,
  });

  final MinorBodyEntry entry;

  /// Ephemeris evaluated at solar midnight of the observing night.
  final MinorBodyEphemeris ephemeris;

  /// Peak unblocked altitude reached during the dark/night window (degrees).
  final double peakAltitudeDeg;

  /// Azimuth at [bestTimeUtc] (degrees, N=0, E=90).
  final double peakAzimuthDeg;

  /// Instant of highest altitude during the night window (UTC).
  final DateTime bestTimeUtc;

  /// Total hours above both the minimum altitude (10°) and site horizon
  /// obstruction during the night window.
  final double visibleHours;

  /// True when the body rises above the local horizon during the night window.
  final bool aboveHorizon;

  double get magnitude => ephemeris.magnitude;
  double get elongationDeg => ephemeris.elongationDeg;
  bool get isNearSun => ephemeris.isNearSun;
}

/// Evaluates an [MpcCatalog] of comets and asteroids for a given site and
/// observing evening.
abstract final class MinorBodyPlanner {
  /// Default magnitude cutoff for listing minor bodies (covers binoculars and
  /// backyard telescopes up to ~12" aperture).
  static const double defaultMaxMagnitude = 16.0;

  /// Minimum altitude counted toward [MinorBodyNightSummary.visibleHours].
  static const double minObservableAltitudeDeg = 10.0;

  /// Sampling cadence across the night window.
  static const Duration sampleStep = Duration(minutes: 30);

  /// Evaluates all comets and asteroids in [entries] for [site] on
  /// [eveningDate], filtering to objects brighter than [maxMagnitude] and
  /// sorting brightest first (with above-horizon targets prioritized).
  ///
  /// Safe to run in a background isolate.
  static List<MinorBodyNightSummary> evaluateNight({
    required List<MinorBodyEntry> entries,
    required ObservingSite site,
    required LocalDate eveningDate,
    double maxMagnitude = defaultMaxMagnitude,
    bool aboveHorizonOnly = false,
  }) {
    if (entries.isEmpty) {
      return const <MinorBodyNightSummary>[];
    }
    final Observer observer = Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    );
    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final DateTime localNoon = TimeZoneRules.localToUtc(
      zoneId,
      eveningDate.year,
      eveningDate.month,
      eveningDate.day,
      12,
    );
    final NightWindow night = NightWindow.compute(observer, localNoon);
    final DateTime refTime = night.solarMidnight;

    // 1. Compute ephemeris at solar midnight and pre-filter by magnitude.
    final List<({MinorBodyEntry entry, MinorBodyEphemeris ephem})> kept =
        <({MinorBodyEntry entry, MinorBodyEphemeris ephem})>[];
    for (final MinorBodyEntry entry in entries) {
      final MinorBodyEphemeris ephem = KeplerEphemeris.compute(
        entry,
        refTime,
        observer,
      );
      if (ephem.magnitude.isFinite && ephem.magnitude <= maxMagnitude) {
        kept.add((entry: entry, ephem: ephem));
      }
    }
    if (kept.isEmpty) {
      return const <MinorBodyNightSummary>[];
    }

    // 2. Build night sampling grid (darkest period if available, else viewport).
    final ({DateTime from, DateTime to})? darkest = night.darkestPeriod;
    final DateTime start =
        darkest?.from ?? TwilightPhases.defaultViewport(night).start;
    final DateTime end =
        darkest?.to ?? TwilightPhases.defaultViewport(night).end;
    final int stepMinutes = sampleStep.inMinutes;
    final int sampleCount = math.max(
      2,
      (end.difference(start).inMinutes / stepMinutes).ceil() + 1,
    );
    final List<DateTime> times = <DateTime>[
      for (int i = 0; i < sampleCount; i++) start.add(sampleStep * i),
    ];

    // 3. Batch-convert all kept bodies' J2000 coordinates to horizontal across
    //    the night grid (one native FFI call per time step).
    final int n = kept.length;
    final Float64List raArr = Float64List(n);
    final Float64List decArr = Float64List(n);
    for (int k = 0; k < n; k++) {
      raArr[k] = kept[k].ephem.j2000.raHours;
      decArr[k] = kept[k].ephem.j2000.decDeg;
    }

    final List<Float64List> azByStep = <Float64List>[];
    final List<Float64List> altByStep = <Float64List>[];
    for (int i = 0; i < sampleCount; i++) {
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
          AstroEngine.fixedHorizon(raArr, decArr, times[i], observer);
      azByStep.add(h.azimuthDeg);
      altByStep.add(h.altitudeDeg);
    }

    final List<MinorBodyNightSummary> results = <MinorBodyNightSummary>[];
    final double stepHours = sampleStep.inMinutes / 60.0;

    for (int k = 0; k < n; k++) {
      double peakAlt = -90.0;
      double peakAz = 0.0;
      DateTime bestTime = refTime;
      int visibleSteps = 0;
      bool anyUnblockedAboveZero = false;

      for (int i = 0; i < sampleCount; i++) {
        final double alt = altByStep[i][k];
        final double az = azByStep[i][k];
        final double obstruction = site.horizon?.altitudeAt(az) ?? 0.0;
        final double effectiveMin = math.max(
          minObservableAltitudeDeg,
          obstruction,
        );
        if (alt > obstruction && alt > 0) {
          anyUnblockedAboveZero = true;
          if (alt > peakAlt) {
            peakAlt = alt;
            peakAz = az;
            bestTime = times[i];
          }
        }
        if (alt >= effectiveMin) {
          visibleSteps += 1;
        }
      }

      if (aboveHorizonOnly && !anyUnblockedAboveZero) {
        continue;
      }

      // If never above obstruction, still report geometric peak altitude so
      // the user sees why it's not visible.
      if (!anyUnblockedAboveZero) {
        for (int i = 0; i < sampleCount; i++) {
          final double alt = altByStep[i][k];
          if (alt > peakAlt) {
            peakAlt = alt;
            peakAz = azByStep[i][k];
            bestTime = times[i];
          }
        }
      }

      results.add(
        MinorBodyNightSummary(
          entry: kept[k].entry,
          ephemeris: kept[k].ephem,
          peakAltitudeDeg: peakAlt,
          peakAzimuthDeg: peakAz,
          bestTimeUtc: bestTime,
          visibleHours: visibleSteps * stepHours,
          aboveHorizon: anyUnblockedAboveZero,
        ),
      );
    }

    results.sort((MinorBodyNightSummary a, MinorBodyNightSummary b) {
      if (a.aboveHorizon != b.aboveHorizon) {
        return a.aboveHorizon ? -1 : 1;
      }
      final int magCmp = a.magnitude.compareTo(b.magnitude);
      if (magCmp != 0) {
        return magCmp;
      }
      return a.entry.id.compareTo(b.entry.id);
    });
    return results;
  }
}
