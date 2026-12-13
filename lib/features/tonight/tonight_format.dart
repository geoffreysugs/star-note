import 'package:flutter/widgets.dart' show Locale;

import '../../core/astro/night.dart';
import '../../core/astro/time_span.dart';
import '../../core/astro/types.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/plan/night_schedule.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/sky/observability.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';

/// Horizon-crossing summary derived from a target's sampled altitude track.
class HorizonEvents {
  const HorizonEvents({
    this.rise,
    this.set,
    this.alwaysUp = false,
    this.neverRises = false,
  });

  final DateTime? rise;
  final DateTime? set;
  final bool alwaysUp;
  final bool neverRises;
}

/// One row in the target detail page's nightly ephemeris table.
class HourlySample {
  const HourlySample({
    required this.time,
    required this.position,
    required this.score,
    this.airmassValue,
    this.isHighlighted = false,
  });

  final DateTime time;
  final Horizontal position;
  final double? airmassValue;
  final double score;
  final bool isHighlighted;
}

/// Localised formatting helpers for the Tonight observing list.
abstract final class TonightFormat {
  /// Primary human-readable name for [candidate] in [locale].
  static String displayName(
    CatalogCandidate candidate,
    AppLocalizations l10n,
    Locale locale,
  ) {
    final Body? body = candidate.solarSystemBody;
    if (body != null) {
      return bodyName(body, l10n);
    }
    final bool preferZh = locale.languageCode == 'zh';
    if (preferZh &&
        candidate.chineseName != null &&
        candidate.chineseName!.isNotEmpty) {
      return candidate.chineseName!;
    }
    if (candidate.englishName != null && candidate.englishName!.isNotEmpty) {
      return candidate.englishName!;
    }
    if (candidate.chineseName != null && candidate.chineseName!.isNotEmpty) {
      return candidate.chineseName!;
    }
    return candidate.designation;
  }

  static String bodyName(Body body, AppLocalizations l10n) => switch (body) {
    Body.sun => l10n.bodySun,
    Body.moon => l10n.bodyMoon,
    Body.mercury => l10n.bodyMercury,
    Body.venus => l10n.bodyVenus,
    Body.mars => l10n.bodyMars,
    Body.jupiter => l10n.bodyJupiter,
    Body.saturn => l10n.bodySaturn,
    Body.uranus => l10n.bodyUranus,
    Body.neptune => l10n.bodyNeptune,
    Body.pluto => l10n.bodyPluto,
  };

  static String categoryLabel(
    TargetCategory? category,
    AppLocalizations l10n,
  ) => switch (category) {
    null => l10n.tonightCategoryAll,
    TargetCategory.planet => l10n.tonightCategoryPlanet,
    TargetCategory.galaxy => l10n.tonightCategoryGalaxy,
    TargetCategory.nebula => l10n.tonightCategoryNebula,
    TargetCategory.cluster => l10n.tonightCategoryCluster,
    TargetCategory.star => l10n.tonightCategoryStar,
  };

  static String sortLabel(TonightSort sort, AppLocalizations l10n) =>
      switch (sort) {
        TonightSort.schedule => l10n.tonightSortSchedule,
        TonightSort.score => l10n.tonightSortScore,
        TonightSort.altitude => l10n.tonightSortAltitude,
        TonightSort.magnitude => l10n.tonightSortMagnitude,
        TonightSort.bestTime => l10n.tonightSortBestTime,
      };

  static String suitabilityLabel(
    NightSuitability rating,
    AppLocalizations l10n,
  ) => switch (rating) {
    NightSuitability.excellent => l10n.tonightSuitabilityExcellent,
    NightSuitability.good => l10n.tonightSuitabilityGood,
    NightSuitability.fair => l10n.tonightSuitabilityFair,
    NightSuitability.poor => l10n.tonightSuitabilityPoor,
    NightSuitability.daylight => l10n.tonightSuitabilityDaylight,
  };

