import 'dart:math' as math;
import 'dart:typed_data';

import '../astro/astro_engine.dart';
import '../astro/night.dart';
import '../astro/types.dart';
import '../geo/horizon_profile.dart';
import '../geo/observing_site.dart';
import '../geo/time_zone_rules.dart';
import '../sky/sky_brightness.dart';
import 'tonight_plan.dart' show LocalDate;

/// Overall suitability of a night for Milky Way core observation or imaging.
enum MilkyWayRating {
  /// High core in dark sky, long window, little/no moonlight, low light pollution.
  excellent,

  /// Solid core window with manageable moonlight or moderate sky glow.
  good,

  /// Short or low window, noticeable moonlight, or bright sky.
  fair,

  /// Very brief window, heavy moonlight, or core barely clears the horizon.
  poor,

  /// Core never rises above the usable horizon during dark sky (or polar day).
  notVisible,
}

/// Side of the sky where the Milky Way core sits during an arch window.
enum MilkyWayArchDirection {
  /// Core is in the eastern sky (azimuth < 180°), classic rising arch.
  rising,

  /// Core is in the western sky (azimuth >= 180°), classic setting arch.
  setting,
}

/// Galactic reference coordinates in J2000 (IAU 1958 rotated to J2000).
abstract final class GalacticCoordinates {
  /// North Galactic Pole right ascension (J2000, degrees).
  static const double ngpRaDeg = 192.85948;

  /// North Galactic Pole declination (J2000, degrees).
  static const double ngpDecDeg = 27.12825;

  /// Galactic longitude of the North Celestial Pole (degrees).
  static const double lNcpDeg = 122.93192;

  /// Galactic Centre (Sgr A*) right ascension (J2000, hours).
  static const double coreRaHours = 17.761122;

  /// Galactic Centre (Sgr A*) declination (J2000, degrees).
  static const double coreDecDeg = -29.007806;

  /// Converts a point on the galactic equator (`b = 0`) at longitude [lDeg]
  /// into J2000 equatorial coordinates.
  static Equatorial equatorPointJ2000(double lDeg) {
    final double dL = _rad(lNcpDeg - lDeg);
    final double ngpDec = _rad(ngpDecDeg);
    final double sinDec = math.cos(ngpDec) * math.cos(dL);
    final double decRad = math.asin(sinDec.clamp(-1.0, 1.0));
    final double y = math.sin(dL);
    final double x = -math.sin(ngpDec) * math.cos(dL);
    double raDeg = ngpRaDeg + _deg(math.atan2(y, x));
    raDeg = (raDeg % 360 + 360) % 360;
    return Equatorial(raDeg / 15.0, _deg(decRad));
  }
}

/// One time sample along the night for the Milky Way core and arch.
class MilkyWaySample {
  const MilkyWaySample({
    required this.timeUtc,
    required this.coreAltDeg,
    required this.coreAzDeg,
    required this.horizonAltDeg,
    required this.archPeakAltDeg,
    required this.sunAltDeg,
    required this.moonAltDeg,
    required this.moonIllumination,
    required this.moonSeparationDeg,
    required this.isDarkSky,
    required this.isCoreVisible,
    required this.archScore,
  });

  final DateTime timeUtc;
  final double coreAltDeg;
  final double coreAzDeg;

  /// Local horizon obstruction at [coreAzDeg] (0° when no profile is set).
  final double horizonAltDeg;

  /// Highest altitude reached by the galactic equator circle at this moment
  /// (`90° - |NGP altitude|`).
  final double archPeakAltDeg;
  final double sunAltDeg;
  final double moonAltDeg;
  final double moonIllumination;
  final double moonSeparationDeg;
  final bool isDarkSky;

  /// True during dark sky when the core is above both [horizonAltDeg] and the
  /// minimum usable altitude threshold.
  final bool isCoreVisible;

