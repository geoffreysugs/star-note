import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/events/events.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../l10n/generated/app_localizations.dart';

/// Shared formatting and localization helpers for celestial events UI.
abstract final class EventsFormat {
  static String categoryLabel(CelestialEventKind kind, AppLocalizations l10n) =>
      switch (kind) {
        CelestialEventKind.meteorShower => l10n.eventsFilterMeteor,
        CelestialEventKind.lunarConjunction ||
        CelestialEventKind.planetaryConjunction => l10n.eventsFilterConjunction,
        CelestialEventKind.opposition => l10n.eventsFilterOpposition,
        CelestialEventKind.maxElongation => l10n.eventsFilterElongation,
        CelestialEventKind.lunarOccultation => l10n.eventsFilterOccultation,
        CelestialEventKind.lunarEclipse => l10n.eventsFilterEclipse,
      };

  static String showerName(String code, AppLocalizations l10n) =>
      switch (code) {
        'QUA' => l10n.eventsShowerQua,
        'LYR' => l10n.eventsShowerLyr,
        'ETA' => l10n.eventsShowerEta,
        'SDA' => l10n.eventsShowerSda,
        'PER' => l10n.eventsShowerPer,
        'DRA' => l10n.eventsShowerDra,
        'ORI' => l10n.eventsShowerOri,
        'STA' => l10n.eventsShowerSta,
        'NTA' => l10n.eventsShowerNta,
        'LEO' => l10n.eventsShowerLeo,
        'GEM' => l10n.eventsShowerGem,
        'URS' => l10n.eventsShowerUrs,
        _ => code,
      };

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

  static String moonInterferenceLabel(
    MoonInterference level,
    AppLocalizations l10n,
  ) => switch (level) {
    MoonInterference.minimal => l10n.eventsMoonMinimal,
    MoonInterference.moderate => l10n.eventsMoonModerate,
    MoonInterference.severe => l10n.eventsMoonSevere,
  };

  static String elongationSideLabel(
    ElongationSide side,
    AppLocalizations l10n,
  ) => switch (side) {
    ElongationSide.eastern => l10n.eventsElongationEast,
    ElongationSide.western => l10n.eventsElongationWest,
  };

  static String eclipseKindLabel(
    LunarEclipseKind kind,
    AppLocalizations l10n,
  ) => switch (kind) {
    LunarEclipseKind.penumbral => l10n.eventsEclipsePenumbral,
    LunarEclipseKind.partial => l10n.eventsEclipsePartial,
    LunarEclipseKind.total => l10n.eventsEclipseTotal,
  };

  /// Classical instrument glyph used in the observatory ledger rows.
  static String glyphFor(CelestialEventItem item) => switch (item) {
    MeteorShowerEventItem() => '∗',
    ConjunctionEventItem(event: final ConjunctionEvent e) =>
      e.kind == ConjunctionKind.lunar ? '☽' : '☌',
    OppositionEventItem() => '☍',
    MaxElongationEventItem() => '∠',
    LunarOccultationEventItem() => '◐',
    LunarEclipseEventItem() => '●',
  };

  /// Primary localized title for a [CelestialEventItem].
  static String title(
    CelestialEventItem item,
    AppLocalizations l10n,
    Locale locale,
  ) {
    final bool isZh = locale.languageCode == 'zh';
    return switch (item) {
      MeteorShowerEventItem(event: final MeteorShowerEvent e) => showerName(
        e.shower.code,
        l10n,
      ),
      ConjunctionEventItem(event: final ConjunctionEvent e) =>
        '${bodyName(e.primary, l10n)} · ${bodyName(e.secondary, l10n)}',
      OppositionEventItem(event: final OppositionEvent e) =>
        '${bodyName(e.body, l10n)} ${l10n.eventsFilterOpposition}',
      MaxElongationEventItem(event: final MaxElongationEvent e) =>
        '${bodyName(e.body, l10n)} · ${elongationSideLabel(e.side, l10n)}',
      LunarOccultationEventItem(event: final LunarOccultationEvent e) =>
        isZh && e.star.nameZh != null && e.star.nameZh!.isNotEmpty
            ? '${l10n.eventsFilterOccultation} · ${e.star.nameZh} (${e.star.name})'
            : '${l10n.eventsFilterOccultation} · ${e.star.name}',
      LunarEclipseEventItem(event: final LunarEclipseEvent e) =>
        eclipseKindLabel(e.eclipse.kind, l10n),
    };
  }

