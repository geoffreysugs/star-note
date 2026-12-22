import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/content/target_notes.dart';
import 'package:star_note/core/content/tutorial.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/imaging/fov_simulator_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/starhop/star_hop_page.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/ui/content/target_notes_scope.dart';
import 'package:star_note/ui/theme/palette.dart';
import 'package:star_note/ui/timeline/timeline.dart';

class _FakeDataSource implements TonightDataSource {
  _FakeDataSource(this.candidates);

  final List<CatalogCandidate> candidates;

  @override
  Future<List<CatalogCandidate>> loadCandidates() async => candidates;

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

List<CatalogCandidate> _candidates() => <CatalogCandidate>[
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

void main() {
  final ObservingSite hehuanshan = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );
  final DateTime fixedNow = DateTime.utc(2026, 12, 14, 13);

  Future<
    ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
  >
  buildControllers({ExperienceLevel level = ExperienceLevel.beginner}) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[hehuanshan], selectedId: hehuanshan.id),
      ),
    );
    await sites.load();
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(EquipmentBook(experienceLevel: level)),
    );
    await equipment.load();
    final TonightController tonight = TonightController(
      dataSource: _FakeDataSource(_candidates()),
      clock: () => fixedNow,
      useIsolate: false,
    );
    return (sites: sites, equipment: equipment, tonight: tonight);
  }

  testWidgets(
    'tapping a target card opens TargetDetailPage and toggles beginner/advanced depth',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers();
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
          home: TonightPage(
            controller: c.tonight,
            now: fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Target card shows one-line catalogue summary before opening.
      expect(find.textContaining('Emission nebula'), findsOneWidget);

      // Tap M42 row -> opens TargetDetailPage and selects target.
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('tonight-target-NGC1976')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-target-NGC1976')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TargetDetailPage), findsOneWidget);
      expect(c.tonight.value.selectedTargetId, 'NGC1976');
      expect(find.text('Orion Nebula'), findsWidgets);
      expect(find.text('獵戶座大星雲'), findsOneWidget);
      expect(find.text('Observing note'), findsOneWidget);
      expect(find.text('Tonight’s visibility & altitude'), findsOneWidget);
      expect(find.byType(NightTimeline), findsOneWidget);
      expect(find.byType(AltitudeSparkline), findsOneWidget);
      expect(find.text('Nightly ephemeris'), findsOneWidget);

      // Beginner ledger shown initially (no RA / Dec row).
      expect(find.text('Observing details'), findsOneWidget);
      expect(find.text('RA / Dec'), findsNothing);

      // Toggle to Advanced mode on detail page -> shows RA/Dec & Surface brightness.
      await tester.tap(
        find.byKey(const ValueKey<String>('target-detail-mode-toggle')),
      );
      await tester.pumpAndSettle();

      expect(c.equipment.value.experienceLevel, ExperienceLevel.advanced);
      expect(find.text('Catalogue & sky data'), findsOneWidget);
      expect(find.text('RA / Dec'), findsOneWidget);
      expect(find.text('Surface brightness'), findsOneWidget);
    },
  );

  testWidgets(
    'TargetDetailPage renders cleanly at 360dp and 1440px in zh_TW and has zero non-red pixels in red-light mode',
    (WidgetTester tester) async {
      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers(level: ExperienceLevel.advanced);
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: _candidates(),
      );
      final PlannedTarget m42 = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'NGC1976',
      );

      final AppearanceController appearance = AppearanceController(
        Appearance.red,
      );
      addTearDown(appearance.dispose);

      final GlobalKey boundaryKey = GlobalKey();

      // 360dp narrow width.
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: StarNoteApp(
            localeController: LocaleController(const Locale('zh', 'TW')),
            appearanceController: appearance,
            siteController: c.sites,
            equipmentController: c.equipment,
            home: TargetDetailPage(
              target: m42,
              plan: plan,
              now: fixedNow,
              liveNow: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('獵戶座大星雲'), findsOneWidget);
      expect(find.text('Orion Nebula'), findsOneWidget);
      expect(find.text('觀測筆記'), findsOneWidget);
      expect(find.text('星表與天況數據'), findsOneWidget);
      expect(find.text('逐時高度與評分'), findsOneWidget);
      expect(find.text('大氣質量'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Pixel-level red-light verification: every pixel must have G == 0 and B == 0.
      await tester.runAsync(() async {
        final RenderRepaintBoundary boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final ui.Image image = await boundary.toImage();
        final ByteData? bytes = await image.toByteData();
        image.dispose();
        expect(bytes, isNotNull);
        final Uint8List rgba = bytes!.buffer.asUint8List();
        int nonRedPixels = 0;
        for (int i = 0; i < rgba.length; i += 4) {
          if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
            nonRedPixels++;
          }
        }
        expect(nonRedPixels, 0);
      });

      // 1440px Windows desktop width.
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TargetDetailPage shows Not tonight when a target sets after dusk without culminating at night',
    (WidgetTester tester) async {
      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers(level: ExperienceLevel.advanced);
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      // Mid-April in Taipei/Hehuanshan: M42 is already high in the west at
      // sunset and sets in the early evening without culminating at night.
      final TonightPlan springPlan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 4, 15),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: _candidates(),
      );
      final PlannedTarget m42 = springPlan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'NGC1976',
      );

      tester.view.physicalSize = const Size(360, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: c.sites,
          equipmentController: c.equipment,
          home: TargetDetailPage(
            target: m42,
            plan: springPlan,
            now: DateTime.utc(2026, 4, 15, 11),
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not tonight'), findsOneWidget);
      expect(find.text('Highest after dark'), findsOneWidget);
      expect(find.text('Airmass'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TargetDetailPage shows curated M42 note switching with depth, and falls back smoothly for targets without curated notes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers();
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: _candidates(),
      );
      final PlannedTarget m42 = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'NGC1976',
      );
      final PlannedTarget jupiter = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.category == TargetCategory.planet,
      );

      final TargetNotesController notesCtrl = TargetNotesController(
        reader: (String path) =>
            Future<String>.value(File(path).readAsStringSync()),
      );
      await notesCtrl.load();
      addTearDown(notesCtrl.dispose);

      final TargetNote m42Note = notesCtrl.value!.byMessier(42)!;
      final TargetNoteCopy begEn = m42Note.copyFor(
        lang: ContentLang.en,
        depth: TargetNoteDepth.beginner,
      );
      final TargetNoteCopy advEn = m42Note.copyFor(
        lang: ContentLang.en,
        depth: TargetNoteDepth.advanced,
      );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: c.sites,
          equipmentController: c.equipment,
          targetNotesController: notesCtrl,
          home: TargetDetailPage(
            target: m42,
            plan: plan,
            now: fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Beginner curated note is shown (not the generic fallback).
      expect(
        find.byKey(const ValueKey<String>('target-detail-curated-summary')),
        findsOneWidget,
      );
      expect(find.text(begEn.summary), findsOneWidget);
      expect(find.text(begEn.observing), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('target-detail-fallback-expectation'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('target-detail-condition-hint')),
        findsNothing,
      );

      // Toggle to Advanced mode -> curated note updates to advanced depth.
      await tester.tap(
        find.byKey(const ValueKey<String>('target-detail-mode-toggle')),
      );
      await tester.pumpAndSettle();

      expect(find.text(advEn.summary), findsOneWidget);
      expect(find.text(advEn.observing), findsOneWidget);
      expect(find.text(begEn.summary), findsNothing);

      // Without a curated note, Jupiter falls back cleanly.
      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: c.sites,
          equipmentController: c.equipment,
          targetNotesController: notesCtrl,
          home: TargetDetailPage(
            target: jupiter,
            plan: plan,
            targetNotes: TargetNotesLibrary.parse(
              '{"formatVersion":1,"updated":"2026-12-22","notes":[]}',
            ),
            now: fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('target-detail-curated-summary')),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>('target-detail-fallback-expectation'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TargetDetailPage falls back gracefully when target notes fail to load',
    (WidgetTester tester) async {
      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers();
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: _candidates(),
      );
      final PlannedTarget m42 = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'NGC1976',
      );

      final TargetNotesController failingNotes = TargetNotesController(
        reader: (String _) async => throw StateError('asset missing'),
      );
      await failingNotes.load();
      addTearDown(failingNotes.dispose);

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: c.sites,
          equipmentController: c.equipment,
          targetNotesController: failingNotes,
          home: TargetDetailPage(
            target: m42,
            plan: plan,
            now: fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(failingNotes.value, isNull);
      expect(
        find.byKey(
          const ValueKey<String>('target-detail-fallback-expectation'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TargetDetailPage keeps below-limit condition hint alongside curated note for faint DSOs',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers();
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      // M106 (mag 8.4 galaxy) under naked eye + Bortle 8 city sky -> below limit.
      const CatalogCandidate m106Candidate = CatalogCandidate(
        id: 'NGC4258',
        designation: 'M106',
        secondaryDesignation: 'NGC 4258',
        englishName: 'M106',
        category: TargetCategory.galaxy,
        dsoType: 'G',
        constellation: 'CVn',
        raHours: 12.316,
        decDeg: 47.304,
        photometry: TargetPhotometry(
          magnitude: 8.4,
          majorArcmin: 18.6,
          minorArcmin: 7.2,
        ),
        messierNumber: 106,
      );

      final TonightPlan cityPlan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 4, 15),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(8),
        candidates: const <CatalogCandidate>[m106Candidate],
      );
      final PlannedTarget m106 = cityPlan.targets.first;
      expect(m106.isVisible, isFalse);

      final TargetNotesController notesCtrl = TargetNotesController(
        reader: (String path) =>
            Future<String>.value(File(path).readAsStringSync()),
      );
      await notesCtrl.load();
      addTearDown(notesCtrl.dispose);

      final TargetNote m106Note = notesCtrl.value!.byMessier(106)!;
      final TargetNoteCopy begEn = m106Note.copyFor(
        lang: ContentLang.en,
        depth: TargetNoteDepth.beginner,
      );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: c.sites,
          equipmentController: c.equipment,
          targetNotesController: notesCtrl,
          home: TargetDetailPage(
            target: m106,
            plan: cityPlan,
            now: DateTime.utc(2026, 4, 15, 14),
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Curated note and tonight's below-limit warning both appear together.
      expect(
        find.byKey(const ValueKey<String>('target-detail-curated-summary')),
        findsOneWidget,
      );
      expect(find.text(begEn.summary), findsOneWidget);
      expect(find.text(begEn.observing), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('target-detail-condition-hint')),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Likely unresolved with the current instrument and sky',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TargetDetailPage shows near-Sun safety banner with guide link and passes red-light pixel check',
    (WidgetTester tester) async {
      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers();
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      const CatalogCandidate nearSunComet = CatalogCandidate(
        id: 'comet:C/2026 TEST',
        designation: 'C/2026 TEST',
        englishName: 'Test Sun-Grazer',
        category: TargetCategory.minorBody,
        dsoType: 'Comet',
        raHours: 5.588,
        decDeg: -5.391,
        photometry: TargetPhotometry(
          magnitude: 5.2,
          majorArcmin: 5.0,
          minorArcmin: 5.0,
        ),
        solarElongationDeg: 14.2,
      );

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: const <CatalogCandidate>[nearSunComet],
      );
      final PlannedTarget target = plan.targets.first;
      expect(target.candidate.needsSunSafetyWarning, isTrue);

      final AppearanceController appearance = AppearanceController(
        Appearance.red,
      );
      addTearDown(appearance.dispose);

      final GlobalKey boundaryKey = GlobalKey();
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 780),
            textScaler: TextScaler.linear(1.45),
          ),
          child: RepaintBoundary(
            key: boundaryKey,
            child: StarNoteApp(
              localeController: LocaleController(const Locale('zh', 'TW')),
              appearanceController: appearance,
              siteController: c.sites,
              equipmentController: c.equipment,
              home: TargetDetailPage(
                target: target,
                plan: plan,
                now: fixedNow,
                liveNow: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('target-detail-near-sun-warning')),
        findsOneWidget,
      );
      expect(find.textContaining('14°'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('target-detail-solar-safety-link')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.runAsync(() async {
        final RenderRepaintBoundary boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final ui.Image image = await boundary.toImage();
        final ByteData? bytes = await image.toByteData();
        image.dispose();
        expect(bytes, isNotNull);
        final Uint8List rgba = bytes!.buffer.asUint8List();
        int nonRedPixels = 0;
        for (int i = 0; i < rgba.length; i += 4) {
          if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
            nonRedPixels++;
          }
        }
        expect(nonRedPixels, 0);
      });
    },
  );

  testWidgets(
    'opening FOV simulator from TargetDetailPage forwards catalog position angle',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers(level: ExperienceLevel.advanced);
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      const CatalogCandidate m31 = CatalogCandidate(
        id: 'NGC0224',
        designation: 'M31',
        secondaryDesignation: 'NGC 224',
        englishName: 'Andromeda Galaxy',
        chineseName: '仙女座星系',
        category: TargetCategory.galaxy,
        dsoType: 'G',
        constellation: 'And',
        raHours: 0.7123,
        decDeg: 41.2687,
        photometry: TargetPhotometry(
          magnitude: 3.44,
          majorArcmin: 178,
          minorArcmin: 63,
          positionAngleDeg: 35.0,
        ),
        messierNumber: 31,
      );

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: const <CatalogCandidate>[m31],
      );
      final PlannedTarget target = plan.targets.first;

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: c.sites,
          equipmentController: c.equipment,
          home: TargetDetailPage(
            target: target,
            plan: plan,
            now: fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder fovButton = find.byKey(
        const ValueKey<String>('target-detail-fov-button'),
      );
      await tester.ensureVisible(fovButton);
      await tester.pumpAndSettle();
      await tester.tap(fovButton);
      await tester.pumpAndSettle();

      final FovSimulatorPage fovPage = tester.widget<FovSimulatorPage>(
        find.byType(FovSimulatorPage),
      );
      expect(fovPage.targetShape, isNotNull);
      expect(fovPage.targetShape!.positionAngleDeg, 35.0);
    },
  );

  testWidgets(
    'opening star-hop from TargetDetailPage forwards site and referenceTime',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers();
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      final TonightPlan plan = TonightPlanner.build(
        site: hehuanshan,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: const Instrument.nakedEye(),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: _candidates(),
      );
      final PlannedTarget target = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.designation == 'M42',
      );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: c.sites,
          equipmentController: c.equipment,
          home: TargetDetailPage(
            target: target,
            plan: plan,
            now: fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder hopButton = find.byKey(
        const ValueKey<String>('target-detail-star-hop-button'),
      );
      await tester.ensureVisible(hopButton);
      await tester.pumpAndSettle();
      await tester.tap(hopButton);
      await tester.pumpAndSettle();

      final StarHopPage hopPage = tester.widget<StarHopPage>(
        find.byType(StarHopPage),
      );
      expect(hopPage.site?.id, plan.site.id);
      expect(hopPage.referenceTime, target.bestTime);
    },
  );
}