  /// 0–100 score for wide-field Milky Way arch panoramas.
  final double archScore;
}

/// Best contiguous dark-sky observing window for the Milky Way core.
class MilkyWayCoreWindow {
  const MilkyWayCoreWindow({
    required this.fromUtc,
    required this.toUtc,
    required this.peakTimeUtc,
    required this.peakAltDeg,
    required this.peakAzDeg,
    required this.moonBelowHorizonFraction,
    required this.meanMoonlight,
    required this.minMoonSeparationDeg,
  });

  final DateTime fromUtc;
  final DateTime toUtc;
  final DateTime peakTimeUtc;
  final double peakAltDeg;
  final double peakAzDeg;

  /// Fraction (0–1) of the window during which the Moon is below the horizon.
  final double moonBelowHorizonFraction;

  /// Mean effective moonlight (0–1) across the window, counting each sample as
  /// `moonIllumination` when the Moon is above the horizon and `0` otherwise.
  final double meanMoonlight;

  /// Closest angular separation between the Moon and core while the Moon is up.
  final double minMoonSeparationDeg;

  Duration get duration => toUtc.difference(fromUtc);
}

/// Best contiguous dark-sky window for a wide-field Milky Way arch panorama.
class MilkyWayArchWindow {
  const MilkyWayArchWindow({
    required this.fromUtc,
    required this.toUtc,
    required this.peakTimeUtc,
    required this.archPeakAltDeg,
    required this.coreAltAtPeakDeg,
    required this.coreAzAtPeakDeg,
    required this.direction,
    required this.score,
  });

  final DateTime fromUtc;
  final DateTime toUtc;
  final DateTime peakTimeUtc;
  final double archPeakAltDeg;
  final double coreAltAtPeakDeg;
  final double coreAzAtPeakDeg;
  final MilkyWayArchDirection direction;

  /// Peak 0–100 arch suitability score in this window.
  final double score;

  Duration get duration => toUtc.difference(fromUtc);
}

/// Complete Milky Way planning report for a single night.
class MilkyWayNightPlan {
  const MilkyWayNightPlan({
    required this.date,
    required this.night,
    required this.latitudeDeg,
    required this.samples,
    required this.rating,
    required this.moonIlluminationAtMidnight,
    required this.neverRises,
    required this.isPolarDay,
    this.coreRiseUtc,
    this.coreRiseAzDeg,
    this.coreTransitUtc,
    this.coreTransitAltDeg,
    this.coreSetUtc,
    this.coreSetAzDeg,
    this.coreDarkWindow,
    this.archWindow,
    this.bortle,
  });

  final LocalDate date;
  final NightWindow night;
  final double latitudeDeg;
  final List<MilkyWaySample> samples;
  final MilkyWayRating rating;

  /// Illuminated fraction of the Moon (0–1) at solar midnight.
  final double moonIlluminationAtMidnight;

  /// True when the galactic core stays below 0° for the entire 24-hour window.
  final bool neverRises;
  final bool isPolarDay;

  final DateTime? coreRiseUtc;
  final double? coreRiseAzDeg;
  final DateTime? coreTransitUtc;
  final double? coreTransitAltDeg;
  final DateTime? coreSetUtc;
  final double? coreSetAzDeg;

  final MilkyWayCoreWindow? coreDarkWindow;
  final MilkyWayArchWindow? archWindow;

  /// Optional Bortle class (1–9) of the site.
  final int? bortle;

  /// Duration of the usable dark-sky core window, or [Duration.zero].
  Duration get coreDarkDuration => coreDarkWindow?.duration ?? Duration.zero;
}

/// Monthly Milky Way season summary entry (sampled at the darkest nearby night).
class MilkyWayMonthSummary {
  const MilkyWayMonthSummary({
    required this.year,
    required this.month,
    required this.sampleDate,
    required this.rating,
    required this.coreDarkHours,
    required this.peakAltDeg,
    this.coreRiseUtc,
    this.archWindow,
  });

