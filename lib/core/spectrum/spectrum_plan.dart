// Nightly spectroscopy planner: builds an OBAFGKM spectral-type tour,
// evaluates curated special spectral stars (Be, Carbon, Wolf-Rayet, M-type)
// and emission-line nebulae (PN, H II), filters targets by equipment
// spectroscopic limiting magnitude, and pairs each target with the closest-in-
// altitude A0V calibration standard star.
//
// Pure Dart + FFI; safe to run inside a background isolate.

import 'dart:math' as math;
import 'dart:typed_data';

import '../astro/astro_engine.dart';
import '../astro/night.dart';
import '../astro/time_span.dart';
import '../astro/twilight_phases.dart';
import '../astro/types.dart';
import '../data/catalog_database.dart';
import '../equipment/equipment_profile.dart';
import '../geo/horizon_profile.dart';
import '../geo/observing_site.dart';
import '../geo/time_zone_rules.dart';
import '../plan/night_schedule.dart' show NightGrid;
import '../plan/tonight_plan.dart' show LocalDate;
import '../sky/sky_brightness.dart';
import 'spectral_catalog.dart';
import 'spectral_limits.dart';
import 'spectral_lines.dart';
import 'standard_star.dart';

/// Why a spectroscopic target is not feasible for the current night and setup.
enum SpectrumInfeasibleReason {
  /// Target is feasible: rises above minimum altitude in darkness and lies
  /// within the equipment's spectroscopic limiting magnitude.
  none,

  /// Polar day: the Sun never sets below twilight.
  daylight,

  /// Never reaches the minimum observing altitude during dark hours.
  belowMinAltitude,

  /// Fainter than the equipment's spectroscopic limiting magnitude at its
  /// highest dark-night altitude.
  tooFaint,

  /// Extended nebula whose angular size exceeds
  /// [SpectralLimitModel.slitlessMaxExtentArcmin] for a slitless transmission
  /// grating (produces overlapping monochromatic images instead of a 1-D
  /// spectrum).
  tooExtendedForSlitless,
}

/// Isolate-safe catalog bundle loaded once from [CatalogDatabase] and passed
/// into [SpectrumPlanner.build].
class SpectrumCatalogData {
  SpectrumCatalogData({
    required Map<SpectralClass, List<SpectralTargetSpec>> tourCandidatesByClass,
    required List<SpectralTargetSpec> a0vStandards,
    List<SpectralTargetSpec> specialStars = SpectralCatalog.specialStars,
    List<SpectralTargetSpec> emissionNebulae = SpectralCatalog.emissionNebulae,
  }) : tourCandidatesByClass =
           Map<SpectralClass, List<SpectralTargetSpec>>.unmodifiable(
             <SpectralClass, List<SpectralTargetSpec>>{
               for (final MapEntry<SpectralClass, List<SpectralTargetSpec>> e
                   in tourCandidatesByClass.entries)
                 e.key: List<SpectralTargetSpec>.unmodifiable(e.value),
             },
           ),
       a0vStandards = List<SpectralTargetSpec>.unmodifiable(a0vStandards),
       specialStars = List<SpectralTargetSpec>.unmodifiable(specialStars),
       emissionNebulae = List<SpectralTargetSpec>.unmodifiable(emissionNebulae);

  /// Bright HYG stars partitioned by primary MK class (`O`..`M`).
  final Map<SpectralClass, List<SpectralTargetSpec>> tourCandidatesByClass;

  /// Clean A0V calibration standard candidates from HYG.
  final List<SpectralTargetSpec> a0vStandards;

  /// Curated special stellar targets (Be, Carbon, Wolf-Rayet, M-type).
  final List<SpectralTargetSpec> specialStars;

  /// Curated emission-line nebulae (planetary nebulae and H II regions).
  final List<SpectralTargetSpec> emissionNebulae;
}

/// One evaluated spectroscopic target for the night.
class PlannedSpectrumTarget {
  const PlannedSpectrumTarget({
    required this.target,
    required this.bestTime,
    required this.bestPosition,
    required this.peakAltitudeDeg,
    required this.limitingMagnitudeAtBest,
    required this.marginMag,
    required this.score,
    required this.infeasibleReason,
    required this.observableSpans,
    required this.altitudesDeg,
    this.bestAirmass,
    this.peakTime,
    this.calibrationStandard,
  });

  final SpectralTargetSpec target;

