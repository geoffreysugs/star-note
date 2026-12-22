// Pure Dart rule evaluator and schedule calculator for Star Note reminders.

import '../solar/solar_events.dart';
import '../weather/weather_conditions.dart';
import '../weather/weather_models.dart';
import 'reminder_ids.dart';
import 'reminder_models.dart';

/// Evaluates observing reminder rules from astronomical and weather inputs.
abstract final class ReminderEngine {
  /// Evaluates all enabled rules against [input] and returns sorted reminders.
  static List<ReminderItem> evaluate(
    ReminderEvaluationInput input,
    ReminderRuleSettings settings, {
    Set<String> dismissedIds = const <String>{},
  }) {
    final List<ReminderItem> items = <ReminderItem>[];

    final ReminderItem? clearNewMoon = _evalClearNewMoon(
      input,
      settings,
      dismissedIds,
    );
    if (clearNewMoon != null) {
      items.add(clearNewMoon);
    }

    final ReminderItem? tomorrow = _evalClearTomorrow(
      input,
      settings,
      dismissedIds,
    );
    // Both are keyed by the night's date: never two notices for one night.
    if (tomorrow != null && tomorrow.id != clearNewMoon?.id) {
      items.add(tomorrow);
    }

    items.addAll(_evalEvents(input, settings, dismissedIds));

    final ReminderItem? improving = _evalWeatherImproving(
      input,
      settings,
      dismissedIds,
    );
    if (improving != null) {
      items.add(improving);
    }

    items.sort((ReminderItem a, ReminderItem b) {
      final int byTime = a.scheduledAtUtc.compareTo(b.scheduledAtUtc);
      if (byTime != 0) {
        return byTime;
      }
      return a.id.compareTo(b.id);
    });

    return List<ReminderItem>.unmodifiable(items);
  }

  /// Splits [items] into due ([ReminderSchedule.active]), future
  /// ([ReminderSchedule.upcoming]), and [ReminderSchedule.dismissed] lists.
  static ReminderSchedule partition(List<ReminderItem> items, DateTime nowUtc) {
    final DateTime now = nowUtc.toUtc();
    final List<ReminderItem> active = <ReminderItem>[];
    final List<ReminderItem> upcoming = <ReminderItem>[];
    final List<ReminderItem> dismissed = <ReminderItem>[];

    for (final ReminderItem item in items) {
      if (item.isDismissed) {
        dismissed.add(item);
      } else if (!item.scheduledAtUtc.isAfter(now)) {
        active.add(item);
      } else {
        upcoming.add(item);
      }
    }

    int compare(ReminderItem a, ReminderItem b) {
      final int byTime = a.scheduledAtUtc.compareTo(b.scheduledAtUtc);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    }

    active.sort(compare);
    upcoming.sort(compare);
    dismissed.sort(compare);

    return ReminderSchedule(
      active: List<ReminderItem>.unmodifiable(active),
      upcoming: List<ReminderItem>.unmodifiable(upcoming),
      dismissed: List<ReminderItem>.unmodifiable(dismissed),
    );
  }

  /// Converts offline [SolarSpecialEvents] into reminder event inputs.
  static List<UpcomingEventInput> eventsFromSolar(
    SolarSpecialEvents solarEvents,
  ) {
    final List<UpcomingEventInput> result = <UpcomingEventInput>[];

    for (final eclipse in solarEvents.localEclipses) {
      final DateTime start = eclipse.partialBegin.time;
      final DateTime end = eclipse.partialEnd.time;
      final String dateKey = _utcDateKey(eclipse.peak.time);
      result.add(
        UpcomingEventInput(
          id: 'solar-eclipse:$dateKey',
          kind: ReminderEventKind.solarEclipse,
          startsAtUtc: start,
          endsAtUtc: end,
          eclipseKind: eclipse.kind.name,
          obscuration: eclipse.obscuration,
        ),
      );
    }

    for (final transit in solarEvents.transits) {
      final String dateKey = _utcDateKey(transit.peak);
      result.add(
        UpcomingEventInput(
          id: 'transit:${transit.body.name}:$dateKey',
          kind: ReminderEventKind.planetaryTransit,
          startsAtUtc: transit.start,
          endsAtUtc: transit.finish,
          transitBody: transit.body.name,
        ),
      );
    }

    return List<UpcomingEventInput>.unmodifiable(result);
  }

