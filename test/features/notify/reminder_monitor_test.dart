import 'dart:convert';

import 'package:flutter/services.dart' show MethodCall;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/satellites/satellites.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/core/weather/weather.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/notify/reminder_monitor.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';

class _Scheduler implements ReminderBackgroundScheduler {
  final List<bool> enabled = <bool>[];
  List<ScheduledReminder> last = const <ScheduledReminder>[];
  Set<String> posted = <String>{};

  @override
  Future<void> sync({
    required bool enabled,
    List<ScheduledReminder> reminders = const <ScheduledReminder>[],
  }) async {
    this.enabled.add(enabled);
    last = reminders;
  }

  @override
  Future<Set<String>> deliveredIds() async => posted;
}

final ObservingSite _taipei = ObservingSite(
  id: 'taipei',
  name: 'Taipei',
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  elevationM: 20,
  timeZoneId: 'Asia/Taipei',
);

/// An Open-Meteo answer with the same cloud cover for three days.
String _openMeteo(DateTime now, double cloud) {
  final DateTime first = DateTime.utc(now.year, now.month, now.day);
  List<num> all(num v) => List<num>.filled(72, v);
  return jsonEncode(<String, Object?>{
    'latitude': 25.033,
    'longitude': 121.565,
    'hourly': <String, Object?>{
      'time': <String>[
        for (int i = 0; i < 72; i++)
          first.add(Duration(hours: i)).toIso8601String().substring(0, 16),
      ],
      'cloud_cover': all(cloud),
      'cloud_cover_low': all(cloud),
      'cloud_cover_mid': all(0),
      'cloud_cover_high': all(0),
      'relative_humidity_2m': all(55),
      'dew_point_2m': all(12),
      'wind_speed_10m': all(8),
    },
  });
}

