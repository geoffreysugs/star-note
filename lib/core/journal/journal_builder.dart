import '../astro/night.dart';
import '../astro/types.dart';
import '../equipment/equipment_profile.dart';
import '../geo/observing_site.dart';
import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart';
import '../spectrum/spectral_catalog.dart';
import '../spectrum/spectrum_plan.dart';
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

    final double? skyMpsas = _skyReading(
      TonightPlanner.skyMpsasToward(
            site: plan.site,
            darkSky: plan.darkSky,
            time: utc,
            body: target.candidate.solarSystemBody,
            raHours: target.raHours,
            decDeg: target.decDeg,
          ) ??
          target.bestSkyMpsas ??
          plan.darkSky.mpsas,
    );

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

  /// Target of every solar entry; the same id the planner gives the Sun.
  static JournalTarget sunTarget() => JournalTarget(
    id: 'body:${Body.sun.name}',
    designation: '\u2609',
    observationKind: JournalObservationKind.solar,
  );

  /// Builds a solar observation at [site] on the local calendar day [date].
  ///
  /// The caller must have passed the solar safety gate. No sky brightness is
  /// recorded for a daytime session.
  static JournalEntry fromSolar({
    required String id,
    required ObservingSite site,
    required LocalDate date,
    required DateTime observedAtUtc,
    required MoonState moonState,
    EquipmentProfile? equipment,
    WeatherForecast? weatherForecast,
  }) => JournalEntry(
    id: id,
    observedAtUtc: observedAtUtc,
    observingDate: date,
    target: sunTarget(),
    site: JournalSiteSnapshot.fromSite(site),
    equipment: _equipmentOf(equipment),
    moon: JournalMoonSnapshot.fromMoonState(moonState),
    weather: _weatherAt(weatherForecast, observedAtUtc),
  );

  /// Target of a spectroscopic entry. Only stars keep a spectral type, which
  /// is what the spectral-class achievement counts.
  static JournalTarget spectrumTarget(SpectralTargetSpec spec) {
    final bool nebula = spec.category.isEmissionNebula;
    return JournalTarget(
      id: spec.id,
      designation: spec.designation,
      secondaryDesignation: spec.secondaryDesignation,
      englishName: spec.englishName,
      chineseName: spec.chineseName,
      category: spec.body != null
          ? TargetCategory.planet
          : nebula
          ? TargetCategory.nebula
          : TargetCategory.star,
      spectralType: nebula || spec.body != null || spec.spectralType.isEmpty
          ? null
          : spec.spectralType,
      observationKind: JournalObservationKind.spectrum,
    );
  }

  /// Builds a spectroscopic observation of [item] from [plan].
  static JournalEntry fromSpectrumTarget({
    required String id,
    required SpectrumPlan plan,
    required PlannedSpectrumTarget item,
    required DateTime observedAtUtc,
    required MoonState moonState,
    EquipmentProfile? equipment,
    WeatherForecast? weatherForecast,
  }) => JournalEntry(
    id: id,
    observedAtUtc: observedAtUtc,
    observingDate: plan.eveningDate,
    target: spectrumTarget(item.target),
    site: JournalSiteSnapshot.fromSite(plan.site),
    equipment: _equipmentOf(equipment),
    moon: JournalMoonSnapshot.fromMoonState(moonState),
    weather: _weatherAt(weatherForecast, observedAtUtc),
    skyMpsas: _skyReading(
      TonightPlanner.skyMpsasToward(
            site: plan.site,
            darkSky: plan.darkSky,
            time: observedAtUtc,
            body: item.target.body,
            raHours: item.target.raHours,
            decDeg: item.target.decDeg,
          ) ??
          plan.darkSky.mpsas,
    ),
  );

  /// Null for a daylight or bright twilight sky, which is far outside what a
  /// sky quality reading covers. Logging then must still work.
  static double? _skyReading(double mpsas) =>
      JournalEntry.isSkyReading(mpsas) ? mpsas : null;

  static JournalEquipmentSnapshot _equipmentOf(EquipmentProfile? equipment) =>
      equipment == null
      ? JournalEquipmentSnapshot(name: '\u2014')
      : JournalEquipmentSnapshot.fromProfile(equipment);

  static JournalWeatherSnapshot? _weatherAt(
    WeatherForecast? forecast,
    DateTime atUtc,
  ) {
    final HourlyWeather? hourly = forecast?.sampleAt(atUtc.toUtc());
    return hourly == null
        ? null
        : JournalWeatherSnapshot.fromHourlyConditions(
            WeatherConditions.evaluateHour(hourly),
          );
  }
}