  /// Concise one-line numeric summary for a [CelestialEventItem].
  static String summary(
    CelestialEventItem item,
    AppLocalizations l10n,
  ) => switch (item) {
    MeteorShowerEventItem(event: final MeteorShowerEvent e) =>
      'ZHR ${e.shower.isVariableZhr ? '~' : ''}${e.shower.zhr} · '
          '${l10n.eventsDetailMoonImpact}: '
          '${moonInterferenceLabel(e.moonInterference, l10n)}',
    ConjunctionEventItem(event: final ConjunctionEvent e) =>
      '${(e.separationAtNightDeg ?? e.separationDeg).toStringAsFixed(2)}° · '
          '${l10n.eventsDetailSunElongation} '
          '${e.sunElongationDeg.toStringAsFixed(0)}°',
    OppositionEventItem(event: final OppositionEvent e) =>
      '${e.magnitude >= 0 ? '+' : ''}${e.magnitude.toStringAsFixed(1)} mag · '
          '${e.apparentDiameterArcsec.toStringAsFixed(1)}" · '
          '${e.distanceAu.toStringAsFixed(2)} AU',
    MaxElongationEventItem(event: final MaxElongationEvent e) =>
      '${e.elongationDeg.toStringAsFixed(1)}° · '
          '${e.magnitude >= 0 ? '+' : ''}${e.magnitude.toStringAsFixed(1)} mag',
    LunarOccultationEventItem(event: final LunarOccultationEvent e) =>
      '${e.star.magnitude.toStringAsFixed(1)} mag · '
          '${e.duration.inMinutes} min'
          '${e.isGrazing ? ' · ${l10n.eventsDetailGrazing}' : ''}',
    LunarEclipseEventItem(event: final LunarEclipseEvent e) =>
      e.isVisible
          ? '${l10n.eventsDetailVisible} · '
                '${e.moonAltitudeAtPeakDeg.toStringAsFixed(0)}°'
          : l10n.eventsDetailNotVisible,
  };

  /// True when observing the event carries a close-to-Sun safety risk.
  static bool needsSunSafetyWarning(CelestialEventItem item) => switch (item) {
    ConjunctionEventItem(event: final ConjunctionEvent e) =>
      e.needsSunSafetyWarning,
    MaxElongationEventItem(event: final MaxElongationEvent e) =>
      e.needsSunSafetyWarning,
    _ => false,
  };

  /// Formats [utc] as `YYYY-MM-DD HH:MM` in the observer's IANA time zone.
  static String localDateTime(DateTime utc, String timeZoneId) {
    final DateTime u = utc.toUtc();
    final Duration offset = TimeZoneRules.isKnown(timeZoneId)
        ? TimeZoneRules.offsetAt(timeZoneId, u)
        : Duration.zero;
    final DateTime local = u.add(offset);
    return '${_pad4(local.year)}-${_pad2(local.month)}-${_pad2(local.day)} '
        '${_pad2(local.hour)}:${_pad2(local.minute)}';
  }

  /// Formats [utc] as `MM-DD` in the observer's IANA time zone.
  static String localMonthDay(DateTime utc, String timeZoneId) {
    final DateTime u = utc.toUtc();
    final Duration offset = TimeZoneRules.isKnown(timeZoneId)
        ? TimeZoneRules.offsetAt(timeZoneId, u)
        : Duration.zero;
    final DateTime local = u.add(offset);
    return '${_pad2(local.month)}-${_pad2(local.day)}';
  }

  /// Formats [utc] as `HH:MM` in the observer's IANA time zone.
  static String localClock(DateTime utc, String timeZoneId) {
    final DateTime u = utc.toUtc();
    final Duration offset = TimeZoneRules.isKnown(timeZoneId)
        ? TimeZoneRules.offsetAt(timeZoneId, u)
        : Duration.zero;
    final DateTime local = u.add(offset);
    return '${_pad2(local.hour)}:${_pad2(local.minute)}';
  }

  /// Formats [utc] as `YYYY-MM-DD HH:MM UTC`.
  static String utcDateTime(DateTime utc) {
    final DateTime u = utc.toUtc();
    return '${_pad4(u.year)}-${_pad2(u.month)}-${_pad2(u.day)} '
        '${_pad2(u.hour)}:${_pad2(u.minute)} UTC';
  }

  static String _pad2(int v) => v.toString().padLeft(2, '0');
  static String _pad4(int v) => v.toString().padLeft(4, '0');
}
