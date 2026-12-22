// Builds a complete night's observing plan for a site, date, and instrument:
// twilight timetable, sky darkness, moon conditions, scored targets across
// the night, and an optimised observing schedule.

import 'dart:math' as math;
import 'dart:typed_data';

import '../astro/apparent_disc.dart';
import '../astro/astro_engine.dart';
import '../astro/night.dart';
import '../astro/time_span.dart';
import '../astro/twilight_phases.dart';
import '../astro/types.dart';
import '../data/catalog_database.dart';
import '../events/minor_bodies/minor_bodies.dart';
import '../geo/observing_site.dart';
import '../geo/time_zone_rules.dart';
import '../sky/double_star.dart';
import '../sky/observability.dart';
import '../sky/score_weights.dart';
import '../sky/sky_brightness.dart';
import '../sky/sky_model.dart';
import '../sky/variable_star.dart';
import '../weather/weather.dart';
import 'night_schedule.dart';
import 'observing_range.dart';
import 'visual_stars.dart';

export 'observing_range.dart' show ObservingTimeRange, RangeStatus;
export 'visual_stars.dart' show DoublePair, VariableInfo;

/// Broad target category used for filtering the nightly list.
enum TargetCategory {
  planet,
  minorBody,
  galaxy,
  nebula,
  cluster,
  star,
  doubleStar,
  variableStar;

  /// Maps an OpenNGC object type code to a [TargetCategory].
  static TargetCategory fromDsoType(String type) => switch (type) {
    'G' || 'GGroup' || 'GPair' || 'GTrpl' => TargetCategory.galaxy,
    'OCl' || 'GCl' || '*Ass' => TargetCategory.cluster,
    'PN' ||
    'HII' ||
    'EmN' ||
    'RfN' ||
    'SNR' ||
    'Neb' ||
    'Cl+N' ||
    'DrkN' ||
    'Nova' => TargetCategory.nebula,
    _ => TargetCategory.star,
  };
}

/// Sort order for the nightly target list.
enum TonightSort {
  /// Scheduled targets in observing order first, then remaining by score.
  schedule,

  /// Highest observability score first.
  score,

  /// Highest peak altitude first.
  altitude,

  /// Brightest (lowest magnitude) first.
  magnitude,

  /// Earliest best observing time first.
  bestTime,
}

/// Eight-point compass direction for plain-language sky guidance.
enum CompassDirection {
  n,
  ne,
  e,
  se,
  s,
  sw,
  w,
  nw;

  static CompassDirection fromAzimuth(double azimuthDeg) {
    final double wrapped = ((azimuthDeg % 360) + 360) % 360;
    final int sector = ((wrapped + 22.5) ~/ 45) % 8;
    return CompassDirection.values[sector];
  }
}

/// Overall observing suitability for the night.
enum NightSuitability { excellent, good, fair, poor, daylight }

/// Local calendar date (year, month, day) of an observing evening.
class LocalDate {
  const LocalDate(this.year, this.month, this.day);

  /// The observing evening date for [utcNow] in [timeZoneId].
  ///
  /// Before 06:00 local time, "tonight" still refers to the evening that began
  /// yesterday so an observer out past midnight sees the current night.
  factory LocalDate.forObservingInstant(DateTime utcNow, String timeZoneId) {
    final DateTime utc = utcNow.toUtc();
    final Duration offset = TimeZoneRules.offsetAt(timeZoneId, utc);
    final DateTime local = utc.add(offset);
    final DateTime evening = local.hour < 6
        ? local.subtract(const Duration(days: 1))
        : local;
    return LocalDate(evening.year, evening.month, evening.day);
  }

  /// The local calendar date for [utcNow] in [timeZoneId] (midnight boundary,
  /// without the 06:00 observing-night shift).
  factory LocalDate.forCalendarInstant(DateTime utcNow, String timeZoneId) {
    final DateTime utc = utcNow.toUtc();
    final Duration offset = TimeZoneRules.offsetAt(timeZoneId, utc);
    final DateTime local = utc.add(offset);
    return LocalDate(local.year, local.month, local.day);
  }

  final int year;
  final int month;
  final int day;

  /// Shifts by [days] calendar days.
  LocalDate addDays(int days) {
    final DateTime shifted = DateTime.utc(
      year,
      month,
      day,
    ).add(Duration(days: days));
    return LocalDate(shifted.year, shifted.month, shifted.day);
  }

  /// ISO `YYYY-MM-DD` label.
  String get iso =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => iso;
}

/// Immutable, isolate-safe candidate target loaded from the catalogue or
/// solar system.
class CatalogCandidate {
  const CatalogCandidate({
    required this.id,
    required this.designation,
    required this.category,
    this.secondaryDesignation,
    this.englishName,
    this.chineseName,
    this.dsoType,
    this.constellation,
    this.spectralType,
    this.colorIndex,
    this.raHours,
    this.decDeg,
    this.photometry,
    this.solarSystemBody,
    this.messierNumber,
    this.caldwellNumber,
    this.solarElongationDeg,
    this.doublePairs = const <DoublePair>[],
    this.variable,
  });

  factory CatalogCandidate.fromDso(DsoRow row) {
    final String primary = row.messier != null
        ? 'M${row.messier}'
        : (row.caldwell != null ? 'C${row.caldwell}' : row.des);
    final String? secondary = primary == row.des ? null : row.des;
    final String? en = (row.names != null && row.names!.isNotEmpty)
        ? row.names!.first
        : null;
    return CatalogCandidate(
      id: row.id,
      designation: primary,
      secondaryDesignation: secondary,
      englishName: en,
      chineseName: row.zh,
      category: TargetCategory.fromDsoType(row.type),
      dsoType: row.type,
      constellation: row.con.isEmpty ? null : row.con,
      raHours: row.ra / 15.0,
      decDeg: row.dec,
      photometry: TargetPhotometry.fromCatalog(
        vmag: row.vmag,
        bmag: row.bmag,
        majorArcmin: row.maj,
        minorArcmin: row.min,
        positionAngleDeg: row.pa,
      ),
      messierNumber: row.messier,
      caldwellNumber: row.caldwell,
    );
  }

