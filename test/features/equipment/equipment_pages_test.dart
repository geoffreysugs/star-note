import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/equipment/equipment_editor_page.dart';
import 'package:star_note/features/equipment/equipment_page.dart';
import 'package:star_note/features/equipment/setup_wizard_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  Future<({EquipmentController equipment, SiteController sites})> pumpApp(
    WidgetTester tester, {
    required Widget home,
    EquipmentBook? initialEquipment,
    SiteBook? initialSites,
    Appearance appearance = Appearance.night,
    Locale locale = const Locale('en'),
    bool sessionOnly = false,
  }) async {
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(initialEquipment),
      sessionOnly: sessionOnly,
    );
    await equipment.load();
    addTearDown(equipment.dispose);

    final SiteController sites = SiteController(MemorySiteStore(initialSites));
    await sites.load();
    addTearDown(sites.dispose);

    final LocaleController localeController = LocaleController(locale);
    addTearDown(localeController.dispose);
    final AppearanceController appearanceController = AppearanceController(
      appearance,
    );
    addTearDown(appearanceController.dispose);

    await tester.pumpWidget(
      StarNoteApp(
        localeController: localeController,
        appearanceController: appearanceController,
        siteController: sites,
        equipmentController: equipment,
        home: home,
      ),
    );
    await tester.pumpAndSettle();
    return (equipment: equipment, sites: sites);
  }

  group('EquipmentPage & EquipmentEditorPage', () {
    testWidgets('shows empty state and toggles experience level', (
      WidgetTester tester,
    ) async {
      final ({EquipmentController equipment, SiteController sites}) ctx =
          await pumpApp(tester, home: const EquipmentPage());

      expect(
        find.textContaining('No equipment profiles saved'),
        findsOneWidget,
      );
      expect(ctx.equipment.value.experienceLevel, ExperienceLevel.beginner);

      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(ctx.equipment.value.experienceLevel, ExperienceLevel.advanced);
    });

    testWidgets('adds custom profile, validates errors, then deletes it', (
      WidgetTester tester,
    ) async {
      final ({EquipmentController equipment, SiteController sites}) ctx =
          await pumpApp(tester, home: const EquipmentPage());

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      // Saving empty form shows validation errors.
      final Finder editorScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      final Finder saveButton = find.widgetWithText(FilledButton, 'Save');
      await tester.scrollUntilVisible(
        saveButton,
        300,
        scrollable: editorScroll,
      );
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Scroll back to top and check validation error, then fill valid fields.
      final Finder nameField = find.byKey(
        const ValueKey<EquipmentField>(EquipmentField.name),
      );
      await tester.scrollUntilVisible(
        nameField,
        -300,
        scrollable: editorScroll,
      );
      expect(find.text('Enter a name.'), findsOneWidget);
      await tester.enterText(nameField, 'My 150mm Newt');
      await tester.enterText(
        find.byKey(const ValueKey<EquipmentField>(EquipmentField.aperture)),
        '150',
      );
      await tester.enterText(
        find.byKey(const ValueKey<EquipmentField>(EquipmentField.focalLength)),
        '750',
      );
      await tester.enterText(
        find.byKey(const ValueKey<EquipmentField>(EquipmentField.eyepieces)),
        '25, 10',
      );
      await tester.pumpAndSettle();

      // Live optical summary shows focal ratio and eyepiece powers.
      expect(find.text('f/5.0'), findsOneWidget);
      expect(find.text('30× / 75×'), findsOneWidget);

      await tester.scrollUntilVisible(
        saveButton,
        300,
        scrollable: editorScroll,
      );
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(ctx.equipment.value.profiles.length, 1);
      expect(ctx.equipment.value.selected?.name, 'My 150mm Newt');
      expect(find.text('My 150mm Newt'), findsOneWidget);

      // Edit and delete.
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      final Finder deleteBtn = find.text('Delete this profile');
      await tester.scrollUntilVisible(
        deleteBtn,
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(ctx.equipment.value.profiles, isEmpty);
    });

    testWidgets('fills editor from common instrument preset', (
      WidgetTester tester,
    ) async {
      final ({EquipmentController equipment, SiteController sites}) ctx =
          await pumpApp(tester, home: const EquipmentEditorPage());

      await tester.tap(find.text('Fill from common list'));
      await tester.pumpAndSettle();

      final Finder dobPreset = find.text('200mm f/6 Dobsonian (8")');
      await tester.scrollUntilVisible(
        dobPreset,
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(dobPreset);
      await tester.pumpAndSettle();

      expect(find.text('f/6.0'), findsOneWidget);

      final Finder saveButton = find.widgetWithText(FilledButton, 'Save');
      await tester.scrollUntilVisible(
        saveButton,
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      // Let the preset-filled SnackBar dismiss before tapping Save.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(ctx.equipment.value.selected?.apertureMm, 200);
      expect(ctx.equipment.value.selected?.focalLengthMm, 1200);
    });

    testWidgets('shows sessionOnly warning when storage is in memory', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, home: const EquipmentPage(), sessionOnly: true);
      expect(
        find.textContaining('Equipment changes will be lost'),
        findsOneWidget,
      );
    });

    testWidgets(
      'displays solar filter warning above checkboxes, saves solar tag, and clears on preset fill',
      (WidgetTester tester) async {
        final ({EquipmentController equipment, SiteController sites}) ctx =
            await pumpApp(tester, home: const EquipmentPage());

        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(find.byType(EquipmentPage)),
        );

        await tester.tap(find.text(l10n.equipmentAdd));
        await tester.pumpAndSettle();

        Finder editorScroll() => find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;

        final Finder warningFinder = find.text(
          l10n.equipmentSolarFilterWarning,
        );
        final Finder whiteLightTile = find.widgetWithText(
          CheckboxListTile,
          l10n.filterSolarWhiteLight,
        );

        // Scroll down until the solar filter warning is built, then position it
        // in the upper third of the viewport so both the warning and the first
        // solar filter checkbox below it are on screen together.
        await tester.scrollUntilVisible(
          warningFinder,
          100,
          scrollable: editorScroll(),
        );
        await Scrollable.ensureVisible(
          tester.element(warningFinder),
          alignment: 0.2,
        );
        await tester.pumpAndSettle();

        expect(warningFinder, findsOneWidget);
        expect(whiteLightTile, findsOneWidget);
        expect(
          tester.getTopLeft(warningFinder).dy,
          lessThan(tester.getTopLeft(whiteLightTile).dy),
        );

        // Tick white-light solar film.
        await tester.tap(whiteLightTile);
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(whiteLightTile).value, isTrue);

        // Scroll back to top and enter valid name and aperture.
        final Finder nameField = find.byKey(
          const ValueKey<EquipmentField>(EquipmentField.name),
        );
        await tester.scrollUntilVisible(
          nameField,
          -300,
          scrollable: editorScroll(),
        );
        await tester.enterText(nameField, 'Solar 80ED');
        await tester.enterText(
          find.byKey(const ValueKey<EquipmentField>(EquipmentField.aperture)),
          '80',
        );
        await tester.pumpAndSettle();

        // Save and verify controller + equipment list solar tag.
        final Finder saveButton = find.widgetWithText(
          FilledButton,
          l10n.equipmentSave,
        );
        await tester.scrollUntilVisible(
          saveButton,
          300,
          scrollable: editorScroll(),
        );
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(ctx.equipment.value.selected?.hasSolarFilter, isTrue);
        expect(find.text(l10n.equipmentSolarSafeTag), findsOneWidget);

        // Re-open editor and fill from a common preset: solar filter must be cleared.
        await tester.tap(find.text(l10n.equipmentEdit));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.equipmentPresetFill));
        await tester.pumpAndSettle();

        final Finder dobPreset = find.text(l10n.presetDobsonian200);
        await tester.scrollUntilVisible(
          dobPreset,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(dobPreset);
        await tester.pumpAndSettle();

        // Scroll to the solar filter checkbox and verify it was cleared.
        await tester.scrollUntilVisible(
          whiteLightTile,
          200,
          scrollable: editorScroll(),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(whiteLightTile).value, isFalse);

        // Let the preset-filled SnackBar dismiss, then save and confirm tag is gone.
        await tester.scrollUntilVisible(
          saveButton,
          300,
          scrollable: editorScroll(),
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(ctx.equipment.value.selected?.hasSolarFilter, isFalse);
        expect(find.text(l10n.equipmentSolarSafeTag), findsNothing);
      },
    );
  });

  group('SetupWizardPage', () {
    testWidgets('completes 3-step flow and saves preset + experience', (
      WidgetTester tester,
    ) async {
      bool completed = false;
      final ({EquipmentController equipment, SiteController sites}) ctx =
          await pumpApp(
            tester,
            initialSites: SiteBook(
              sites: <ObservingSite>[
                ObservingSite(
                  id: 's1',
                  name: 'Wuling',
                  latitudeDeg: 24.137,
                  longitudeDeg: 121.275,
                  elevationM: 3275,
                  timeZoneId: 'Asia/Taipei',
                ),
              ],
              selectedId: 's1',
            ),
            home: SetupWizardPage(onCompleted: () => completed = true),
          );

      // Step 1: Location.
      expect(find.text('01 / 03'), findsOneWidget);
      expect(find.text('Wuling'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 2: Equipment presets.
      expect(find.text('02 / 03'), findsOneWidget);
      final Finder dobPreset = find.text('200mm f/6 Dobsonian (8")');
      await tester.scrollUntilVisible(dobPreset, 200);
      await tester.tap(dobPreset);
      await tester.pumpAndSettle();

      // Test Back then Next preserves selection.
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('01 / 03'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 3: Experience level.
      expect(find.text('03 / 03'), findsOneWidget);
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      expect(completed, isTrue);
      expect(ctx.equipment.value.setupCompleted, isTrue);
      expect(ctx.equipment.value.experienceLevel, ExperienceLevel.advanced);
      expect(ctx.equipment.value.selected?.apertureMm, 200);
      expect(ctx.equipment.value.selected?.focalLengthMm, 1200);
    });

    testWidgets(
      'renders cleanly at 360dp mobile and 1440px desktop in red mode',
      (WidgetTester tester) async {
        for (final Size size in const <Size>[Size(360, 800), Size(1440, 900)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await pumpApp(
            tester,
            home: const SetupWizardPage(),
            appearance: Appearance.red,
            locale: const Locale('zh', 'TW'),
          );
          expect(find.text('設定精靈'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
