// Annual major meteor showers (IMO Working List parameters), peak timing via
// solar longitude, and local moonlight/radiant-altitude rate estimation.

import 'dart:math' as math;
import 'dart:typed_data';

import '../astro/astro_engine.dart';
import '../astro/night.dart';
import '../astro/types.dart';
import '../sky/sky_brightness.dart';
import '../sky/sky_model.dart';

/// Qualitative moonlight interference level for a meteor shower peak night.
enum MoonInterference {
  /// New / thin crescent Moon or Moon below the horizon for most of the night.
  minimal,

  /// Quarter Moon or Moon up for part of the dark night.
  moderate,

  /// Gibbous / full Moon above the horizon during most of the dark night.
  severe,
}

/// Static astronomical parameters of an annual meteor shower (IMO Working List).
class MeteorShower {
  const MeteorShower({
    required this.code,
    required this.peakSolarLongitudeDeg,
    required this.activeStartSolarLongitudeDeg,
    required this.activeEndSolarLongitudeDeg,
    required this.zhr,
    required this.radiantJ2000,
    required this.velocityKmPerSec,
    required this.populationIndex,
    this.isVariableZhr = false,
    this.parentBody,
  });

  /// Standard 3-letter IAU/IMO shower code (e.g. `PER`, `GEM`, `QUA`).
  final String code;

  /// Solar ecliptic longitude (degrees, 0..360, equinox J2000.0) at shower
  /// maximum, per the IMO Working List.
  final double peakSolarLongitudeDeg;

  /// Solar longitude (equinox J2000.0) where activity begins.
  final double activeStartSolarLongitudeDeg;

  /// Solar longitude (equinox J2000.0) where activity ends.
  final double activeEndSolarLongitudeDeg;

  /// Zenithal Hourly Rate at maximum under dark skies (LM = 6.5, radiant at
  /// zenith).
  final int zhr;

  /// True for showers whose peak ZHR varies significantly year to year
  /// (e.g. Quadrantids, Draconids, Leonids).
  final bool isVariableZhr;

  /// J2000 radiant coordinates near maximum.
  final Equatorial radiantJ2000;

  /// Geocentric entry speed in km/s.
  final int velocityKmPerSec;

  /// Population index r (ratio of meteors at magnitude m+1 to magnitude m).
  final double populationIndex;

  /// Associated parent comet or asteroid, if known (e.g. `109P/Swift-Tuttle`).
  final String? parentBody;
}