  factory CatalogCandidate.fromStar(StarRow row) {
    final String? bayerCon = row.bayer != null && row.bayer!.isNotEmpty
        ? (row.con != null && row.con!.isNotEmpty
              ? '${row.bayer} ${row.con}'
              : row.bayer)
        : null;
    final String? hrDes = row.hr != null ? 'HR ${row.hr}' : null;
    final String? hipDes = row.hip != null ? 'HIP ${row.hip}' : null;
    final String designation = bayerCon ?? hrDes ?? hipDes ?? 'HYG ${row.id}';
    return CatalogCandidate(
      id: 'HYG${row.id}',
      designation: designation,
      secondaryDesignation: bayerCon != null ? (hrDes ?? hipDes) : null,
      englishName: row.name,
      chineseName: row.zh,
      category: TargetCategory.star,
      constellation: row.con,
      spectralType: row.sp,
      colorIndex: row.bv,
      raHours: row.ra / 15.0,
      decDeg: row.dec,
      photometry: TargetPhotometry(magnitude: row.mag),
    );
  }

  factory CatalogCandidate.fromBody(Body body) => CatalogCandidate(
    id: 'body:${body.name}',
    designation: _bodySymbol(body),
    category: TargetCategory.planet,
    solarSystemBody: body,
  );

  final String id;

  /// Primary catalogue designation (e.g. `M42`, `NGC 224`, `α CMa`, `♃`).
  final String designation;

  /// Secondary catalogue code when [designation] is Messier/Caldwell/Bayer.
  final String? secondaryDesignation;

  final String? englishName;
  final String? chineseName;
  final TargetCategory category;
  final String? dsoType;
  final String? constellation;
  final String? spectralType;

  /// B−V colour index from the star catalogue.
  final double? colorIndex;
  final double? raHours;
  final double? decDeg;
  final TargetPhotometry? photometry;
  final Body? solarSystemBody;
  final int? messierNumber;
  final int? caldwellNumber;

  /// Sun–Observer–Target angular separation in degrees when known (populated
  /// for pinned comets and asteroids so the Tonight list can warn when the
  /// target lies close to the Sun).
  final double? solarElongationDeg;

  /// Measured pairs when the star is a catalogued double.
  final List<DoublePair> doublePairs;

  /// Light range when the star is a catalogued variable.
  final VariableInfo? variable;

  bool get isSolarSystem => solarSystemBody != null;

  /// Whether this comes from the bright-star list, so it stays listed under
  /// every target even when it is also a double or variable.
  bool get isBrightStar => id.startsWith('HYG');

  /// Whether the list filtered to [filter] includes this target.
  bool matchesCategory(TargetCategory filter) => switch (filter) {
    TargetCategory.star => category == TargetCategory.star || isBrightStar,
    TargetCategory.variableStar => variable != null,
    _ => category == filter,
  };

  CatalogCandidate copyWith({
    TargetCategory? category,
    List<DoublePair>? doublePairs,
    VariableInfo? variable,
  }) => CatalogCandidate(
    id: id,
    designation: designation,
    category: category ?? this.category,
    secondaryDesignation: secondaryDesignation,
    englishName: englishName,
    chineseName: chineseName,
    dsoType: dsoType,
    constellation: constellation,
    spectralType: spectralType,
    colorIndex: colorIndex,
    raHours: raHours,
    decDeg: decDeg,
    photometry: photometry,
    solarSystemBody: solarSystemBody,
    messierNumber: messierNumber,
    caldwellNumber: caldwellNumber,
    solarElongationDeg: solarElongationDeg,
    doublePairs: doublePairs ?? this.doublePairs,
    variable: variable ?? this.variable,
  );

  /// Whether this target is close enough to the Sun that sweeping for it with
  /// unfiltered optics poses a solar-glare safety hazard.
  bool get needsSunSafetyWarning =>
      (solarElongationDeg ?? 180) < MinorBodyEphemeris.nearSunElongationDeg;

  static String _bodySymbol(Body body) => switch (body) {
    Body.mercury => '☿',
    Body.venus => '♀',
    Body.mars => '♂',
    Body.jupiter => '♃',
    Body.saturn => '♄',
    Body.uranus => '♅',
    Body.neptune => '♆',
    Body.pluto => '♇',
    Body.sun => '☉',
    Body.moon => '☽',
  };
}

/// Moon conditions across the planned night.
class MoonNightSummary {
  const MoonNightSummary({
    required this.phaseAngleDeg,
    required this.illuminatedFraction,
    required this.isWaxing,
    required this.maxAltitudeDeg,
    required this.isUpDuringDark,
    this.rise,
    this.set,
  });

  final double phaseAngleDeg;
  final double illuminatedFraction;
  final bool isWaxing;
  final double maxAltitudeDeg;

  /// Up at some moment of the night's dark hours, also when the plan covers
  /// only part of the night.
  final bool isUpDuringDark;
  final DateTime? rise;
  final DateTime? set;
}

/// One scored target across the night.
class PlannedTarget {
  const PlannedTarget({
    required this.candidate,
    required this.raHours,
    required this.decDeg,
    required this.magnitude,
    required this.bestScore,
    required this.bestTime,
    required this.bestPosition,
    required this.bestLimitingFactor,
    required this.peakAltitudeDeg,
    required this.visibleSpans,
    required this.track,
    this.surfaceBrightness,
    this.bestAirmass,
    this.bestSkyMpsas,
    this.bestMarginMag,
    this.peakTime,
    this.scheduled,
    this.scheduleIndex,
    this.doublePair,
    this.splitsDoublePair = false,
    this.variableEstimate,
    this.magnitudeEstimated = false,
    this.apparentDiameterArcsec,
    this.illuminatedFraction,
    this.moonSeparationDeg,
  });

  final CatalogCandidate candidate;
  final double raHours;
  final double decDeg;
  final double magnitude;
  final double? surfaceBrightness;
  final double bestScore;
  final DateTime bestTime;
  final Horizontal bestPosition;
  final double? bestAirmass;
  final double? bestSkyMpsas;
  final double? bestMarginMag;
  final LimitingFactor bestLimitingFactor;
  final double peakAltitudeDeg;
  final DateTime? peakTime;
  final List<TimeSpan> visibleSpans;
  final TargetTrack track;
  final ScheduledObservation? scheduled;
  final int? scheduleIndex;

  /// The pair this instrument shows best, for a double star.
  final DoublePair? doublePair;

  /// Whether [doublePair] can be seen as two stars in typical seeing.
  final bool splitsDoublePair;

  /// Estimated brightness around local midnight, for a variable star.
  final VariableEstimate? variableEstimate;