  static String darknessLabel(Darkness darkness, AppLocalizations l10n) =>
      switch (darkness) {
        Darkness.astronomical => l10n.darknessAstronomical,
        Darkness.nautical => l10n.darknessNautical,
        Darkness.civil => l10n.darknessCivil,
        Darkness.bright => l10n.darknessBright,
        Darkness.polarDay => l10n.darknessPolarDay,
      };

  static String compassLabel(
    CompassDirection direction,
    AppLocalizations l10n,
  ) => switch (direction) {
    CompassDirection.n => l10n.compassN,
    CompassDirection.ne => l10n.compassNE,
    CompassDirection.e => l10n.compassE,
    CompassDirection.se => l10n.compassSE,
    CompassDirection.s => l10n.compassS,
    CompassDirection.sw => l10n.compassSW,
    CompassDirection.w => l10n.compassW,
    CompassDirection.nw => l10n.compassNW,
  };

  /// Plain-language sky guidance for beginner mode.
  static String beginnerDirection(PlannedTarget target, AppLocalizations l10n) {
    final String dir = compassLabel(target.compassDirection, l10n);
    final double alt = target.effectivePosition.altitudeDeg;
    if (alt >= 75) {
      return l10n.tonightBeginnerOverhead(dir);
    }
    final int fists = target.fistsAboveHorizon;
    if (fists <= 1) {
      return l10n.tonightBeginnerHorizon(dir);
    }
    return l10n.tonightBeginnerDirection(dir, fists);
  }

  /// Plain-language difficulty verdict for beginner mode.
  static String difficultyLabel(double score, AppLocalizations l10n) {
    if (score >= 75) {
      return l10n.tonightDifficultyEasy;
    }
    if (score >= 55) {
      return l10n.tonightDifficultyModerate;
    }
    if (score >= TonightPlanner.visibleThreshold) {
      return l10n.tonightDifficultyHard;
    }
    return l10n.tonightDifficultyFaint;
  }

  static String? limitingFactorLabel(
    LimitingFactor factor,
    AppLocalizations l10n,
  ) => switch (factor) {
    LimitingFactor.none => null,
    LimitingFactor.altitude => l10n.tonightLimitingAltitude,
    LimitingFactor.twilight => l10n.tonightLimitingTwilight,
    LimitingFactor.moonlight => l10n.tonightLimitingMoonlight,
    LimitingFactor.skyBrightness => l10n.tonightLimitingSky,
    LimitingFactor.aperture => l10n.tonightLimitingAperture,
  };

  /// Local `HH:MM` clock string in [timeZoneId].
  static String localClock(DateTime utc, String timeZoneId) {
    final DateTime t = utc.toUtc();
    return SkyFormat.clock(t, TimeZoneRules.offsetAt(timeZoneId, t));
  }

  /// Local `HH:MM–HH:MM` span in [timeZoneId].
  static String localSpan(DateTime from, DateTime to, String timeZoneId) =>
      '${localClock(from, timeZoneId)}–${localClock(to, timeZoneId)}';

  /// Formats up to [maxSpans] visible [TimeSpan]s in [timeZoneId], joined with
  /// a locale-appropriate separator, or `null` if [spans] is empty.
  ///
  /// When [spans] contains more than [maxSpans] intervals and
  /// [preferredInstant] falls inside a later span, that span is preserved in
  /// chronological order alongside the earliest spans, and any omitted count is
  /// appended via [AppLocalizations.tonightVisibleWindowMore].
  static String? visibleWindows(
    List<TimeSpan> spans,
    String timeZoneId,
    AppLocalizations l10n, {
    DateTime? preferredInstant,
    int maxSpans = 2,
  }) {
    if (spans.isEmpty) {
      return null;
    }
    final int limit = maxSpans < 1 ? 1 : maxSpans;
    final List<TimeSpan> selected;
    if (spans.length <= limit) {
      selected = spans;
    } else {
      int preferredIdx = -1;
      if (preferredInstant != null) {
        preferredIdx = spans.indexWhere(
          (TimeSpan s) => s.contains(preferredInstant),
        );
      }
      if (preferredIdx >= limit) {
        selected = <TimeSpan>[...spans.take(limit - 1), spans[preferredIdx]];
      } else {
        selected = spans.take(limit).toList();
      }
    }
    final String joined = selected
        .map((TimeSpan s) => localSpan(s.start, s.end, timeZoneId))
        .join(l10n.tonightVisibleWindowSeparator);
    final int omitted = spans.length - selected.length;
    if (omitted > 0) {
      return l10n.tonightVisibleWindowMore(joined, omitted);
    }
    return joined;
  }

