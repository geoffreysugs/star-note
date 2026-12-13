import 'package:flutter/widgets.dart' show Locale;

import '../../core/astro/night.dart';
import '../../core/astro/time_span.dart';
import '../../core/astro/types.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/sky/observability.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';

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
}
