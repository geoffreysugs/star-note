// Pure Dart data models for Star Note reminder rules and schedule entries.
//
// All timestamps inside `lib/core/notify/` are UTC. Display layers convert
// them to the observing site's IANA time zone.

import '../events/celestial_events.dart';
import '../weather/weather_models.dart';

/// Supported automated observing reminder rule types.
enum ReminderRuleKind {
  /// Tonight or tomorrow night is forecast to be clear with a dark (near-new)
  /// moon; [ReminderItem.isTomorrow] tells them apart.
  clearNewMoon,

  /// An upcoming astronomical event (eclipse, transit, or scheduled event)
  /// is approaching its start time.
  eventStarting,

  /// An updated weather forecast shows meaningful clearing compared with the
  /// previous forecast for the same night.
  weatherImproving;

  static ReminderRuleKind? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final ReminderRuleKind value in ReminderRuleKind.values) {
      if (value.name == raw) {
        return value;
      }
    }
    return null;
  }
}

/// Kind of scheduled astronomical event fed into [ReminderEngine].
enum ReminderEventKind {
  solarEclipse,
  planetaryTransit,
  meteorShower,
  conjunction,
  opposition,
  elongation,
  occultation,
  lunarEclipse,
  satellitePass,
  other;

  /// Whether viewing this event requires solar eye-safety precautions and a
  /// certified solar filter.
  bool get needsSolarSafety =>
      this == ReminderEventKind.solarEclipse ||
      this == ReminderEventKind.planetaryTransit;

  static ReminderEventKind? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final ReminderEventKind value in ReminderEventKind.values) {
      if (value.name == raw) {
        return value;
      }
    }
    return null;
  }
}

/// User-configurable thresholds and toggles for reminder rules.
class ReminderRuleSettings {
  const ReminderRuleSettings({
    this.clearNewMoonEnabled = true,
    this.clearNewMoonMaxCloudPct = 30.0,
    this.clearNewMoonMaxMoonIllumPct = 15.0,
    this.clearNewMoonMinClearHours = 3.0,
    this.clearNewMoonLeadTime = const Duration(hours: 3),
    this.eventStartingEnabled = true,
    this.eventLeadTime = const Duration(hours: 2),
    this.eventLookahead = const Duration(days: 7),
    this.weatherImprovingEnabled = true,
    this.weatherMinCloudDropPct = 25.0,
    this.weatherImprovingMaxCloudPct = 45.0,
    this.systemNotificationsEnabled = false,
  });

