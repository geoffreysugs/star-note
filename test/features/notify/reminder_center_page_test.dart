import 'dart:async' show Completer;
import 'dart:convert' show jsonEncode;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/core/weather/weather.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/solar/solar_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeTonightDataSource implements TonightDataSource {
  Completer<void>? loadGate;

  @override
  Future<List<CatalogCandidate>> loadCandidates() async {
    final Completer<void>? gate = loadGate;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
    return <CatalogCandidate>[CatalogCandidate.fromBody(Body.jupiter)];
  }

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

String _clearOpenMeteoJson(DateTime startUtc) {
  final List<String> times = <String>[];
  final List<double> zeros = <double>[];
  final List<double> humidity = <double>[];
  final List<double> dew = <double>[];
  final List<double> temp = <double>[];
  final List<double> wind = <double>[];
  for (int i = 0; i < 36; i++) {
    final DateTime t = startUtc.toUtc().add(Duration(hours: i));
    times.add(
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}T'
      '${t.hour.toString().padLeft(2, '0')}:00',
    );
    zeros.add(5);
    humidity.add(50);
    dew.add(10);
    temp.add(18);
    wind.add(8);
  }
  return jsonEncode(<String, Object?>{
    'latitude': 25.03,
    'longitude': 121.57,
    'hourly': <String, Object?>{
      'time': times,
      'cloud_cover': zeros,
      'cloud_cover_low': zeros,
      'cloud_cover_mid': zeros,
      'cloud_cover_high': zeros,
      'relative_humidity_2m': humidity,
      'dew_point_2m': dew,
      'temperature_2m': temp,
      'wind_speed_10m': wind,
    },
  });
}

WeatherForecast _forecast(DateTime startUtc, double cloudPct) {
  return WeatherForecast(
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    fetchedAtUtc: startUtc,
    hourly: <HourlyWeather>[
      for (int i = 0; i < 8; i++)
        HourlyWeather(
          timeUtc: startUtc.add(Duration(hours: i)),
          cloudCoverPct: cloudPct,
          cloudLowPct: cloudPct,
          cloudMidPct: 0,
          cloudHighPct: 0,
          relativeHumidityPct: 55,
          dewPointC: 12,
          windSpeedKmh: 10,
          temperatureC: 18,
        ),
    ],
  );
}

ReminderEvaluationInput _sampleInput(DateTime now) {
  final DateTime nightStart = now.add(const Duration(hours: 6));
  final DateTime nightEnd = nightStart.add(const Duration(hours: 8));
  return ReminderEvaluationInput(
    nowUtc: now,
    siteId: 'taipei',
    siteName: 'Taipei',
    nightStartUtc: nightStart,
    nightEndUtc: nightEnd,
    moonIlluminationPct: 4,
    previousForecast: _forecast(nightStart, 82),
    forecast: _forecast(nightStart, 18),
    events: <UpcomingEventInput>[
      UpcomingEventInput(
        id: 'eclipse-2026',
        kind: ReminderEventKind.solarEclipse,
        startsAtUtc: now.add(const Duration(days: 2)),
        endsAtUtc: now.add(const Duration(days: 2, hours: 2)),
        eclipseKind: 'partial',
      ),
    ],
  );
}

