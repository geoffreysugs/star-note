import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/notify/notify.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/solar/solar_events.dart';
import '../../core/weather/weather_models.dart';

/// Builds a [ReminderEvaluationInput] from the currently selected site,
/// tonight's observing plan, weather forecasts, and offline solar events.
///
/// - When [site] is `null`, returns an input containing only [nowUtc] so all
///   site-dependent rules stay inactive.
/// - Only attaches [plan], [forecast], and [previousForecast] when
///   `plan.eveningDate` matches tonight's observing date at [site], so
///   browsing another date on the Tonight page does not alter active reminders.
/// - During polar day or white nights where `astronomicalDusk` /
///   `astronomicalDawn` are `null`, night bounds remain `null` and night-based
///   rules are skipped automatically.
ReminderEvaluationInput buildReminderInput({
  required DateTime nowUtc,
  ObservingSite? site,
  TonightPlan? plan,
  WeatherForecast? forecast,
  WeatherForecast? previousForecast,
  SolarSpecialEvents? solarEvents,
}) {
  final DateTime utcNow = nowUtc.toUtc();
  if (site == null) {
    return ReminderEvaluationInput(nowUtc: utcNow);
  }

  final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
      ? site.timeZoneId
      : 'Etc/UTC';
  final LocalDate tonight = LocalDate.forObservingInstant(utcNow, zoneId);
  final bool planIsTonight = plan != null && plan.eveningDate == tonight;

  final List<UpcomingEventInput> events = solarEvents == null
      ? const <UpcomingEventInput>[]
      : ReminderEngine.eventsFromSolar(solarEvents);

  if (!planIsTonight) {
    return ReminderEvaluationInput(
      nowUtc: utcNow,
      siteId: site.id,
      siteName: site.name,
      events: events,
    );
  }

  return ReminderEvaluationInput(
    nowUtc: utcNow,
    siteId: site.id,
    siteName: site.name,
    nightStartUtc: plan.night.astronomicalDusk,
    nightEndUtc: plan.night.astronomicalDawn,
    moonIlluminationPct: plan.moon.illuminatedFraction * 100.0,
    forecast: forecast,
    previousForecast: previousForecast,
    events: events,
  );
}