/// Built-in catalogue of the 12 major annual meteor showers (IMO parameters).
abstract final class MeteorShowerCatalog {
  static const List<MeteorShower> major = <MeteorShower>[
    MeteorShower(
      code: 'QUA',
      peakSolarLongitudeDeg: 283.15,
      activeStartSolarLongitudeDeg: 277.5,
      activeEndSolarLongitudeDeg: 292.0,
      zhr: 80,
      isVariableZhr: true,
      radiantJ2000: Equatorial(15.33, 49.5),
      velocityKmPerSec: 41,
      populationIndex: 2.1,
      parentBody: '(196256) 2003 EH1',
    ),
    MeteorShower(
      code: 'LYR',
      peakSolarLongitudeDeg: 32.32,
      activeStartSolarLongitudeDeg: 25.0,
      activeEndSolarLongitudeDeg: 36.0,
      zhr: 18,
      radiantJ2000: Equatorial(18.07, 34.0),
      velocityKmPerSec: 49,
      populationIndex: 2.1,
      parentBody: 'C/1861 G1 (Thatcher)',
    ),
    MeteorShower(
      code: 'ETA',
      peakSolarLongitudeDeg: 45.5,
      activeStartSolarLongitudeDeg: 29.0,
      activeEndSolarLongitudeDeg: 67.0,
      zhr: 50,
      radiantJ2000: Equatorial(22.53, -1.0),
      velocityKmPerSec: 66,
      populationIndex: 2.4,
      parentBody: '1P/Halley',
    ),
    MeteorShower(
      code: 'SDA',
      peakSolarLongitudeDeg: 127.0,
      activeStartSolarLongitudeDeg: 110.0,
      activeEndSolarLongitudeDeg: 150.0,
      zhr: 25,
      radiantJ2000: Equatorial(22.67, -16.0),
      velocityKmPerSec: 41,
      populationIndex: 2.5,
      parentBody: '96P/Machholz',
    ),
    MeteorShower(
      code: 'PER',
      peakSolarLongitudeDeg: 140.0,
      activeStartSolarLongitudeDeg: 114.0,
      activeEndSolarLongitudeDeg: 151.0,
      zhr: 100,
      radiantJ2000: Equatorial(3.20, 58.0),
      velocityKmPerSec: 59,
      populationIndex: 2.0,
      parentBody: '109P/Swift-Tuttle',
    ),
    MeteorShower(
      code: 'DRA',
      peakSolarLongitudeDeg: 195.4,
      activeStartSolarLongitudeDeg: 193.0,
      activeEndSolarLongitudeDeg: 197.0,
      zhr: 10,
      isVariableZhr: true,
      radiantJ2000: Equatorial(17.47, 54.0),
      velocityKmPerSec: 20,
      populationIndex: 2.6,
      parentBody: '21P/Giacobini-Zinner',
    ),
    MeteorShower(
      code: 'ORI',
      peakSolarLongitudeDeg: 208.0,
      activeStartSolarLongitudeDeg: 189.0,
      activeEndSolarLongitudeDeg: 225.0,
      zhr: 20,
      radiantJ2000: Equatorial(6.33, 16.0),
      velocityKmPerSec: 66,
      populationIndex: 2.5,
      parentBody: '1P/Halley',
    ),
    MeteorShower(
      code: 'STA',
      peakSolarLongitudeDeg: 223.0,
      activeStartSolarLongitudeDeg: 197.0,
      activeEndSolarLongitudeDeg: 248.0,
      zhr: 5,
      radiantJ2000: Equatorial(3.47, 14.0),
      velocityKmPerSec: 27,
      populationIndex: 2.3,
      parentBody: '2P/Encke',
    ),
    MeteorShower(
      code: 'NTA',
      peakSolarLongitudeDeg: 230.0,
      activeStartSolarLongitudeDeg: 207.0,
      activeEndSolarLongitudeDeg: 258.0,
      zhr: 5,
      radiantJ2000: Equatorial(3.87, 22.0),
      velocityKmPerSec: 29,
      populationIndex: 2.3,
      parentBody: '2P/Encke',
    ),
    MeteorShower(
      code: 'LEO',
      peakSolarLongitudeDeg: 235.27,
      activeStartSolarLongitudeDeg: 224.0,
      activeEndSolarLongitudeDeg: 248.0,
      zhr: 15,
      isVariableZhr: true,
      radiantJ2000: Equatorial(10.13, 22.0),
      velocityKmPerSec: 71,
      populationIndex: 2.5,
      parentBody: '55P/Tempel-Tuttle',
    ),
    MeteorShower(
      code: 'GEM',
      peakSolarLongitudeDeg: 262.2,
      activeStartSolarLongitudeDeg: 252.0,
      activeEndSolarLongitudeDeg: 268.0,
      zhr: 150,
      radiantJ2000: Equatorial(7.47, 33.0),
      velocityKmPerSec: 35,
      populationIndex: 2.6,
      parentBody: '3200 Phaethon',
    ),
    MeteorShower(
      code: 'URS',
      peakSolarLongitudeDeg: 270.7,
      activeStartSolarLongitudeDeg: 265.0,
      activeEndSolarLongitudeDeg: 275.0,
      zhr: 10,
      radiantJ2000: Equatorial(14.47, 76.0),
      velocityKmPerSec: 33,
      populationIndex: 3.0,
      parentBody: '8P/Tuttle',
    ),
  ];

  /// Looks up a shower by its 3-letter IMO code (case-insensitive).
  static MeteorShower? byCode(String code) {
    final String upper = code.trim().toUpperCase();
    for (final MeteorShower s in major) {
      if (s.code == upper) {
        return s;
      }
    }
    return null;
  }
}

/// Computed occurrence of a meteor shower for a specific year and observer.
class MeteorShowerEvent {
  MeteorShowerEvent({
    required this.shower,
    required DateTime peakUtc,
    required DateTime activeStartUtc,
    required DateTime activeEndUtc,
    required this.moonIlluminationFraction,
    required this.moonUpFractionOfDarkNight,
    required this.moonInterference,
    required this.peakRadiantAltitudeDeg,
    required this.estimatedPeakRate,
    DateTime? peakRadiantTimeUtc,
  }) : peakUtc = peakUtc.toUtc(),
       activeStartUtc = activeStartUtc.toUtc(),
       activeEndUtc = activeEndUtc.toUtc(),
       peakRadiantTimeUtc = peakRadiantTimeUtc?.toUtc();

  final MeteorShower shower;

