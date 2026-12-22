// Captures real-font screenshots of the glossary, first-observation tutorial,
// Firebase settings and double/variable star screens, using the bundled
// catalogue rather than sample targets:
//
//   flutter drive --driver=test_driver/new_screens.dart \
//     --target=integration_test/new_screens_test.dart -d windows

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/features/account/firebase_settings_page.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tutorials/glossary_page.dart';
import 'package:star_note/features/tutorials/tutorial_detail_page.dart';
import 'package:star_note/features/tutorials/tutorials_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final Map<String, String> screenshots = <String, String>{};
  tearDownAll(() {
    binding.reportData = <String, Object?>{'screenshots': screenshots};
  });

  const Size desktop = Size(1440, 900);
  const Size phone = Size(360, 800);
  final DateTime fixedNow = DateTime.utc(2026, 12, 14, 13);
  final GlobalKey boundary = GlobalKey();

  testWidgets('capture new screens', (WidgetTester tester) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(
          sites: <ObservingSite>[
            ObservingSite(
              id: 'hehuan',
              name: '合歡山昆陽',
              latitudeDeg: 24.122,
              longitudeDeg: 121.273,
              elevationM: 3070,
              timeZoneId: 'Asia/Taipei',
            ),
          ],
          selectedId: 'hehuan',
        ),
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
    final TonightController tonight = TonightController(
      clock: () => fixedNow,
      useIsolate: false,
    );
    final TutorialsController tutorials = TutorialsController();

    Future<void> settle() async {
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> show(
      Size size,
      Widget home, {
      Appearance appearance = Appearance.night,
    }) async {
      await tester.pumpWidget(
        OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.fromSize(
              size: size,
              child: StarNoteApp(
                key: UniqueKey(),
                appearanceController: AppearanceController(appearance),
                localeController: LocaleController(const Locale('zh', 'TW')),
                siteController: sites,
                equipmentController: equipment,
                home: home,
              ),
            ),
          ),
        ),
      );
      await settle();
    }

    Future<void> capture(String name) async {
      final RenderRepaintBoundary rb =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ByteData? png = await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await rb.toImage();
        try {
          return await image.toByteData(format: ui.ImageByteFormat.png);
        } finally {
          image.dispose();
        }
      });
      screenshots[name] = base64Encode(png!.buffer.asUint8List());
    }

    for (final (String suffix, Size size) in <(String, Size)>[
      ('1440', desktop),
      ('360', phone),
    ]) {
      await show(
        size,
        FirebaseSettingsPage(
          store: UserFirebaseConfigStore(MemorySecureStorage()),
        ),
      );
      await capture('firebase-settings-$suffix');
      await show(size, GlossaryPage(controller: tutorials));
      await capture('glossary-$suffix');
      await show(
        size,
        TutorialDetailPage(
          tutorialId: 'first-observation',
          controller: tutorials,
        ),
      );
      await capture('first-observation-$suffix');
    }
    await show(
      desktop,
      GlossaryPage(controller: tutorials),
      appearance: Appearance.red,
    );
    await capture('glossary-red-1440');

    await show(
      desktop,
      TonightPage(controller: tonight, now: fixedNow, liveNow: false),
    );
    for (int i = 0; i < 60 && tonight.value.plan == null; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    final TonightPlan plan = tonight.value.plan!;
    await settle();
    await capture('tonight-1440');
    for (final TargetCategory c in <TargetCategory>[
      TargetCategory.doubleStar,
      TargetCategory.variableStar,
    ]) {
      final Finder chip = find.byKey(ValueKey<String>('tonight-cat-${c.name}'));
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await settle();
      await capture('tonight-${c.name}-1440');
      final PlannedTarget first = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.category == c,
      );
      for (final (String suffix, Size size) in <(String, Size)>[
        ('1440', desktop),
        ('360', phone),
      ]) {
        await show(
          size,
          TargetDetailPage(
            target: first,
            plan: plan,
            now: fixedNow,
            liveNow: false,
          ),
        );
        await capture('detail-${c.name}-$suffix');
      }
      await show(
        desktop,
        TonightPage(controller: tonight, now: fixedNow, liveNow: false),
      );
    }
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
