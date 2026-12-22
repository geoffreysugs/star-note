import 'dart:async';
import 'dart:isolate';

import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/events/satellites/satellites.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/notify/notify.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/weather/weather.dart';
import '../../l10n/generated/app_localizations.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import 'reminder_center_page.dart';
import 'reminder_controller.dart';
import 'reminder_input_builder.dart';

/// Finds the events for one request.
typedef ReminderEventFinder = Future<List<UpcomingEventInput>> Function(
  ReminderEventRequest request,
);

Future<List<UpcomingEventInput>> _findOnIsolate(ReminderEventRequest request) =>
    Isolate.run(() => ReminderEvents.compute(request));

/// Evaluates the reminder rules while the app runs, whichever page is open.
///
/// Also used once per run by the Android background job.
class ReminderMonitor {
  ReminderMonitor({
    required this.reminders,
    required this.sites,
    required this.display,
    this.weather,
    this.satellites,
    this.scheduler = const NoReminderBackgroundScheduler(),
    DateTime Function()? clock,
    ReminderEventFinder? findEvents,
    this.tickInterval = const Duration(minutes: 1),
    this.refreshInterval = const Duration(minutes: 15),
  }) : _clock = clock ?? DateTime.now,
       _findEvents = findEvents ?? _findOnIsolate;

  /// Upper bound on alarms handed to the operating system.
  static const int maxScheduled = 40;

  final ReminderController reminders;
  final SiteController sites;
  final DisplayController display;
  final OpenMeteoService? weather;
  final CelesTrakService? satellites;
  final ReminderBackgroundScheduler scheduler;
  final Duration tickInterval;
  final Duration refreshInterval;
  final DateTime Function() _clock;
  final ReminderEventFinder _findEvents;

  /// Language of notification text; nothing is evaluated until it is set.
  AppLocalizations? localizations;

  Timer? _timer;
  DateTime? _refreshedAt;
  String? _signature;
  Future<void>? _running;
  bool _again = false;
  String? _eventsKey;
  List<UpcomingEventInput> _events = const <UpcomingEventInput>[];

  /// Starts the periodic check and follows settings, site and weather changes.
  void start() {
    if (_timer != null) {
      return;
    }
    reminders.addListener(_onChange);
    sites.addListener(_onChange);
    display.addListener(_onChange);
    _timer = Timer.periodic(tickInterval, (_) => unawaited(tick()));
    unawaited(refresh());
  }

  void stop() {
    if (_timer == null) {
      return;
    }
    _timer!.cancel();
    _timer = null;
    reminders.removeListener(_onChange);
    sites.removeListener(_onChange);
    display.removeListener(_onChange);
  }

  bool get _rulesOn {
    final ReminderRuleSettings s = reminders.settings;
    return s.clearNewMoonEnabled ||
        s.eventStartingEnabled ||
        s.weatherImprovingEnabled;
  }

  String _currentSignature() {
    final ObservingSite? site = sites.value.selected;
    return <Object?>[
      reminders.settings.hashCode,
      reminders.dismissedIds.join(','),
      site?.id,
      site?.latitudeDeg,
      site?.longitudeDeg,
      site?.timeZoneId,
      display.value.weatherForecastEnabled,
    ].join('|');
  }

  void _onChange() {
    // The controller also notifies after each evaluation; only real changes of
    // input start another one.
    if (_currentSignature() != _signature) {
      unawaited(refresh());
    }
  }

  /// Sends what has become due; re-evaluates when the last result is old.
  Future<void> tick() async {
    if (!_rulesOn) {
      return;
    }
    final DateTime now = _clock().toUtc();
    final DateTime? last = _refreshedAt;
    if (last == null || now.difference(last) >= refreshInterval) {
      await refresh();
    } else if (reminders.systemNotificationsEnabled) {
      await reminders.reloadDelivered();
      await reminders.markDelivered(await scheduler.deliveredIds());
      await _dispatch(now);
    }
  }

  /// Evaluates now. A call during a running evaluation repeats it afterwards.
  Future<void> refresh() {
    final Future<void>? running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _refreshLoop();
  }

  Future<void> _refreshLoop() async {
    try {
      do {
        _again = false;
        await _evaluate();
      } while (_again);
    } on Object catch (e) {
      // Keep what is already scheduled; the next tick tries again.
      debugPrint('Reminder check failed: $e');
    } finally {
      _running = null;
    }
  }

  Future<void> _evaluate() async {
    final AppLocalizations? l10n = localizations;
    if (l10n == null || !reminders.loaded) {
      return;
    }
    _signature = _currentSignature();
    final DateTime now = _clock().toUtc();
    _refreshedAt = now;
    final ReminderRuleSettings rules = reminders.settings;
    final bool notify = rules.systemNotificationsEnabled;
    if (!notify || !_rulesOn) {
      await scheduler.sync(enabled: false);
    }
    final ObservingSite? site = sites.value.selected;
    if (!_rulesOn || site == null) {
      reminders.evaluate(buildReminderInput(nowUtc: now));
      if (notify && _rulesOn) {
        await scheduler.sync(enabled: true);
      }
      return;
    }

    ReminderNight? night;
    ReminderTomorrow? tomorrow;
    WeatherForecast? forecast;
    final String forecastKey =
        '${site.id}:'
        '${OpenMeteoService.siteKey(site.latitudeDeg, site.longitudeDeg)}';
    if (rules.clearNewMoonEnabled || rules.weatherImprovingEnabled) {
      night = reminderNightFor(site, now);
      if (rules.clearNewMoonEnabled) {
        tomorrow = reminderTomorrowFor(site, now);
      }
      forecast = await _forecast(site, forecastKey);
    }
    final List<UpcomingEventInput> events = rules.eventStartingEnabled
        ? await _eventsFor(site, now, rules)
        : const <UpcomingEventInput>[];

    reminders.evaluate(
      buildReminderInput(
        nowUtc: now,
        site: site,
        night: night,
        tomorrow: tomorrow,
        forecast: forecast,
        previousForecast: forecast == null
            ? null
            : reminders.previousForecastFor(forecastKey),
        events: events,
      ),
    );
    await reminders.saveForecast();
    // The settings may have changed while the searches ran.
    if (!reminders.systemNotificationsEnabled) {
      return;
    }
    await reminders.reloadDelivered();
    await reminders.markDelivered(await scheduler.deliveredIds());
    await _dispatch(now);
    await _schedule(l10n, site, now);
  }

