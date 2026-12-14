import '../astro/night.dart';
import '../astro/types.dart';
import '../equipment/equipment_profile.dart';
import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart';
import '../weather/weather_conditions.dart';
import '../weather/weather_models.dart';
import 'journal_entry.dart';

/// Computes the Moon's state for an instant and observer (injectable in tests;
/// pass [MoonState.at] for live ephemeris calculation).
typedef MoonStateProvider = MoonState Function(DateTime utc, Observer observer);

/// One-tap builder for creating [JournalEntry] records from a [TonightPlan].
abstract final class JournalEntryBuilder {
  /// Builds a [JournalEntry] from a [PlannedTarget] inside [plan],
  /// automatically populating target metadata, site, equipment, Moon phase &
  /// illumination, sky brightness, and weather snapshot (when available).
  ///
  /// Resolution order for optional context:
  /// - **Equipment**: uses [equipment] if supplied, otherwise falls back to
  ///   [plan.instrument].
  /// - **Moon**: uses [moonState] if supplied; else calls [moonProvider] at
  ///   [observedAtUtc] if supplied; else falls back to [plan.moon].
  /// - **Weather**: if [weatherForecast] covers [observedAtUtc], evaluates that
  ///   exact instant via [WeatherConditions.evaluateHour]; otherwise falls back
  ///   to [plan.weather] if present; otherwise `null`.
  static JournalEntry fromTonightTarget({
    required String id,
    required TonightPlan plan,
    required PlannedTarget target,
    required DateTime observedAtUtc,
    EquipmentProfile? equipment,
    WeatherForecast? weatherForecast,
    MoonState? moonState,
    MoonStateProvider? moonProvider,
    JournalObservationKind observationKind = JournalObservationKind.night,
    int? seeingRating,
    int? transparencyRating,
    String notes = '',
    List<JournalAttachment> attachments = const <JournalAttachment>[],
  }) {
    final DateTime utc = observedAtUtc.toUtc();
    final JournalSiteSnapshot siteSnapshot = JournalSiteSnapshot.fromSite(
      plan.site,
    );
    final JournalEquipmentSnapshot equipmentSnapshot = equipment != null
        ? JournalEquipmentSnapshot.fromProfile(equipment)
        : JournalEquipmentSnapshot.fromInstrument(plan.instrument);

    final JournalMoonSnapshot moonSnapshot;
    if (moonState != null) {
      moonSnapshot = JournalMoonSnapshot.fromMoonState(moonState);
    } else if (moonProvider != null) {
      moonSnapshot = JournalMoonSnapshot.fromMoonState(
        moonProvider(utc, siteSnapshot.observer),
      );
    } else {
      moonSnapshot = JournalMoonSnapshot.fromNightSummary(plan.moon);
    }

    JournalWeatherSnapshot? weatherSnapshot;
    if (weatherForecast != null) {
      final HourlyWeather? hourly = weatherForecast.sampleAt(utc);
      if (hourly != null) {
        weatherSnapshot = JournalWeatherSnapshot.fromHourlyConditions(
          WeatherConditions.evaluateHour(hourly),
        );
      }
    }
    weatherSnapshot ??= plan.weather == null
        ? null
        : JournalWeatherSnapshot.fromNightSummary(plan.weather!);

    final LocalDate observingDate = TimeZoneRules.isKnown(plan.site.timeZoneId)
        ? LocalDate.forObservingInstant(utc, plan.site.timeZoneId)
        : plan.eveningDate;

    final double skyMpsas = target.bestSkyMpsas ?? plan.darkSky.mpsas;

    return JournalEntry(
      id: id,
      observedAtUtc: utc,
      observingDate: observingDate,
      target: JournalTarget.fromCandidate(
        target.candidate,
        observationKind: observationKind,
      ),
      site: siteSnapshot,
      equipment: equipmentSnapshot,
      moon: moonSnapshot,
      weather: weatherSnapshot,
      seeingRating: seeingRating,
      transparencyRating: transparencyRating,
      skyMpsas: skyMpsas,
      notes: notes,
      attachments: attachments,
    );
  }
}