  /// Alternate-language name (e.g. English name when UI is in zh-TW) when
  /// both names exist and differ, or `null` otherwise.
  static String? alternateName(CatalogCandidate candidate, Locale locale) {
    if (candidate.solarSystemBody != null) {
      return null;
    }
    final String? en = candidate.englishName?.trim();
    final String? zh = candidate.chineseName?.trim();
    if (en == null || en.isEmpty || zh == null || zh.isEmpty || en == zh) {
      return null;
    }
    return locale.languageCode == 'zh' ? en : zh;
  }

  /// Specific localized object type (e.g. "Emission nebula", "Globular cluster").
  static String objectTypeLabel(
    CatalogCandidate candidate,
    AppLocalizations l10n,
  ) {
    final Body? body = candidate.solarSystemBody;
    if (body == Body.moon) {
      return l10n.targetTypeMoon;
    }
    if (body != null) {
      return l10n.targetTypePlanet;
    }
    return switch (candidate.dsoType) {
      'G' => l10n.targetTypeGalaxy,
      'GPair' => l10n.targetTypeGalaxyPair,
      'GGroup' || 'GTrpl' => l10n.targetTypeGalaxyGroup,
      'OCl' => l10n.targetTypeOpenCluster,
      'GCl' => l10n.targetTypeGlobularCluster,
      'PN' => l10n.targetTypePlanetaryNebula,
      'HII' || 'EmN' => l10n.targetTypeEmissionNebula,
      'RfN' => l10n.targetTypeReflectionNebula,
      'SNR' => l10n.targetTypeSupernovaRemnant,
      'DrkN' => l10n.targetTypeDarkNebula,
      'Cl+N' => l10n.targetTypeClusterNebula,
      'Neb' || 'Nova' => l10n.targetTypeNebula,
      '*Ass' => l10n.targetTypeAsterism,
      _ => switch (candidate.category) {
        TargetCategory.galaxy => l10n.targetTypeGalaxy,
        TargetCategory.nebula => l10n.targetTypeNebula,
        TargetCategory.cluster => l10n.targetTypeOpenCluster,
        TargetCategory.star => l10n.targetTypeStar,
        TargetCategory.planet => l10n.targetTypePlanet,
      },
    };
  }

  /// Formats an extended object's apparent angular dimensions (e.g. `85′ × 60′`
  /// or `3.0° × 1.1°`), or `null` for point sources.
  static String? angularSize(TargetPhotometry? photometry) {
    if (photometry == null ||
        !photometry.isExtended ||
        photometry.majorArcmin == null) {
      return null;
    }
    final double major = photometry.majorArcmin!;
    final double? minor = photometry.minorArcmin;
    if (minor != null && (major - minor).abs() >= 0.1) {
      return '${_formatArcmin(major)} × ${_formatArcmin(minor)}';
    }
    return _formatArcmin(major);
  }

  /// Angular size with a full-Moon diameter (`30′`) comparison for large objects.
  static String? angularSizeWithComparison(
    TargetPhotometry? photometry,
    AppLocalizations l10n,
  ) {
    final String? base = angularSize(photometry);
    if (base == null) {
      return null;
    }
    final double major = photometry!.majorArcmin!;
    if (major >= 15) {
      final String ratio = (major / 30.0).toStringAsFixed(1);
      return l10n.targetDetailSizeMoonCompare(base, ratio);
    }
    return base;
  }