  Future<WeatherForecast?> _forecast(ObservingSite site, String key) async {
    final OpenMeteoService? service = weather;
    if (service == null || !display.value.weatherForecastEnabled) {
      return null;
    }
    // Compare with the forecast the rules evaluated last. Before there is
    // one, the cached forecast is the best stand-in.
    await reminders.restoreForecast(key);
    if (reminders.forecastSiteKey != key) {
      final WeatherForecast? stored = await service.cached(
        latitudeDeg: site.latitudeDeg,
        longitudeDeg: site.longitudeDeg,
      );
      if (stored != null) {
        reminders.updateForecast(key, stored);
      }
    }
    final WeatherFetchResult result = await service.fetch(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
    );
    final WeatherForecast? forecast = result.forecast;
    if (forecast != null) {
      reminders.updateForecast(key, forecast);
    }
    return forecast;
  }

  Future<List<UpcomingEventInput>> _eventsFor(
    ObservingSite site,
    DateTime now,
    ReminderRuleSettings rules,
  ) async {
    final List<Tle> stations = await _stationTles(now);
    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final String key = <Object?>[
      site.id,
      site.latitudeDeg,
      site.longitudeDeg,
      site.elevationM,
      LocalDate.forObservingInstant(now, zoneId).iso,
      rules.eventLookahead.inMinutes,
      for (final Tle t in stations) t.epochUtc.millisecondsSinceEpoch,
    ].join('|');
    if (key != _eventsKey) {
      _events = await _findEvents(
        ReminderEventRequest(
          observer: Observer(
            latitudeDeg: site.latitudeDeg,
            longitudeDeg: site.longitudeDeg,
            elevationM: site.elevationM,
          ),
          nowUtc: now,
          // A day of slack: the result is reused until the date changes.
          horizon: rules.eventLookahead + const Duration(days: 1),
          horizonProfile: site.horizon,
          stationTles: stations,
        ),
      );
      _eventsKey = key;
    }
    return _events;
  }

  /// Orbit data the satellite page has already stored. It is refreshed here
  /// only for users who have that data and turned system notifications on.
  Future<List<Tle>> _stationTles(DateTime now) async {
    final CelesTrakService? service = satellites;
    if (service == null) {
      return const <Tle>[];
    }
    TleCatalog? catalog = await service.loadCachedOnly();
    if (catalog != null &&
        reminders.systemNotificationsEnabled &&
        now.difference(catalog.fetchedAtUtc) >= const Duration(days: 1)) {
      catalog = (await service.fetchCatalog()).catalog ?? catalog;
    }
    return <Tle>[
      for (final Tle tle in catalog?.satellites ?? const <Tle>[])
        if (BrightSatelliteCatalog.isStation(tle.noradId)) tle,
    ];
  }

  Future<void> _dispatch(DateTime now) async {
    final AppLocalizations? l10n = localizations;
    if (l10n == null) {
      return;
    }
    final ObservingSite? site = sites.value.selected;
    await reminders.dispatchDueNotifications(
      nowUtc: now,
      payloadBuilder: (ReminderItem item) =>
          ReminderCenterPage.buildPayload(l10n, item, site),
    );
  }

  Future<void> _schedule(
    AppLocalizations l10n,
    ObservingSite site,
    DateTime now,
  ) async {
    if (reminders.notificationPermission !=
        NotificationPermissionStatus.granted) {
      await scheduler.sync(enabled: false);
      return;
    }
    await scheduler.sync(
      enabled: true,
      reminders: <ScheduledReminder>[
        for (final ReminderItem item
            in reminders.items
                .where(
                  (ReminderItem i) =>
                      !i.isDismissed &&
                      i.scheduledAtUtc.isAfter(now) &&
                      !reminders.isDelivered(i.id),
                )
                .take(maxScheduled))
          ScheduledReminder(
            payload: ReminderCenterPage.buildPayload(l10n, item, site),
            fireAtUtc: item.scheduledAtUtc,
            expiresAtUtc:
                item.expiresAtUtc ??
                item.windowEndUtc ??
                item.scheduledAtUtc.add(const Duration(hours: 6)),
          ),
      ],
    );
  }
}

/// Runs a [ReminderMonitor] for as long as the app is on screen or in memory.
class ReminderMonitorHost extends StatefulWidget {
  const ReminderMonitorHost({
    required this.monitor,
    required this.child,
    super.key,
  });

  final ReminderMonitor monitor;
  final Widget child;

  @override
  State<ReminderMonitorHost> createState() => _ReminderMonitorHostState();
}

class _ReminderMonitorHostState extends State<ReminderMonitorHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppLocalizations next = AppLocalizations.of(context);
    widget.monitor.localizations = next;
    if (_language == next.localeName) {
      return;
    }
    _language = next.localeName;
    // Not during the build: evaluating notifies listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.monitor.start();
        unawaited(widget.monitor.refresh());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.monitor.refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.monitor.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
