import '../../core/astro/astro_engine.dart';
import '../../core/astro/night.dart';
import '../../core/astro/types.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/notify/notify.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/weather/weather_models.dart';

/// Dark window and moonlight of tonight at one site.
typedef ReminderNight = ({
  DateTime? darkStartUtc,
  DateTime? darkEndUtc,
  double moonIlluminationPct,
});

/// The observing night that `nowUtc` belongs to at [site] (before 06:00 local
/// time it is still the night that began yesterday).
ReminderNight reminderNightFor(ObservingSite site, DateTime nowUtc) {
  final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
      ? site.timeZoneId
      : 'Etc/UTC';
  final LocalDate evening = LocalDate.forObservingInstant(nowUtc, zoneId);
  final NightWindow night = NightWindow.compute(
    Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    ),
    TimeZoneRules.localToUtc(
      zoneId,
      evening.year,
      evening.month,
      evening.day,
      12,
    ),
  );
  return (
    darkStartUtc: night.astronomicalDusk,
    darkEndUtc: night.astronomicalDawn,
    moonIlluminationPct:
        AstroEngine.illumination(
          Body.moon,
          night.solarMidnight,
        ).illuminatedFraction *
        100.0,
  );
}

/// Builds a [ReminderEvaluationInput] for the selected site.
///
/// Without a [site] only [nowUtc] is set, so site rules stay inactive. In polar
/// day and white nights the dark window is `null` and night rules are skipped.
ReminderEvaluationInput buildReminderInput({
  required DateTime nowUtc,
  ObservingSite? site,
  ReminderNight? night,
  WeatherForecast? forecast,
  WeatherForecast? previousForecast,
  List<UpcomingEventInput> events = const <UpcomingEventInput>[],
}) {
  if (site == null) {
    return ReminderEvaluationInput(nowUtc: nowUtc);
  }
  return ReminderEvaluationInput(
    nowUtc: nowUtc,
    siteId: site.id,
    siteName: site.name,
    nightStartUtc: night?.darkStartUtc,
    nightEndUtc: night?.darkEndUtc,
    moonIlluminationPct: night?.moonIlluminationPct,
    forecast: forecast,
    previousForecast: previousForecast,
    events: events,
  );
}