  /// Best observing instant (UTC) during usable dark hours.
  final DateTime bestTime;

  /// Apparent horizontal coordinates at [bestTime].
  final Horizontal bestPosition;

  /// Kasten–Young airmass at [bestPosition], or `null` if below horizon.
  final double? bestAirmass;

  /// Highest apparent altitude reached during usable dark hours.
  final double peakAltitudeDeg;
  final DateTime? peakTime;

  /// Equipment spectroscopic limiting magnitude at [bestPosition].
  final double limitingMagnitudeAtBest;

  /// `limitingMagnitudeAtBest - target.magnitude`; non-negative means within
  /// reach of the equipment.
  final double marginMag;

  /// Observing suitability score (`0..100`) combining altitude and margin.
  final double score;

  final SpectrumInfeasibleReason infeasibleReason;

  /// Time spans during dark hours when altitude ≥ minAltitude and magnitude
  /// is within the spectroscopic limit.
  final List<TimeSpan> observableSpans;

  /// Apparent altitude samples across the full [SpectrumPlan.grid].
  final List<double> altitudesDeg;

  /// Closest-in-altitude A0V calibration standard at [bestTime], if available.
  final CalibrationStandardMatch? calibrationStandard;

  bool get isFeasible => infeasibleReason == SpectrumInfeasibleReason.none;
}

/// Complete nightly spectroscopy plan.
class SpectrumPlan {
  SpectrumPlan({
    required this.site,
    required this.eveningDate,
    required this.night,
    required this.viewport,
    required this.grid,
    required this.darkSky,
    required this.limits,
    required List<PlannedSpectrumTarget> obafgkmTour,
    required List<SpectralClass> missingTourClasses,
    required List<PlannedSpectrumTarget> specialTargets,
    required List<PlannedSpectrumTarget> emissionTargets,
    required this.filteredOutCount,
    List<PlannedSpectrumTarget> solarSystemTargets =
        const <PlannedSpectrumTarget>[],
  }) : solarSystemTargets = List<PlannedSpectrumTarget>.unmodifiable(
         solarSystemTargets,
       ),
       obafgkmTour = List<PlannedSpectrumTarget>.unmodifiable(obafgkmTour),
       missingTourClasses = List<SpectralClass>.unmodifiable(
         missingTourClasses,
       ),
       specialTargets = List<PlannedSpectrumTarget>.unmodifiable(
         specialTargets,
       ),
       emissionTargets = List<PlannedSpectrumTarget>.unmodifiable(
         emissionTargets,
       );

  final ObservingSite site;
  final LocalDate eveningDate;
  final NightWindow night;
  final TimeSpan viewport;
  final NightGrid grid;
  final SkyBrightness darkSky;
  final SpectralLimits limits;

  /// One best star per observable MK class in `O → B → A → F → G → K → M`
  /// order.
  final List<PlannedSpectrumTarget> obafgkmTour;

  /// Any MK classes that had no feasible representative tonight.
  final List<SpectralClass> missingTourClasses;

  /// Curated special stellar targets (Be, Carbon, Wolf-Rayet, M-type).
  final List<PlannedSpectrumTarget> specialTargets;

  /// Curated emission-line nebulae (planetary nebulae and H II regions).
  final List<PlannedSpectrumTarget> emissionTargets;

  /// The Moon and the giant planets, in that order, including those that are
  /// not feasible tonight (see their [PlannedSpectrumTarget.infeasibleReason]).
  /// The Sun is never listed here.
  final List<PlannedSpectrumTarget> solarSystemTargets;

  /// Number of curated special + emission targets excluded as infeasible.
  final int filteredOutCount;

  /// All planned targets across tour, special, and emission groups.
  List<PlannedSpectrumTarget> get allTargets => <PlannedSpectrumTarget>[
    ...obafgkmTour,
    ...specialTargets,
    ...emissionTargets,
    for (final PlannedSpectrumTarget t in solarSystemTargets)
      if (t.isFeasible) t,
  ];

  /// Returns targets belonging to [category].
  List<PlannedSpectrumTarget> byCategory(SpectralTargetCategory category) {
    if (category == SpectralTargetCategory.planet ||
        category == SpectralTargetCategory.moonlight) {
      return <PlannedSpectrumTarget>[
        for (final PlannedSpectrumTarget t in solarSystemTargets)
          if (t.target.category == category && t.isFeasible) t,
      ];
    }
    if (category == SpectralTargetCategory.obafgkmTour) {
      return obafgkmTour;
    }
    if (category.isEmissionNebula) {
      return <PlannedSpectrumTarget>[
        for (final PlannedSpectrumTarget t in emissionTargets)
          if (t.target.category == category) t,
      ];
    }
    return <PlannedSpectrumTarget>[
      for (final PlannedSpectrumTarget t in specialTargets)
        if (t.target.category == category) t,
    ];
  }
}