  /// Whether [magnitude] comes from [variableEstimate] and not a catalogue.
  final bool magnitudeEstimated;

  /// Equatorial angular diameter of a planet or the Moon at [bestTime].
  final double? apparentDiameterArcsec;

  /// Lit fraction (0 to 1) of a planet or the Moon at [bestTime].
  final double? illuminatedFraction;

  /// Angle between the target and the Moon at [bestTime]; `null` for the Moon.
  final double? moonSeparationDeg;

  /// Whether tonight's setup shows [doublePair] as two stars: wide enough, and
  /// the companion bright enough. When the companion is lost, the target is
  /// scored as a single star or is not visible at all.
  bool get showsDoublePair =>
      splitsDoublePair &&
      isVisible &&
      candidate.category == TargetCategory.doubleStar;

  /// Whether the unfiltered list shows this target. The double and variable
  /// catalogues hold over a thousand faint entries, so only the ones in the
  /// schedule (and bright stars) appear outside their own filters.
  bool get isListedUnderAll =>
      (candidate.category != TargetCategory.doubleStar &&
          candidate.category != TargetCategory.variableStar) ||
      candidate.isBrightStar ||
      isScheduled;

  PlannedTarget withSchedule(ScheduledObservation entry, int index) =>
      _copy(entry, index);

  PlannedTarget withoutSchedule() => _copy(null, null);

  PlannedTarget _copy(ScheduledObservation? entry, int? index) => PlannedTarget(
    candidate: candidate,
    raHours: raHours,
    decDeg: decDeg,
    magnitude: magnitude,
    surfaceBrightness: surfaceBrightness,
    bestScore: bestScore,
    bestTime: bestTime,
    bestPosition: bestPosition,
    bestAirmass: bestAirmass,
    bestSkyMpsas: bestSkyMpsas,
    bestMarginMag: bestMarginMag,
    bestLimitingFactor: bestLimitingFactor,
    peakAltitudeDeg: peakAltitudeDeg,
    peakTime: peakTime,
    visibleSpans: visibleSpans,
    track: track,
    scheduled: entry,
    scheduleIndex: index,
    doublePair: doublePair,
    splitsDoublePair: splitsDoublePair,
    variableEstimate: variableEstimate,
    magnitudeEstimated: magnitudeEstimated,
    apparentDiameterArcsec: apparentDiameterArcsec,
    illuminatedFraction: illuminatedFraction,
    moonSeparationDeg: moonSeparationDeg,
  );

  bool get isVisible => bestScore >= TonightPlanner.visibleThreshold;
  bool get isScheduled => scheduled != null;

  /// Position at the scheduled start when scheduled, otherwise at best time.
  Horizontal get effectivePosition => scheduled?.position ?? bestPosition;

  /// Start of the scheduled slot when scheduled, otherwise best time.
  DateTime get effectiveTime => scheduled?.start ?? bestTime;

  /// Approximate height above the horizon in outstretched fists (~10° each).
  int get fistsAboveHorizon =>
      (effectivePosition.altitudeDeg / 10).round().clamp(0, 9);

  CompassDirection get compassDirection =>
      CompassDirection.fromAzimuth(effectivePosition.azimuthDeg);

  /// Apparent altitude samples across the night grid for [AltitudeSparkline].
  List<double> get altitudesDeg => <double>[
    for (final Horizontal p in track.positions) p.altitudeDeg,
  ];
}

/// Complete computed observing plan for one night.
class TonightPlan {
  const TonightPlan({
    required this.site,
    required this.eveningDate,
    required this.night,
    required this.viewport,
    required this.grid,
    required this.darkSky,
    required this.skyGlowCovered,
    required this.instrument,
    required this.moon,
    required this.suitabilityScore,
    required this.suitability,
    required this.schedule,
    required this.targets,
    required this.topRecommendations,
    required this.visibleCount,
    this.weather,
    this.timeRange,
    this.rangeStatus = RangeStatus.none,
    this.nightViewport,
  });

  final ObservingSite site;
  final LocalDate eveningDate;
  final NightWindow night;
  final TimeSpan viewport;
  final NightGrid grid;
  final SkyBrightness darkSky;
  final bool skyGlowCovered;
  final Instrument instrument;
  final MoonNightSummary moon;
  final int suitabilityScore;
  final NightSuitability suitability;
  final NightSchedule schedule;
  final List<PlannedTarget> targets;
  final List<PlannedTarget> topRecommendations;
  final int visibleCount;

  /// Night weather summary when a forecast covers this evening, or `null`.
  final NightWeatherSummary? weather;

  /// The range the user chose; [viewport] and [grid] then cover only it.
  final ObservingTimeRange? timeRange;
  final RangeStatus rangeStatus;

  /// The whole night's viewport when [viewport] is narrowed to a range.
  final TimeSpan? nightViewport;

  /// This plan with [viewport] covering the whole night again, for deciding
  /// whether the night is in progress now.
  TonightPlan get acrossWholeNight =>
      nightViewport == null ? this : _copy(viewport: nightViewport);

  TonightPlan _copy({TimeSpan? viewport, _Scheduled? next}) => TonightPlan(
    site: site,
    eveningDate: eveningDate,
    night: night,
    viewport: viewport ?? this.viewport,
    grid: grid,
    darkSky: darkSky,
    skyGlowCovered: skyGlowCovered,
    instrument: instrument,
    moon: moon,
    suitabilityScore: suitabilityScore,
    suitability: suitability,
    schedule: next?.schedule ?? schedule,
    targets: next?.targets ?? targets,
    topRecommendations: next?.topRecommendations ?? topRecommendations,
    visibleCount: next?.visibleCount ?? visibleCount,
    weather: weather,
    timeRange: timeRange,
    rangeStatus: rangeStatus,
    nightViewport: nightViewport,
  );

  /// This plan with [hiddenIds] taken out of the list, the recommendations and
  /// the schedule; the freed time goes to the targets that remain.
  TonightPlan without(Set<String> hiddenIds) {
    if (!targets.any((PlannedTarget t) => hiddenIds.contains(t.candidate.id))) {
      return this;
    }
    final _Scheduled next = TonightPlanner._schedule(grid, <PlannedTarget>[
      for (final PlannedTarget t in targets)
        if (!hiddenIds.contains(t.candidate.id)) t.withoutSchedule(),
    ]);
    return _copy(next: next);
  }

