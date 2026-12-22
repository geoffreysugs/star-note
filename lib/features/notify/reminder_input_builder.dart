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

/// Tomorrow night, and until when today may still call it "tomorrow".
typedef ReminderTomorrow = ({ReminderNight night, DateTime noticeUntilUtc});

/// `null` between midnight and 06:00, when the night still running began
/// "yesterday" and the coming one is not "tomorrow night".
ReminderTomorrow? reminderTomorrowFor(ObservingSite site, DateTime nowUtc) {
  final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
      ? site.timeZoneId
      : 'Etc/UTC';
  final LocalDate today = LocalDate.forObservingInstant(nowUtc, zoneId);
  final DateTime next = DateTime.utc(today.year, today.month, today.day + 1);
  final DateTime midnight = TimeZoneRules.localToUtc(
    zoneId,
    next.year,
    next.month,
    next.day,
  );
  if (!nowUtc.isBefore(midnight)) {
    return null;
  }
  return (
    night: reminderNightFor(site, nowUtc.add(const Duration(days: 1))),
    noticeUntilUtc: midnight,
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
  ReminderTomorrow? tomorrow,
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
    tomorrowStartUtc: tomorrow?.night.darkStartUtc,
    tomorrowEndUtc: tomorrow?.night.darkEndUtc,
    tomorrowMoonIlluminationPct: tomorrow?.night.moonIlluminationPct,
    tomorrowNoticeUntilUtc: tomorrow?.noticeUntilUtc,
    forecast: forecast,
    previousForecast: previousForecast,
    events: events,
  );
}
