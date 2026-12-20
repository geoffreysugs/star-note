import 'package:flutter/widgets.dart' show Locale;

import '../../core/astro/types.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/journal/journal.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../tonight/tonight_format.dart';

/// Localised formatting for the observing journal screens.
abstract final class JournalFormat {
  /// Solar-system body behind a `body:<name>` target id, if any.
  static Body? bodyOf(JournalTarget target) {
    const String prefix = 'body:';
    if (!target.id.startsWith(prefix)) {
      return null;
    }
    final String name = target.id.substring(prefix.length);
    for (final Body b in Body.values) {
      if (b.name == name) {
        return b;
      }
    }
    return null;
  }

  /// Primary name for [target] in [locale]; mirrors
  /// [TonightFormat.displayName] for catalogue candidates.
  static String displayName(
    JournalTarget target,
    AppLocalizations l10n,
    Locale locale,
  ) {
    final Body? body = bodyOf(target);
    if (body != null) {
      return TonightFormat.bodyName(body, l10n);
    }
    final String? zh = target.chineseName;
    final String? en = target.englishName;
    if (locale.languageCode == 'zh' && zh != null && zh.isNotEmpty) {
      return zh;
    }
    if (en != null && en.isNotEmpty) {
      return en;
    }
    if (zh != null && zh.isNotEmpty) {
      return zh;
    }
    return target.designation;
  }

  /// `HH:mm` in the site's time zone at the moment of observation.
  static String localClock(JournalEntry entry) =>
      TonightFormat.localClock(entry.observedAtUtc, entry.site.timeZoneId);

  /// Local wall-clock time of the observation at the site.
  static DateTime localDateTime(JournalEntry entry) {
    final DateTime utc = entry.observedAtUtc.toUtc();
    final DateTime shifted = utc.add(
      TimeZoneRules.offsetAt(entry.site.timeZoneId, utc),
    );
    return DateTime(
      shifted.year,
      shifted.month,
      shifted.day,
      shifted.hour,
      shifted.minute,
    );
  }

  /// UTC instant for local [hour]:[minute] on [night] (or the following
  /// calendar day).
  ///
  /// Night and spectrum sessions run from noon on [night] to noon the next
  /// day, so times before 12:00 map to `night + 1 day` (which also covers
  /// high-latitude winter mornings after 06:00 before sunrise). Solar entries
  /// follow the 06:00 cutoff used by [LocalDate.forObservingInstant].
  ///
  /// When [anchorUtc] is provided for a night/spectrum entry whose original
  /// observation fell on the morning of [night] itself (for example, logged
  /// from the Tonight page between 06:00 and 11:59 after
  /// [LocalDate.forObservingInstant] rolled over), the 06:00 cutoff is kept so
  /// morning edits stay on [night] instead of jumping a full day ahead.
  static DateTime utcForNightClock(
    LocalDate night,
    int hour,
    int minute,
    String timeZoneId, {
    JournalObservationKind kind = JournalObservationKind.night,
    DateTime? anchorUtc,
  }) {
    int cutoff = kind == JournalObservationKind.solar ? 6 : 12;
    if (cutoff == 12 && anchorUtc != null) {
      final DateTime a = anchorUtc.toUtc();
      final DateTime local = a.add(TimeZoneRules.offsetAt(timeZoneId, a));
      if (LocalDate(local.year, local.month, local.day) == night &&
          local.hour < 12) {
        cutoff = 6;
      }
    }
    final LocalDate calendar = hour < cutoff ? night.addDays(1) : night;
    final DateTime wall = DateTime.utc(
      calendar.year,
      calendar.month,
      calendar.day,
      hour,
      minute,
    );
    // Two passes settle the offset across a DST change.
    Duration offset = TimeZoneRules.offsetAt(timeZoneId, wall);
    DateTime utc = wall.subtract(offset);
    offset = TimeZoneRules.offsetAt(timeZoneId, utc);
    utc = wall.subtract(offset);
    return utc;
  }