  /// Filters and sorts [targets] without mutating the plan.
  List<PlannedTarget> query({
    TargetCategory? category,
    bool onlyVisible = true,
    TonightSort sort = TonightSort.schedule,
  }) {
    final List<PlannedTarget> list = <PlannedTarget>[
      for (final PlannedTarget t in targets)
        if ((category == null
                ? t.isListedUnderAll
                : t.candidate.matchesCategory(category)) &&
            (!onlyVisible || t.isVisible))
          t,
    ];
    list.sort((PlannedTarget a, PlannedTarget b) => _compare(a, b, sort));
    return list;
  }

  static int _compare(PlannedTarget a, PlannedTarget b, TonightSort sort) {
    final int primary = switch (sort) {
      TonightSort.schedule => _compareSchedule(a, b),
      TonightSort.score => b.bestScore.compareTo(a.bestScore),
      TonightSort.altitude => b.peakAltitudeDeg.compareTo(a.peakAltitudeDeg),
      TonightSort.magnitude => a.magnitude.compareTo(b.magnitude),
      TonightSort.bestTime => a.effectiveTime.compareTo(b.effectiveTime),
    };
    if (primary != 0) {
      return primary;
    }
    final int scoreTie = b.bestScore.compareTo(a.bestScore);
    if (scoreTie != 0) {
      return scoreTie;
    }
    return a.candidate.id.compareTo(b.candidate.id);
  }

  static int _compareSchedule(PlannedTarget a, PlannedTarget b) {
    final int? ia = a.scheduleIndex;
    final int? ib = b.scheduleIndex;
    if (ia != null && ib != null) {
      return ia.compareTo(ib);
    }
    if (ia != null) {
      return -1;
    }
    if (ib != null) {
      return 1;
    }
    return b.bestScore.compareTo(a.bestScore);
  }
}

typedef _Scheduled = ({
  NightSchedule schedule,
  List<PlannedTarget> targets,
  List<PlannedTarget> topRecommendations,
  int visibleCount,
});

/// Computes a [TonightPlan] from site, date, instrument, dark-sky brightness,
/// and candidate targets.
abstract final class TonightPlanner {
  /// Minimum observability score to count as visible with the active setup.
  static const double visibleThreshold = 40;

  /// Sampling cadence across the night viewport.
  static const Duration gridStep = Duration(minutes: 10);

  /// Maximum number of top visible targets passed to the local-search
  /// scheduler so planning finishes in a few milliseconds.
  static const int maxScheduledCandidates = 24;

  /// Most doubles and variables the schedule considers, so they do not crowd
  /// out everything else.
  static const int maxScheduledDoubles = 3;
  static const int maxScheduledVariables = 2;

  /// Faintest primary (doubles) and maximum (variables) loaded.
  static const double maxDoubleMag = 6.5;
  static const double maxVariableMag = 7;

  /// Standard solar-system targets included in every night plan.
  static List<CatalogCandidate> solarSystemCandidates() => <CatalogCandidate>[
    CatalogCandidate.fromBody(Body.moon),
    for (final Body b in Body.planets) CatalogCandidate.fromBody(b),
  ];

  /// Loads default DSO + bright-star candidates from [db] and prepends the
  /// solar-system bodies.
  static Future<List<CatalogCandidate>> loadCandidates(
    CatalogDatabase db, {
    double maxDsoMag = 12.0,
    double maxStarMag = 3.0,
  }) async {
    final List<DsoRow> dsos = await db.dsoCandidates(maxMag: maxDsoMag);
    final List<StarRow> stars = await db.starsBrighterThan(maxStarMag);
    final List<CatalogCandidate> visualStars = VisualStars.merge(
      brightStars: <CatalogCandidate>[
        for (final StarRow s in stars) CatalogCandidate.fromStar(s),
      ],
      doubles: await db.doubleStarsBrighterThan(maxDoubleMag),
      variables: await db.variableStarsBrighterThan(maxVariableMag),
      namingStars: <CatalogCandidate>[
        for (final StarRow s in await db.starsBrighterThan(maxDoubleMag))
          CatalogCandidate.fromStar(s),
      ],
    );
    return <CatalogCandidate>[
      ...solarSystemCandidates(),
      for (final DsoRow r in dsos) CatalogCandidate.fromDso(r),
      ...visualStars,
    ];
  }