  static ReminderItem? _evalClearNewMoon(
    ReminderEvaluationInput input,
    ReminderRuleSettings settings,
    Set<String> dismissedIds,
  ) {
    if (!settings.clearNewMoonEnabled) {
      return null;
    }
    final DateTime? nightStart = input.nightStartUtc;
    final DateTime? nightEnd = input.nightEndUtc;
    final WeatherForecast? forecast = input.forecast;
    final double? moonIllum = input.moonIlluminationPct;
    if (nightStart == null ||
        nightEnd == null ||
        forecast == null ||
        moonIllum == null) {
      return null;
    }
    if (nightEnd.isBefore(input.nowUtc)) {
      return null;
    }
    if (moonIllum > settings.clearNewMoonMaxMoonIllumPct) {
      return null;
    }

    final NightWeatherSummary? summary = WeatherConditions.summarizeNight(
      forecast,
      fromUtc: nightStart,
      toUtc: nightEnd,
    );
    if (summary == null) {
      return null;
    }
    if (summary.meanCloudPct > settings.clearNewMoonMaxCloudPct ||
        summary.clearHours < settings.clearNewMoonMinClearHours) {
      return null;
    }

    final String id = _clearNightId(input, nightStart);
    final DateTime leadAt = nightStart.subtract(settings.clearNewMoonLeadTime);
    final DateTime scheduledAt = leadAt.isBefore(input.nowUtc)
        ? input.nowUtc
        : leadAt;

    return ReminderItem(
      id: id,
      kind: ReminderRuleKind.clearNewMoon,
      scheduledAtUtc: scheduledAt,
      siteId: input.siteId,
      siteName: input.siteName,
      windowStartUtc: nightStart,
      windowEndUtc: nightEnd,
      cloudPct: summary.meanCloudPct,
      moonIllumPct: moonIllum,
      clearHours: summary.clearHours,
      isDismissed: dismissedIds.contains(id),
    );
  }

  /// The day-ahead version of [_evalClearNewMoon]. It shares the night's ID,
  /// so a night announced today is not announced again tomorrow.
  static ReminderItem? _evalClearTomorrow(
    ReminderEvaluationInput input,
    ReminderRuleSettings settings,
    Set<String> dismissedIds,
  ) {
    final DateTime? nightStart = input.tomorrowStartUtc;
    final DateTime? nightEnd = input.tomorrowEndUtc;
    final DateTime? until = input.tomorrowNoticeUntilUtc;
    final double? moonIllum = input.tomorrowMoonIlluminationPct;
    final WeatherForecast? forecast = input.forecast;
    if (!settings.clearNewMoonEnabled ||
        nightStart == null ||
        nightEnd == null ||
        until == null ||
        moonIllum == null ||
        forecast == null ||
        !input.nowUtc.isBefore(until) ||
        moonIllum > settings.clearNewMoonMaxMoonIllumPct) {
      return null;
    }
    final NightWeatherSummary? summary = WeatherConditions.summarizeNight(
      forecast,
      fromUtc: nightStart,
      toUtc: nightEnd,
    );
    if (summary == null ||
        summary.meanCloudPct > settings.clearNewMoonMaxCloudPct ||
        summary.clearHours < settings.clearNewMoonMinClearHours) {
      return null;
    }
    final String id = _clearNightId(input, nightStart);
    // The same time of day as tonight's notice, one day earlier.
    final DateTime leadAt = nightStart
        .subtract(const Duration(days: 1))
        .subtract(settings.clearNewMoonLeadTime);
    return ReminderItem(
      id: id,
      kind: ReminderRuleKind.clearNewMoon,
      scheduledAtUtc: leadAt.isBefore(input.nowUtc) ? input.nowUtc : leadAt,
      siteId: input.siteId,
      siteName: input.siteName,
      windowStartUtc: nightStart,
      windowEndUtc: nightEnd,
      cloudPct: summary.meanCloudPct,
      moonIllumPct: moonIllum,
      clearHours: summary.clearHours,
      isDismissed: dismissedIds.contains(id),
      isTomorrow: true,
      expiresAtUtc: until,
    );
  }