  static String equipmentLabel(
    JournalEquipmentSnapshot equipment,
    AppLocalizations l10n,
  ) {
    if (equipment.name.trim().isNotEmpty) {
      return equipment.name;
    }
    if (equipment.opticsKind == OpticsKind.nakedEye ||
        equipment.apertureMm == null) {
      return l10n.journalEquipmentNakedEye;
    }
    return l10n.journalEquipmentAperture(
      equipment.apertureMm!.toStringAsFixed(0),
    );
  }

  static String moonLabel(JournalMoonSnapshot moon, AppLocalizations l10n) {
    final int pct = (moon.illuminatedFraction * 100).round();
    final String phase = moon.isWaxing
        ? l10n.tonightMoonWaxing(pct)
        : l10n.tonightMoonWaning(pct);
    final double? alt = moon.altitudeDeg;
    if (alt != null) {
      return alt < 0
          ? '$phase · ${l10n.journalMoonBelow}'
          : '$phase · ${SkyFormat.signedDeg(alt)}';
    }
    if (moon.isUp == false) {
      return '$phase · ${l10n.journalMoonBelow}';
    }
    return phase;
  }

  static String? skyLabel(double? mpsas, AppLocalizations l10n) =>
      mpsas == null ? null : l10n.journalSkyValue(mpsas.toStringAsFixed(1));

  static String weatherLabel(
    JournalWeatherSnapshot? weather,
    AppLocalizations l10n,
  ) {
    if (weather == null) {
      return l10n.journalWeatherNone;
    }
    final List<String> parts = <String>[
      l10n.journalWeatherCloud(
        (weather.effectiveCloudPct ?? weather.cloudCoverPct).round(),
      ),
      if (weather.relativeHumidityPct != null)
        l10n.journalWeatherHumidity(weather.relativeHumidityPct!.round()),
      if (weather.transparency != null)
        _pair(
          l10n.journalTransparencyLabel,
          TonightFormat.transparencyLabel(weather.transparency!, l10n),
        ),
      if (weather.seeing != null)
        _pair(
          l10n.journalSeeingLabel,
          TonightFormat.seeingLabel(weather.seeing!, l10n),
        ),
    ];
    return parts.join(' · ');
  }

  static String _pair(String label, String value) => '$label $value';

  static String ratingWord(int rating, AppLocalizations l10n) =>
      switch (rating) {
        1 => l10n.journalRating1,
        2 => l10n.journalRating2,
        3 => l10n.journalRating3,
        4 => l10n.journalRating4,
        _ => l10n.journalRating5,
      };

  /// Compact advanced-mode ratings, e.g. `S3 T4`; `null` when unrated.
  static String? ratingsShort(JournalEntry entry) {
    final List<String> parts = <String>[
      if (entry.seeingRating != null) 'S${entry.seeingRating}',
      if (entry.transparencyRating != null) 'T${entry.transparencyRating}',
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }

  /// First line of [notes], trimmed to [maxChars].
  static String? notesExcerpt(String notes, {int maxChars = 90}) {
    final String trimmed = notes.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final String firstLine = trimmed.split(RegExp(r'\r?\n')).first.trim();
    final List<int> runes = firstLine.runes.toList();
    if (runes.length <= maxChars) {
      return firstLine;
    }
    return '${String.fromCharCodes(runes.take(maxChars))}…';
  }

  /// Parses the sky brightness field: `null` for empty, [double.nan] for an
  /// invalid value, otherwise the value (10..25).
  static double? parseSky(String raw) {
    final String text = raw.trim().replaceAll(',', '.');
    if (text.isEmpty) {
      return null;
    }
    final double? v = double.tryParse(text);
    if (v == null || !v.isFinite || v < 10 || v > 25) {
      return double.nan;
    }
    return v;
  }
}
