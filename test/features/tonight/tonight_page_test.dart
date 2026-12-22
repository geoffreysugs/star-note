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
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/score_weights.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/observing_prefs_controller.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tonight/tonight_summary_card.dart';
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

List<CatalogCandidate> _sampleCandidates() => <CatalogCandidate>[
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
  const CatalogCandidate(
    id: 'NGC0224',
    designation: 'M31',
    secondaryDesignation: 'NGC 224',
    englishName: 'Andromeda Galaxy',
    chineseName: '仙女座星系',
    category: TargetCategory.galaxy,
    dsoType: 'G',
    constellation: 'And',
    raHours: 0.712,
    decDeg: 41.269,
    photometry: TargetPhotometry(
      magnitude: 3.4,
      majorArcmin: 178,
      minorArcmin: 63,
    ),
    messierNumber: 31,
  ),
  const CatalogCandidate(
    id: 'NGC1432',
    designation: 'M45',
    englishName: 'Pleiades',
    chineseName: '昴宿星團',
    category: TargetCategory.cluster,
    dsoType: 'OCl',
    constellation: 'Tau',
    raHours: 3.79,
    decDeg: 24.117,
    photometry: TargetPhotometry(
      magnitude: 1.6,
      majorArcmin: 110,
      minorArcmin: 110,
    ),
    messierNumber: 45,
  ),
  const CatalogCandidate(
    id: 'HYG32349',
    designation: 'α CMa',
    englishName: 'Sirius',
    chineseName: '天狼星',
    category: TargetCategory.star,
    constellation: 'CMa',
    raHours: 6.7525,
    decDeg: -16.7161,
    photometry: TargetPhotometry(magnitude: -1.46),
  ),
  // A very faint galaxy that stays below visibility threshold for naked eye.
  const CatalogCandidate(
    id: 'FAINT001',
    designation: 'NGC 9999',
    englishName: 'Faint Test Galaxy',
    chineseName: '暗弱測試星系',
    category: TargetCategory.galaxy,
    dsoType: 'G',
    constellation: 'Ori',
    raHours: 5.5,
    decDeg: 0.0,
    photometry: TargetPhotometry(
      magnitude: 13.8,
      majorArcmin: 2.0,
      minorArcmin: 1.5,
    ),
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
  buildControllers({
    ObservingSite? site,
    ExperienceLevel level = ExperienceLevel.beginner,
    EquipmentProfile? profile,
    List<CatalogCandidate>? candidates,
  }) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        site == null
            ? SiteBook()
            : SiteBook(sites: <ObservingSite>[site], selectedId: site.id),
      ),
    );
    await sites.load();
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(
        EquipmentBook(
          profiles: profile == null
              ? const <EquipmentProfile>[]
              : <EquipmentProfile>[profile],
          selectedId: profile?.id,
          experienceLevel: level,
        ),
      ),
    );
    await equipment.load();
    final TonightController tonight = TonightController(
      dataSource: _FakeDataSource(candidates ?? _sampleCandidates()),
      clock: () => fixedNow,
      useIsolate: false,
    );
    return (sites: sites, equipment: equipment, tonight: tonight);
  }

  testWidgets('shows setup prompt when no site is configured', (
    WidgetTester tester,
  ) async {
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
        home: TonightPage(controller: c.tonight, now: fixedNow, liveNow: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Star Note'), findsOneWidget);
    expect(find.text('Set your observing site to begin'), findsOneWidget);
    expect(find.byType(TonightSummaryCard), findsNothing);
  });

  testWidgets(
    'renders summary card, filters by category and visibility, sorts, and toggles beginner/advanced mode',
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
      c = await buildControllers(site: hehuanshan);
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

      // Summary card and embedded NightTimeline are shown.
      expect(find.byType(TonightSummaryCard), findsOneWidget);
      expect(find.byType(NightTimeline), findsOneWidget);
      expect(find.text('Tonight’s sky'), findsOneWidget);
      expect(find.text('Bortle 3'), findsOneWidget);
      expect(find.text('2026-12-14'), findsOneWidget);

      // Visible targets appear; faint galaxy is hidden by default.
      final Finder listScroll = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('tonight-target-NGC1976')),
        200,
        scrollable: listScroll,
      );
      expect(
        find.byKey(const ValueKey<String>('tonight-target-NGC1976')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tonight-target-FAINT001')),
        findsNothing,
      );

      // Beginner mode shows plain-language guidance, not technical RA / Dec.
      expect(find.text('Beginner'), findsOneWidget);
      expect(find.textContaining('RA / Dec'), findsNothing);

      // Toggle to Advanced mode -> persists on EquipmentController & shows technical metrics.
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-mode-toggle')),
      );
      await tester.pumpAndSettle();
      expect(c.equipment.value.experienceLevel, ExperienceLevel.advanced);
      expect(find.text('Advanced'), findsOneWidget);
      expect(find.textContaining('RA / Dec'), findsWidgets);

      // Category filter: Nebulae shows M42 and hides Sirius.
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-cat-nebula')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tonight-target-NGC1976')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tonight-target-HYG32349')),
        findsNothing,
      );

      // Category filter: Galaxies + toggle "Visible only" off reveals FAINT001.
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-cat-galaxy')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-visible-toggle')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tonight-target-FAINT001')),
        findsOneWidget,
      );

      // Switch back to All and sort by Brightest.
      await tester.tap(find.byKey(const ValueKey<String>('tonight-cat-all')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-sort-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brightest'));
      await tester.pumpAndSettle();
      expect(c.tonight.value.sort, TonightSort.magnitude);

      // Date navigation advances to 2026-12-15.
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-next-night')),
      );
      await tester.pumpAndSettle();
      expect(find.text('2026-12-15'), findsOneWidget);
    },
  );

  testWidgets(
    'renders cleanly at 360dp narrow width and 1440px wide width in zh_TW and red light',
    (WidgetTester tester) async {
      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers(site: hehuanshan);
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

      final AppearanceController appearance = AppearanceController(
        Appearance.red,
      );
      addTearDown(appearance.dispose);

      // 360dp narrow mobile width.
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('zh', 'TW')),
          appearanceController: appearance,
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

      expect(find.text('Star Note'), findsOneWidget);
      expect(find.text('今晚天況總結'), findsOneWidget);
      expect(find.text('獵戶座大星雲'), findsWidgets);
      expect(tester.takeException(), isNull);

      // 1440px Windows desktop width.
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TonightPage shows near-Sun warning on pinned minor body, separates minorBody filter, and passes red-light pixel check',
    (WidgetTester tester) async {
      final List<CatalogCandidate> candidates = <CatalogCandidate>[
        ..._sampleCandidates(),
        const CatalogCandidate(
          id: 'comet:C/2026 NEAR',
          designation: 'C/2026 NEAR',
          englishName: 'Test Comet',
          category: TargetCategory.minorBody,
          dsoType: 'Comet',
          raHours: 5.588,
          decDeg: -5.391,
          photometry: TargetPhotometry(
            magnitude: 4.5,
            majorArcmin: 5.0,
            minorArcmin: 5.0,
          ),
          solarElongationDeg: 15.0,
        ),
      ];

      final ({
        SiteController sites,
        EquipmentController equipment,
        TonightController tonight,
      })
      c = await buildControllers(site: hehuanshan, candidates: candidates);
      addTearDown(() {
        c.sites.dispose();
        c.equipment.dispose();
        c.tonight.dispose();
      });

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
              home: TonightPage(
                controller: c.tonight,
                now: fixedNow,
                liveNow: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to minorBody filter so the pinned comet row is directly visible.
      final Finder listScroll = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('tonight-cat-minorBody')),
        200,
        scrollable: listScroll,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-cat-minorBody')),
      );
      await tester.pumpAndSettle();

      final Finder warningFinder = find.byKey(
        const ValueKey<String>('tonight-near-sun-comet:C/2026 NEAR'),
      );
      await tester.scrollUntilVisible(
        warningFinder,
        200,
        scrollable: listScroll,
      );
      expect(warningFinder, findsOneWidget);
      final Text warningWidget = tester.widget<Text>(warningFinder);
      expect(warningWidget.data, '靠近太陽：只在太陽位於地平線下時對準，清晨要在日出前停止，不可掃到太陽');
      expect(warningWidget.data, contains('日出前'));
      expect(tester.takeException(), isNull);

      // Pixel-level red-light verification: zero green/blue pixels.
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

      // Switching to planets filter must exclude the comet.
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('tonight-cat-planet')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-cat-planet')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tonight-target-comet:C/2026 NEAR')),
        findsNothing,
      );
    },
  );

  testWidgets('hiding logged targets filters the list and is remembered', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
    c = await buildControllers(site: hehuanshan);
    final PreferenceStore store = MemoryPreferenceStore();
    final ObservingPrefsController prefs = ObservingPrefsController(
      store: store,
    );
    final JournalController journal = JournalController();
    await journal.load();
    final AppearanceController appearance = AppearanceController(
      Appearance.red,
    );
    addTearDown(() {
      c.sites.dispose();
      c.equipment.dispose();
      c.tonight.dispose();
      prefs.dispose();
      journal.dispose();
      appearance.dispose();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 780),
          textScaler: TextScaler.linear(1.45),
        ),
        child: StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          appearanceController: appearance,
          siteController: c.sites,
          equipmentController: c.equipment,
          journalController: journal,
          observingPrefsController: prefs,
          home: TonightPage(
            controller: c.tonight,
            now: fixedNow,
            liveNow: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Log M42 and Jupiter; the plan's own night context fills the entry.
    final TonightPlan plan = c.tonight.value.plan!;
    for (final String id in <String>['NGC1976', 'body:jupiter']) {
      await journal.quickLog(
        plan: plan,
        target: plan.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == id,
        ),
      );
    }
    await tester.pumpAndSettle();

    final Finder listScroll = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder toggle = find.byKey(
      const ValueKey<String>('tonight-hide-logged-toggle'),
    );
    Future<void> tapInList(Finder finder) async {
      await tester.scrollUntilVisible(finder, 120, scrollable: listScroll);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    expect(prefs.hideLogged, isFalse);
    await tapInList(toggle);
    expect(prefs.hideLogged, isTrue);
    expect(find.text('1 logged hidden'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final ObservingPrefsController reloaded = ObservingPrefsController(
      store: store,
    );
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(reloaded.hideLogged, isTrue);

    // The nebula filter now holds only the logged M42.
    c.tonight.setCategory(TargetCategory.nebula);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('tonight-target-NGC1976')),
      findsNothing,
    );
    await tapInList(find.byKey(const ValueKey<String>('tonight-show-logged')));
    expect(prefs.hideLogged, isFalse);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('tonight-target-NGC1976')),
      120,
      scrollable: listScroll,
    );

    // Planets are never hidden.
    await prefs.setHideLogged(true);
    c.tonight.setCategory(TargetCategory.planet);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('tonight-target-body:jupiter')),
      120,
      scrollable: listScroll,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('score weights apply in advanced mode only and can be reset', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final ({
      SiteController sites,
      EquipmentController equipment,
      TonightController tonight,
    })
    c = await buildControllers(site: hehuanshan);
    final ObservingPrefsController prefs = ObservingPrefsController();
    final AppearanceController appearance = AppearanceController(
      Appearance.red,
    );
    addTearDown(() {
      c.sites.dispose();
      c.equipment.dispose();
      c.tonight.dispose();
      prefs.dispose();
      appearance.dispose();
    });
    await prefs.setWeights(ScoreWeights(altitude: 0, skyBrightness: 0));

    final GlobalKey boundaryKey = GlobalKey();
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
            observingPrefsController: prefs,
            home: TonightPage(
              controller: c.tonight,
              now: fixedNow,
              liveNow: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    List<double> scores() => <double>[
      for (final PlannedTarget t in c.tonight.value.plan!.targets) t.bestScore,
    ];
    final Finder button = find.byKey(
      const ValueKey<String>('tonight-weights-button'),
    );
    final List<double> standard = scores();
    expect(button, findsNothing);

    await c.equipment.setExperienceLevel(ExperienceLevel.advanced);
    await tester.pumpAndSettle();
    expect(scores(), isNot(standard));

    final Finder listScroll = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(button, 120, scrollable: listScroll);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(find.text('評分權重：已調整'), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('目前分數套用了你調整的權重。'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage();
      final ByteData? bytes = await image.toByteData();
      image.dispose();
      final Uint8List rgba = bytes!.buffer.asUint8List();
      int nonRed = 0;
      for (int i = 0; i < rgba.length; i += 4) {
        if (rgba[i + 1] != 0 || rgba[i + 2] != 0) nonRed++;
      }
      expect(nonRed, 0);
    });

    final Finder galaxies = find.byKey(
      const ValueKey<String>('score-type-galaxy'),
    );
    await tester.scrollUntilVisible(
      galaxies,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(galaxies);
    await tester.pumpAndSettle();
    await tester.tap(galaxies);
    await tester.pumpAndSettle();
    expect(prefs.weights.preferredTypes, <String>{'galaxy'});
    expect(tester.takeException(), isNull);

    final Finder reset = find.byKey(
      const ValueKey<String>('score-weights-reset'),
    );
    await tester.scrollUntilVisible(
      reset,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(reset);
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(prefs.weights.isDefault, isTrue);
    expect(tester.takeException(), isNull);
    expect(scores(), standard);
  });
}