  static String _clearNightId(
    ReminderEvaluationInput input,
    DateTime nightStart,
  ) => 'clear-new-moon:${input.siteId ?? 'default'}:${_utcDateKey(nightStart)}';

  static List<ReminderItem> _evalEvents(
    ReminderEvaluationInput input,
    ReminderRuleSettings settings,
    Set<String> dismissedIds,
  ) {
    if (!settings.eventStartingEnabled || input.events.isEmpty) {
      return const <ReminderItem>[];
    }
    final DateTime horizon = input.nowUtc.add(settings.eventLookahead);
    final List<ReminderItem> out = <ReminderItem>[];
    final Set<String> seenIds = <String>{};

    for (final UpcomingEventInput event in input.events) {
      final DateTime end = event.endsAtUtc ?? event.startsAtUtc;
      if (end.isBefore(input.nowUtc)) {
        continue;
      }
      if (event.startsAtUtc.isAfter(horizon)) {
        continue;
      }
      final String id = 'event:${event.id}';
      if (!seenIds.add(id)) {
        continue;
      }
      final DateTime leadAt = event.startsAtUtc.subtract(
        event.leadTime ?? settings.eventLeadTime,
      );
      final DateTime scheduledAt = leadAt.isBefore(input.nowUtc)
          ? input.nowUtc
          : leadAt;

      out.add(
        ReminderItem(
          id: id,
          kind: ReminderRuleKind.eventStarting,
          scheduledAtUtc: scheduledAt,
          siteId: input.siteId,
          siteName: input.siteName,
          windowStartUtc: event.startsAtUtc,
          windowEndUtc: event.endsAtUtc,
          event: event,
          isDismissed: ReminderIds.contains(dismissedIds, id),
        ),
      );
    }

    return out;
  }

  static ReminderItem? _evalWeatherImproving(
    ReminderEvaluationInput input,
    ReminderRuleSettings settings,
    Set<String> dismissedIds,
  ) {
    if (!settings.weatherImprovingEnabled) {
      return null;
    }
    final DateTime? nightStart = input.nightStartUtc;
    final DateTime? nightEnd = input.nightEndUtc;
    final WeatherForecast? currentForecast = input.forecast;
    final WeatherForecast? prevForecast = input.previousForecast;
    if (nightStart == null ||
        nightEnd == null ||
        currentForecast == null ||
        prevForecast == null) {
      return null;
    }
    if (nightEnd.isBefore(input.nowUtc)) {
      return null;
    }

    final NightWeatherSummary? current = WeatherConditions.summarizeNight(
      currentForecast,
      fromUtc: nightStart,
      toUtc: nightEnd,
    );
    final NightWeatherSummary? previous = WeatherConditions.summarizeNight(
      prevForecast,
      fromUtc: nightStart,
      toUtc: nightEnd,
    );
    if (current == null || previous == null) {
      return null;
    }
    // A stored forecast may end partway through the night; the average of
    // what is left says nothing about the whole of it.
    if (previous.sampleCount * 4 < current.sampleCount * 3) {
      return null;
    }

    final double dropPct = previous.meanCloudPct - current.meanCloudPct;
    if (dropPct < settings.weatherMinCloudDropPct) {
      return null;
    }
    if (current.meanCloudPct > settings.weatherImprovingMaxCloudPct) {
      return null;
    }

    final String id =
        'weather-improving:${input.siteId ?? 'default'}:${_utcDateKey(nightStart)}';

    return ReminderItem(
      id: id,
      kind: ReminderRuleKind.weatherImproving,
      scheduledAtUtc: input.nowUtc,
      siteId: input.siteId,
      siteName: input.siteName,
      windowStartUtc: nightStart,
      windowEndUtc: nightEnd,
      cloudPct: current.meanCloudPct,
      previousCloudPct: previous.meanCloudPct,
      clearHours: current.clearHours,
      isDismissed: dismissedIds.contains(id),
    );
  }

  static String _utcDateKey(DateTime timeUtc) {
    final DateTime t = timeUtc.toUtc();
    final String y = t.year.toString().padLeft(4, '0');
    final String m = t.month.toString().padLeft(2, '0');
    final String d = t.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