  factory ReminderRuleSettings.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('reminder settings is not an object');
    }
    bool optBool(String key, bool fallback) {
      final Object? v = json[key];
      return v is bool ? v : fallback;
    }

    double optDouble(String key, double fallback, double min, double max) {
      final Object? v = json[key];
      if (v is num && v.isFinite) {
        return v.toDouble().clamp(min, max);
      }
      return fallback;
    }

    Duration optMinutes(String key, Duration fallback, int min, int max) {
      final Object? v = json[key];
      if (v is num && v.isFinite) {
        return Duration(minutes: v.round().clamp(min, max));
      }
      return fallback;
    }

    return ReminderRuleSettings(
      clearNewMoonEnabled: optBool('clearNewMoonEnabled', true),
      clearNewMoonMaxCloudPct: optDouble(
        'clearNewMoonMaxCloudPct',
        30.0,
        0.0,
        100.0,
      ),
      clearNewMoonMaxMoonIllumPct: optDouble(
        'clearNewMoonMaxMoonIllumPct',
        15.0,
        0.0,
        100.0,
      ),
      clearNewMoonMinClearHours: optDouble(
        'clearNewMoonMinClearHours',
        3.0,
        0.5,
        14.0,
      ),
      clearNewMoonLeadTime: optMinutes(
        'clearNewMoonLeadMinutes',
        const Duration(hours: 3),
        15,
        24 * 60,
      ),
      eventStartingEnabled: optBool('eventStartingEnabled', true),
      eventLeadTime: optMinutes(
        'eventLeadMinutes',
        const Duration(hours: 2),
        5,
        24 * 60,
      ),
      eventLookahead: optMinutes(
        'eventLookaheadMinutes',
        const Duration(days: 7),
        60,
        365 * 24 * 60,
      ),
      weatherImprovingEnabled: optBool('weatherImprovingEnabled', true),
      weatherMinCloudDropPct: optDouble(
        'weatherMinCloudDropPct',
        25.0,
        5.0,
        100.0,
      ),
      weatherImprovingMaxCloudPct: optDouble(
        'weatherImprovingMaxCloudPct',
        45.0,
        0.0,
        100.0,
      ),
      systemNotificationsEnabled: optBool('systemNotificationsEnabled', false),
    );
  }

  final bool clearNewMoonEnabled;
  final double clearNewMoonMaxCloudPct;
  final double clearNewMoonMaxMoonIllumPct;
  final double clearNewMoonMinClearHours;
  final Duration clearNewMoonLeadTime;

  final bool eventStartingEnabled;
  final Duration eventLeadTime;
  final Duration eventLookahead;

  final bool weatherImprovingEnabled;
  final double weatherMinCloudDropPct;
  final double weatherImprovingMaxCloudPct;

  /// Whether eligible reminders should also be posted via OS notifications.
  final bool systemNotificationsEnabled;

  ReminderRuleSettings copyWith({
    bool? clearNewMoonEnabled,
    double? clearNewMoonMaxCloudPct,
    double? clearNewMoonMaxMoonIllumPct,
    double? clearNewMoonMinClearHours,
    Duration? clearNewMoonLeadTime,
    bool? eventStartingEnabled,
    Duration? eventLeadTime,
    Duration? eventLookahead,
    bool? weatherImprovingEnabled,
    double? weatherMinCloudDropPct,
    double? weatherImprovingMaxCloudPct,
    bool? systemNotificationsEnabled,
  }) => ReminderRuleSettings(
    clearNewMoonEnabled: clearNewMoonEnabled ?? this.clearNewMoonEnabled,
    clearNewMoonMaxCloudPct:
        clearNewMoonMaxCloudPct ?? this.clearNewMoonMaxCloudPct,
    clearNewMoonMaxMoonIllumPct:
        clearNewMoonMaxMoonIllumPct ?? this.clearNewMoonMaxMoonIllumPct,
    clearNewMoonMinClearHours:
        clearNewMoonMinClearHours ?? this.clearNewMoonMinClearHours,
    clearNewMoonLeadTime: clearNewMoonLeadTime ?? this.clearNewMoonLeadTime,
    eventStartingEnabled: eventStartingEnabled ?? this.eventStartingEnabled,
    eventLeadTime: eventLeadTime ?? this.eventLeadTime,
    eventLookahead: eventLookahead ?? this.eventLookahead,
    weatherImprovingEnabled:
        weatherImprovingEnabled ?? this.weatherImprovingEnabled,
    weatherMinCloudDropPct:
        weatherMinCloudDropPct ?? this.weatherMinCloudDropPct,
    weatherImprovingMaxCloudPct:
        weatherImprovingMaxCloudPct ?? this.weatherImprovingMaxCloudPct,
    systemNotificationsEnabled:
        systemNotificationsEnabled ?? this.systemNotificationsEnabled,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'version': 1,
    'clearNewMoonEnabled': clearNewMoonEnabled,
    'clearNewMoonMaxCloudPct': clearNewMoonMaxCloudPct,
    'clearNewMoonMaxMoonIllumPct': clearNewMoonMaxMoonIllumPct,
    'clearNewMoonMinClearHours': clearNewMoonMinClearHours,
    'clearNewMoonLeadMinutes': clearNewMoonLeadTime.inMinutes,
    'eventStartingEnabled': eventStartingEnabled,
    'eventLeadMinutes': eventLeadTime.inMinutes,
    'eventLookaheadMinutes': eventLookahead.inMinutes,
    'weatherImprovingEnabled': weatherImprovingEnabled,
    'weatherMinCloudDropPct': weatherMinCloudDropPct,
    'weatherImprovingMaxCloudPct': weatherImprovingMaxCloudPct,
    'systemNotificationsEnabled': systemNotificationsEnabled,
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderRuleSettings &&
      other.clearNewMoonEnabled == clearNewMoonEnabled &&
      other.clearNewMoonMaxCloudPct == clearNewMoonMaxCloudPct &&
      other.clearNewMoonMaxMoonIllumPct == clearNewMoonMaxMoonIllumPct &&
      other.clearNewMoonMinClearHours == clearNewMoonMinClearHours &&
      other.clearNewMoonLeadTime == clearNewMoonLeadTime &&
      other.eventStartingEnabled == eventStartingEnabled &&
      other.eventLeadTime == eventLeadTime &&
      other.eventLookahead == eventLookahead &&
      other.weatherImprovingEnabled == weatherImprovingEnabled &&
      other.weatherMinCloudDropPct == weatherMinCloudDropPct &&
      other.weatherImprovingMaxCloudPct == weatherImprovingMaxCloudPct &&
      other.systemNotificationsEnabled == systemNotificationsEnabled;

  @override
  int get hashCode => Object.hash(
    clearNewMoonEnabled,
    clearNewMoonMaxCloudPct,
    clearNewMoonMaxMoonIllumPct,
    clearNewMoonMinClearHours,
    clearNewMoonLeadTime,
    eventStartingEnabled,
    eventLeadTime,
    eventLookahead,
    weatherImprovingEnabled,
    weatherMinCloudDropPct,
    weatherImprovingMaxCloudPct,
    systemNotificationsEnabled,
  );
}

