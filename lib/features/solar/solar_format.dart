import '../../core/astro/types.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/solar/solar_activity.dart';
import '../../core/solar/solar_day.dart';
import '../../core/solar/solar_safety.dart';
import '../../l10n/generated/app_localizations.dart';

/// Localised formatting helpers for the solar observing screen.
abstract final class SolarFormat {
  static String daylightLabel(SolarDaylight kind, AppLocalizations l10n) =>
      switch (kind) {
        SolarDaylight.normal => l10n.solarDaylightNormal,
        SolarDaylight.lowSun => l10n.solarDaylightLowSun,
        SolarDaylight.polarDay => l10n.solarDaylightPolarDay,
        SolarDaylight.polarNight => l10n.solarDaylightPolarNight,
      };

  static String featureTitle(SolarFeatureKind feature, AppLocalizations l10n) =>
      switch (feature) {
        SolarFeatureKind.sunspots => l10n.solarFeatureSunspots,
        SolarFeatureKind.faculae => l10n.solarFeatureFaculae,
        SolarFeatureKind.granulation => l10n.solarFeatureGranulation,
        SolarFeatureKind.limbDarkening => l10n.solarFeatureLimbDarkening,
        SolarFeatureKind.prominences => l10n.solarFeatureProminences,
        SolarFeatureKind.filaments => l10n.solarFeatureFilaments,
        SolarFeatureKind.plages => l10n.solarFeaturePlages,
        SolarFeatureKind.spicules => l10n.solarFeatureSpicules,
        SolarFeatureKind.flares => l10n.solarFeatureFlares,
        SolarFeatureKind.chromosphericNetwork =>
          l10n.solarFeatureChromosphericNetwork,
        SolarFeatureKind.calciumPlages => l10n.solarFeatureCalciumPlages,
        SolarFeatureKind.activeRegionBrightening =>
          l10n.solarFeatureActiveRegionBrightening,
      };

  static String featureNote(SolarFeatureKind feature, AppLocalizations l10n) =>
      switch (feature) {
        SolarFeatureKind.sunspots => l10n.solarFeatureSunspotsNote,
        SolarFeatureKind.faculae => l10n.solarFeatureFaculaeNote,
        SolarFeatureKind.granulation => l10n.solarFeatureGranulationNote,
        SolarFeatureKind.limbDarkening => l10n.solarFeatureLimbDarkeningNote,
        SolarFeatureKind.prominences => l10n.solarFeatureProminencesNote,
        SolarFeatureKind.filaments => l10n.solarFeatureFilamentsNote,
        SolarFeatureKind.plages => l10n.solarFeaturePlagesNote,
        SolarFeatureKind.spicules => l10n.solarFeatureSpiculesNote,
        SolarFeatureKind.flares => l10n.solarFeatureFlaresNote,
        SolarFeatureKind.chromosphericNetwork =>
          l10n.solarFeatureChromosphericNetworkNote,
        SolarFeatureKind.calciumPlages => l10n.solarFeatureCalciumPlagesNote,
        SolarFeatureKind.activeRegionBrightening =>
          l10n.solarFeatureActiveRegionBrighteningNote,
      };

  static String imageryChannelLabel(
    SolarImageryChannel channel,
    AppLocalizations l10n,
  ) => switch (channel) {
    SolarImageryChannel.whiteLight => l10n.solarImageryChannelWhiteLight,
    SolarImageryChannel.hAlpha => l10n.solarImageryChannelHAlpha,
    SolarImageryChannel.aia304 => l10n.solarImageryChannelAia304,
    SolarImageryChannel.aia1600 => l10n.solarImageryChannelAia1600,
    SolarImageryChannel.aia171 => l10n.solarImageryChannelAia171,
    SolarImageryChannel.magnetogram => l10n.solarImageryChannelMagnetogram,
  };

  static String eclipseKindLabel(
    SolarEclipseKind kind,
    AppLocalizations l10n,
  ) => switch (kind) {
    SolarEclipseKind.partial => l10n.solarEclipsePartial,
    SolarEclipseKind.annular => l10n.solarEclipseAnnular,
    SolarEclipseKind.total => l10n.solarEclipseTotal,
  };

  static String sourceStatus({
    required SolarDataSource source,
    required DateTime? fetchedAtUtc,
    required String? timeZoneId,
    required AppLocalizations l10n,
  }) {
    final String stamp = fetchedAtUtc == null
        ? '—'
        : localDateTime(fetchedAtUtc, timeZoneId);
    return switch (source) {
      SolarDataSource.live => l10n.solarSourceLive(stamp),
      SolarDataSource.cache => l10n.solarSourceCached(stamp),
      SolarDataSource.staleCache => l10n.solarSourceStaleCache(stamp),
      SolarDataSource.unavailable => l10n.solarSourceUnavailable,
    };
  }

  /// Formats a UTC instant as `HH:mm` in [timeZoneId] (or UTC if unknown).
  static String localClock(DateTime utc, String? timeZoneId) {
    final DateTime wall = _toWall(utc, timeZoneId);
    return '${_two(wall.hour)}:${_two(wall.minute)}';
  }

  /// Formats a UTC instant as `MM-dd HH:mm` in [timeZoneId] (or `MM-dd HH:mm UTC`).
  static String localDateTime(DateTime utc, String? timeZoneId) {
    final DateTime wall = _toWall(utc, timeZoneId);
    final bool hasTz = timeZoneId != null && TimeZoneRules.isKnown(timeZoneId);
    final String base =
        '${_two(wall.month)}-${_two(wall.day)} ${_two(wall.hour)}:${_two(wall.minute)}';
    return hasTz ? base : '$base UTC';
  }

  /// Formats a UTC instant as `YYYY-MM-DD` in [timeZoneId] (or UTC).
  static String localDate(DateTime utc, String? timeZoneId) {
    final DateTime wall = _toWall(utc, timeZoneId);
    return '${wall.year}-${_two(wall.month)}-${_two(wall.day)}';
  }

  /// Formats a plain local calendar date (`YYYY-MM-DD`).
  static String plainDate(DateTime date) =>
      '${date.year}-${_two(date.month)}-${_two(date.day)}';

  /// Formats a span of two UTC instants as `HH:mm–HH:mm` in [timeZoneId].
  static String localSpan(DateTime from, DateTime to, String? timeZoneId) =>
      '${localClock(from, timeZoneId)}–${localClock(to, timeZoneId)}';

  /// Formats a duration compactly using localized hour/minute units.
  static String duration(Duration d, AppLocalizations l10n) {
    final int totalMinutes = d.inMinutes;
    if (totalMinutes <= 0) {
      return l10n.solarDurationM(0);
    }
    final int h = totalMinutes ~/ 60;
    final int m = totalMinutes % 60;
    if (h == 0) {
      return l10n.solarDurationM(m);
    }
    if (m == 0) {
      return l10n.solarDurationH(h);
    }
    return l10n.solarDurationHm(h, m);
  }

  /// Formats an altitude angle in degrees (e.g. `64°` or `12.4°`).
  static String altitude(double deg, {int decimals = 0}) =>
      '${deg.toStringAsFixed(decimals)}°';

  static DateTime _toWall(DateTime utc, String? timeZoneId) {
    final DateTime u = utc.toUtc();
    if (timeZoneId != null && TimeZoneRules.isKnown(timeZoneId)) {
      return u.add(TimeZoneRules.offsetAt(timeZoneId, u));
    }
    return u;
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