  /// Exact UTC instant when the Sun reaches [MeteorShower.peakSolarLongitudeDeg].
  final DateTime peakUtc;
  final DateTime activeStartUtc;
  final DateTime activeEndUtc;

  /// Moon illuminated fraction (0..1) around peak night.
  final double moonIlluminationFraction;

  /// Fraction (0..1) of the peak night's dark period with the Moon above the
  /// horizon.
  final double moonUpFractionOfDarkNight;

  final MoonInterference moonInterference;

  /// Highest altitude (degrees) of the radiant during the peak night's dark
  /// period (`null` during polar day).
  final double? peakRadiantAltitudeDeg;

  /// UTC time when the radiant reaches [peakRadiantAltitudeDeg] during the dark
  /// period (`null` during polar day).
  final DateTime? peakRadiantTimeUtc;

  /// Estimated local visible hourly rate at [peakRadiantTimeUtc], accounting
  /// for radiant altitude, site sky brightness, and scattered moonlight.
  final double estimatedPeakRate;

  /// Whether [utc] falls within `[activeStartUtc, activeEndUtc]`.
  bool isActiveAt(DateTime utc) {
    final DateTime t = utc.toUtc();
    return !t.isBefore(activeStartUtc) && !t.isAfter(activeEndUtc);
  }
}

/// Computes meteor shower peaks, active windows, and local moonlight impact.
abstract final class MeteorShowerCalculator {
  /// Default dark sky used when the caller does not supply a site SQM/Bortle
  /// value (rural Bortle 3, 21.79 mag/arcsec²).
  static final SkyBrightness defaultDarkSky = SkyBrightness.fromBortle(3);

  /// Finds all meteor shower peaks in `[fromUtc, toUtc]` for [observer].
  static List<MeteorShowerEvent> search(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    List<MeteorShower> showers = MeteorShowerCatalog.major,
    SkyBrightness? darkSky,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    if (!end.isAfter(start)) {
      return const <MeteorShowerEvent>[];
    }
    final SkyBrightness sky = darkSky ?? defaultDarkSky;
    final List<MeteorShowerEvent> events = <MeteorShowerEvent>[];

    for (final MeteorShower shower in showers) {
      DateTime cursor = start;
      while (!cursor.isAfter(end)) {
        final double remainingDays =
            end.difference(cursor).inMilliseconds / Duration.millisecondsPerDay;
        final double limit = math.min(370.0, remainingDays + 1.0);
        final DateTime? peak = _searchSunLongitudeJ2000(
          shower.peakSolarLongitudeDeg,
          cursor,
          limitDays: limit,
        );
        if (peak == null || peak.isAfter(end)) {
          break;
        }
        if (peak.isBefore(start)) {
          cursor = peak.add(const Duration(days: 1));
          continue;
        }
        events.add(_buildEvent(shower, peak, observer, sky));
        // Advance past this peak so the next iteration finds the following year.
        cursor = peak.add(const Duration(days: 300));
      }
    }

    events.sort(
      (MeteorShowerEvent a, MeteorShowerEvent b) =>
          a.peakUtc.compareTo(b.peakUtc),
    );
    return events;
  }