  final int year;
  final int month;
  final LocalDate sampleDate;
  final MilkyWayRating rating;
  final double coreDarkHours;
  final double peakAltDeg;
  final DateTime? coreRiseUtc;
  final MilkyWayArchWindow? archWindow;
}

/// Pure-Dart Milky Way core and arch guide calculator backed by [AstroEngine].
abstract final class MilkyWayGuide {
  /// Default minimum core altitude for a usable dark-sky window (degrees).
  static const double defaultCoreMinAltDeg = 10.0;

  /// Minimum arch score considered worth showing as a recommended arch window.
  static const double minArchScoreThreshold = 45.0;

  /// Precomputed J2000 coordinates for `[core, NGP]`.
  static final Float64List _raHours = Float64List.fromList(const <double>[
    GalacticCoordinates.coreRaHours,
    GalacticCoordinates.ngpRaDeg / 15.0,
  ]);
  static final Float64List _decDeg = Float64List.fromList(const <double>[
    GalacticCoordinates.coreDecDeg,
    GalacticCoordinates.ngpDecDeg,
  ]);

  /// Computes a [MilkyWayNightPlan] for [site] on local evening [date].
  static MilkyWayNightPlan computeNight(
    ObservingSite site,
    LocalDate date, {
    SkyBrightness? skyBrightness,
    double coreMinAltDeg = defaultCoreMinAltDeg,
    Duration step = const Duration(minutes: 10),
  }) {
    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final DateTime noonUtc = TimeZoneRules.localToUtc(
      zoneId,
      date.year,
      date.month,
      date.day,
      12,
    );
    final Observer observer = Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    );
    return computeNightForObserver(
      observer: observer,
      date: date,
      startUtc: noonUtc,
      horizon: site.horizon,
      skyBrightness: skyBrightness,
      coreMinAltDeg: coreMinAltDeg,
      step: step,
    );
  }

  /// Lower-level entry point useful for tests and isolates.
  static MilkyWayNightPlan computeNightForObserver({
    required Observer observer,
    required LocalDate date,
    required DateTime startUtc,
    HorizonProfile? horizon,
    SkyBrightness? skyBrightness,
    double coreMinAltDeg = defaultCoreMinAltDeg,
    Duration step = const Duration(minutes: 10),
  }) {
    final NightWindow night = NightWindow.compute(observer, startUtc);
    final ({DateTime from, DateTime to})? darkest = night.darkestPeriod;
    final double midnightIllum = MoonState.at(
      night.solarMidnight,
      observer,
    ).illuminatedFraction;

    final int totalMinutes = const Duration(hours: 24).inMinutes;
    final int stepMinutes = math.max(5, step.inMinutes);
    final List<MilkyWaySample> samples = <MilkyWaySample>[];

    double maxCoreAlt = -90.0;
    int peakIndex = -1;
    DateTime? transitUtc;
    DateTime? riseUtc;
    double? riseAz;
    DateTime? setUtc;
    double? setAz;

    MilkyWaySample? prev;
    for (int m = 0; m <= totalMinutes; m += stepMinutes) {
      final DateTime t = night.start.add(Duration(minutes: m));
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) pos =
          AstroEngine.fixedHorizon(_raHours, _decDeg, t, observer);
      final double coreAz = pos.azimuthDeg[0];
      final double coreAlt = pos.altitudeDeg[0];
      final double ngpAlt = pos.altitudeDeg[1];
      final double archPeakAlt = (90.0 - ngpAlt.abs()).clamp(0.0, 90.0);
      final double horizonAlt = horizon?.altitudeAt(coreAz) ?? 0.0;

      final double sunAlt = AstroEngine.position(
        Body.sun,
        t,
        observer,
        refraction: false,
      ).horizontal.altitudeDeg;

      final MoonState moon = MoonState.at(t, observer);
      final double moonAlt = moon.position.horizontal.altitudeDeg;
      final double moonIllum = moon.illuminatedFraction;
      final double moonSep = angularSeparationDeg(
        moon.position.j2000,
        const Equatorial(
          GalacticCoordinates.coreRaHours,
          GalacticCoordinates.coreDecDeg,
        ),
      );

      final bool isDarkSky =
          darkest != null &&
          !t.isBefore(darkest.from) &&
          !t.isAfter(darkest.to) &&
          sunAlt <= -12.0;

      final double requiredAlt = math.max(coreMinAltDeg, horizonAlt);
      final bool isCoreVisible = isDarkSky && coreAlt >= requiredAlt;

      final double archScore = _scoreArch(
        isDarkSky: isDarkSky,
        sunAltDeg: sunAlt,
        coreAltDeg: coreAlt,
        horizonAltDeg: horizonAlt,
        archPeakAltDeg: archPeakAlt,
        moonAltDeg: moonAlt,
        moonIllumination: moonIllum,
      );

      final MilkyWaySample sample = MilkyWaySample(
        timeUtc: t,
        coreAltDeg: coreAlt,
        coreAzDeg: coreAz,
        horizonAltDeg: horizonAlt,
        archPeakAltDeg: archPeakAlt,
        sunAltDeg: sunAlt,
        moonAltDeg: moonAlt,
        moonIllumination: moonIllum,
        moonSeparationDeg: moonSep,
        isDarkSky: isDarkSky,
        isCoreVisible: isCoreVisible,
        archScore: archScore,
      );
      samples.add(sample);

      if (coreAlt > maxCoreAlt) {
        maxCoreAlt = coreAlt;
        peakIndex = samples.length - 1;
        transitUtc = t;
      }

      if (prev != null) {
        if (riseUtc == null && prev.coreAltDeg < 0.0 && coreAlt >= 0.0) {
          final ({DateTime time, double az}) cross = _interpolateCrossing(
            prev,
            sample,
            0.0,
          );
          riseUtc = cross.time;
          riseAz = cross.az;
        }
        if (setUtc == null && prev.coreAltDeg >= 0.0 && coreAlt < 0.0) {
          final ({DateTime time, double az}) cross = _interpolateCrossing(
            prev,
            sample,
            0.0,
          );
          setUtc = cross.time;
          setAz = cross.az;
        }
      }
      prev = sample;
    }

    if (peakIndex > 0 && peakIndex < samples.length - 1) {
      final MilkyWaySample a = samples[peakIndex - 1];
      final MilkyWaySample b = samples[peakIndex];
      final MilkyWaySample c = samples[peakIndex + 1];
      final double denom = a.coreAltDeg - 2.0 * b.coreAltDeg + c.coreAltDeg;
      if (denom < -1e-12) {
        final double delta = (0.5 * (a.coreAltDeg - c.coreAltDeg) / denom)
            .clamp(-0.5, 0.5);
        final int dtMs = c.timeUtc.difference(b.timeUtc).inMilliseconds;
        transitUtc = b.timeUtc.add(
          Duration(milliseconds: (dtMs * delta).round()),
        );
        maxCoreAlt =
            b.coreAltDeg - 0.25 * (a.coreAltDeg - c.coreAltDeg) * delta;
      }
    }

    final bool neverRises = maxCoreAlt < 0.0;
    final bool isPolarDay = night.darkness == Darkness.polarDay;

    final MilkyWayCoreWindow? coreWindow = isPolarDay || neverRises
        ? null
        : _extractBestCoreWindow(samples);
    final MilkyWayArchWindow? archWindow = isPolarDay || neverRises
        ? null
        : _extractBestArchWindow(samples);

    final MilkyWayRating rating = _rateNight(
      isPolarDay: isPolarDay,
      neverRises: neverRises,
      darkness: night.darkness,
      coreWindow: coreWindow,
      bortle: skyBrightness?.bortle,
    );

    return MilkyWayNightPlan(
      date: date,
      night: night,
      latitudeDeg: observer.latitudeDeg,
      samples: samples,
      rating: rating,
      moonIlluminationAtMidnight: midnightIllum,
      neverRises: neverRises,
      isPolarDay: isPolarDay,
      coreRiseUtc: riseUtc,
      coreRiseAzDeg: riseAz,
      coreTransitUtc: neverRises ? null : transitUtc,
      coreTransitAltDeg: neverRises ? null : maxCoreAlt,
      coreSetUtc: setUtc,
      coreSetAzDeg: setAz,
      coreDarkWindow: coreWindow,
      archWindow: archWindow,
      bortle: skyBrightness?.bortle,
    );
  }

  /// Computes a 12-month season overview starting from the month of
  /// [startDate]. Each month picks the day near the 15th with the darkest
  /// moon (within ±14 days, snapped to the actual new moon window).
  static List<MilkyWayMonthSummary> computeYearOverview(
    ObservingSite site,
    LocalDate startDate, {
    SkyBrightness? skyBrightness,
    double coreMinAltDeg = defaultCoreMinAltDeg,
  }) {
    final List<MilkyWayMonthSummary> out = <MilkyWayMonthSummary>[];
    for (int i = 0; i < 12; i++) {
      final int totalMonth = (startDate.month - 1) + i;
      final int year = startDate.year + totalMonth ~/ 12;
      final int month = (totalMonth % 12) + 1;
      final LocalDate anchor = _pickNewMoonDateInMonth(year, month);
      final MilkyWayNightPlan plan = computeNight(
        site,
        anchor,
        skyBrightness: skyBrightness,
        coreMinAltDeg: coreMinAltDeg,
        step: const Duration(minutes: 20),
      );
      out.add(
        MilkyWayMonthSummary(
          year: year,
          month: month,
          sampleDate: anchor,
          rating: plan.rating,
          coreDarkHours: plan.coreDarkDuration.inMinutes / 60.0,
          peakAltDeg: plan.coreTransitAltDeg ?? 0.0,
          coreRiseUtc: plan.coreRiseUtc,
          archWindow: plan.archWindow,
        ),
      );
    }
    return out;
  }

  static LocalDate _pickNewMoonDateInMonth(int year, int month) {
    final DateTime monthStart = DateTime.utc(year, month, 1, 12);
    final int daysInMonth = DateTime.utc(
      year,
      month + 1,
    ).difference(DateTime.utc(year, month)).inDays;
    DateTime best = DateTime.utc(year, month, 15, 12);
    double lowestIllum = 2.0;
    for (int d = 1; d <= daysInMonth; d += 2) {
      final DateTime t = monthStart.add(Duration(days: d - 1));
      final double phase = AstroEngine.moonPhaseDeg(t);
      final double illum = 0.5 * (1.0 - math.cos(_rad(phase)));
      if (illum < lowestIllum) {
        lowestIllum = illum;
        best = t;
      }
    }
    return LocalDate(best.year, best.month, best.day);
  }

  static ({DateTime time, double az}) _interpolateCrossing(
    MilkyWaySample a,
    MilkyWaySample b,
    double targetAlt,
  ) {
    final double denom = b.coreAltDeg - a.coreAltDeg;
    final double f = denom.abs() < 1e-9
        ? 0.5
        : ((targetAlt - a.coreAltDeg) / denom).clamp(0.0, 1.0);
    final int dtMs = b.timeUtc.difference(a.timeUtc).inMilliseconds;
    final DateTime t = a.timeUtc.add(
      Duration(milliseconds: (dtMs * f).round()),
    );
    double dAz = b.coreAzDeg - a.coreAzDeg;
    if (dAz > 180) {
      dAz -= 360;
    } else if (dAz < -180) {
      dAz += 360;
    }
    final double az = ((a.coreAzDeg + dAz * f) % 360 + 360) % 360;
    return (time: t, az: az);
  }

  static double _scoreArch({
    required bool isDarkSky,
    required double sunAltDeg,
    required double coreAltDeg,
    required double horizonAltDeg,
    required double archPeakAltDeg,
    required double moonAltDeg,
    required double moonIllumination,
  }) {
    if (!isDarkSky || sunAltDeg > -12.0) {
      return 0.0;
    }
    if (coreAltDeg < math.max(0.0, horizonAltDeg)) {
      return 0.0;
    }
    if (archPeakAltDeg < 18.0 || archPeakAltDeg > 78.0) {
      return 0.0;
    }

    // Ideal arch peak altitude is around 42° (dramatic curve over horizon).
    final double peakScore;
    if (archPeakAltDeg >= 32.0 && archPeakAltDeg <= 56.0) {
      peakScore = 45.0;
    } else if (archPeakAltDeg < 32.0) {
      peakScore = 45.0 * ((archPeakAltDeg - 18.0) / 14.0).clamp(0.0, 1.0);
    } else {
      peakScore = 45.0 * ((78.0 - archPeakAltDeg) / 22.0).clamp(0.0, 1.0);
    }

    // Ideal core altitude for a panorama arch is low-to-mid (5°–30°).
    final double coreScore;
    if (coreAltDeg >= 5.0 && coreAltDeg <= 30.0) {
      coreScore = 30.0;
    } else if (coreAltDeg < 5.0) {
      coreScore = 30.0 * (coreAltDeg / 5.0).clamp(0.0, 1.0);
    } else if (coreAltDeg <= 50.0) {
      coreScore = 30.0 * ((50.0 - coreAltDeg) / 20.0).clamp(0.0, 1.0);
    } else {
      coreScore = 0.0;
    }

    // Darkness & moon contribution (up to 25 points).
    final double twilightFactor = sunAltDeg <= -18.0 ? 1.0 : 0.7;
    final double moonPenalty = moonAltDeg <= 0.0
        ? 0.0
        : (moonIllumination * 22.0).clamp(0.0, 22.0);
    final double darkScore = math.max(0.0, 25.0 * twilightFactor - moonPenalty);

    return (peakScore + coreScore + darkScore).clamp(0.0, 100.0);
  }

  static MilkyWayCoreWindow? _extractBestCoreWindow(
    List<MilkyWaySample> samples,
  ) {
    List<MilkyWaySample> bestRun = const <MilkyWaySample>[];
    final List<MilkyWaySample> current = <MilkyWaySample>[];

    void commit() {
      if (current.length > bestRun.length) {
        bestRun = List<MilkyWaySample>.of(current);
      }
      current.clear();
    }

    for (final MilkyWaySample s in samples) {
      if (s.isCoreVisible) {
        current.add(s);
      } else if (current.isNotEmpty) {
        commit();
      }
    }
    if (current.isNotEmpty) {
      commit();
    }
    if (bestRun.length < 2) {
      return null;
    }

    MilkyWaySample peak = bestRun.first;
    int moonBelowCount = 0;
    double moonlightSum = 0.0;
    double minMoonSep = 180.0;
    for (final MilkyWaySample s in bestRun) {
      if (s.coreAltDeg > peak.coreAltDeg) {
        peak = s;
      }
      if (s.moonAltDeg <= 0.0) {
        moonBelowCount++;
      } else {
        moonlightSum += s.moonIllumination;
        if (s.moonSeparationDeg < minMoonSep) {
          minMoonSep = s.moonSeparationDeg;
        }
      }
    }

    return MilkyWayCoreWindow(
      fromUtc: bestRun.first.timeUtc,
      toUtc: bestRun.last.timeUtc,
      peakTimeUtc: peak.timeUtc,
      peakAltDeg: peak.coreAltDeg,
      peakAzDeg: peak.coreAzDeg,
      moonBelowHorizonFraction: moonBelowCount / bestRun.length,
      meanMoonlight: (moonlightSum / bestRun.length).clamp(0.0, 1.0),
      minMoonSeparationDeg: moonBelowCount == bestRun.length
          ? 180.0
          : minMoonSep,
    );
  }

  static MilkyWayArchWindow? _extractBestArchWindow(
    List<MilkyWaySample> samples,
  ) {
    List<MilkyWaySample> bestRun = const <MilkyWaySample>[];
    double bestPeakScore = 0.0;
    final List<MilkyWaySample> current = <MilkyWaySample>[];
    double currentPeakScore = 0.0;

    void commit() {
      if (current.length >= 2 && currentPeakScore > bestPeakScore) {
        bestRun = List<MilkyWaySample>.of(current);
        bestPeakScore = currentPeakScore;
      }
      current.clear();
      currentPeakScore = 0.0;
    }

    for (final MilkyWaySample s in samples) {
      if (s.archScore >= minArchScoreThreshold) {
        current.add(s);
        if (s.archScore > currentPeakScore) {
          currentPeakScore = s.archScore;
        }
      } else if (current.isNotEmpty) {
        commit();
      }
    }
    if (current.isNotEmpty) {
      commit();
    }
    if (bestRun.length < 2) {
      return null;
    }

    MilkyWaySample peak = bestRun.first;
    for (final MilkyWaySample s in bestRun) {
      if (s.archScore > peak.archScore) {
        peak = s;
      }
    }

    return MilkyWayArchWindow(
      fromUtc: bestRun.first.timeUtc,
      toUtc: bestRun.last.timeUtc,
      peakTimeUtc: peak.timeUtc,
      archPeakAltDeg: peak.archPeakAltDeg,
      coreAltAtPeakDeg: peak.coreAltDeg,
      coreAzAtPeakDeg: peak.coreAzDeg,
      direction: peak.coreAzDeg < 180.0
          ? MilkyWayArchDirection.rising
          : MilkyWayArchDirection.setting,
      score: peak.archScore,
    );
  }

  static MilkyWayRating _rateNight({
    required bool isPolarDay,
    required bool neverRises,
    required Darkness darkness,
    required MilkyWayCoreWindow? coreWindow,
    required int? bortle,
  }) {
    if (isPolarDay || neverRises || coreWindow == null) {
      return MilkyWayRating.notVisible;
    }
    double score = 0.0;
    final double hours = coreWindow.duration.inMinutes / 60.0;
    score += (hours / 4.0).clamp(0.0, 1.0) * 35.0;
    score += ((coreWindow.peakAltDeg - 10.0) / 35.0).clamp(0.0, 1.0) * 25.0;
    score += (1.0 - coreWindow.meanMoonlight).clamp(0.0, 1.0) * 30.0;
    if (darkness == Darkness.astronomical) {
      score += 10.0;
    } else if (darkness == Darkness.nautical) {
      score += 4.0;
    }
    if (bortle != null) {
      if (bortle >= 7) {
        score -= 22.0;
      } else if (bortle >= 5) {
        score -= 10.0;
      }
    }
    MilkyWayRating rating = switch (score) {
      >= 75 => MilkyWayRating.excellent,
      >= 55 => MilkyWayRating.good,
      >= 35 => MilkyWayRating.fair,
      _ => MilkyWayRating.poor,
    };
    if (coreWindow.meanMoonlight >= 0.8 &&
        rating.index < MilkyWayRating.poor.index) {
      rating = MilkyWayRating.poor;
    } else if (coreWindow.meanMoonlight >= 0.5 &&
        rating.index < MilkyWayRating.fair.index) {
      rating = MilkyWayRating.fair;
    }
    return rating;
  }
}

double _rad(double deg) => deg * math.pi / 180.0;
double _deg(double rad) => rad * 180.0 / math.pi;
