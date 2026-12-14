import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/locations_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/solar/solar_page.dart';
import 'package:star_note/features/spectrum/spectrum_controller.dart';
import 'package:star_note/features/spectrum/spectrum_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tutorials/tutorials_page.dart';
import 'package:star_note/ui/theme/palette.dart';

class _ShellTonightDataSource implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async => <CatalogCandidate>[
    CatalogCandidate.fromBody(Body.jupiter),
    const CatalogCandidate(
      id: 'NGC1976',
      designation: 'M42',
      secondaryDesignation: 'NGC 1976',
      englishName: 'Orion Nebula',
      chineseName: '獵戶座大星雲',
      category: TargetCategory.nebula,
      dsoType: 'HII',
      constellation: 'Ori',
      raHours: 5.588,
      decDeg: -5.391,
      photometry: TargetPhotometry(
        magnitude: 4.0,
        majorArcmin: 85,
        minorArcmin: 60,
      ),
      messierNumber: 42,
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

Future<String> _diskReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

final ObservingSite _site = ObservingSite(
  id: 'hehuan',
  name: '合歡山昆陽',
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
  timeZoneId: 'Asia/Taipei',
);

final DateTime _fixedNow = DateTime.utc(2026, 12, 14, 13, 30);

Future<
  ({
    SiteController sites,
    EquipmentController equipment,
    TonightController tonight,
    SolarController solar,
    SpectrumController spectrum,
    DisplayController display,
    LocaleController locale,
  })
>
_buildFixture({
  Locale locale = const Locale('zh', 'TW'),
  Appearance appearance = Appearance.night,
  TextSizeMode textSize = TextSizeMode.standard,
}) async {
  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_site], selectedId: _site.id),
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
    dataSource: _ShellTonightDataSource(),
    clock: () => _fixedNow,
    useIsolate: false,
  );
  final SolarController solar = SolarController(
    safetyStore: MemorySolarSafetyStore(),
    activityService: SolarActivityService(
      get: (Uri _, Map<String, String> _) async => (status: 200, body: '[]'),
    ),
    imageryService: SolarImageryService(
      getBytes: (Uri _, Map<String, String> _) async =>
          (status: 503, bytes: Uint8List(0)),
    ),
    clock: () => _fixedNow,
  );
  final SpectrumController spectrum = SpectrumController(
    clock: () => _fixedNow,
    useIsolate: false,
  );
  final DisplayController display = DisplayController(
    null,
    DisplaySettings(appearance: appearance, textSize: textSize),
  );
  final LocaleController localeCtrl = LocaleController(locale);

  return (
    sites: sites,
    equipment: equipment,
    tonight: tonight,
    solar: solar,
    spectrum: spectrum,
    display: display,
    locale: localeCtrl,
  );
}

Future<void> _assertPureRed(WidgetTester tester, GlobalKey key) async {
  final RenderRepaintBoundary boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ByteData? rgba = await tester.runAsync<ByteData?>(() async {
    final ui.Image image = await boundary.toImage();
    try {
      return await image.toByteData();
    } finally {
      image.dispose();
    }
  });
  expect(rgba, isNotNull);
  final Uint8List bytes = rgba!.buffer.asUint8List();
  int redCount = 0;
  for (int i = 0; i < bytes.length; i += 4) {
    expect(
      bytes[i + 1],
      0,
      reason: 'pixel ${i ~/ 4} has green=${bytes[i + 1]}',
    );
    expect(bytes[i + 2], 0, reason: 'pixel ${i ~/ 4} has blue=${bytes[i + 2]}');
    if (bytes[i] > 0) {
      redCount++;
    }
  }
  expect(redCount, greaterThan(0));
}