  static String _formatArcmin(double arcmin) {
    if (arcmin >= 60) {
      return '${(arcmin / 60).toStringAsFixed(1)}°';
    }
    if (arcmin >= 10) {
      return '${arcmin.round()}′';
    }
    return '${arcmin.toStringAsFixed(1)}′';
  }

  /// Formats all disjoint visible [TimeSpan]s without truncation.
  static String? allVisibleWindows(
    List<TimeSpan> spans,
    String timeZoneId,
    AppLocalizations l10n,
  ) {
    if (spans.isEmpty) {
      return null;
    }
    return spans
        .map((TimeSpan s) => localSpan(s.start, s.end, timeZoneId))
        .join(l10n.tonightVisibleWindowSeparator);
  }

  /// Concise one-line summary for a star-catalogue target card.
  static String cardSummaryLine(
    PlannedTarget target,
    String timeZoneId,
    AppLocalizations l10n,
  ) {
    final String type = objectTypeLabel(target.candidate, l10n);
    final String? size = angularSize(target.candidate.photometry);
    final String peakAlt = '${target.peakAltitudeDeg.round()}°';
    final String peakTime = localClock(
      target.peakTime ?? target.bestTime,
      timeZoneId,
    );
    if (size != null) {
      return l10n.targetCardSummarySize(type, size, peakAlt, peakTime);
    }
    return l10n.targetCardSummary(type, peakAlt, peakTime);
  }

  /// Opening sentence of the observer's note, grounded in real computed timing.
  static String observerNote(
    PlannedTarget target,
    String timeZoneId,
    AppLocalizations l10n,
  ) {
    final String peakAlt = '${target.peakAltitudeDeg.toStringAsFixed(1)}°';
    final String peakTime = localClock(
      target.peakTime ?? target.bestTime,
      timeZoneId,
    );
    if (target.scheduled != null) {
      final String window = localSpan(
        target.scheduled!.start,
        target.scheduled!.end,
        timeZoneId,
      );
      return l10n.targetNoteScheduled(window, peakAlt, peakTime);
    }
    if (target.isVisible) {
      final String bestTime = localClock(target.bestTime, timeZoneId);
      return l10n.targetNoteBestTime(bestTime, peakAlt, peakTime);
    }
    return l10n.targetNoteFaint(peakAlt, peakTime);
  }

  /// Practical visual expectation tailored to object type and observability.
  static String visualExpectation(PlannedTarget target, AppLocalizations l10n) {
    final Body? body = target.candidate.solarSystemBody;
    if (body == Body.moon) {
      return l10n.targetExpectMoon;
    }
    if (body != null) {
      return l10n.targetExpectPlanet;
    }
    if (!target.isVisible) {
      return l10n.targetExpectBelowLimit;
    }
    if (target.candidate.category == TargetCategory.star) {
      return l10n.targetExpectStar;
    }
    if (target.bestScore >= 75) {
      return l10n.targetExpectDsoEasy;
    }
    if (target.bestScore >= 55) {
      return l10n.targetExpectDsoModerate;
    }
    return l10n.targetExpectDsoHard;
  }

  /// Calm explanation for the dominant limiting factor, or `null` for `none`.
  static String? limitingExplanation(
    LimitingFactor factor,
    AppLocalizations l10n,
  ) => switch (factor) {
    LimitingFactor.none => null,
    LimitingFactor.altitude => l10n.targetLimitExplainAltitude,
    LimitingFactor.twilight => l10n.targetLimitExplainTwilight,
    LimitingFactor.moonlight => l10n.targetLimitExplainMoonlight,
    LimitingFactor.skyBrightness => l10n.targetLimitExplainSky,
    LimitingFactor.aperture => l10n.targetLimitExplainAperture,
  };

