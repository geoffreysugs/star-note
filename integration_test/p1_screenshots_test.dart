// Captures real-font P1 UI screenshots at 1440×900 (Windows desktop) and
// 360×800 (phone width) for the T1.12 DESIGN.md aesthetic audit:
//
//   flutter drive --driver=test_driver/p1_screenshots.dart \
//     --target=integration_test/p1_screenshots_test.dart -d windows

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
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/equipment/equipment_page.dart';
import 'package:star_note/features/equipment/setup_wizard_page.dart';
import 'package:star_note/features/location/locations_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/ui/theme/palette.dart';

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
  final ObservingSite yangmingshan = ObservingSite(
    id: 'yangming',
    name: '陽明山冷水坑',
    latitudeDeg: 25.166,
    longitudeDeg: 121.564,
    elevationM: 740,
    timeZoneId: 'Asia/Taipei',
  );
  final DateTime fixedNow = DateTime.utc(2026, 12, 14, 13, 30);

  Future<({SiteController sites, EquipmentController equipment})> buildStores({
    ExperienceLevel level = ExperienceLevel.beginner,
  }) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(
          sites: <ObservingSite>[hehuanshan, yangmingshan],
          selectedId: hehuanshan.id,
        ),
      ),
    );
    await sites.load();

    final EquipmentProfile dob = EquipmentPresets.dobsonian150.toProfile(
      profileId: 'dob-150',
      name: '150 mm 杜布森反射鏡',
    );
    final EquipmentProfile bino = EquipmentPresets.bino10x50.toProfile(
      profileId: 'bino-10x50',
      name: '10×50 雙筒望遠鏡',
    );
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(
        EquipmentBook(
          profiles: <EquipmentProfile>[dob, bino],
          selectedId: dob.id,
          experienceLevel: level,
        ),
      ),
    );
    await equipment.load();
    return (sites: sites, equipment: equipment);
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
              home: home,
            ),
          ),
        ),
      ),
    );
    // Allow async catalog load & plan computation to finish.
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
  }

  testWidgets('capture P1 screens', (WidgetTester tester) async {
    final ({SiteController sites, EquipmentController equipment}) stores =
        await buildStores();
    final TonightController tonight = TonightController(
      clock: () => fixedNow,
      useIsolate: false,
    );
    addTearDown(() {
      stores.sites.dispose();
      stores.equipment.dispose();
      tonight.dispose();
    });

    // 1. Tonight — Night mode (1440×900, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: stores.sites,
      equipment: stores.equipment,
      home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
    );
    // Wait until plan is computed from the real SQLite catalog.
    for (int i = 0; i < 40 && tonight.value.plan == null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tonight.value.plan, isNotNull);
    await capture(tester, 'tonight-night-1440');

    // 2. Tonight — Day (paper) mode (1440×900, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.day,
      sites: stores.sites,
      equipment: stores.equipment,
      home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
    );
    await capture(tester, 'tonight-day-1440');

    // 3. Tonight — Red-light mode (1440×900, zh-TW) + pixel check.
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: stores.sites,
      equipment: stores.equipment,
      home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
    );
    await capture(tester, 'tonight-red-1440', verifyPureRed: true);

    // 4. Tonight — English + Advanced mode (1440×900).
    await stores.equipment.setExperienceLevel(ExperienceLevel.advanced);
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      locale: const Locale('en'),
      sites: stores.sites,
      equipment: stores.equipment,
      home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
    );
    await capture(tester, 'tonight-night-en-1440');

    // 5. Tonight — Phone 360×800 (Night, zh-TW, Beginner).
    await stores.equipment.setExperienceLevel(ExperienceLevel.beginner);
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: stores.sites,
      equipment: stores.equipment,
      home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
    );
    await capture(tester, 'tonight-night-360');

    // 6 & 7. TargetDetailPage for M42 (or top target) at 1440×900 and 360×800.
    final TonightPlan plan = tonight.value.plan!;
    final PlannedTarget detailTarget = plan.targets.firstWhere(
      (PlannedTarget t) => t.candidate.designation == 'M42',
      orElse: () => plan.targets.first,
    );
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: stores.sites,
      equipment: stores.equipment,
      home: TargetDetailPage(
        target: detailTarget,
        plan: plan,
        now: fixedNow,
        liveNow: false,
      ),
    );
    await capture(tester, 'target-detail-night-1440');

    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: stores.sites,
      equipment: stores.equipment,
      home: TargetDetailPage(
        target: detailTarget,
        plan: plan,
        now: fixedNow,
        liveNow: false,
      ),
    );
    await capture(tester, 'target-detail-night-360');

    // 8. LocationsPage (1440×900).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: stores.sites,
      equipment: stores.equipment,
      home: LocationsPage(now: fixedNow),
    );
    await capture(tester, 'locations-night-1440');

    // 9. EquipmentPage (1440×900).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: stores.sites,
      equipment: stores.equipment,
      home: const EquipmentPage(),
    );
    await capture(tester, 'equipment-night-1440');

    // 10. SetupWizardPage (1440×900).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: stores.sites,
      equipment: stores.equipment,
      home: const SetupWizardPage(),
    );
    await capture(tester, 'setup-wizard-night-1440');
  });
}