void main() {
  testWidgets(
    'desktop 1440px uses left observatory rail and lazy-mounts tabs',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final f = await _buildFixture();
      addTearDown(() {
        f.sites.dispose();
        f.equipment.dispose();
        f.tonight.dispose();
        f.solar.dispose();
        f.spectrum.dispose();
        f.display.dispose();
        f.locale.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: f.locale,
          displayController: f.display,
          siteController: f.sites,
          equipmentController: f.equipment,
          tonightController: f.tonight,
          solarController: f.solar,
          spectrumController: f.spectrum,
          home: AppShell(
            tonightController: f.tonight,
            contentReader: _diskReader,
            now: _fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Rail visible, bottom bar absent.
      expect(find.byKey(const ValueKey<String>('shell-rail')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('shell-bottom-bar')),
        findsNothing,
      );

      // Lazy mount: only TonightPage is mounted initially.
      expect(find.byType(TonightPage), findsOneWidget);
      expect(find.byType(SolarPage), findsNothing);
      expect(find.byType(SpectrumPage), findsNothing);
      expect(find.byType(TutorialsPage), findsNothing);

      // Switch through Solar -> Spectrum -> Tutorials -> Night.
      await tester.tap(find.byKey(const ValueKey<String>('shell-nav-solar')));
      await tester.pumpAndSettle();
      expect(find.byType(SolarPage), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('shell-nav-spectrum')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SpectrumPage), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('shell-nav-tutorials')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TutorialsPage), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('shell-nav-tonight')));
      await tester.pumpAndSettle();
      expect(find.byType(TonightPage), findsOneWidget);

      // Utility rail link pushes LocationsPage.
      await tester.tap(
        find.byKey(const ValueKey<String>('shell-rail-locations')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LocationsPage), findsOneWidget);
    },
  );

  for (final ({String label, Locale locale, TextSizeMode textSize}) cfg
      in <({String label, Locale locale, TextSizeMode textSize})>[
        (
          label: '360dp-zh-100%',
          locale: const Locale('zh', 'TW'),
          textSize: TextSizeMode.standard,
        ),
        (
          label: '360dp-en-145%',
          locale: const Locale('en'),
          textSize: TextSizeMode.extraLarge,
        ),
      ]) {
    testWidgets(
      'phone ${cfg.label} uses bottom ledger bar with zero overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final f = await _buildFixture(
          locale: cfg.locale,
          textSize: cfg.textSize,
        );
        addTearDown(() {
          f.sites.dispose();
          f.equipment.dispose();
          f.tonight.dispose();
          f.solar.dispose();
          f.spectrum.dispose();
          f.display.dispose();
          f.locale.dispose();
        });

        await tester.pumpWidget(
          StarNoteApp(
            localeController: f.locale,
            displayController: f.display,
            siteController: f.sites,
            equipmentController: f.equipment,
            tonightController: f.tonight,
            solarController: f.solar,
            spectrumController: f.spectrum,
            home: AppShell(
              tonightController: f.tonight,
              contentReader: _diskReader,
              now: _fixedNow,
              liveNow: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('shell-bottom-bar')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('shell-rail')), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('shell-utility-menu')),
          findsOneWidget,
        );

        for (final AppSection section in <AppSection>[
          AppSection.solar,
          AppSection.spectrum,
          AppSection.tutorials,
          AppSection.tonight,
        ]) {
          await tester.tap(
            find.byKey(ValueKey<String>('shell-nav-${section.name}')),
          );
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('red-light mode emits zero green/blue pixels on rail and bar', (
    WidgetTester tester,
  ) async {
    for (final Size size in const <Size>[Size(1200, 800), Size(360, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final f = await _buildFixture(appearance: Appearance.red);
      addTearDown(() {
        f.sites.dispose();
        f.equipment.dispose();
        f.tonight.dispose();
        f.solar.dispose();
        f.spectrum.dispose();
        f.display.dispose();
        f.locale.dispose();
      });

      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: StarNoteApp(
            localeController: f.locale,
            displayController: f.display,
            siteController: f.sites,
            equipmentController: f.equipment,
            tonightController: f.tonight,
            solarController: f.solar,
            spectrumController: f.spectrum,
            home: AppShell(
              tonightController: f.tonight,
              contentReader: _diskReader,
              now: _fixedNow,
              liveNow: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _assertPureRed(tester, key);

      // Also verify Tutorials tab (with red-light toggle + custom glyphs).
      await tester.tap(
        find.byKey(const ValueKey<String>('shell-nav-tutorials')),
      );
      await tester.pumpAndSettle();
      await _assertPureRed(tester, key);
    }
  });

  testWidgets(
    'system back on non-tonight tab returns to tonight without popping app',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final f = await _buildFixture();
      addTearDown(() {
        f.sites.dispose();
        f.equipment.dispose();
        f.tonight.dispose();
        f.solar.dispose();
        f.spectrum.dispose();
        f.display.dispose();
        f.locale.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: f.locale,
          displayController: f.display,
          siteController: f.sites,
          equipmentController: f.equipment,
          tonightController: f.tonight,
          solarController: f.solar,
          spectrumController: f.spectrum,
          home: AppShell(
            tonightController: f.tonight,
            contentReader: _diskReader,
            now: _fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      bool isTabSelected(AppSection section) {
        final Finder semantics = find.ancestor(
          of: find.byKey(ValueKey<String>('shell-nav-${section.name}')),
          matching: find.byType(Semantics),
        );
        return tester.widget<Semantics>(semantics.first).properties.selected ==
            true;
      }

      // Initially on Tonight: PopScope allows popping the root route.
      expect(isTabSelected(AppSection.tonight), isTrue);
      expect(
        tester.widget<PopScope<void>>(find.byType(PopScope<void>)).canPop,
        isTrue,
      );

      // Switch to Solar -> PopScope intercepts back and returns to Tonight.
      await tester.tap(find.byKey(const ValueKey<String>('shell-nav-solar')));
      await tester.pumpAndSettle();
      expect(isTabSelected(AppSection.solar), isTrue);
      expect(find.byType(SolarPage), findsOneWidget);
      expect(find.byType(TonightPage), findsNothing);
      expect(
        tester.widget<PopScope<void>>(find.byType(PopScope<void>)).canPop,
        isFalse,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
      expect(isTabSelected(AppSection.tonight), isTrue);
      expect(isTabSelected(AppSection.solar), isFalse);
      expect(find.byType(TonightPage), findsOneWidget);
      expect(find.byType(SolarPage), findsNothing);
      expect(
        tester.widget<PopScope<void>>(find.byType(PopScope<void>)).canPop,
        isTrue,
      );

      // Pushed utility route on top of a non-tonight tab still pops normally
      // before the next back returns to Tonight.
      await tester.tap(
        find.byKey(const ValueKey<String>('shell-nav-tutorials')),
      );
      await tester.pumpAndSettle();
      expect(isTabSelected(AppSection.tutorials), isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('shell-utility-menu')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('地點'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationsPage), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LocationsPage), findsNothing);
      expect(isTabSelected(AppSection.tutorials), isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppShell), findsOneWidget);
      expect(isTabSelected(AppSection.tonight), isTrue);
      expect(find.byType(TonightPage), findsOneWidget);
    },
  );
}