/// Computes a [SpectrumPlan] for a given site, evening date, equipment, and
/// sky brightness.
abstract final class SpectrumPlanner {
  /// Default minimum altitude for spectroscopy (below 15° atmospheric
  /// dispersion and extinction severely distort spectra).
  static const double defaultMinAltitudeDeg = 15.0;

  /// Altitude at which the altitude quality factor reaches 1.0.
  static const double fullAltitudeDeg = 50.0;

  /// Sampling cadence across the night viewport.
  static const Duration gridStep = Duration(minutes: 10);

  /// Maximum HYG stars loaded per MK class for the OBAFGKM tour.
  static const int maxTourCandidatesPerClass = 120;

  /// Loads bright HYG stars for the OBAFGKM tour and A0V calibration
  /// standards from [db].
  static Future<SpectrumCatalogData> loadCatalogData(
    CatalogDatabase db, {
    double maxStarMag = 5.5,
  }) async {
    final List<StarRow> brightStars = await db.starsBrighterThan(maxStarMag);

    final Map<SpectralClass, List<SpectralTargetSpec>> byClass =
        <SpectralClass, List<SpectralTargetSpec>>{
          for (final SpectralClass c in SpectralClass.values)
            c: <SpectralTargetSpec>[],
        };
    final List<SpectralTargetSpec> a0vStandards = <SpectralTargetSpec>[];

    for (final StarRow row in brightStars) {
      final SpectralClass? cls = SpectralTypeParser.primaryClass(row.sp);
      if (cls != null) {
        final List<SpectralTargetSpec> bucket = byClass[cls]!;
        if (bucket.length < maxTourCandidatesPerClass) {
          bucket.add(
            SpectralTargetSpec.fromStarRow(
              row,
              category: SpectralTargetCategory.obafgkmTour,
              spectralClass: cls,
            ),
          );
        }
      }
      if (SpectralTypeParser.isA0VStandard(row.sp)) {
        a0vStandards.add(
          SpectralTargetSpec.fromStarRow(
            row,
            category: SpectralTargetCategory.obafgkmTour,
            spectralClass: SpectralClass.a,
          ),
        );
      }
    }

    return SpectrumCatalogData(
      tourCandidatesByClass: byClass,
      a0vStandards: a0vStandards,
    );
  }

  /// Synchronously builds a [SpectrumPlan]. Isolate-safe.
  static SpectrumPlan build({
    required ObservingSite site,
    required LocalDate eveningDate,
    required SkyBrightness darkSky,
    required SpectrumCatalogData catalog,
    EquipmentProfile? equipment,
    double minAltitudeDeg = defaultMinAltitudeDeg,
    bool includeInfeasible = false,
  }) {
    final Observer observer = Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    );
    final DateTime localNoon = TimeZoneRules.localToUtc(
      site.timeZoneId,
      eveningDate.year,
      eveningDate.month,
      eveningDate.day,
      12,
    );
    final NightWindow night = NightWindow.compute(observer, localNoon);
    final TimeSpan viewport = TwilightPhases.defaultViewport(night);
    final int sampleCount = math.max(
      2,
      (viewport.duration.inMinutes / gridStep.inMinutes).ceil() + 1,
    );
    final NightGrid grid = NightGrid(
      start: viewport.start,
      step: gridStep,
      count: sampleCount,
    );
    final List<DateTime> times = <DateTime>[
      for (int i = 0; i < sampleCount; i++) grid.start.add(grid.step * i),
    ];

    final SpectralLimits limits = SpectralLimitModel.forEquipment(
      equipment: equipment,
      darkSky: darkSky,
    );

    if (night.darkness == Darkness.polarDay) {
      return SpectrumPlan(
        site: site,
        eveningDate: eveningDate,
        night: night,
        viewport: viewport,
        grid: grid,
        darkSky: darkSky,
        limits: limits,
        obafgkmTour: const <PlannedSpectrumTarget>[],
        missingTourClasses: SpectralClass.values,
        specialTargets: const <PlannedSpectrumTarget>[],
        emissionTargets: const <PlannedSpectrumTarget>[],
        filteredOutCount:
            catalog.specialStars.length + catalog.emissionNebulae.length,
      );
    }