void main() {
  final DateTime now = DateTime.utc(2026, 12, 20, 12);

  testWidgets('displays empty state and session-only banner', (
    WidgetTester tester,
  ) async {
    final ReminderController ctrl = ReminderController(sessionOnly: true);
    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        reminderController: ctrl,
        home: ReminderCenterPage(controller: ctrl, now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('No reminders match right now'), findsOneWidget);
    expect(find.textContaining('Local storage is unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dismisses, restores, and toggles rules', (
    WidgetTester tester,
  ) async {
    final ReminderController ctrl = ReminderController(clock: () => now)
      ..evaluate(_sampleInput(now));

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        reminderController: ctrl,
        home: ReminderCenterPage(controller: ctrl, now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Forecast clearing'), findsOneWidget);
    expect(find.text('Clear new-moon night'), findsOneWidget);
    expect(find.text('Solar eclipse (Partial)'), findsOneWidget);

    // Dismiss the active weather-improving reminder.
    await tester.tap(find.text('Dismiss').first);
    await tester.pumpAndSettle();
    expect(ctrl.dismissedIds, contains('weather-improving:taipei:2026-12-20'));
    expect(find.text('Dismissed'), findsOneWidget);

    // Restore it.
    final Finder restoreBtn = find.text('Restore').first;
    await tester.ensureVisible(restoreBtn);
    await tester.pumpAndSettle();
    await tester.tap(restoreBtn);
    await tester.pumpAndSettle();
    expect(ctrl.dismissedIds, isEmpty);

    // Toggle clear-new-moon rule off.
    final Finder ruleSwitch = find.descendant(
      of: find.byKey(const ValueKey<String>('reminder-rule-clear-new-moon')),
      matching: find.byType(Switch),
    );
    await tester.ensureVisible(ruleSwitch);
    await tester.pumpAndSettle();
    await tester.tap(ruleSwitch);
    await tester.pumpAndSettle();
    expect(ctrl.settings.clearNewMoonEnabled, isFalse);
    expect(find.text('Clear new-moon night'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders without overflow at 360dp 145% scale and 1440px', (
    WidgetTester tester,
  ) async {
    for (final Size size in const <Size>[Size(360, 800), Size(1440, 900)]) {
      for (final Locale locale in const <Locale>[
        Locale('zh', 'TW'),
        Locale('en'),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ReminderController ctrl = ReminderController(clock: () => now)
          ..evaluate(_sampleInput(now));
        final DisplayController display = DisplayController(
          null,
          const DisplaySettings(textSize: TextSizeMode.extraLarge),
        );

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(locale),
            displayController: display,
            reminderController: ctrl,
            home: ReminderCenterPage(controller: ctrl, now: now),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow at $size / $locale',
        );
      }
    }
  });

  testWidgets('red-light mode emits zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final GlobalKey boundaryKey = GlobalKey();
    final ReminderController ctrl = ReminderController(clock: () => now)
      ..evaluate(_sampleInput(now));
    final DisplayController display = DisplayController(
      null,
      const DisplaySettings(appearance: Appearance.red),
    );

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: StarNoteApp(
          localeController: LocaleController(const Locale('zh', 'TW')),
          displayController: display,
          reminderController: ctrl,
          home: ReminderCenterPage(controller: ctrl, now: now),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await boundary.toImage();
      return image.toByteData();
    });
    expect(bytes, isNotNull);

    int nonRedPixels = 0;
    final Uint8List data = bytes!.buffer.asUint8List();
    for (int i = 0; i < data.length; i += 4) {
      if (data[i + 1] != 0 || data[i + 2] != 0) {
        nonRedPixels++;
      }
    }
    expect(nonRedPixels, 0);
  });

  testWidgets(
    'shows solar safety warning only on solar events and opens solar page',
    (WidgetTester tester) async {
      bool openedSolar = false;
      final ReminderController ctrl = ReminderController(clock: () => now)
        ..evaluate(_sampleInput(now));

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          reminderController: ctrl,
          home: ReminderCenterPage(
            controller: ctrl,
            now: now,
            onOpenSolar: () => openedSolar = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Solar eclipse row has safety warning and Solar page button.
      expect(
        find.byKey(
          const ValueKey<String>('reminder-solar-safety-event:eclipse-2026'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('reminder-open-solar-event:eclipse-2026'),
        ),
        findsOneWidget,
      );

      // Nighttime rows do not display solar safety warning.
      expect(
        find.byKey(
          const ValueKey<String>(
            'reminder-solar-safety-clear-new-moon:taipei:2026-12-20',
          ),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'reminder-solar-safety-weather-improving:taipei:2026-12-20',
          ),
        ),
        findsNothing,
      );

      final Finder openSolarBtn = find.byKey(
        const ValueKey<String>('reminder-open-solar-event:eclipse-2026'),
      );
      await tester.ensureVisible(openSolarBtn);
      await tester.pumpAndSettle();
      await tester.tap(openSolarBtn);
      await tester.pumpAndSettle();
      expect(openedSolar, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('event rule hint reflects configured eventLookahead days', (
    WidgetTester tester,
  ) async {
    final ReminderController ctrl = ReminderController(
      clock: () => now,
      initialSettings: const ReminderRuleSettings(
        eventLeadTime: Duration(hours: 3),
        eventLookahead: Duration(days: 14),
      ),
    );

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        reminderController: ctrl,
        home: ReminderCenterPage(controller: ctrl, now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 h before start (next 14 days)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'TonightPage evaluates ReminderController and populates ReminderCenterPage',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 2026-12-09 is New Moon (~0% illumination); 08:00 UTC = 16:00 Taipei.
      final DateTime newMoonNow = DateTime.utc(2026, 12, 9, 8);
      final ObservingSite taipei = ObservingSite(
        id: 'taipei',
        name: 'Taipei',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 20,
        timeZoneId: 'Asia/Taipei',
      );
      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(sites: <ObservingSite>[taipei], selectedId: taipei.id),
        ),
      );
      await sites.load();
      final EquipmentController equipment = EquipmentController(
        MemoryEquipmentStore(EquipmentBook()),
      );
      await equipment.load();
      final OpenMeteoService weatherService = OpenMeteoService(
        cacheStore: MemoryWeatherCacheStore(),
        clock: () => newMoonNow,
        get: (Uri _, Map<String, String> _) async =>
            (status: 200, body: _clearOpenMeteoJson(newMoonNow)),
      );
      final TonightController tonight = TonightController(
        dataSource: _FakeTonightDataSource(),
        weatherService: weatherService,
        clock: () => newMoonNow,
        useIsolate: false,
      );
      addTearDown(tonight.dispose);
      final ReminderController reminders = ReminderController(
        clock: () => newMoonNow,
      );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          equipmentController: equipment,
          tonightController: tonight,
          weatherService: weatherService,
          reminderController: reminders,
          home: AppShell(
            tonightController: tonight,
            weatherService: weatherService,
            now: newMoonNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Reminder Center from the wide observatory rail.
      final Finder remindersNav = find.text('Reminders');
      expect(remindersNav, findsOneWidget);
      await tester.tap(remindersNav);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>(
            'reminder-row-clear-new-moon:taipei:2026-12-09',
          ),
        ),
        findsOneWidget,
      );

      // Return to TonightPage, browse the next date, and verify tonight's
      // clear-new-moon reminder remains intact in Reminder Center.
      Navigator.of(tester.element(find.byType(ReminderCenterPage))).pop();
      await tester.pumpAndSettle();

      await tonight.setDate(const LocalDate(2026, 12, 10));
      await tester.pumpAndSettle();

      await tester.tap(remindersNav);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>(
            'reminder-row-clear-new-moon:taipei:2026-12-09',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AppShell ReminderCenterPage solar shortcut pops page and switches to Solar tab',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ObservingSite taipei = ObservingSite(
        id: 'taipei',
        name: 'Taipei',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 20,
        timeZoneId: 'Asia/Taipei',
      );
      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(sites: <ObservingSite>[taipei], selectedId: taipei.id),
        ),
      );
      await sites.load();
      final EquipmentController equipment = EquipmentController(
        MemoryEquipmentStore(EquipmentBook()),
      );
      await equipment.load();
      final TonightController tonight = TonightController(
        dataSource: _FakeTonightDataSource(),
        clock: () => now,
        useIsolate: false,
      );
      addTearDown(tonight.dispose);
      final SolarController solar = SolarController(
        safetyStore: MemorySolarSafetyStore(),
        activityService: SolarActivityService(
          get: (Uri _, Map<String, String> _) async =>
              (status: 200, body: '[]'),
        ),
        imageryService: SolarImageryService(
          getBytes: (Uri _, Map<String, String> _) async =>
              (status: 503, bytes: Uint8List(0)),
        ),
        clock: () => now,
      );
      addTearDown(solar.dispose);
      final ReminderController reminders = ReminderController(clock: () => now);

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          equipmentController: equipment,
          tonightController: tonight,
          solarController: solar,
          reminderController: reminders,
          home: AppShell(tonightController: tonight, now: now, liveNow: false),
        ),
      );
      await tester.pumpAndSettle();

      // Evaluate an input containing a solar eclipse event, then open
      // Reminder Center from the AppShell rail.
      reminders.evaluate(_sampleInput(now));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCenterPage), findsOneWidget);

      final Finder openSolarBtn = find.byKey(
        const ValueKey<String>('reminder-open-solar-event:eclipse-2026'),
      );
      await tester.ensureVisible(openSolarBtn);
      await tester.pumpAndSettle();
      await tester.tap(openSolarBtn);
      await tester.pumpAndSettle();

      expect(find.byType(ReminderCenterPage), findsNothing);
      expect(find.byType(SolarPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'switching site does not cache previous site plan as new site tonight reminder',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 2026-12-09 is New Moon (~0% illumination); 08:00 UTC = 16:00 Taipei.
      final DateTime newMoonNow = DateTime.utc(2026, 12, 9, 8);
      final ObservingSite taipei = ObservingSite(
        id: 'taipei',
        name: 'Taipei',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 20,
        timeZoneId: 'Asia/Taipei',
      );
      final ObservingSite kaohsiung = ObservingSite(
        id: 'kaohsiung',
        name: 'Kaohsiung',
        latitudeDeg: 22.627,
        longitudeDeg: 120.301,
        elevationM: 10,
        timeZoneId: 'Asia/Taipei',
      );
      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(
            sites: <ObservingSite>[taipei, kaohsiung],
            selectedId: taipei.id,
          ),
        ),
      );
      await sites.load();
      final EquipmentController equipment = EquipmentController(
        MemoryEquipmentStore(EquipmentBook()),
      );
      await equipment.load();
      final OpenMeteoService weatherService = OpenMeteoService(
        cacheStore: MemoryWeatherCacheStore(),
        clock: () => newMoonNow,
        get: (Uri _, Map<String, String> _) async =>
            (status: 200, body: _clearOpenMeteoJson(newMoonNow)),
      );
      final _FakeTonightDataSource dataSource = _FakeTonightDataSource();
      final TonightController tonight = TonightController(
        dataSource: dataSource,
        weatherService: weatherService,
        clock: () => newMoonNow,
        useIsolate: false,
      );
      addTearDown(tonight.dispose);
      final ReminderController reminders = ReminderController(
        clock: () => newMoonNow,
      );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          equipmentController: equipment,
          tonightController: tonight,
          weatherService: weatherService,
          reminderController: reminders,
          home: AppShell(
            tonightController: tonight,
            weatherService: weatherService,
            now: newMoonNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Site A's tonight plan is computed and its clear-new-moon reminder is active.
      expect(
        reminders.schedule.active.any(
          (ReminderItem r) => r.id == 'clear-new-moon:taipei:2026-12-09',
        ),
        isTrue,
      );

      // Gate Site B's plan computation before switching sites so Site A's
      // TonightPlan stays in TonightState.plan while Site B is loading.
      final Completer<void> siteBGate = Completer<void>();
      dataSource.loadGate = siteBGate;
      await sites.select(kaohsiung.id);
      await tester.pump();
      await tester.pump();

      // Open Reminder Center while Site B's plan is still pending.
      await tester.tap(find.text('Reminders'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ReminderCenterPage), findsOneWidget);

      expect(
        find.byKey(
          const ValueKey<String>(
            'reminder-row-clear-new-moon:kaohsiung:2026-12-09',
          ),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'reminder-row-clear-new-moon:taipei:2026-12-09',
          ),
        ),
        findsNothing,
      );

      // Release Site B's plan computation and verify Site B's own reminder appears.
      siteBGate.complete();
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey<String>(
            'reminder-row-clear-new-moon:kaohsiung:2026-12-09',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
