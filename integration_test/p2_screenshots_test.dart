// Captures real-font P2 v1.0 UI screenshots at 1440×900 (Windows desktop) and
// 360×800 (phone width) for the T2.13 DESIGN.md aesthetic audit:
//
//   flutter drive --driver=test_driver/p2_screenshots.dart \
//     --target=integration_test/p2_screenshots_test.dart -d windows

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/core/weather/weather.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/spectrum/spectrum_controller.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tutorials/tutorial_detail_page.dart';
import 'package:star_note/features/tutorials/tutorials_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

String _sampleWeatherJson(DateTime startUtc) {
  final List<String> times = <String>[];
  final List<int> cloudTotal = <int>[];
  final List<int> cloudLow = <int>[];
  final List<int> cloudMid = <int>[];
  final List<int> cloudHigh = <int>[];
  final List<int> humidity = <int>[];
  final List<double> temp = <double>[];
  final List<double> dew = <double>[];
  final List<double> wind10 = <double>[];
  final List<double> wind250 = <double>[];

  for (int h = 0; h < 36; h++) {
    final DateTime t = startUtc.add(Duration(hours: h));
    final String iso =
        '${t.year.toString().padLeft(4, '0')}-'
        '${t.month.toString().padLeft(2, '0')}-'
        '${t.day.toString().padLeft(2, '0')}T'
        '${t.hour.toString().padLeft(2, '0')}:00';
    times.add(iso);
    cloudTotal.add(8);
    cloudLow.add(0);
    cloudMid.add(4);
    cloudHigh.add(8);
    humidity.add(48);
    temp.add(4.5);
    dew.add(-5.2);
    wind10.add(9.0);
    wind250.add(42.0);
  }

  return jsonEncode(<String, Object?>{
    'latitude': 24.122,
    'longitude': 121.273,
    'hourly': <String, Object?>{
      'time': times,
      'cloud_cover': cloudTotal,
      'cloud_cover_low': cloudLow,
      'cloud_cover_mid': cloudMid,
      'cloud_cover_high': cloudHigh,
      'relative_humidity_2m': humidity,
      'temperature_2m': temp,
      'dew_point_2m': dew,
      'wind_speed_10m': wind10,
      'wind_speed_250hPa': wind250,
    },
  });
}

const String _sampleRegionsJson = '''
[
  {
    "observed_date": "2026-12-14",
    "region": 3922,
    "latitude": 14,
    "longitude": -22,
    "location": "N14E22",
    "area": 320,
    "spot_class": "Ekc",
    "mag_class": "Beta-Gamma",
    "number_spots": 18
  },
  {
    "observed_date": "2026-12-14",
    "region": 3925,
    "latitude": -11,
    "longitude": 34,
    "location": "S11W34",
    "area": 110,
    "spot_class": "Dso",
    "mag_class": "Beta",
    "number_spots": 7
  }
]
''';