    // Determine usable dark samples across the night grid.
    final double darkSunThresholdDeg = switch (night.darkness) {
      Darkness.astronomical || Darkness.nautical => TwilightAltitude.nautical,
      Darkness.civil => TwilightAltitude.civil,
      Darkness.bright => -0.8333,
      Darkness.polarDay => -90.0,
    };
    final List<bool> isDark = List<bool>.filled(sampleCount, false);
    for (int i = 0; i < sampleCount; i++) {
      final double sunAlt = AstroEngine.position(
        Body.sun,
        times[i],
        observer,
        refraction: false,
      ).horizontal.altitudeDeg;
      isDark[i] = sunAlt <= darkSunThresholdDeg;
    }

    // 1. OBAFGKM spectral-type tour: pick best feasible star per class.
    final List<PlannedSpectrumTarget> tour = <PlannedSpectrumTarget>[];
    final List<SpectralClass> missingClasses = <SpectralClass>[];

    for (final SpectralClass cls in SpectralClass.values) {
      final List<SpectralTargetSpec> candidates =
          catalog.tourCandidatesByClass[cls] ?? const <SpectralTargetSpec>[];
      if (candidates.isEmpty) {
        missingClasses.add(cls);
        continue;
      }
      final List<PlannedSpectrumTarget> evaluated = _evaluateBatch(
        targets: candidates,
        observer: observer,
        times: times,
        grid: grid,
        isDark: isDark,
        limits: limits,
        minAltitudeDeg: minAltitudeDeg,
        horizon: site.horizon,
        preferCleanSpectrum: true,
      );
      final List<PlannedSpectrumTarget> feasible = <PlannedSpectrumTarget>[
        for (final PlannedSpectrumTarget p in evaluated)
          if (p.isFeasible) p,
      ]..sort(_compareTargetQuality);

      if (feasible.isEmpty) {
        missingClasses.add(cls);
      } else {
        tour.add(
          _withStandard(
            feasible.first,
            standards: catalog.a0vStandards,
            observer: observer,
            limits: limits,
            minAltitudeDeg: minAltitudeDeg,
          ),
        );
      }
    }

    // 2. Special spectral targets (Be, Carbon, Wolf-Rayet, M-type).
    final List<PlannedSpectrumTarget> allSpecial = _evaluateBatch(
      targets: catalog.specialStars,
      observer: observer,
      times: times,
      grid: grid,
      isDark: isDark,
      limits: limits,
      minAltitudeDeg: minAltitudeDeg,
      horizon: site.horizon,
      preferCleanSpectrum: false,
    );
    int filteredOut = 0;
    final List<PlannedSpectrumTarget> selectedSpecial =
        <PlannedSpectrumTarget>[];
    for (final PlannedSpectrumTarget p in allSpecial) {
      if (!p.isFeasible) {
        filteredOut++;
        if (!includeInfeasible) {
          continue;
        }
      }
      selectedSpecial.add(
        p.isFeasible
            ? _withStandard(
                p,
                standards: catalog.a0vStandards,
                observer: observer,
                limits: limits,
                minAltitudeDeg: minAltitudeDeg,
              )
            : p,
      );
    }
    selectedSpecial.sort(_compareByCategoryThenQuality);

    // 3. Emission-line nebulae (PN and H II regions).
    final List<PlannedSpectrumTarget> allEmission = _evaluateBatch(
      targets: catalog.emissionNebulae,
      observer: observer,
      times: times,
      grid: grid,
      isDark: isDark,
      limits: limits,
      minAltitudeDeg: minAltitudeDeg,
      horizon: site.horizon,
      preferCleanSpectrum: false,
    );
    final List<PlannedSpectrumTarget> selectedEmission =
        <PlannedSpectrumTarget>[];
    for (final PlannedSpectrumTarget p in allEmission) {
      if (!p.isFeasible) {
        filteredOut++;
        if (!includeInfeasible) {
          continue;
        }
      }
      selectedEmission.add(
        p.isFeasible
            ? _withStandard(
                p,
                standards: catalog.a0vStandards,
                observer: observer,
                limits: limits,
                minAltitudeDeg: minAltitudeDeg,
              )
            : p,
      );
    }
    selectedEmission.sort(_compareByCategoryThenQuality);

