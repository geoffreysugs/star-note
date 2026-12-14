import 'dart:convert' show jsonEncode;
import 'dart:io';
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
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/weather/weather.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tonight/tonight_summary_card.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeTonightSource implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async => <CatalogCandidate>[
    CatalogCandidate.fromBody(Body.jupiter),
    const CatalogCandidate(
      id: 'NGC1976',
      designation: 'M42',
      englishName: 'Orion Nebula',
      chineseName: '獵戶座大星雲',
      category: TargetCategory.nebula,
      dsoType: 'HII',
      raHours: 5.588,
      decDeg: -5.391,
      photometry: TargetPhotometry(
        magnitude: 4.0,
        majorArcmin: 85,
        minorArcmin: 60,
      ),
    ),
  ];

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

String _forecastPayload({
  required DateTime startUtc,
  double cloudTotal = 12,
  double cloudLow = 5,
  double cloudMid = 7,
  double cloudHigh = 0,
  double humidity = 55,
  double dewPointC = 5.0,
  double temperatureC = 13.0,
  double wind10m = 8.0,
}) {
  final List<String> times = <String>[];
  final List<double> cTot = <double>[];
  final List<double> cLow = <double>[];
  final List<double> cMid = <double>[];
  final List<double> cHigh = <double>[];
  final List<double> rh = <double>[];
  final List<double> dp = <double>[];
  final List<double> temp = <double>[];
  final List<double> w10 = <double>[];
  for (int i = 0; i < 36; i++) {
    final DateTime t = startUtc.toUtc().add(Duration(hours: i));
    times.add(
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}T'
      '${t.hour.toString().padLeft(2, '0')}:00',
    );
    cTot.add(cloudTotal);
    cLow.add(cloudLow);
    cMid.add(cloudMid);
    cHigh.add(cloudHigh);
    rh.add(humidity);
    dp.add(dewPointC);
    temp.add(temperatureC);
    w10.add(wind10m);
  }
  return jsonEncode(<String, Object?>{
    'latitude': 24.14,
    'longitude': 121.28,
    'hourly': <String, Object?>{
      'time': times,
      'cloud_cover': cTot,
      'cloud_cover_low': cLow,
      'cloud_cover_mid': cMid,
      'cloud_cover_high': cHigh,
      'relative_humidity_2m': rh,
      'dew_point_2m': dp,
      'temperature_2m': temp,
      'wind_speed_10m': w10,
    },
  });
}