  /// Computes horizon rise and set instants from [track] on [grid] using
  /// linear interpolation across `0°` altitude.
  static HorizonEvents horizonEvents(TargetTrack track, NightGrid grid) {
    final int n = track.positions.length < grid.count
        ? track.positions.length
        : grid.count;
    if (n == 0) {
      return const HorizonEvents(neverRises: true);
    }
    bool anyAbove = false;
    bool anyBelowOrOn = false;
    DateTime? rise;
    DateTime? set;

    for (int i = 0; i < n; i++) {
      final double a = track.positions[i].altitudeDeg;
      if (a > 0) {
        anyAbove = true;
      } else {
        anyBelowOrOn = true;
      }
      if (i + 1 < n) {
        final double b = track.positions[i + 1].altitudeDeg;
        if (a <= 0 && b > 0 && rise == null) {
          final double frac = (0 - a) / (b - a);
          rise = _gridInstant(grid, i + frac);
        } else if (a > 0 && b <= 0 && set == null) {
          final double frac = a / (a - b);
          set = _gridInstant(grid, i + frac);
        }
      }
    }
    if (anyAbove && !anyBelowOrOn) {
      return const HorizonEvents(alwaysUp: true);
    }
    if (!anyAbove) {
      return const HorizonEvents(neverRises: true);
    }
    return HorizonEvents(rise: rise, set: set);
  }

  /// Extracts evenly-spaced ephemeris rows (default: hourly) from [target]'s
  /// night track for the detail page's tabular ephemeris.
  static List<HourlySample> hourlySamples(
    PlannedTarget target,
    NightGrid grid, {
    Duration interval = const Duration(hours: 1),
  }) {
    final int n = target.track.positions.length < grid.count
        ? target.track.positions.length
        : grid.count;
    if (n == 0) {
      return const <HourlySample>[];
    }
    final int stride = (interval.inMicroseconds / grid.step.inMicroseconds)
        .round()
        .clamp(1, n);

    final List<int> indices = <int>[];
    for (int i = 0; i < n; i += stride) {
      indices.add(i);
    }
    if (indices.last != n - 1 && (n - 1 - indices.last) * 2 >= stride) {
      indices.add(n - 1);
    }

    // Filter to rows near or above horizon when any exist, otherwise keep all.
    final List<int> visibleIndices = <int>[
      for (final int i in indices)
        if (target.track.positions[i].altitudeDeg > -5) i,
    ];
    final List<int> active = visibleIndices.isNotEmpty
        ? visibleIndices
        : indices;

    // Identify which row to highlight: inside scheduled slot, or closest to bestTime.
    int closestToBest = active.first;
    int bestDiffMs = _gridInstant(
      grid,
      active.first.toDouble(),
    ).difference(target.bestTime).inMilliseconds.abs();
    for (final int i in active) {
      final int diff = _gridInstant(
        grid,
        i.toDouble(),
      ).difference(target.bestTime).inMilliseconds.abs();
      if (diff < bestDiffMs) {
        bestDiffMs = diff;
        closestToBest = i;
      }
    }

    final List<HourlySample> rows = <HourlySample>[];
    for (final int i in active) {
      final DateTime t = _gridInstant(grid, i.toDouble());
      final Horizontal pos = target.track.positions[i];
      final bool inScheduled =
          target.scheduled != null &&
          !t.isBefore(target.scheduled!.start) &&
          !t.isAfter(target.scheduled!.end);
      rows.add(
        HourlySample(
          time: t,
          position: pos,
          airmassValue: airmass(pos.altitudeDeg),
          score: target.track.scores[i],
          isHighlighted: target.scheduled != null
              ? inScheduled
              : i == closestToBest,
        ),
      );
    }
    return rows;
  }

  static DateTime _gridInstant(NightGrid grid, double index) => grid.start
      .toUtc()
      .add(Duration(microseconds: (grid.step.inMicroseconds * index).round()));
}
