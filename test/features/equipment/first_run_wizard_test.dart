import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/equipment/setup_wizard_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  /// One launch of the app over the given stores.
  Future<void> launch(
    WidgetTester tester,
    MemorySiteStore sites,
    MemoryEquipmentStore equipment, {
    bool sessionOnly = false,
    Size size = const Size(800, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final SiteController siteController = SiteController(sites);
    final EquipmentController equipmentController = EquipmentController(
      equipment,
      sessionOnly: sessionOnly,
    );
    await siteController.load();
    await equipmentController.load();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      StarNoteApp(
        key: UniqueKey(),
        firstRunWizard: true,
        localeController: LocaleController(const Locale('en')),
        siteController: siteController,
        equipmentController: equipmentController,
        home: const Scaffold(body: Text('home')),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens once, can be skipped and stays away', (
    WidgetTester tester,
  ) async {
    final MemorySiteStore sites = MemorySiteStore();
    final MemoryEquipmentStore equipment = MemoryEquipmentStore();
    tester.platformDispatcher.textScaleFactorTestValue = 1.45;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await launch(tester, sites, equipment, size: const Size(360, 800));
    expect(find.byType(SetupWizardPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey<String>('wizard-skip')));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect((await equipment.load()).setupCompleted, isTrue);

    await launch(tester, sites, equipment);
    expect(find.byType(SetupWizardPage), findsNothing);
  });

  testWidgets('leaves existing users alone', (WidgetTester tester) async {
    await launch(
      tester,
      MemorySiteStore(
        SiteBook(
          sites: <ObservingSite>[
            ObservingSite(
              id: 'a',
              name: 'Home',
              latitudeDeg: 25,
              longitudeDeg: 121,
              elevationM: 0,
              timeZoneId: 'Asia/Taipei',
            ),
          ],
        ),
      ),
      MemoryEquipmentStore(),
    );
    expect(find.byType(SetupWizardPage), findsNothing);

    final MemoryEquipmentStore equipment = MemoryEquipmentStore(
      EquipmentBook(
        profiles: <EquipmentProfile>[
          EquipmentProfile(
            id: 'e',
            name: '80mm',
            opticsKind: OpticsKind.telescope,
            apertureMm: 80,
          ),
        ],
      ),
    );
    await launch(tester, MemorySiteStore(), equipment);
    expect(find.byType(SetupWizardPage), findsNothing);
    expect((await equipment.load()).setupCompleted, isTrue);
  });

  testWidgets('stays away when nothing can be saved', (
    WidgetTester tester,
  ) async {
    await launch(
      tester,
      MemorySiteStore(),
      MemoryEquipmentStore(),
      sessionOnly: true,
    );
    expect(find.byType(SetupWizardPage), findsNothing);
  });
}