    return SpectrumPlan(
      site: site,
      eveningDate: eveningDate,
      night: night,
      viewport: viewport,
      grid: grid,
      darkSky: darkSky,
      limits: limits,
      obafgkmTour: tour,
      missingTourClasses: missingClasses,
      specialTargets: selectedSpecial,
      emissionTargets: selectedEmission,
      filteredOutCount: filteredOut,
      solarSystemTargets: _solarSystem(
        observer: observer,
        night: night,
        times: times,
        grid: grid,
        isDark: isDark,
        limits: limits,
        standards: catalog.a0vStandards,
        minAltitudeDeg: minAltitudeDeg,
        horizon: site.horizon,
      ),
    );
  }

  /// Reflected-sunlight targets. They are only scored while the Sun is below
  /// the horizon ([isDark]); the Sun itself is deliberately not a target.
  static List<PlannedSpectrumTarget> _solarSystem({
    required Observer observer,
    required NightWindow night,
    required List<DateTime> times,
    required NightGrid grid,
    required List<bool> isDark,
    required SpectralLimits limits,
    required List<SpectralTargetSpec> standards,
    required double minAltitudeDeg,
    HorizonProfile? horizon,
  }) {
    final List<PlannedSpectrumTarget> results = <PlannedSpectrumTarget>[];
    for (final Body body in const <Body>[
      Body.moon,
      Body.jupiter,
      Body.saturn,
      Body.uranus,
      Body.neptune,
    ]) {
      final Equatorial eq = AstroEngine.position(
        body,
        night.solarMidnight,
        observer,
      ).j2000;
      final bool isMoon = body == Body.moon;
      final SpectralTargetSpec spec = SpectralTargetSpec(
        id: 'body:${body.name}',
        designation: switch (body) {
          Body.moon => '☽',
          Body.jupiter => '♃',
          Body.saturn => '♄',
          Body.uranus => '♅',
          _ => '♆',
        },
        body: body,
        category: isMoon
            ? SpectralTargetCategory.moonlight
            : SpectralTargetCategory.planet,
        spectralType: '',
        raHours: eq.raHours,
        decDeg: eq.decDeg,
        magnitude: AstroEngine.illumination(
          body,
          night.solarMidnight,
        ).magnitude,
        // Only the Moon is wide enough to smear a slitless grating spectrum.
        sizeArcmin: isMoon ? 31 : null,
        keyLines: switch (body) {
          Body.moon => SpectralLines.moonlightLines,
          Body.jupiter || Body.saturn => SpectralLines.gasGiantLines,
          _ => SpectralLines.iceGiantLines,
        },
      );
      final List<Horizontal> track = <Horizontal>[
        for (final DateTime t in times)
          AstroEngine.position(body, t, observer).horizontal,
      ];
      final PlannedSpectrumTarget planned = _evaluateBatch(
        targets: <SpectralTargetSpec>[spec],
        observer: observer,
        times: times,
        grid: grid,
        isDark: isDark,
        limits: limits,
        minAltitudeDeg: minAltitudeDeg,
        horizon: horizon,
        preferCleanSpectrum: false,
        positions: <Float64List>[
          for (final Horizontal h in track)
            Float64List.fromList(<double>[h.azimuthDeg]),
        ],
        altitudeByStep: <Float64List>[
          for (final Horizontal h in track)
            Float64List.fromList(<double>[h.altitudeDeg]),
        ],
      ).single;
      results.add(
        planned.isFeasible
            ? _withStandard(
                planned,
                standards: standards,
                observer: observer,
                limits: limits,
                minAltitudeDeg: minAltitudeDeg,
              )
            : planned,
      );
    }
    return results;
  }

  static List<PlannedSpectrumTarget> _evaluateBatch({
    required List<SpectralTargetSpec> targets,
    required Observer observer,
    required List<DateTime> times,
    required NightGrid grid,
    required List<bool> isDark,
    required SpectralLimits limits,
    required double minAltitudeDeg,
    required bool preferCleanSpectrum,
    HorizonProfile? horizon,
    // Azimuth and altitude per step for bodies that move; computed from the
    // fixed coordinates when omitted.
    List<Float64List>? positions,
    List<Float64List>? altitudeByStep,
  }) {
    if (targets.isEmpty) {
      return const <PlannedSpectrumTarget>[];
    }
    final int n = targets.length;
    final int sampleCount = times.length;
    final Float64List raArr = Float64List(n);
    final Float64List decArr = Float64List(n);
    for (int k = 0; k < n; k++) {
      raArr[k] = targets[k].raHours;
      decArr[k] = targets[k].decDeg;
    }

    final List<Float64List> azByStep = positions ?? <Float64List>[];
    final List<Float64List> altByStep = altitudeByStep ?? <Float64List>[];
    for (int i = 0; positions == null && i < sampleCount; i++) {
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
          AstroEngine.fixedHorizon(raArr, decArr, times[i], observer);
      azByStep.add(h.azimuthDeg);
      altByStep.add(h.altitudeDeg);
    }

    final List<PlannedSpectrumTarget> results = <PlannedSpectrumTarget>[];
    for (int k = 0; k < n; k++) {
      final SpectralTargetSpec spec = targets[k];
      final bool tooExtended = limits.isTooExtendedForSlitless(spec.sizeArcmin);
      final List<double> altitudes = List<double>.filled(sampleCount, -90);
      final List<double> feasibilitySignal = List<double>.filled(
        sampleCount,
        -1.0,
      );

      double peakDarkAlt = -90;
      int peakDarkIdx = -1;
      bool anyClearAboveMin = false;
      int bestIdx = 0;
      double bestScore = -1;
      double bestLimit = double.negativeInfinity;
      double bestMargin = double.negativeInfinity;

      for (int i = 0; i < sampleCount; i++) {
        final double alt = altByStep[i][k];
        altitudes[i] = alt;
        if (!isDark[i]) {
          continue;
        }
        if (alt > peakDarkAlt) {
          peakDarkAlt = alt;
          peakDarkIdx = i;
        }
        final bool blocked =
            horizon != null && horizon.isObstructed(azByStep[i][k], alt);
        if (blocked) {
          feasibilitySignal[i] = -1.0;
          continue;
        }
        if (alt >= minAltitudeDeg) {
          anyClearAboveMin = true;
        }
        final double limit = limits.limitAtAltitude(
          altitudeDeg: alt,
          isEmissionNebula: spec.isEmissionNebula,
        );
        final double margin = limit - spec.magnitude;
        final bool sampleFeasible =
            !tooExtended && alt >= minAltitudeDeg && margin >= 0.0;
        feasibilitySignal[i] = sampleFeasible ? 1.0 : -1.0;

        final double sampleScore = _sampleScore(
          altitudeDeg: alt,
          marginMag: margin,
          minAltitudeDeg: minAltitudeDeg,
          cleanBonus:
              preferCleanSpectrum &&
              !SpectralTypeParser.isPeculiarOrComposite(spec.spectralType),
        );
        if (sampleScore > bestScore ||
            (sampleScore == bestScore && alt > altitudes[bestIdx])) {
          bestScore = sampleScore;
          bestIdx = i;
          bestLimit = limit;
          bestMargin = margin;
        }
      }

      if (peakDarkIdx < 0) {
        // No dark samples at all (fallback guard).
        results.add(
          PlannedSpectrumTarget(
            target: spec,
            bestTime: times.first,
            bestPosition: Horizontal(azByStep.first[k], altitudes.first),
            peakAltitudeDeg: -90,
            limitingMagnitudeAtBest: double.negativeInfinity,
            marginMag: double.negativeInfinity,
            score: 0,
            infeasibleReason: SpectrumInfeasibleReason.daylight,
            observableSpans: const <TimeSpan>[],
            altitudesDeg: altitudes,
          ),
        );
        continue;
      }

      // If score was 0 everywhere (below minAltitude), anchor bestIdx at peak
      // dark altitude so callers still see the highest altitude reached.
      if (bestScore <= 0) {
        bestIdx = peakDarkIdx;
        bestLimit = limits.limitAtAltitude(
          altitudeDeg: peakDarkAlt,
          isEmissionNebula: spec.isEmissionNebula,
        );
        bestMargin = bestLimit - spec.magnitude;
      }

      final Horizontal bestPos = Horizontal(
        azByStep[bestIdx][k],
        altitudes[bestIdx],
      );
      final SpectrumInfeasibleReason reason;
      if (peakDarkAlt < minAltitudeDeg || !anyClearAboveMin) {
        reason = SpectrumInfeasibleReason.belowMinAltitude;
      } else if (tooExtended) {
        reason = SpectrumInfeasibleReason.tooExtendedForSlitless;
      } else if (bestMargin < 0.0) {
        reason = SpectrumInfeasibleReason.tooFaint;
      } else {
        reason = SpectrumInfeasibleReason.none;
      }

      final List<TimeSpan> spans = reason == SpectrumInfeasibleReason.none
          ? TimeSpan.aboveThreshold(
              start: grid.start,
              step: grid.step,
              values: feasibilitySignal,
              threshold: 0.0,
            )
          : const <TimeSpan>[];

      results.add(
        PlannedSpectrumTarget(
          target: spec,
          bestTime: times[bestIdx],
          bestPosition: bestPos,
          bestAirmass: airmass(bestPos.altitudeDeg),
          peakAltitudeDeg: peakDarkAlt,
          peakTime: times[peakDarkIdx],
          limitingMagnitudeAtBest: bestLimit,
          marginMag: bestMargin,
          score: reason == SpectrumInfeasibleReason.none ? bestScore : 0.0,
          infeasibleReason: reason,
          observableSpans: spans,
          altitudesDeg: altitudes,
        ),
      );
    }
    return results;
  }

  static PlannedSpectrumTarget _withStandard(
    PlannedSpectrumTarget item, {
    required List<SpectralTargetSpec> standards,
    required Observer observer,
    required SpectralLimits limits,
    required double minAltitudeDeg,
  }) {
    final double standardMaxMag = math.min(
      5.5,
      limits.limitAtAltitude(
        altitudeDeg: item.bestPosition.altitudeDeg,
        isEmissionNebula: false,
      ),
    );
    final CalibrationStandardMatch? match = StandardStarMatcher.match(
      standards: standards,
      observer: observer,
      time: item.bestTime,
      targetRaHours: item.target.raHours,
      targetDecDeg: item.target.decDeg,
      targetAltitudeDeg: item.bestPosition.altitudeDeg,
      excludeId: item.target.id,
      maxMagnitude: standardMaxMag,
      minAltitudeDeg: minAltitudeDeg,
    );
    return PlannedSpectrumTarget(
      target: item.target,
      bestTime: item.bestTime,
      bestPosition: item.bestPosition,
      bestAirmass: item.bestAirmass,
      peakAltitudeDeg: item.peakAltitudeDeg,
      peakTime: item.peakTime,
      limitingMagnitudeAtBest: item.limitingMagnitudeAtBest,
      marginMag: item.marginMag,
      score: item.score,
      infeasibleReason: item.infeasibleReason,
      observableSpans: item.observableSpans,
      altitudesDeg: item.altitudesDeg,
      calibrationStandard: match,
    );
  }

  static double _sampleScore({
    required double altitudeDeg,
    required double marginMag,
    required double minAltitudeDeg,
    required bool cleanBonus,
  }) {
    if (altitudeDeg < minAltitudeDeg || !marginMag.isFinite) {
      return 0.0;
    }
    final double altFactor = _smoothstep(
      minAltitudeDeg,
      fullAltitudeDeg,
      altitudeDeg,
    );
    final double marginFactor = 1.0 / (1.0 + math.exp(-1.8 * marginMag));
    final double base = 100.0 * altFactor * marginFactor;
    return cleanBonus ? math.min(100.0, base * 1.04) : base;
  }

  static double _smoothstep(double edge0, double edge1, double x) {
    if (x <= edge0) {
      return 0.0;
    }
    if (x >= edge1) {
      return 1.0;
    }
    final double t = (x - edge0) / (edge1 - edge0);
    return t * t * (3.0 - 2.0 * t);
  }

  static int _compareTargetQuality(
    PlannedSpectrumTarget a,
    PlannedSpectrumTarget b,
  ) {
    final int scoreCmp = b.score.compareTo(a.score);
    if (scoreCmp != 0) {
      return scoreCmp;
    }
    final int magCmp = a.target.magnitude.compareTo(b.target.magnitude);
    if (magCmp != 0) {
      return magCmp;
    }
    return a.target.id.compareTo(b.target.id);
  }

  static int _compareByCategoryThenQuality(
    PlannedSpectrumTarget a,
    PlannedSpectrumTarget b,
  ) {
    final int catCmp = a.target.category.index.compareTo(
      b.target.category.index,
    );
    if (catCmp != 0) {
      return catCmp;
    }
    return _compareTargetQuality(a, b);
  }
}