/// Event metadata supplied to [ReminderEngine] for pre-event reminders.
class UpcomingEventInput {
  UpcomingEventInput({
    required this.id,
    required this.kind,
    required DateTime startsAtUtc,
    DateTime? endsAtUtc,
    this.title,
    this.eclipseKind,
    this.transitBody,
    this.obscuration,
    this.celestial,
    this.satelliteName,
    this.maxElevationDeg,
    this.leadTime,
    this.nearSun = false,
  }) : startsAtUtc = startsAtUtc.toUtc(),
       endsAtUtc = endsAtUtc?.toUtc();

  final String id;
  final ReminderEventKind kind;
  final DateTime startsAtUtc;
  final DateTime? endsAtUtc;

  /// Optional custom title (used mainly for [ReminderEventKind.other]).
  final String? title;

  /// Optional eclipse kind name (e.g. `total`, `annular`, `partial`).
  final String? eclipseKind;

  /// Optional transiting body name (`mercury` or `venus`).
  final String? transitBody;

  /// Optional maximum solar eclipse obscuration (0..1).
  final double? obscuration;

  /// The computed night-sky event behind this input; display layers take the
  /// localized name from it.
  final CelestialEventItem? celestial;

  /// Catalogue name and peak altitude of a space-station pass.
  final String? satelliteName;
  final double? maxElevationDeg;

  /// Replaces [ReminderRuleSettings.eventLeadTime] for this event.
  final Duration? leadTime;

  /// True for a night-sky event that happens close to the Sun.
  final bool nearSun;

  bool get needsSolarSafety => kind.needsSolarSafety || nearSun;
}

/// All inputs required to evaluate reminder rules at a point in time.
class ReminderEvaluationInput {
  ReminderEvaluationInput({
    required DateTime nowUtc,
    this.siteId,
    this.siteName,
    DateTime? nightStartUtc,
    DateTime? nightEndUtc,
    this.moonIlluminationPct,
    DateTime? tomorrowStartUtc,
    DateTime? tomorrowEndUtc,
    this.tomorrowMoonIlluminationPct,
    DateTime? tomorrowNoticeUntilUtc,
    this.forecast,
    this.previousForecast,
    List<UpcomingEventInput> events = const <UpcomingEventInput>[],
  }) : nowUtc = nowUtc.toUtc(),
       nightStartUtc = nightStartUtc?.toUtc(),
       nightEndUtc = nightEndUtc?.toUtc(),
       tomorrowStartUtc = tomorrowStartUtc?.toUtc(),
       tomorrowEndUtc = tomorrowEndUtc?.toUtc(),
       tomorrowNoticeUntilUtc = tomorrowNoticeUntilUtc?.toUtc(),
       events = List<UpcomingEventInput>.unmodifiable(events);