  /// Synchronously builds a [TonightPlan]. Safe to call in a background
  /// isolate because it only touches FFI [AstroEngine] and plain Dart values.
  static TonightPlan build({
    required ObservingSite site,
    required LocalDate eveningDate,
    required Instrument instrument,
    required SkyBrightness darkSky,
    required List<CatalogCandidate> candidates,
    List<MinorBodyEntry> minorBodies = const <MinorBodyEntry>[],
    bool skyGlowCovered = true,
    double minAltitudeDeg = 10,
    WeatherForecast? weatherForecast,
    ScoreWeights weights = ScoreWeights.standard,
    ObservingTimeRange? timeRange,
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
    final TimeSpan nightViewport = TwilightPhases.defaultViewport(night);
    final TimeSpan? range = timeRange
        ?.resolve(
          site.timeZoneId,
          eveningDate.year,
          eveningDate.month,
          eveningDate.day,
        )
        ?.intersect(TimeSpan(night.start, night.end));
    // With a range, every sample, score and slot lies inside it.
    final TimeSpan planned = range ?? nightViewport;
    final int sampleCount = math.max(
      2,
      (planned.duration.inSeconds / gridStep.inSeconds).ceil() + 1,
    );
    final NightGrid grid = NightGrid(
      start: planned.start,
      step: range == null
          ? gridStep
          : Duration(
              microseconds:
                  planned.duration.inMicroseconds ~/ (sampleCount - 1),
            ),
      count: sampleCount,
    );
    final TimeSpan viewport = range == null
        ? nightViewport
        : TimeSpan(grid.start, grid.end);

    // 1. Sample Sun and Moon at every grid instant.
    final List<DateTime> times = <DateTime>[
      for (int i = 0; i < sampleCount; i++) grid.start.add(grid.step * i),
    ];
    final Float64List sunAlt = Float64List(sampleCount);
    final List<MoonState> moonStates = <MoonState>[];
    double moonMaxAlt = -90;
    bool moonUpDuringDark = false;
    final ({DateTime from, DateTime to})? darkest = night.darkestPeriod;

    for (int i = 0; i < sampleCount; i++) {
      final DateTime t = times[i];
      sunAlt[i] = AstroEngine.position(
        Body.sun,
        t,
        observer,
        refraction: false,
      ).horizontal.altitudeDeg;
      final MoonState m = MoonState.at(t, observer);
      moonStates.add(m);
      final double mAlt = m.position.horizontal.altitudeDeg;
      if (mAlt > moonMaxAlt) {
        moonMaxAlt = mAlt;
      }
      if (range == null &&
          mAlt > 0 &&
          darkest != null &&
          !t.isBefore(darkest.from) &&
          !t.isAfter(darkest.to)) {
        moonUpDuringDark = true;
      }
    }
    if (range != null && darkest != null) {
      // The summary shows the whole night's dark hours, which the samples of a
      // range do not cover.
      for (
        DateTime t = darkest.from;
        !moonUpDuringDark && !t.isAfter(darkest.to);
        t = t.add(gridStep)
      ) {
        moonUpDuringDark =
            MoonState.at(t, observer).position.horizontal.altitudeDeg > 0;
      }
    }

    final RangeStatus rangeStatus = timeRange == null
        ? RangeStatus.none
        : range == null
        ? RangeStatus.skipped
        // Upper limb with refraction, the usual definition of sunset.
        : sunAlt.every((double a) => a > -0.8333)
        ? RangeStatus.daylight
        : darkest != null &&
              TimeSpan(darkest.from, darkest.to).intersect(range) != null
        ? RangeStatus.dark
        : RangeStatus.twilight;

    final MoonState midnightMoon = MoonState.at(night.solarMidnight, observer);
    final double searchDays =
        nightViewport.duration.inMilliseconds / Duration.millisecondsPerDay;
    final DateTime? moonRise = AstroEngine.nextRise(
      Body.moon,
      observer,
      nightViewport.start,
      limitDays: searchDays,
    );
    final DateTime? moonSet = AstroEngine.nextSet(
      Body.moon,
      observer,
      nightViewport.start,
      limitDays: searchDays,
    );
    final MoonNightSummary moonSummary = MoonNightSummary(
      phaseAngleDeg: midnightMoon.phaseAngleDeg,
      illuminatedFraction: midnightMoon.illuminatedFraction,
      isWaxing: midnightMoon.isWaxing,
      maxAltitudeDeg: moonMaxAlt,
      isUpDuringDark: moonUpDuringDark,
      rise: moonRise,
      set: moonSet,
    );

    // 1b. Sample optional hourly weather across the grid & summarize the night.
    final List<WeatherCondition?> weatherByStep =
        List<WeatherCondition?>.filled(sampleCount, null);
    NightWeatherSummary? weatherSummary;
    if (weatherForecast != null) {
      for (int i = 0; i < sampleCount; i++) {
        final HourlyWeather? hw = weatherForecast.sampleAt(times[i]);
        if (hw != null) {
          weatherByStep[i] = WeatherConditions.toObservabilityCondition(
            WeatherConditions.evaluateHour(hw),
          );
        }
      }
      TimeSpan summary = darkest == null
          ? viewport
          : TimeSpan(darkest.from, darkest.to);
      if (range != null) summary = summary.intersect(range) ?? range;
      final DateTime summaryFrom = summary.start;
      final DateTime summaryTo = summary.end;
      weatherSummary = WeatherConditions.summarizeNight(
        weatherForecast,
        fromUtc: summaryFrom,
        toUtc: summaryTo,
      );
    }

    // 2. Partition solar-system vs fixed candidates.
    final List<CatalogCandidate> solarCandidates = <CatalogCandidate>[];
    final List<CatalogCandidate> fixedCandidates = <CatalogCandidate>[];
    final Set<String> seenFixedIds = <String>{};
    for (final CatalogCandidate c in candidates) {
      if (c.isSolarSystem) {
        solarCandidates.add(c);
      } else if (c.raHours != null &&
          c.decDeg != null &&
          c.photometry != null) {
        if (seenFixedIds.add(c.id)) {
          fixedCandidates.add(c);
        }
      }
    }

    // 2b. Convert pinned comets & asteroids into candidates evaluated at
    //     solar midnight so changing the evening date updates their position
    //     and estimated brightness automatically.
    for (final MinorBodyEntry entry in minorBodies) {
      if (!seenFixedIds.add(entry.id)) {
        continue;
      }
      final MinorBodyEphemeris ephem = KeplerEphemeris.compute(
        entry,
        night.solarMidnight,
        observer,
      );
      if (!ephem.magnitude.isFinite) {
        continue;
      }
      final TargetPhotometry photometry;
      if (entry.kind == MinorBodyKind.comet) {
        // Comets radiate from an extended coma rather than a stellar point;
        // assume a conservative ~2e5 km physical coma (~4.6' at 1 AU) clamped
        // to [2', 15'] so total magnitude does not overestimate visibility.
        final double comaArcmin =
            (ephem.geocentricAu.isFinite && ephem.geocentricAu > 0)
            ? (5.0 / ephem.geocentricAu).clamp(2.0, 15.0)
            : 5.0;
        photometry = TargetPhotometry(
          magnitude: ephem.magnitude,
          majorArcmin: comaArcmin,
          minorArcmin: comaArcmin,
        );
      } else {
        photometry = TargetPhotometry(magnitude: ephem.magnitude);
      }
      fixedCandidates.add(
        CatalogCandidate(
          id: entry.id,
          designation: entry.designation,
          englishName: entry.name != entry.designation ? entry.name : null,
          category: TargetCategory.minorBody,
          dsoType: entry.kind == MinorBodyKind.comet ? 'Comet' : 'Asteroid',
          raHours: ephem.j2000.raHours,
          decDeg: ephem.j2000.decDeg,
          photometry: photometry,
          solarElongationDeg: ephem.elongationDeg,
        ),
      );
    }

    final List<PlannedTarget> scoredTargets = <PlannedTarget>[];
    // A night list in full daylight would send optics near the Sun, so a
    // daylight range lists nothing.
    if (rangeStatus == RangeStatus.daylight) {
      solarCandidates.clear();
      fixedCandidates.clear();
    }

    // 3. Score solar-system bodies.
    for (final CatalogCandidate c in solarCandidates) {
      final Body body = c.solarSystemBody!;
      final Illumination illum = AstroEngine.illumination(
        body,
        night.solarMidnight,
      );
      final TargetPhotometry photo = TargetPhotometry(
        magnitude: illum.magnitude,
      );
      final List<double> scores = List<double>.filled(sampleCount, 0);
      final List<Horizontal> positions = List<Horizontal>.filled(
        sampleCount,
        const Horizontal(0, -90),
      );
      final List<Equatorial> eqs = List<Equatorial>.filled(
        sampleCount,
        const Equatorial(0, 0),
      );
      final List<Observability> obsList = <Observability>[];
      double peakAlt = -90;
      int peakIdx = -1;

      for (int i = 0; i < sampleCount; i++) {
        final BodyPosition pos = body == Body.moon
            ? moonStates[i].position
            : AstroEngine.position(body, times[i], observer);
        positions[i] = pos.horizontal;
        eqs[i] = pos.j2000;
        if (pos.horizontal.altitudeDeg > peakAlt) {
          peakAlt = pos.horizontal.altitudeDeg;
          peakIdx = i;
        }
        final MoonGeometry? moonGeom = body == Body.moon
            ? null
            : _moonGeometry(moonStates[i], pos.j2000);
        final Observability obs = ObservabilityModel.score(
          target: photo,
          altitudeDeg: pos.horizontal.altitudeDeg,
          darkSky: darkSky,
          sunAltitudeDeg: sunAlt[i],
          instrument: instrument,
          moon: moonGeom,
          minAltitudeDeg: minAltitudeDeg,
          horizonAltitudeDeg:
              site.horizon?.altitudeAt(pos.horizontal.azimuthDeg) ?? 0,
          weather: weatherByStep[i],
          weatherSensitivity: WeatherSensitivity.planetary,
          weights: weights,
          preferred: weights.preferredTypes.contains(c.category.name),
        );
        scores[i] = obs.score;
        obsList.add(obs);
      }

      if (peakAlt <= 0) {
        continue;
      }
      final int bestIdx = _bestSampleIndex(scores, positions);
      final Observability bestObs = obsList[bestIdx];
      final TargetTrack track = TargetTrack(
        id: c.id,
        scores: scores,
        positions: positions,
      );
      final double distanceAu = body == Body.moon
          ? moonStates[bestIdx].position.distanceAu
          : AstroEngine.position(body, times[bestIdx], observer).distanceAu;
      scoredTargets.add(
        PlannedTarget(
          candidate: c,
          raHours: eqs[bestIdx].raHours,
          decDeg: eqs[bestIdx].decDeg,
          magnitude: photo.magnitude,
          bestScore: bestObs.score,
          bestTime: times[bestIdx],
          bestPosition: positions[bestIdx],
          bestAirmass: airmass(positions[bestIdx].altitudeDeg),
          bestSkyMpsas: bestObs.sky?.mpsas,
          bestMarginMag: bestObs.marginMag,
          bestLimitingFactor: bestObs.limitingFactor,
          peakAltitudeDeg: peakAlt,
          peakTime: peakIdx >= 0 ? times[peakIdx] : null,
          visibleSpans: TimeSpan.aboveThreshold(
            start: grid.start,
            step: grid.step,
            values: scores,
            threshold: visibleThreshold,
          ),
          track: track,
          apparentDiameterArcsec: ApparentDisc.diameterArcsec(body, distanceAu),
          illuminatedFraction: AstroEngine.illumination(
            body,
            times[bestIdx],
          ).illuminatedFraction,
          moonSeparationDeg: body == Body.moon
              ? null
              : moonStates[bestIdx].separationFromDeg(eqs[bestIdx]),
        ),
      );
    }

    // 4. Batch-compute fixed objects across all grid instants.
    final int nFixed = fixedCandidates.length;
    if (nFixed > 0) {
      final Float64List raArr = Float64List(nFixed);
      final Float64List decArr = Float64List(nFixed);
      final List<Equatorial> eqs = <Equatorial>[];
      for (int k = 0; k < nFixed; k++) {
        final double ra = fixedCandidates[k].raHours!;
        final double dec = fixedCandidates[k].decDeg!;
        raArr[k] = ra;
        decArr[k] = dec;
        eqs.add(Equatorial(ra, dec));
      }

      // Compute horizon positions per step (one native FFI call per step).
      final List<Float64List> azByStep = <Float64List>[];
      final List<Float64List> altByStep = <Float64List>[];
      for (int i = 0; i < sampleCount; i++) {
        final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
            AstroEngine.fixedHorizon(raArr, decArr, times[i], observer);
        azByStep.add(h.azimuthDeg);
        altByStep.add(h.altitudeDeg);
      }

      for (int k = 0; k < nFixed; k++) {
        double peakAlt = -90;
        int peakIdx = -1;
        for (int i = 0; i < sampleCount; i++) {
          final double alt = altByStep[i][k];
          if (alt > peakAlt) {
            peakAlt = alt;
            peakIdx = i;
          }
        }
        if (peakAlt <= 0) {
          continue;
        }

        CatalogCandidate c = fixedCandidates[k];
        TargetPhotometry photo = c.photometry!;
        final Equatorial eq = eqs[k];
        final List<Horizontal> positions = <Horizontal>[
          for (int i = 0; i < sampleCount; i++)
            Horizontal(azByStep[i][k], altByStep[i][k]),
        ];

        final VariableInfo? variable = c.variable;
        final VariableEstimate? estimate = variable == null
            ? null
            : VariableStarModel.estimate(
                type: variable.type,
                maxMagnitude: variable.maxMagnitude,
                minMagnitude: variable.minMagnitude,
                periodDays: variable.periodDays,
                epochJulian: variable.epochJulian,
                time: night.solarMidnight,
              );
        // A bright star keeps its catalogue magnitude when there is no cycle
        // to estimate from.
        final bool useEstimate =
            estimate != null && (estimate.phased || !c.isBrightStar);
        if (useEstimate) {
          photo = TargetPhotometry(magnitude: estimate.magnitude);
        }

        final WeatherSensitivity sensitivity =
            c.category == TargetCategory.star ||
                c.category == TargetCategory.doubleStar ||
                c.category == TargetCategory.variableStar ||
                c.dsoType == 'Asteroid'
            ? WeatherSensitivity.star
            : WeatherSensitivity.deepSky;
        _Series scorePair(DoublePair p) => _Series(
          positions,
          (int i) => ObservabilityModel.scoreDoubleStar(
            primaryMagnitude: p.mag1,
            secondaryMagnitude: p.mag2,
            separationArcsec: p.separationArcsec,
            altitudeDeg: positions[i].altitudeDeg,
            darkSky: darkSky,
            sunAltitudeDeg: sunAlt[i],
            instrument: instrument,
            moon: _moonGeometry(moonStates[i], eq),
            minAltitudeDeg: minAltitudeDeg,
            horizonAltitudeDeg:
                site.horizon?.altitudeAt(positions[i].azimuthDeg) ?? 0,
            weather: weatherByStep[i],
            weights: weights,
            preferred: weights.preferredTypes.contains(
              TargetCategory.doubleStar.name,
            ),
          ),
        );

        DoublePair? pair;
        _Series? series;
        if (c.doublePairs.isNotEmpty) {
          // The best-separated pair may have a companion that is too faint
          // tonight, so the pair with the highest score wins (61 Cygni in
          // binoculars). Ties keep the best-separated one.
          pair = VisualStars.bestPair(c.doublePairs, instrument);
          _Series split = scorePair(pair);
          for (final DoublePair other in c.doublePairs) {
            if (identical(other, pair)) continue;
            final _Series candidate = scorePair(other);
            if (candidate.best.score > split.best.score) {
              pair = other;
              split = candidate;
            }
          }
          // A bright star or a variable is still worth listing as a single
          // star when tonight's setup cannot show the pair.
          if (split.best.score >= visibleThreshold ||
              (!c.isBrightStar && variable == null)) {
            series = split;
            c = c.copyWith(category: TargetCategory.doubleStar);
          }
        }
        if (series == null &&
            variable != null &&
            c.category != TargetCategory.variableStar) {
          c = c.copyWith(category: TargetCategory.variableStar);
        }
        series ??= _Series(
          positions,
          (int i) => ObservabilityModel.score(
            target: photo,
            altitudeDeg: positions[i].altitudeDeg,
            darkSky: darkSky,
            sunAltitudeDeg: sunAlt[i],
            instrument: instrument,
            moon: _moonGeometry(moonStates[i], eq),
            minAltitudeDeg: minAltitudeDeg,
            horizonAltitudeDeg:
                site.horizon?.altitudeAt(positions[i].azimuthDeg) ?? 0,
            weather: weatherByStep[i],
            weatherSensitivity: sensitivity,
            weights: weights,
            preferred: weights.preferredTypes.contains(c.category.name),
          ),
        );

        final Observability resolvedBest = series.best;
        final int bestIdx = series.bestIndex;
        final TargetTrack track = TargetTrack(
          id: c.id,
          scores: series.scores,
          positions: positions,
        );
        // A pair is listed at its primary's magnitude.
        final bool listsPrimary =
            c.category == TargetCategory.doubleStar && !c.isBrightStar;
        scoredTargets.add(
          PlannedTarget(
            candidate: c,
            raHours: eq.raHours,
            decDeg: eq.decDeg,
            magnitude: listsPrimary ? c.photometry!.magnitude : photo.magnitude,
            magnitudeEstimated: useEstimate && !listsPrimary,
            doublePair: pair,
            moonSeparationDeg: moonStates[bestIdx].separationFromDeg(eq),
            splitsDoublePair:
                pair != null &&
                DoubleStarResolution.factor(
                      separationArcsec: pair.separationArcsec,
                      deltaMagnitude: pair.deltaMagnitude,
                      instrument: instrument,
                    ) >=
                    0.5,
            variableEstimate: estimate,
            surfaceBrightness: photo.isExtended
                ? photo.meanSurfaceBrightness
                : null,
            bestScore: resolvedBest.score,
            bestTime: times[bestIdx],
            bestPosition: positions[bestIdx],
            bestAirmass: airmass(positions[bestIdx].altitudeDeg),
            bestSkyMpsas: resolvedBest.sky?.mpsas,
            bestMarginMag: resolvedBest.marginMag,
            bestLimitingFactor: resolvedBest.limitingFactor,
            peakAltitudeDeg: peakAlt,
            peakTime: peakIdx >= 0 ? times[peakIdx] : null,
            visibleSpans: TimeSpan.aboveThreshold(
              start: grid.start,
              step: grid.step,
              values: series.scores,
              threshold: visibleThreshold,
            ),
            track: track,
          ),
        );
      }
    }

    // 5. Schedule the top visible candidates into an observing order.
    final _Scheduled scheduled = _schedule(grid, scoredTargets);

    final ({int score, NightSuitability rating}) suitability =
        _evaluateSuitability(
          night: night,
          darkSky: darkSky,
          moon: moonSummary,
          moonUp: range == null ? moonUpDuringDark : moonMaxAlt > 0,
          weather: weatherSummary,
        );

    return TonightPlan(
      site: site,
      eveningDate: eveningDate,
      night: night,
      viewport: viewport,
      grid: grid,
      darkSky: darkSky,
      skyGlowCovered: skyGlowCovered,
      instrument: instrument,
      moon: moonSummary,
      suitabilityScore: suitability.score,
      suitability: suitability.rating,
      schedule: scheduled.schedule,
      targets: scheduled.targets,
      topRecommendations: scheduled.topRecommendations,
      visibleCount: scheduled.visibleCount,
      weather: weatherSummary,
      timeRange: timeRange,
      rangeStatus: rangeStatus,
      nightViewport: range == null ? null : nightViewport,
    );
  }

  /// Puts the best visible [scoredTargets] into an observing order.
  static _Scheduled _schedule(
    NightGrid grid,
    List<PlannedTarget> scoredTargets,
  ) {
    final List<PlannedTarget> visiblePool =
        <PlannedTarget>[
          for (final PlannedTarget t in scoredTargets)
            if (t.isVisible) t,
        ]..sort((PlannedTarget a, PlannedTarget b) {
          final int cmp = b.bestScore.compareTo(a.bestScore);
          return cmp != 0 ? cmp : a.candidate.id.compareTo(b.candidate.id);
        });

    int doubles = 0;
    int variables = 0;
    final List<PlannedTarget> schedulable = <PlannedTarget>[
      for (final PlannedTarget t in visiblePool)
        if (switch (t.candidate.category) {
          TargetCategory.doubleStar => ++doubles <= maxScheduledDoubles,
          TargetCategory.variableStar => ++variables <= maxScheduledVariables,
          _ => true,
        })
          t,
    ];
    final List<TargetTrack> scheduleTracks = <TargetTrack>[
      for (final PlannedTarget t in schedulable.take(maxScheduledCandidates))
        t.track,
    ];
    final NightSchedule schedule = scheduleTracks.isEmpty
        ? const NightSchedule(
            entries: <ScheduledObservation>[],
            unscheduled: <String>[],
            value: 0,
          )
        : NightScheduler.plan(grid: grid, tracks: scheduleTracks);

    final Map<String, ({ScheduledObservation entry, int index})> scheduledById =
        <String, ({ScheduledObservation entry, int index})>{
          for (int i = 0; i < schedule.entries.length; i++)
            schedule.entries[i].id: (entry: schedule.entries[i], index: i),
        };

    final List<PlannedTarget> finalTargets = <PlannedTarget>[
      for (final PlannedTarget t in scoredTargets)
        if (scheduledById[t.candidate.id] case final hit?)
          t.withSchedule(hit.entry, hit.index)
        else
          t,
    ];

    final Map<String, PlannedTarget> byId = <String, PlannedTarget>{
      for (final PlannedTarget t in finalTargets) t.candidate.id: t,
    };
    final List<PlannedTarget> topRecommendations = <PlannedTarget>[
      for (final ScheduledObservation e in schedule.entries.take(3))
        if (byId.containsKey(e.id)) byId[e.id]!,
    ];
    if (topRecommendations.isEmpty) {
      topRecommendations.addAll(schedulable.take(3));
    }

    return (
      schedule: schedule,
      targets: List<PlannedTarget>.unmodifiable(finalTargets),
      topRecommendations: List<PlannedTarget>.unmodifiable(topRecommendations),
      visibleCount: finalTargets
          .where((PlannedTarget t) => t.isVisible && t.isListedUnderAll)
          .length,
    );
  }

  /// Modelled sky brightness (mag/arcsec²) at [time] toward [body] or the
  /// J2000 position, with moonlight and twilight; `null` when it is not up.
  static double? skyMpsasToward({
    required ObservingSite site,
    required SkyBrightness darkSky,
    required DateTime time,
    required Body? body,
    required double raHours,
    required double decDeg,
  }) {
    final Observer observer = Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    );
    final Equatorial j2000;
    final double altitudeDeg;
    if (body != null) {
      final BodyPosition p = AstroEngine.position(body, time, observer);
      j2000 = p.j2000;
      altitudeDeg = p.horizontal.altitudeDeg;
    } else {
      j2000 = Equatorial(raHours, decDeg);
      altitudeDeg = AstroEngine.fixedHorizon(
        Float64List.fromList(<double>[raHours]),
        Float64List.fromList(<double>[decDeg]),
        time,
        observer,
      ).altitudeDeg.single;
    }
    if (altitudeDeg <= 0) return null;
    return SkyModel.atTarget(
      darkSky: darkSky,
      targetAltitudeDeg: altitudeDeg,
      sunAltitudeDeg: AstroEngine.position(
        Body.sun,
        time,
        observer,
        refraction: false,
      ).horizontal.altitudeDeg,
      moon: body == Body.moon
          ? null
          : _moonGeometry(MoonState.at(time, observer), j2000),
    ).mpsas;
  }