void main() {
  late DateTime now;
  late MemoryNotificationDispatcher dispatcher;
  late _Scheduler scheduler;
  late int searches;
  late int weatherRequests;
  final DateTime start = DateTime.utc(2026, 12, 21, 12);

  setUp(() {
    now = start;
    dispatcher = MemoryNotificationDispatcher();
    scheduler = _Scheduler();
    searches = 0;
    weatherRequests = 0;
  });

  List<UpcomingEventInput> events() => <UpcomingEventInput>[
    UpcomingEventInput(
      id: 'solar-eclipse:2026-12-21',
      kind: ReminderEventKind.solarEclipse,
      startsAtUtc: start.add(const Duration(hours: 1)),
      endsAtUtc: start.add(const Duration(hours: 2)),
      eclipseKind: 'total',
    ),
    UpcomingEventInput(
      id: ReminderIds.pass(25544, start.add(const Duration(minutes: 43))),
      kind: ReminderEventKind.satellitePass,
      startsAtUtc: start.add(const Duration(minutes: 40)),
      endsAtUtc: start.add(const Duration(minutes: 46)),
      satelliteName: 'ISS (ZARYA)',
      maxElevationDeg: 61.4,
      leadTime: ReminderEvents.passLeadTime,
    ),
  ];

  Future<ReminderMonitor> monitorFor({
    ReminderRuleSettings settings = const ReminderRuleSettings(
      systemNotificationsEnabled: true,
    ),
    bool weatherEnabled = false,
  }) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[_taipei], selectedId: _taipei.id),
      ),
    );
    await sites.load();
    final ReminderController reminders = ReminderController(
      preferences: MemoryPreferenceStore(),
      notificationDispatcher: dispatcher,
      clock: () => now,
    );
    await reminders.load();
    if (settings.systemNotificationsEnabled) {
      await reminders.setSystemNotificationsEnabled(true);
    }
    await reminders.setClearNewMoonEnabled(settings.clearNewMoonEnabled);
    await reminders.setEventStartingEnabled(settings.eventStartingEnabled);
    await reminders.setWeatherImprovingEnabled(
      settings.weatherImprovingEnabled,
    );
    return ReminderMonitor(
      reminders: reminders,
      sites: sites,
      display: DisplayController(
        null,
        DisplaySettings(weatherForecastEnabled: weatherEnabled),
      ),
      weather: OpenMeteoService(
        clock: () => now,
        get: (Uri _, Map<String, String> _) async {
          weatherRequests++;
          throw const FormatException('offline');
        },
      ),
      scheduler: scheduler,
      clock: () => now,
      findEvents: (ReminderEventRequest _) async {
        searches++;
        return events();
      },
    )..localizations = lookupAppLocalizations(const Locale('en'));
  }

  test('sends each reminder when its time comes and only once', () async {
    final ReminderMonitor monitor = await monitorFor();
    await monitor.refresh();

    // The eclipse is within its two-hour lead; the pass is 40 minutes away.
    expect(dispatcher.shown.single.isSolarSafety, isTrue);
    expect(
      dispatcher.shown.single.body,
      contains(monitor.localizations!.remindersSolarSafetyLine),
    );
    expect(scheduler.last.single.payload.title, 'ISS (ZARYA) pass');
    expect(
      scheduler.last.single.fireAtUtc,
      start.add(const Duration(minutes: 30)),
    );

    now = start.add(const Duration(minutes: 29));
    await monitor.tick();
    expect(dispatcher.shown, hasLength(1));
    now = start.add(const Duration(minutes: 31));
    await monitor.tick();
    expect(dispatcher.shown, hasLength(2));
    await monitor.refresh();
    expect(dispatcher.shown, hasLength(2));
    expect(searches, 1);
  });

  test('does not repeat what the operating system already posted', () async {
    scheduler.posted = <String>{
      'event:solar-eclipse:2026-12-21',
      // Same pass, peak time shifted by newer orbit data.
      'event:${ReminderIds.pass(25544, start.add(const Duration(minutes: 45)))}',
    };
    final ReminderMonitor monitor = await monitorFor();
    await monitor.refresh();
    now = start.add(const Duration(minutes: 35));
    await monitor.tick();

    expect(dispatcher.shown, isEmpty);
    expect(scheduler.last, isEmpty);
  });

  test('cancels background work when system notifications are off', () async {
    final ReminderMonitor monitor = await monitorFor(
      settings: const ReminderRuleSettings(),
    );
    await monitor.refresh();

    expect(dispatcher.shown, isEmpty);
    expect(scheduler.enabled, <bool>[false]);
    // The in-app list is still filled.
    expect(monitor.reminders.items, hasLength(2));
  });

  test('does no work when every rule is off', () async {
    final ReminderMonitor monitor = await monitorFor(
      settings: const ReminderRuleSettings(
        clearNewMoonEnabled: false,
        eventStartingEnabled: false,
        weatherImprovingEnabled: false,
        systemNotificationsEnabled: true,
      ),
      weatherEnabled: true,
    );
    await monitor.refresh();
    await monitor.tick();

    expect(searches, 0);
    expect(weatherRequests, 0);
    expect(scheduler.enabled, <bool>[false]);
  });

  test('asks for weather only when forecasts are switched on', () async {
    await (await monitorFor()).refresh();
    expect(weatherRequests, 0);
    await (await monitorFor(weatherEnabled: true)).refresh();
    expect(weatherRequests, 1);
  });

  test('hands Android the fields ReminderScheduler.kt reads', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    MethodCall? sent;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AndroidReminderBackgroundScheduler.channel, (
          MethodCall call,
        ) async {
          sent = call;
          return null;
        });
    await const AndroidReminderBackgroundScheduler().sync(
      enabled: true,
      reminders: <ScheduledReminder>[
        ScheduledReminder(
          payload: const NotificationPayload(id: 'a', title: 't', body: 'b'),
          fireAtUtc: start,
          expiresAtUtc: start.add(const Duration(hours: 1)),
        ),
      ],
    );

    expect(sent!.method, 'sync');
    final Map<Object?, Object?> args = sent!.arguments as Map<Object?, Object?>;
    expect(args['enabled'], isTrue);
    expect(
      (args['reminders']! as List<Object?>).single,
      allOf(
        containsPair('id', 'a'),
        containsPair('fireAtMs', start.millisecondsSinceEpoch),
        containsPair('expiresAtMs', start.millisecondsSinceEpoch + 3600000),
        containsPair('isSolarSafety', false),
      ),
    );
  });

  test('compares with the forecast it saw last, across restarts', () async {
    // The Tonight page shares this cache and may refresh it at any time.
    final MemoryWeatherCacheStore cache = MemoryWeatherCacheStore();
    final MemoryPreferenceStore preferences = MemoryPreferenceStore();
    double cloud = 90;
    OpenMeteoService service() => OpenMeteoService(
      clock: () => now,
      cacheStore: cache,
      get: (Uri _, Map<String, String> _) async =>
          (status: 200, body: _openMeteo(now, cloud)),
    );
    Future<ReminderMonitor> run() async {
      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(sites: <ObservingSite>[_taipei], selectedId: _taipei.id),
        ),
      );
      await sites.load();
      final ReminderController reminders = ReminderController(
        preferences: preferences,
        notificationDispatcher: dispatcher,
        clock: () => now,
      );
      await reminders.load();
      await reminders.setSystemNotificationsEnabled(true);
      await reminders.setClearNewMoonEnabled(false);
      await reminders.setEventStartingEnabled(false);
      final ReminderMonitor monitor = ReminderMonitor(
        reminders: reminders,
        sites: sites,
        display: DisplayController(),
        weather: service(),
        scheduler: scheduler,
        clock: () => now,
      )..localizations = lookupAppLocalizations(const Locale('en'));
      await monitor.refresh();
      return monitor;
    }

    await run();
    expect(dispatcher.shown, isEmpty);

    // It clears, and the Tonight page fetches that first.
    now = start.add(const Duration(hours: 2));
    cloud = 5;
    await service().fetch(
      latitudeDeg: _taipei.latitudeDeg,
      longitudeDeg: _taipei.longitudeDeg,
    );
    await run();
    expect(dispatcher.shown.single.id, startsWith('weather-improving:'));

    // Another start: still listed, not sent again.
    final ReminderMonitor third = await run();
    expect(third.reminders.items.single.id, dispatcher.shown.single.id);
    expect(dispatcher.shown, hasLength(1));
  });

  test('station passes come from recent orbit data only', () {
    final Tle iss = TleParser.parse(
      '1 25544U 98067A   26165.50000000  .00016717  00000+0  29980-3 0  9997',
      '2 25544  51.6416 247.4627 0006703 130.5360 325.0288 15.50120000456783',
      name: 'ISS (ZARYA)',
    );
    List<UpcomingEventInput> at(DateTime t) => ReminderEvents.stationPasses(
      ReminderEventRequest(
        observer: const Observer(latitudeDeg: 25.033, longitudeDeg: 121.565),
        nowUtc: t,
        horizon: const Duration(days: 45),
        stationTles: <Tle>[iss],
      ),
    );

    final List<UpcomingEventInput> passes = at(iss.epochUtc);
    expect(passes, isNotEmpty);
    expect(passes.first.leadTime, const Duration(minutes: 10));
    expect(passes.first.endsAtUtc!.isAfter(passes.first.startsAtUtc), isTrue);
    expect(at(iss.epochUtc.add(const Duration(days: 11))), isEmpty);
  });

  testWidgets('the app checks reminders without opening the Tonight page', (
    WidgetTester tester,
  ) async {
    final ReminderMonitor monitor = await monitorFor();
    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        reminderController: monitor.reminders,
        siteController: monitor.sites,
        reminderMonitor: monitor,
        home: const SizedBox.shrink(),
      ),
    );
    await tester.pumpAndSettle();
    expect(dispatcher.shown, hasLength(1));

    now = start.add(const Duration(minutes: 31));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(dispatcher.shown, hasLength(2));
  });
}