void main() {
  final ObservingSite hehuanshan = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );
  final DateTime fixedNow = DateTime.utc(2026, 12, 14, 13, 5);

  Future<
    ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
  >
  setup(OpenMeteoService weatherService) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[hehuanshan], selectedId: hehuanshan.id),
      ),
    );
    await sites.load();
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(EquipmentBook()),
    );
    await equipment.load();
    final TonightController tonight = TonightController(
      dataSource: _FakeTonightSource(),
      weatherService: weatherService,
      clock: () => fixedNow,
      useIsolate: false,
    );
    return (sites: sites, equipment: equipment, tonight: tonight);
  }

  testWidgets('renders weather summary strip and refreshes on demand', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    int httpCalls = 0;
    final OpenMeteoService weather = OpenMeteoService(
      clock: () => fixedNow,
      get: (Uri uri, Map<String, String> headers) async {
        httpCalls++;
        if (httpCalls == 1) {
          return (
            status: 200,
            body: _forecastPayload(
              startUtc: DateTime.utc(2026, 12, 14, 6),
              cloudTotal: 10,
              cloudLow: 5,
              cloudMid: 5,
              cloudHigh: 0,
              humidity: 50,
              dewPointC: 4.0,
              temperatureC: 14.0,
              wind10m: 7,
            ),
          );
        }
        return (
          status: 200,
          body: _forecastPayload(
            startUtc: DateTime.utc(2026, 12, 14, 6),
            cloudTotal: 90,
            cloudLow: 90,
            cloudMid: 0,
            cloudHigh: 0,
            humidity: 94,
            dewPointC: 11.5,
            temperatureC: 12.0,
            wind10m: 28,
          ),
        );
      },
    );

    final ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
    c = await setup(weather);
    addTearDown(() {
      c.sites.dispose();
      c.equipment.dispose();
      c.tonight.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        siteController: c.sites,
        equipmentController: c.equipment,
        home: TonightPage(controller: c.tonight, now: fixedNow, liveNow: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('tonight-weather-strip')),
      findsOneWidget,
    );
    expect(find.text('Worth heading out'), findsOneWidget);
    expect(find.textContaining('10% (L/M/H 5/5/0%)'), findsOneWidget);
    expect(find.textContaining('Updated 21:05'), findsOneWidget);
    expect(
      find.textContaining('Weather data by Open-Meteo.com'),
      findsOneWidget,
    );
    expect(httpCalls, 1);

    // Tap Refresh to fetch updated overcast forecast with dew risk.
    await tester.tap(
      find.byKey(const ValueKey<String>('tonight-weather-refresh')),
    );
    await tester.pumpAndSettle();

    expect(httpCalls, 2);
    expect(find.text('Better to stay in'), findsOneWidget);
    expect(find.textContaining('dew risk'), findsOneWidget);
  });

  testWidgets('degrades gracefully when offline with no cache', (
    WidgetTester tester,
  ) async {
    final OpenMeteoService weather = OpenMeteoService(
      clock: () => fixedNow,
      get: (Uri uri, Map<String, String> headers) async {
        throw const SocketException('offline');
      },
    );

    final ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
    c = await setup(weather);
    addTearDown(() {
      c.sites.dispose();
      c.equipment.dispose();
      c.tonight.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('zh', 'TW')),
        siteController: c.sites,
        equipmentController: c.equipment,
        home: TonightPage(controller: c.tonight, now: fixedNow, liveNow: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('天氣條件'), findsOneWidget);
    expect(find.textContaining('離線'), findsWidgets);
    expect(find.textContaining('資料：Open-Meteo.com'), findsOneWidget);
    expect(find.textContaining('無法取得天氣預報'), findsOneWidget);
  });

  testWidgets('does not call Open-Meteo when weather forecast toggle is off', (
    WidgetTester tester,
  ) async {
    int httpCalls = 0;
    final OpenMeteoService weather = OpenMeteoService(
      clock: () => fixedNow,
      get: (Uri uri, Map<String, String> headers) async {
        httpCalls++;
        return (
          status: 200,
          body: _forecastPayload(startUtc: DateTime.utc(2026, 12, 14, 6)),
        );
      },
    );

    final ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
    c = await setup(weather);
    final DisplayController display = DisplayController(
      null,
      const DisplaySettings(weatherForecastEnabled: false),
    );
    addTearDown(() {
      c.sites.dispose();
      c.equipment.dispose();
      c.tonight.dispose();
      display.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('zh', 'TW')),
        displayController: display,
        siteController: c.sites,
        equipmentController: c.equipment,
        home: TonightPage(controller: c.tonight, now: fixedNow, liveNow: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(httpCalls, 0);
    expect(
      find.byKey(const ValueKey<String>('tonight-weather-disabled')),
      findsOneWidget,
    );
    expect(find.text('天氣預報已關閉。'), findsOneWidget);

    // DisplaySettings JSON round-trip preserves weatherForecastEnabled.
    const DisplaySettings off = DisplaySettings(weatherForecastEnabled: false);
    final DisplaySettings restored = DisplaySettings.parse(off.toJsonString());
    expect(restored.weatherForecastEnabled, isFalse);
    expect(restored, off);
  });

  test(
    'retries weather automatically after 10 minutes when previously offline',
    () async {
      DateTime now = fixedNow;
      bool offline = true;
      int httpCalls = 0;

      final OpenMeteoService weather = OpenMeteoService(
        clock: () => now,
        get: (Uri uri, Map<String, String> headers) async {
          httpCalls++;
          if (offline) {
            throw const SocketException('offline');
          }
          return (
            status: 200,
            body: _forecastPayload(startUtc: DateTime.utc(2026, 12, 14, 6)),
          );
        },
      );

      final TonightController controller = TonightController(
        dataSource: _FakeTonightSource(),
        weatherService: weather,
        clock: () => now,
        useIsolate: false,
      );
      addTearDown(controller.dispose);

      // Initial sync while offline → unavailable.
      await controller.syncInputs(
        site: hehuanshan,
        instrument: const Instrument.nakedEye(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(httpCalls, 1);
      expect(
        controller.value.weatherResult?.source,
        WeatherDataSource.unavailable,
      );

      // Connection returns after 5 minutes (< 10 min retry cooldown) → no retry yet.
      offline = false;
      now = now.add(const Duration(minutes: 5));
      await controller.syncInputs(
        site: hehuanshan,
        instrument: const Instrument.nakedEye(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(httpCalls, 1);
      expect(
        controller.value.weatherResult?.source,
        WeatherDataSource.unavailable,
      );

      // Advance past 10 minutes (total 11 min) → auto-refreshes to live.
      now = now.add(const Duration(minutes: 6));
      await controller.syncInputs(
        site: hehuanshan,
        instrument: const Instrument.nakedEye(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(httpCalls, 2);
      expect(controller.value.weatherResult?.source, WeatherDataSource.live);
    },
  );

  testWidgets(
    'periodic timer retries offline weather and refreshes expired cache '
    'without manual syncInputs',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final DateTime fakeStart = tester.binding.clock.now();
      DateTime currentNow() =>
          fixedNow.add(tester.binding.clock.now().difference(fakeStart));

      bool offline = true;
      int httpCalls = 0;
      final OpenMeteoService weather = OpenMeteoService(
        clock: currentNow,
        get: (Uri uri, Map<String, String> headers) async {
          httpCalls++;
          if (offline) {
            throw const SocketException('offline');
          }
          return (
            status: 200,
            body: _forecastPayload(
              startUtc: DateTime.utc(2026, 12, 14, 6),
              cloudTotal: 10,
              cloudLow: 5,
              cloudMid: 5,
              cloudHigh: 0,
              humidity: 50,
              dewPointC: 4.0,
              temperatureC: 14.0,
              wind10m: 7,
            ),
          );
        },
      );

      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(
            sites: <ObservingSite>[hehuanshan],
            selectedId: hehuanshan.id,
          ),
        ),
      );
      await sites.load();
      final EquipmentController equipment = EquipmentController(
        MemoryEquipmentStore(EquipmentBook()),
      );
      await equipment.load();
      final TonightController tonight = TonightController(
        dataSource: _FakeTonightSource(),
        weatherService: weather,
        clock: currentNow,
        useIsolate: false,
      );
      addTearDown(() {
        sites.dispose();
        equipment.dispose();
        tonight.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          equipmentController: equipment,
          home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(httpCalls, 1);
      expect(
        tonight.value.weatherResult?.source,
        WeatherDataSource.unavailable,
      );

      // Network recovers; do NOT call syncInputs manually.
      offline = false;

      // Before 10 minutes: no retry yet.
      await tester.pump(const Duration(minutes: 5));
      expect(httpCalls, 1);
      expect(
        tonight.value.weatherResult?.source,
        WeatherDataSource.unavailable,
      );

      // Total 11 minutes elapsed: periodic timer retries and updates to live.
      await tester.pump(const Duration(minutes: 6));
      await tester.pumpAndSettle();
      expect(httpCalls, 2);
      expect(tonight.value.weatherResult?.source, WeatherDataSource.live);
      expect(find.text('Worth heading out'), findsOneWidget);

      // Next periodic tick while cache is still fresh: no extra HTTP call.
      await tester.pump(const Duration(minutes: 11));
      await tester.pumpAndSettle();
      expect(httpCalls, 2);

      // Once cacheTtl (1 hour) has passed: periodic timer refreshes live data.
      await tester.pump(const Duration(minutes: 50));
      await tester.pumpAndSettle();
      expect(httpCalls, 3);
      expect(tonight.value.weatherResult?.source, WeatherDataSource.live);
    },
  );

  testWidgets(
    'periodic timer does not call Open-Meteo when weather toggle is off',
    (WidgetTester tester) async {
      final DateTime fakeStart = tester.binding.clock.now();
      DateTime currentNow() =>
          fixedNow.add(tester.binding.clock.now().difference(fakeStart));

      int httpCalls = 0;
      final OpenMeteoService weather = OpenMeteoService(
        clock: currentNow,
        get: (Uri uri, Map<String, String> headers) async {
          httpCalls++;
          throw const SocketException('offline');
        },
      );

      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(
            sites: <ObservingSite>[hehuanshan],
            selectedId: hehuanshan.id,
          ),
        ),
      );
      await sites.load();
      final EquipmentController equipment = EquipmentController(
        MemoryEquipmentStore(EquipmentBook()),
      );
      await equipment.load();
      final TonightController tonight = TonightController(
        dataSource: _FakeTonightSource(),
        weatherService: weather,
        clock: currentNow,
        useIsolate: false,
      );
      final DisplayController display = DisplayController(
        null,
        const DisplaySettings(weatherForecastEnabled: false),
      );
      addTearDown(() {
        sites.dispose();
        equipment.dispose();
        tonight.dispose();
        display.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          displayController: display,
          siteController: sites,
          equipmentController: equipment,
          home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(httpCalls, 0);

      // Advance past multiple timer ticks while weather toggle is off.
      await tester.pump(const Duration(minutes: 11));
      await tester.pump(const Duration(minutes: 11));
      expect(httpCalls, 0);

      // Enable once (offline failure → 1 call), then disable again: subsequent
      // timer ticks must not trigger any further HTTP requests.
      await display.setWeatherForecastEnabled(true);
      await tester.pumpAndSettle();
      expect(httpCalls, 1);
      expect(
        tonight.value.weatherResult?.source,
        WeatherDataSource.unavailable,
      );

      await display.setWeatherForecastEnabled(false);
      await tester.pumpAndSettle();
      expect(tonight.value.weatherResult, isNull);

      await tester.pump(const Duration(minutes: 15));
      await tester.pumpAndSettle();
      expect(httpCalls, 1);
    },
  );

  testWidgets('fits 360dp mobile at 145% text scale without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final OpenMeteoService weather = OpenMeteoService(
      clock: () => fixedNow,
      get: (Uri uri, Map<String, String> headers) async => (
        status: 200,
        body: _forecastPayload(
          startUtc: DateTime.utc(2026, 12, 14, 6),
          humidity: 92,
          dewPointC: 11.2,
          temperatureC: 12.0,
        ),
      ),
    );

    final ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
    c = await setup(weather);
    final DisplayController display = DisplayController(
      null,
      const DisplaySettings(textSize: TextSizeMode.extraLarge),
    );
    addTearDown(() {
      c.sites.dispose();
      c.equipment.dispose();
      c.tonight.dispose();
      display.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('zh', 'TW')),
        displayController: display,
        siteController: c.sites,
        equipmentController: c.equipment,
        home: TonightPage(controller: c.tonight, now: fixedNow, liveNow: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('天氣條件'), findsOneWidget);
    expect(find.textContaining('易起霧'), findsOneWidget);
  });

  testWidgets(
    'red-light mode renders zero green or blue pixels in weather strip',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(480, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final WeatherForecast fc = OpenMeteoParser.parseResponse(
        _forecastPayload(
          startUtc: DateTime.utc(2026, 12, 14, 6),
          cloudTotal: 15,
          humidity: 92,
          dewPointC: 11.0,
          temperatureC: 12.0,
        ),
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        fetchedAtUtc: fixedNow,
      );
      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: await _FakeTonightSource().loadCandidates(),
        weatherForecast: fc,
      );

      final DisplayController display = DisplayController(
        null,
        const DisplaySettings(appearance: Appearance.red),
      );
      addTearDown(display.dispose);

      final GlobalKey boundaryKey = GlobalKey();
      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          displayController: display,
          home: Scaffold(
            body: SingleChildScrollView(
              child: RepaintBoundary(
                key: boundaryKey,
                child: TonightSummaryCard(
                  plan: plan,
                  now: fixedNow,
                  liveNow: false,
                  weatherResult: WeatherFetchResult(
                    source: WeatherDataSource.live,
                    forecast: fc,
                  ),
                  onRefreshWeather: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await boundary.toImage();
        try {
          return await image.toByteData();
        } finally {
          image.dispose();
        }
      });
      expect(bytes, isNotNull);

      final Uint8List rgba = bytes!.buffer.asUint8List();
      int nonRedPixels = 0;
      for (int i = 0; i < rgba.length; i += 4) {
        final int g = rgba[i + 1];
        final int b = rgba[i + 2];
        if (g != 0 || b != 0) {
          nonRedPixels++;
        }
      }
      expect(nonRedPixels, 0);
    },
  );
}