  /// Finds all meteor showers whose active window overlaps `[fromUtc, toUtc]`.
  static List<MeteorShowerEvent> activeDuring(
    Observer observer,
    DateTime fromUtc,
    DateTime toUtc, {
    List<MeteorShower> showers = MeteorShowerCatalog.major,
    SkyBrightness? darkSky,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = toUtc.toUtc();
    // Pad the peak search by ±45 days so showers active across the boundary
    // are always included.
    final List<MeteorShowerEvent> candidates = search(
      observer,
      start.subtract(const Duration(days: 45)),
      end.add(const Duration(days: 45)),
      showers: showers,
      darkSky: darkSky,
    );
    return candidates
        .where(
          (MeteorShowerEvent e) =>
              !e.activeEndUtc.isBefore(start) && !e.activeStartUtc.isAfter(end),
        )
        .toList();
  }

  /// Evaluates a meteor shower's local conditions (moonlight interference,
  /// radiant peak altitude, estimated hourly rate) for a specific [night].
  static ({
    double moonIlluminationFraction,
    double moonUpFractionOfDarkNight,
    MoonInterference moonInterference,
    double? peakRadiantAltitudeDeg,
    DateTime? peakRadiantTimeUtc,
    double estimatedRate,
  })
  evaluateNight(
    MeteorShower shower,
    Observer observer,
    NightWindow night, {
    SkyBrightness? darkSky,
    double activityScale = 1.0,
  }) {
    final SkyBrightness sky = darkSky ?? defaultDarkSky;
    final double moonIllum = AstroEngine.illumination(
      Body.moon,
      night.solarMidnight,
    ).illuminatedFraction;

    final ({DateTime from, DateTime to})? dark = night.darkestPeriod;
    if (dark == null || !dark.to.isAfter(dark.from)) {
      return (
        moonIlluminationFraction: moonIllum,
        moonUpFractionOfDarkNight: 0.0,
        moonInterference: _classifyMoon(moonIllum, 0.0),
        peakRadiantAltitudeDeg: null,
        peakRadiantTimeUtc: null,
        estimatedRate: 0.0,
      );
    }

    final Float64List raArr = Float64List.fromList(<double>[
      shower.radiantJ2000.raHours,
    ]);
    final Float64List decArr = Float64List.fromList(<double>[
      shower.radiantJ2000.decDeg,
    ]);

    const int stepMinutes = 30;
    final int totalMinutes = dark.to.difference(dark.from).inMinutes;
    final int samples = math.max(1, (totalMinutes / stepMinutes).ceil());

    int moonUpSamples = 0;
    double bestAlt = -90.0;
    DateTime bestTime = dark.from;
    double bestRate = 0.0;

    for (int i = 0; i <= samples; i++) {
      final int offsetMin = math.min(totalMinutes, i * stepMinutes);
      final DateTime t = dark.from.add(Duration(minutes: offsetMin));
      final double radAlt = AstroEngine.fixedHorizon(
        raArr,
        decArr,
        t,
        observer,
      ).altitudeDeg[0];
      final BodyPosition moonPos = AstroEngine.position(Body.moon, t, observer);
      final BodyPosition sunPos = AstroEngine.position(Body.sun, t, observer);
      final bool moonUp = moonPos.horizontal.altitudeDeg > 0;
      if (moonUp) {
        moonUpSamples++;
      }

      if (radAlt > bestAlt) {
        bestAlt = radAlt;
        bestTime = t;
      }

      if (radAlt > 0) {
        final double moonPhaseDeg = AstroEngine.moonPhaseDeg(t);
        final double sepDeg = angularSeparationDeg(
          moonPos.j2000,
          shower.radiantJ2000,
        );
        final SkyAtTarget skyAtRad = SkyModel.atTarget(
          darkSky: sky,
          targetAltitudeDeg: math.max(20.0, radAlt),
          sunAltitudeDeg: sunPos.horizontal.altitudeDeg,
          moon: moonUp
              ? MoonGeometry(
                  altitudeDeg: moonPos.horizontal.altitudeDeg,
                  phaseAngleDeg: MoonGeometry.fromElongationPhase(moonPhaseDeg),
                  separationDeg: sepDeg,
                )
              : null,
        );
        final double nelm = SkyBrightness.nelmFromMpsas(skyAtRad.mpsas);
        final double sinAlt = math.sin(radAlt * math.pi / 180.0);
        final double lmFactor = math
            .pow(shower.populationIndex, nelm - 6.5)
            .toDouble();
        final double rate = math.max(
          0.0,
          shower.zhr * activityScale * sinAlt * lmFactor,
        );
        if (rate > bestRate) {
          bestRate = rate;
        }
      }
    }

    final double moonUpFrac = moonUpSamples / (samples + 1);
    return (
      moonIlluminationFraction: moonIllum,
      moonUpFractionOfDarkNight: moonUpFrac,
      moonInterference: _classifyMoon(moonIllum, moonUpFrac),
      peakRadiantAltitudeDeg: bestAlt,
      peakRadiantTimeUtc: bestTime,
      estimatedRate: bestRate,
    );
  }

  static MeteorShowerEvent _buildEvent(
    MeteorShower shower,
    DateTime peak,
    Observer observer,
    SkyBrightness sky,
  ) {
    final double startOffsetDeg = _backwardSpanDeg(
      shower.activeStartSolarLongitudeDeg,
      shower.peakSolarLongitudeDeg,
    );
    final double endOffsetDeg = _forwardSpanDeg(
      shower.peakSolarLongitudeDeg,
      shower.activeEndSolarLongitudeDeg,
    );
    final DateTime activeStart =
        _searchSunLongitudeJ2000(
          shower.activeStartSolarLongitudeDeg,
          peak.subtract(Duration(days: startOffsetDeg.ceil() + 5)),
          limitDays: startOffsetDeg + 15,
        ) ??
        peak.subtract(Duration(hours: (startOffsetDeg * 24).round()));
    final DateTime activeEnd =
        _searchSunLongitudeJ2000(
          shower.activeEndSolarLongitudeDeg,
          peak.subtract(const Duration(days: 1)),
          limitDays: endOffsetDeg + 15,
        ) ??
        peak.add(Duration(hours: (endOffsetDeg * 24).round()));

    // Pick the local night centred nearest to the peak instant.
    final DateTime approxNoon = _localNoonNear(peak, observer.longitudeDeg);
    final NightWindow night = NightWindow.compute(observer, approxNoon);
    final eval = evaluateNight(shower, observer, night, darkSky: sky);

    return MeteorShowerEvent(
      shower: shower,
      peakUtc: peak,
      activeStartUtc: activeStart,
      activeEndUtc: activeEnd,
      moonIlluminationFraction: eval.moonIlluminationFraction,
      moonUpFractionOfDarkNight: eval.moonUpFractionOfDarkNight,
      moonInterference: eval.moonInterference,
      peakRadiantAltitudeDeg: eval.peakRadiantAltitudeDeg,
      peakRadiantTimeUtc: eval.peakRadiantTimeUtc,
      estimatedPeakRate: eval.estimatedRate,
    );
  }

  static MoonInterference _classifyMoon(
    double illumFraction,
    double upFraction,
  ) {
    // Effective moonlight impact combines brightness and how much of the dark
    // night the Moon spends above the horizon.
    final double impact = illumFraction * upFraction;
    if (impact < 0.15) {
      return MoonInterference.minimal;
    }
    if (impact < 0.45) {
      return MoonInterference.moderate;
    }
    return MoonInterference.severe;
  }

  static DateTime _localNoonNear(DateTime utc, double longitudeDeg) {
    // Shift UTC to approximate local solar time, then back to the local noon
    // preceding the night closest to `utc`.
    final int offsetMinutes = (longitudeDeg * 4.0).round();
    final DateTime localSolar = utc.add(Duration(minutes: offsetMinutes));
    // If local solar time is before 12:00, the night containing it started on
    // the previous calendar day's noon.
    final DateTime noonDay = localSolar.hour < 12
        ? DateTime.utc(
            localSolar.year,
            localSolar.month,
            localSolar.day - 1,
            12,
          )
        : DateTime.utc(localSolar.year, localSolar.month, localSolar.day, 12);
    return noonDay.subtract(Duration(minutes: offsetMinutes));
  }

  /// Converts a solar ecliptic longitude from equinox J2000.0 (IMO convention)
  /// to equinox of date near [approxUtc] using IAU general precession in
  /// longitude:
  /// `λ_date ≈ λ_J2000 + 1.3969713°·T + 0.0003086°·T²`, where
  /// `T = (JD − 2451545.0) / 36525.0`.
  static double _j2000ToOfDateLon(double lonJ2000, DateTime approxUtc) {
    final double jd =
        approxUtc.toUtc().millisecondsSinceEpoch / Duration.millisecondsPerDay +
        2440587.5;
    final double t = (jd - 2451545.0) / 36525.0;
    final double raw = (lonJ2000 + 1.3969713 * t + 0.0003086 * t * t) % 360.0;
    return raw < 0 ? raw + 360.0 : raw;
  }

  /// Searches for the UTC instant when the Sun's J2000.0 ecliptic longitude
  /// reaches [lonJ2000] within [limitDays] after [startUtc].
  ///
  /// Performs a two-pass search: first with precession evaluated at [startUtc],
  /// then refined with precession re-evaluated at the preliminary instant.
  static DateTime? _searchSunLongitudeJ2000(
    double lonJ2000,
    DateTime startUtc, {
    required double limitDays,
  }) {
    final double lon1 = _j2000ToOfDateLon(lonJ2000, startUtc);
    final DateTime? first = AstroEngine.searchSunLongitude(
      lon1,
      startUtc,
      limitDays: limitDays,
    );
    if (first == null) {
      return null;
    }
    final double lon2 = _j2000ToOfDateLon(lonJ2000, first);
    return AstroEngine.searchSunLongitude(
          lon2,
          first.subtract(const Duration(days: 1)),
          limitDays: 3.0,
        ) ??
        first;
  }

  static double _backwardSpanDeg(double startLon, double peakLon) {
    final double diff = (peakLon - startLon) % 360.0;
    return diff < 0 ? diff + 360.0 : diff;
  }

  static double _forwardSpanDeg(double peakLon, double endLon) {
    final double diff = (endLon - peakLon) % 360.0;
    return diff < 0 ? diff + 360.0 : diff;
  }
}
