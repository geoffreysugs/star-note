// Captures real-font P3 v1.1 UI screenshots at 1440×900 (Windows desktop) and
// 360×800 (phone width) for the T3.12 DESIGN.md aesthetic audit:
//
//   flutter drive --driver=test_driver/p3_screenshots.dart \
//     --target=integration_test/p3_screenshots_test.dart -d windows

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
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/privacy/privacy.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/core/weather/weather_models.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_achievements_page.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_editor_page.dart';
import 'package:star_note/features/journal/journal_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/privacy/privacy_controller.dart';
import 'package:star_note/features/privacy/privacy_page.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final Map<String, String> screenshots = <String, String>{};

  tearDownAll(() {
    binding.reportData = <String, Object?>{'screenshots': screenshots};
  });

  final DateTime fixedNow = DateTime.utc(2026, 12, 20, 14);
  final ObservingSite hehuanshan = ObservingSite(
    id: 'hehuan',
    name: '合歡山昆陽',
    latitudeDeg: 24.122,
    longitudeDeg: 121.273,
    elevationM: 3070,
    timeZoneId: 'Asia/Taipei',
  );

  List<JournalEntry> sampleEntries() {
    final JournalSiteSnapshot site = JournalSiteSnapshot(
      siteId: hehuanshan.id,
      name: hehuanshan.name,
      latitudeDeg: hehuanshan.latitudeDeg,
      longitudeDeg: hehuanshan.longitudeDeg,
      elevationM: hehuanshan.elevationM,
      timeZoneId: hehuanshan.timeZoneId,
    );
    final JournalEquipmentSnapshot dob = JournalEquipmentSnapshot(
      equipmentId: 'dob-150',
      name: '150 mm 杜布森反射鏡',
      apertureMm: 150,
    );
    final JournalEquipmentSnapshot solarScope = JournalEquipmentSnapshot(
      equipmentId: 'apo-80-solar',
      name: '80 mm 折射鏡（巴德太陽膜）',
      apertureMm: 80,
      filters: const <ObservingFilter>[ObservingFilter.solarWhiteLight],
    );
    final JournalMoonSnapshot newMoon = JournalMoonSnapshot(
      phaseAngleDeg: 16,
      illuminatedFraction: 0.04,
      isWaxing: true,
    );
    final JournalMoonSnapshot crescent = JournalMoonSnapshot(
      phaseAngleDeg: 32,
      illuminatedFraction: 0.08,
      isWaxing: true,
    );
    final JournalWeatherSnapshot clearWeather = JournalWeatherSnapshot(
      cloudCoverPct: 8,
      effectiveCloudPct: 6,
      relativeHumidityPct: 48,
      temperatureC: 4.5,
      dewPointC: -5.2,
      windSpeedKmh: 9,
      transparency: TransparencyLevel.aboveAverage,
      seeing: SeeingLevel.good,
      dewRisk: false,
    );

    return <JournalEntry>[
      JournalEntry(
        id: 'j-m42',
        observedAtUtc: DateTime.utc(2026, 12, 19, 14, 40),
        target: JournalTarget(
          id: 'NGC1976',
          designation: 'M42',
          secondaryDesignation: 'NGC 1976',
          englishName: 'Orion Nebula',
          chineseName: '獵戶座大星雲',
          category: TargetCategory.nebula,
          dsoType: 'HII',
          messierNumber: 42,
        ),
        site: site,
        equipment: dob,
        moon: newMoon,
        weather: clearWeather,
        seeingRating: 4,
        transparencyRating: 5,
        skyMpsas: 21.4,
        notes: '四合星清晰拆開四顆，翼部灰綠色層次明顯，高空微風穩定。',
      ),
      JournalEntry(
        id: 'j-m31',
        observedAtUtc: DateTime.utc(2026, 12, 19, 12, 50),
        target: JournalTarget(
          id: 'NGC0224',
          designation: 'M31',
          secondaryDesignation: 'NGC 224',
          englishName: 'Andromeda Galaxy',
          chineseName: '仙女座大星系',
          category: TargetCategory.galaxy,
          dsoType: 'G',
          messierNumber: 31,
        ),
        site: site,
        equipment: dob,
        moon: newMoon,
        weather: clearWeather,
        seeingRating: 4,
        transparencyRating: 4,
        skyMpsas: 21.4,
        notes: '核心明亮，低倍下可見 M32 與 M110 伴星系。',
      ),
      JournalEntry(
        id: 'j-sun-1',
        observedAtUtc: DateTime.utc(2026, 12, 18, 2, 30),
        target: JournalTarget(
          id: 'SOL',
          designation: 'Sun',
          englishName: 'Sun',
          chineseName: '太陽',
          observationKind: JournalObservationKind.solar,
        ),
        site: site,
        equipment: solarScope,
        moon: crescent,
        seeingRating: 3,
        transparencyRating: 4,
        notes: 'AR 3922 群組主黑子本影邊界清楚，周圍光斑明顯。',
      ),
      JournalEntry(
        id: 'j-sun-2',
        observedAtUtc: DateTime.utc(2026, 12, 19, 2, 15),
        target: JournalTarget(
          id: 'SOL',
          designation: 'Sun',
          englishName: 'Sun',
          chineseName: '太陽',
          observationKind: JournalObservationKind.solar,
        ),
        site: site,
        equipment: solarScope,
        moon: newMoon,
        seeingRating: 4,
        transparencyRating: 4,
        notes: '連續第二天記錄，黑子群向西邊緣推移。',
      ),
      JournalEntry(
        id: 'j-sun-3',
        observedAtUtc: DateTime.utc(2026, 12, 20, 2, 10),
        target: JournalTarget(
          id: 'SOL',
          designation: 'Sun',
          englishName: 'Sun',
          chineseName: '太陽',
          observationKind: JournalObservationKind.solar,
        ),
        site: site,
        equipment: solarScope,
        moon: newMoon,
        seeingRating: 4,
        transparencyRating: 5,
        notes: '空氣通透，確認太陽膜無針孔與摺痕後開始觀測。',
      ),
      JournalEntry(
        id: 'j-vega',
        observedAtUtc: DateTime.utc(2026, 12, 17, 11, 20),
        target: JournalTarget(
          id: 'HD172167',
          designation: 'Vega',
          englishName: 'Vega',
          chineseName: '織女一',
          spectralType: 'A0V',
          observationKind: JournalObservationKind.spectrum,
        ),
        site: site,
        equipment: dob,
        moon: crescent,
        seeingRating: 4,
        transparencyRating: 4,
        notes: '巴耳末線清楚，作為當晚 A0V 校正標準星。',
      ),
      JournalEntry(
        id: 'j-c14',
        observedAtUtc: DateTime.utc(2026, 12, 16, 13, 10),
        target: JournalTarget(
          id: 'NGC0869',
          designation: 'C14',
          secondaryDesignation: 'NGC 869',
          englishName: 'Double Cluster',
          chineseName: '雙星團',
          category: TargetCategory.cluster,
          dsoType: 'OCl',
          caldwellNumber: 14,
        ),
        site: site,
        equipment: dob,
        moon: crescent,
        seeingRating: 4,
        transparencyRating: 4,
        skyMpsas: 21.3,
        notes: '兩個星團同時入鏡，數顆橘紅色超巨星點綴其中。',
      ),
    ];
  }

  WeatherForecast sampleForecast({
    required DateTime fetchedAt,
    required double cloudPct,
  }) {
    final List<HourlyWeather> hours = <HourlyWeather>[];
    for (int h = 0; h < 24; h++) {
      hours.add(
        HourlyWeather(
          timeUtc: fixedNow.add(Duration(hours: h)),
          cloudCoverPct: cloudPct,
          cloudLowPct: 0,
          cloudMidPct: cloudPct * 0.4,
          cloudHighPct: cloudPct * 0.6,
          relativeHumidityPct: 50,
          temperatureC: 5.0,
          dewPointC: -4.0,
          windSpeedKmh: 8.0,
          windSpeed250hPaKmh: 38.0,
        ),
      );
    }
    return WeatherForecast(
      latitudeDeg: hehuanshan.latitudeDeg,
      longitudeDeg: hehuanshan.longitudeDeg,
      fetchedAtUtc: fetchedAt,
      hourly: hours,
    );
  }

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
    required JournalController journal,
    required PrivacyController privacy,
    required ReminderController reminders,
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
              journalController: journal,
              privacyController: privacy,
              reminderController: reminders,
              home: home,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
  }

  testWidgets('capture P3 v1.1 screens', (WidgetTester tester) async {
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
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(
        EquipmentBook(profiles: <EquipmentProfile>[dob], selectedId: dob.id),
      ),
    );
    await equipment.load();

    final JournalController journal = JournalController(
      store: MemoryJournalStore(sampleEntries()),
      clock: () => fixedNow,
    );
    await journal.load();

    final MemoryPreferenceStore privacyPrefs = MemoryPreferenceStore();
    final PrivacyController privacy = PrivacyController(
      preferences: privacyPrefs,
      clock: () => fixedNow,
    );
    await privacy.load();
    await privacy.importList(
      SharedObservingList(
        title: '合歡山冬季梅西耶',
        createdAtUtc: fixedNow,
        locationPrivacy: ShareLocationPrivacy.omit,
        items: <SharedListItem>[
          SharedListItem(
            order: 1,
            designation: 'M42',
            secondaryDesignation: 'NGC 1976',
            name: '獵戶座大星雲',
            objectType: 'HII',
            constellation: 'Ori',
            magnitude: 4.0,
          ),
          SharedListItem(
            order: 2,
            designation: 'M31',
            secondaryDesignation: 'NGC 224',
            name: '仙女座大星系',
            objectType: 'G',
            constellation: 'And',
            magnitude: 3.4,
          ),
          SharedListItem(
            order: 3,
            designation: 'M45',
            name: '昴宿星團',
            objectType: 'OCl',
            constellation: 'Tau',
            magnitude: 1.6,
          ),
        ],
      ),
    );

    final ReminderController reminders = ReminderController(
      preferences: MemoryPreferenceStore(),
      clock: () => fixedNow,
    );
    await reminders.load();
    reminders.evaluate(
      ReminderEvaluationInput(
        nowUtc: fixedNow,
        siteId: hehuanshan.id,
        siteName: hehuanshan.name,
        nightStartUtc: DateTime.utc(2026, 12, 20, 12),
        nightEndUtc: DateTime.utc(2026, 12, 20, 21),
        moonIlluminationPct: 6,
        forecast: sampleForecast(
          fetchedAt: fixedNow.subtract(const Duration(minutes: 20)),
          cloudPct: 12,
        ),
        previousForecast: sampleForecast(
          fetchedAt: fixedNow.subtract(const Duration(hours: 4)),
          cloudPct: 68,
        ),
        events: <UpcomingEventInput>[
          UpcomingEventInput(
            id: 'eclipse-2026',
            kind: ReminderEventKind.solarEclipse,
            startsAtUtc: fixedNow.add(const Duration(hours: 1, minutes: 30)),
            endsAtUtc: fixedNow.add(const Duration(hours: 3, minutes: 10)),
            eclipseKind: 'partial',
            obscuration: 0.42,
          ),
          UpcomingEventInput(
            id: 'transit-2026',
            kind: ReminderEventKind.planetaryTransit,
            startsAtUtc: fixedNow.add(const Duration(days: 2)),
            transitBody: 'mercury',
          ),
        ],
      ),
    );

    addTearDown(() {
      sites.dispose();
      equipment.dispose();
      journal.dispose();
      privacy.dispose();
      reminders.dispose();
    });

    // 1. JournalPage — list view (1440×900, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const JournalPage(),
    );
    await capture(tester, 'journal-night-1440');

    // 2. JournalPage — phone 360×800 (Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const JournalPage(),
    );
    await capture(tester, 'journal-night-360');

    // 3. JournalPage — calendar view (1440×900, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const JournalPage(initialView: JournalView.calendar),
    );
    await capture(tester, 'journal-calendar-1440');

    // 4. JournalPage — Red-light mode (1440×900) + strict pixel purity check.
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const JournalPage(),
    );
    await capture(tester, 'journal-red-1440', verifyPureRed: true);

    // 5. JournalEditorPage — populated entry with snapshot (1440×900, Night).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const JournalEditorPage(entryId: 'j-m42'),
    );
    await capture(tester, 'journal-editor-1440');

    // 6. JournalAchievementsPage (1440×900, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const JournalAchievementsPage(),
    );
    await capture(tester, 'journal-achievements-1440');

    // 7. JournalAchievementsPage — phone 360×800 (Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const JournalAchievementsPage(),
    );
    await capture(tester, 'journal-achievements-360');

    // 8. PrivacyPage — Night (1440×900, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const PrivacyPage(),
    );
    await capture(tester, 'privacy-night-1440');

    // 9. PrivacyPage — Day (1440×900, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.day,
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const PrivacyPage(),
    );
    await capture(tester, 'privacy-day-1440');

    // 10. PrivacyPage — Red-light mode (1440×900) + strict pixel purity check.
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: const PrivacyPage(),
    );
    await capture(tester, 'privacy-red-1440', verifyPureRed: true);

    // 11. ReminderCenterPage — Night (1440×900, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: ReminderCenterPage(now: fixedNow),
    );
    await capture(tester, 'reminders-night-1440');

    // 12. ReminderCenterPage — phone 360×800 (Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: ReminderCenterPage(now: fixedNow),
    );
    await capture(tester, 'reminders-night-360');

    // 13. ReminderCenterPage — English (1440×900, Night).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      locale: const Locale('en'),
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: ReminderCenterPage(now: fixedNow),
    );
    await capture(tester, 'reminders-en-1440');

    // 14. ReminderCenterPage — Red-light mode (1440×900) + pixel purity check.
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      privacy: privacy,
      reminders: reminders,
      home: ReminderCenterPage(now: fixedNow),
    );
    await capture(tester, 'reminders-red-1440', verifyPureRed: true);
  });
}