  static MoonGeometry? _moonGeometry(MoonState moon, Equatorial targetJ2000) {
    if (!moon.isUp) {
      return null;
    }
    return MoonGeometry(
      altitudeDeg: moon.position.horizontal.altitudeDeg,
      phaseAngleDeg: MoonGeometry.fromElongationPhase(moon.phaseAngleDeg),
      separationDeg: moon.separationFromDeg(targetJ2000),
    );
  }

  static int _bestSampleIndex(List<double> scores, List<Horizontal> positions) {
    int best = 0;
    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > scores[best] ||
          (scores[i] == scores[best] &&
              positions[i].altitudeDeg > positions[best].altitudeDeg)) {
        best = i;
      }
    }
    return best;
  }

  /// The night's verdict: darkness, site and Moon added up, then limited by
  /// what would spoil the night however good the rest is. A bright Moon in the
  /// dark hours rules out "excellent"; the weather score, when there is a
  /// forecast, is an upper limit. [moonUp] is whether the Moon is up in the
  /// hours that are planned.
  static ({int score, NightSuitability rating}) _evaluateSuitability({
    required NightWindow night,
    required SkyBrightness darkSky,
    required MoonNightSummary moon,
    required bool moonUp,
    NightWeatherSummary? weather,
  }) {
    if (night.darkness == Darkness.polarDay) {
      return (score: 0, rating: NightSuitability.daylight);
    }
    final double darknessPts = switch (night.darkness) {
      Darkness.astronomical => 40,
      Darkness.nautical => 28,
      Darkness.civil => 15,
      Darkness.bright => 5,
      Darkness.polarDay => 0,
    };
    final double skyPts = ((darkSky.mpsas - 17.0) / 5.0).clamp(0.0, 1.0) * 35.0;
    final double moonPts = moonUp
        ? 25.0 * (1.0 - 0.8 * moon.illuminatedFraction.clamp(0.0, 1.0))
        : 25.0;
    int total = (darknessPts + skyPts + moonPts).round().clamp(0, 100);
    if (moonUp && moon.illuminatedFraction >= 0.5) {
      total = math.min(total, 74);
    }
    if (weather != null) total = math.min(total, weather.verdictScore);
    final NightSuitability rating = switch (total) {
      >= 75 => NightSuitability.excellent,
      >= 55 => NightSuitability.good,
      >= 35 => NightSuitability.fair,
      _ => NightSuitability.poor,
    };
    return (score: total, rating: rating);
  }
}

/// Scores of one fixed target across the night grid, with the best sample
/// (highest score, then highest altitude).
class _Series {
  _Series(List<Horizontal> positions, Observability Function(int) sample)
    : scores = List<double>.filled(positions.length, 0) {
    for (int i = 0; i < positions.length; i++) {
      final Observability obs = sample(i);
      scores[i] = obs.score;
      if (i == 0 ||
          obs.score > best.score ||
          (obs.score == best.score &&
              positions[i].altitudeDeg > positions[bestIndex].altitudeDeg)) {
        bestIndex = i;
        best = obs;
      }
    }
  }

  final List<double> scores;
  int bestIndex = 0;
  late Observability best;
}