  final DateTime nowUtc;
  final String? siteId;
  final String? siteName;

  /// Dark window start of the target upcoming night (UTC).
  final DateTime? nightStartUtc;

  /// Dark window end of the target upcoming night (UTC).
  final DateTime? nightEndUtc;

  /// Moon illumination percentage (0..100) for the target night.
  final double? moonIlluminationPct;

  /// Dark window and moonlight of tomorrow night.
  final DateTime? tomorrowStartUtc;
  final DateTime? tomorrowEndUtc;
  final double? tomorrowMoonIlluminationPct;

  /// Local midnight that ends today: after it, "tomorrow night" would be the
  /// wrong words.
  final DateTime? tomorrowNoticeUntilUtc;

  /// Current weather forecast for the site.
  final WeatherForecast? forecast;

  /// Earlier forecast snapshot used to detect clearing trends.
  final WeatherForecast? previousForecast;

  /// Upcoming astronomical events to evaluate against lead time / lookahead.
  final List<UpcomingEventInput> events;
}

/// A single generated observing reminder produced by [ReminderEngine].
class ReminderItem {
  ReminderItem({
    required this.id,
    required this.kind,
    required DateTime scheduledAtUtc,
    this.siteId,
    this.siteName,
    DateTime? windowStartUtc,
    DateTime? windowEndUtc,
    this.cloudPct,
    this.previousCloudPct,
    this.moonIllumPct,
    this.clearHours,
    this.event,
    this.isDismissed = false,
    this.isTomorrow = false,
    DateTime? expiresAtUtc,
  }) : expiresAtUtc = expiresAtUtc?.toUtc(),
       scheduledAtUtc = scheduledAtUtc.toUtc(),
       windowStartUtc = windowStartUtc?.toUtc(),
       windowEndUtc = windowEndUtc?.toUtc();

  final String id;
  final ReminderRuleKind kind;
  final DateTime scheduledAtUtc;
  final String? siteId;
  final String? siteName;
  final DateTime? windowStartUtc;
  final DateTime? windowEndUtc;
  final double? cloudPct;
  final double? previousCloudPct;
  final double? moonIllumPct;
  final double? clearHours;
  final UpcomingEventInput? event;
  final bool isDismissed;

  /// A [ReminderRuleKind.clearNewMoon] notice sent the day before the night.
  final bool isTomorrow;

  /// Set when the text goes out of date before [windowEndUtc].
  final DateTime? expiresAtUtc;

  /// True when [scheduledAtUtc] is at or before [nowUtc] and not dismissed.
  bool isDueAt(DateTime nowUtc) =>
      !isDismissed && !scheduledAtUtc.isAfter(nowUtc.toUtc());

  ReminderItem copyWith({bool? isDismissed}) => ReminderItem(
    id: id,
    kind: kind,
    scheduledAtUtc: scheduledAtUtc,
    siteId: siteId,
    siteName: siteName,
    windowStartUtc: windowStartUtc,
    windowEndUtc: windowEndUtc,
    cloudPct: cloudPct,
    previousCloudPct: previousCloudPct,
    moonIllumPct: moonIllumPct,
    clearHours: clearHours,
    event: event,
    isDismissed: isDismissed ?? this.isDismissed,
    isTomorrow: isTomorrow,
    expiresAtUtc: expiresAtUtc,
  );
}

/// Partitioned view of evaluated reminders for display and platform scheduling.
class ReminderSchedule {
  const ReminderSchedule({
    required this.active,
    required this.upcoming,
    required this.dismissed,
  });

  /// Non-dismissed reminders whose [ReminderItem.scheduledAtUtc] is `<= now`.
  final List<ReminderItem> active;

  /// Non-dismissed reminders scheduled in the future (`> now`).
  final List<ReminderItem> upcoming;

  /// Dismissed reminders kept so users can review or restore them.
  final List<ReminderItem> dismissed;

  /// Total non-dismissed reminders waiting in [active].
  int get activeCount => active.length;

  /// Earliest future reminder suitable for scheduling a platform notification.
  ReminderItem? get nextUpcoming => upcoming.isEmpty ? null : upcoming.first;
}