const String _sampleFlaresJson = '''
[
  {
    "time_tag": "2026-12-14T04:12:00Z",
    "begin_time": "2026-12-14T04:05:00Z",
    "max_time": "2026-12-14T04:12:00Z",
    "end_time": "2026-12-14T04:20:00Z",
    "max_class": "C4.2",
    "current_class": "B8.1"
  }
]
''';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final Map<String, String> screenshots = <String, String>{};

  tearDownAll(() {
    binding.reportData = <String, Object?>{'screenshots': screenshots};
  });

  final ObservingSite hehuanshan = ObservingSite(
    id: 'hehuan',
    name: '合歡山昆陽',
    latitudeDeg: 24.122,
    longitudeDeg: 121.273,
    elevationM: 3070,
    timeZoneId: 'Asia/Taipei',
  );
  final DateTime fixedNight = DateTime.utc(2026, 12, 14, 13, 30);
  final DateTime fixedDay = DateTime.utc(2026, 12, 14, 4);

  Future<({SiteController sites, EquipmentController equipment})> buildStores({
    bool includeSolarFilter = false,
  }) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[hehuanshan], selectedId: hehuanshan.id),
      ),
    );
    await sites.load();

    final EquipmentProfile dob = EquipmentPresets.dobsonian150.toProfile(
      profileId: 'dob-150',
      name: '150 mm 杜布森反射鏡',
    );
    final EquipmentProfile solarRefractor = EquipmentPresets.refractor80Ed
        .toProfile(profileId: 'apo-80-solar', name: '80 mm 折射鏡（巴德太陽膜）')
        .copyWith(
          filters: const <ObservingFilter>{ObservingFilter.solarWhiteLight},
        );
    final List<EquipmentProfile> profiles = <EquipmentProfile>[
      dob,
      solarRefractor,
    ];
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(
        EquipmentBook(
          profiles: profiles,
          selectedId: includeSolarFilter ? solarRefractor.id : dob.id,
        ),
      ),
    );
    await equipment.load();
    return (sites: sites, equipment: equipment);
  }

  SolarActivityService buildOfflineActivity() => SolarActivityService(
    get: (Uri uri, Map<String, String> _) async {
      if (uri.path.contains('solar_regions')) {
        return (status: 200, body: _sampleRegionsJson);
      }
      return (status: 200, body: _sampleFlaresJson);
    },
    clock: () => fixedDay,
  );

  SolarImageryService buildOfflineImagery() => SolarImageryService(
    getBytes: (Uri _, Map<String, String> _) async =>
        (status: 503, bytes: Uint8List(0)),
    clock: () => fixedDay,
  );

  OpenMeteoService buildOfflineWeather() => OpenMeteoService(
    get: (Uri _, Map<String, String> _) async =>
        (status: 200, body: _sampleWeatherJson(fixedNight)),
    clock: () => fixedNight,
  );

  final GlobalKey boundary = GlobalKey();

  Future<void> capture(
    WidgetTester tester,
    String name, {
    bool verifyPureRed = false,
  }) async {
    await tester.pumpAndSettle();
    final RenderRepaintBoundary rb =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ByteData? png = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await rb.toImage();
      try {
        if (verifyPureRed) {
          final ByteData? rgba = await image.toByteData();
          final Uint8List bytes = rgba!.buffer.asUint8List();
          for (int i = 0; i < bytes.length; i += 4) {
            expect(bytes[i + 1], 0, reason: '$name pixel ${i ~/ 4} has green');
            expect(bytes[i + 2], 0, reason: '$name pixel ${i ~/ 4} has blue');
          }
        }
        return await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
    });
    screenshots[name] = base64Encode(png!.buffer.asUint8List());
  }

  Future<void> pumpFrame(
    WidgetTester tester, {
    required Size size,
    required Widget home,
    required SiteController sites,
    required EquipmentController equipment,
    SolarController? solar,
    SpectrumController? spectrum,
    Appearance appearance = Appearance.night,
    Locale locale = const Locale('zh', 'TW'),
  }) async {
    final AppearanceController appearanceCtrl = AppearanceController(
      appearance,
    );
    final LocaleController localeCtrl = LocaleController(locale);
    addTearDown(() {
      appearanceCtrl.dispose();
      localeCtrl.dispose();
    });

    await tester.pumpWidget(
      OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: size.width,
        maxWidth: size.width,
        minHeight: size.height,
        maxHeight: size.height,
        child: RepaintBoundary(
          key: boundary,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: StarNoteApp(
              key: UniqueKey(),
              appearanceController: appearanceCtrl,
              localeController: localeCtrl,
              siteController: sites,
              equipmentController: equipment,
              solarController: solar,
              spectrumController: spectrum,
              home: home,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
  }

  testWidgets('capture P2 v1.0 screens', (WidgetTester tester) async {
    final ({SiteController sites, EquipmentController equipment}) nightStores =
        await buildStores();
    final ({SiteController sites, EquipmentController equipment}) solarStores =
        await buildStores(includeSolarFilter: true);

    final TonightController tonight = TonightController(
      weatherService: buildOfflineWeather(),
      clock: () => fixedNight,
      useIsolate: false,
    );
    final SolarController solarNotice = SolarController(
      safetyStore: MemorySolarSafetyStore(),
      activityService: buildOfflineActivity(),
      imageryService: buildOfflineImagery(),
      clock: () => fixedDay,
    );
    final SolarController solarReady = SolarController(
      safetyStore: MemorySolarSafetyStore(SolarSafetyRecord.confirm(fixedDay)),
      activityService: buildOfflineActivity(),
      imageryService: buildOfflineImagery(),
      clock: () => fixedDay,
    );
    final SpectrumController spectrum = SpectrumController(
      clock: () => fixedNight,
      useIsolate: false,
    );
    final TutorialsController tutorials = TutorialsController();

    addTearDown(() {
      nightStores.sites.dispose();
      nightStores.equipment.dispose();
      solarStores.sites.dispose();
      solarStores.equipment.dispose();
      tonight.dispose();
      solarNotice.dispose();
      solarReady.dispose();
      spectrum.dispose();
      tutorials.dispose();
    });

    // 1. AppShell + Tonight (1440×900, Night, zh-TW, with weather summary).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        tonightController: tonight,
        now: fixedNight,
        liveNow: false,
      ),
    );
    for (int i = 0; i < 40 && tonight.value.plan == null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tonight.value.plan, isNotNull);
    await capture(tester, 'shell-night-1440');

    // 2. AppShell + Tonight (360×800 phone, bottom ledger bar, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        tonightController: tonight,
        now: fixedNight,
        liveNow: false,
      ),
    );
    await capture(tester, 'shell-night-360');

    // 3. AppShell — Red-light mode (1440×900) + strict pixel purity check.
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        tonightController: tonight,
        now: fixedNight,
        liveNow: false,
      ),
    );
    await capture(tester, 'shell-red-1440', verifyPureRed: true);

    // 4. AppShell — English (1440×900, Night).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      locale: const Locale('en'),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        tonightController: tonight,
        now: fixedNight,
        liveNow: false,
      ),
    );
    await capture(tester, 'shell-night-en-1440');

    // 5. SolarPage — mandatory first-entry safety notice (1440×900, Night).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: solarStores.sites,
      equipment: solarStores.equipment,
      solar: solarNotice,
      spectrum: spectrum,
      home: AppShell(
        initialSection: AppSection.solar,
        tonightController: tonight,
        now: fixedDay,
        liveNow: false,
      ),
    );
    await capture(tester, 'solar-notice-1440');

    // 6. SolarPage — acknowledged + certified white-light filter (1440×900, Day).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.day,
      sites: solarStores.sites,
      equipment: solarStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        initialSection: AppSection.solar,
        tonightController: tonight,
        now: fixedDay,
        liveNow: false,
      ),
    );
    await capture(tester, 'solar-main-day-1440');

    // 7. SolarPage — phone 360×800 (Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: solarStores.sites,
      equipment: solarStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        initialSection: AppSection.solar,
        tonightController: tonight,
        now: fixedDay,
        liveNow: false,
      ),
    );
    await capture(tester, 'solar-main-360');

    // 8. SpectrumPage — OBAFGKM tour & reference spectra (1440×900, Night).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        initialSection: AppSection.spectrum,
        tonightController: tonight,
        now: fixedNight,
        liveNow: false,
      ),
    );
    for (int i = 0; i < 40 && spectrum.value.plan == null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capture(tester, 'spectrum-night-1440');

    // 9. SpectrumPage — phone 360×800 (Night).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        initialSection: AppSection.spectrum,
        tonightController: tonight,
        now: fixedNight,
        liveNow: false,
      ),
    );
    await capture(tester, 'spectrum-night-360');

    // 10. TutorialsPage — offline tutorial centre (1440×900, Night).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      solar: solarReady,
      spectrum: spectrum,
      home: AppShell(
        initialSection: AppSection.tutorials,
        tonightController: tonight,
        now: fixedNight,
        liveNow: false,
      ),
    );
    await capture(tester, 'tutorials-night-1440');

    // 11. TutorialDetailPage — M42 workflow checklist (1440×900, Night).
    await tutorials.load();
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      home: TutorialDetailPage(
        tutorialId: 'm42-tonight',
        controller: tutorials,
      ),
    );
    await capture(tester, 'tutorials-detail-1440');

    // 12. DisplayPage — red-light dimmer, text scale, about/update (1440×900).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: nightStores.sites,
      equipment: nightStores.equipment,
      home: const DisplayPage(),
    );
    await capture(tester, 'display-about-1440');
  });
}
