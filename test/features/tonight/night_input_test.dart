import 'dart:async';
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
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/score_weights.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/site_editor_page.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/observing_prefs_controller.dart';
import 'package:star_note/features/tonight/score_weights_page.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/ui/theme/palette.dart';

class _Source implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async => <CatalogCandidate>[
    CatalogCandidate.fromBody(Body.jupiter),
    for (int i = 1; i <= 12; i++)
      CatalogCandidate(
        id: 'NGC$i',
        designation: 'NGC $i',
        category: TargetCategory.star,
        raHours: 3 + i * 0.1,
        decDeg: 20,
        photometry: const TargetPhotometry(magnitude: 2),
      ),
    const CatalogCandidate(
      id: 'NGC1976',
      designation: 'M42',
      secondaryDesignation: 'NGC1976',
      category: TargetCategory.nebula,
      messierNumber: 42,
      raHours: 5.59,
      decDeg: -5.4,
      photometry: TargetPhotometry(
        magnitude: 4,
        majorArcmin: 85,
        minorArcmin: 60,
      ),
    ),
    // Never rises from Taipei.
    const CatalogCandidate(
      id: 'NGC104',
      designation: 'C106',
      secondaryDesignation: 'NGC0104',
      category: TargetCategory.cluster,
      caldwellNumber: 106,
      raHours: 0.4,
      decDeg: -72,
      photometry: TargetPhotometry(magnitude: 4),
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

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  // 20:00 in Taipei.
  final DateTime now = DateTime.utc(2026, 12, 14, 12);
  final ObservingSite taipei = ObservingSite(
    id: 'tpe',
    name: 'Taipei',
    latitudeDeg: 25.03,
    longitudeDeg: 121.56,
    elevationM: 10,
    timeZoneId: 'Asia/Taipei',
    timeZoneManual: true,
  );

  Future<
    ({
      SiteController sites,
      TonightController tonight,
      ObservingPrefsController prefs,
      EquipmentController equipment,
    })
  >
  pump(
    WidgetTester tester, {
    Size size = const Size(1280, 1600),
    DisplaySettings settings = const DisplaySettings(),
    double? textScale,
    Key? boundary,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (textScale != null) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[taipei], selectedId: taipei.id),
      ),
    );
    await sites.load();
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(),
    );
    await equipment.load();
    final TonightController tonight = TonightController(
      dataSource: _Source(),
      clock: () => now,
      useIsolate: false,
    );
    final ObservingPrefsController prefs = ObservingPrefsController();
    addTearDown(() {
      sites.dispose();
      equipment.dispose();
      tonight.dispose();
      prefs.dispose();
    });
    Widget app = StarNoteApp(
      localeController: LocaleController(const Locale('en')),
      displayController: DisplayController(null, settings),
      siteController: sites,
      equipmentController: equipment,
      observingPrefsController: prefs,
      home: TonightPage(controller: tonight, now: now, liveNow: false),
    );
    if (boundary != null) app = RepaintBoundary(key: boundary, child: app);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    return (sites: sites, tonight: tonight, prefs: prefs, equipment: equipment);
  }

  Finder key(String k) => find.byKey(ValueKey<String>(k));

  Future<void> tap(WidgetTester tester, String k) async {
    await tester.ensureVisible(key(k));
    await tester.pumpAndSettle();
    await tester.tap(key(k));
    await tester.pumpAndSettle();
  }

  Future<void> ask(WidgetTester tester, String text) async {
    await tester.enterText(key('nlp-query-input'), text);
    await tester.pump();
    await tap(tester, 'nlp-query-submit');
  }

  testWidgets('a date can be picked', (WidgetTester tester) async {
    final c = await pump(tester);
    await tap(tester, 'tonight-pick-date');
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('20'),
      ),
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(c.tonight.value.eveningDate, const LocalDate(2026, 12, 20));
    expect(c.tonight.value.plan!.eveningDate, const LocalDate(2026, 12, 20));
  });

  testWidgets('observing hours are set, shown, explained and cleared', (
    WidgetTester tester,
  ) async {
    final c = await pump(tester);

    await tap(tester, 'tonight-range-button');
    await tester.enterText(key('range-start'), '23:00');
    await tester.enterText(key('range-end'), '22:00');
    await tap(tester, 'range-apply');
    expect(key('range-invalid'), findsOneWidget);

    await tester.enterText(key('range-start'), '13:00');
    await tester.enterText(key('range-end'), '15:00');
    await tap(tester, 'range-apply');
    expect(find.text('Observing hours 13:00–15:00'), findsOneWidget);
    expect(c.tonight.value.plan!.rangeStatus, RangeStatus.daylight);
    expect(key('tonight-range-status'), findsOneWidget);
    await ask(tester, 'M42 tonight');
    expect(find.byType(TargetDetailPage), findsNothing);
    expect(key('nlp-query-target-problem'), findsOneWidget);

    await tap(tester, 'tonight-range-clear');
    expect(c.tonight.value.timeRange, isNull);
    expect(key('tonight-range-status'), findsNothing);
  });

  testWidgets('the list length limit keeps the total in view', (
    WidgetTester tester,
  ) async {
    final c = await pump(tester);
    final int total = c.tonight.value.filteredTargets.length;
    expect(total, greaterThan(10));

    await tap(tester, 'tonight-sort-button');
    await tap(tester, 'tonight-limit-10');
    expect(find.text('10 of $total targets'), findsOneWidget);
    expect(c.prefs.listLimit, 10);
  });

  testWidgets('a named target opens its page', (WidgetTester tester) async {
    await pump(tester);
    await ask(tester, 'M42 tonight');
    expect(find.byType(TargetDetailPage), findsOneWidget);
    expect(
      tester
          .widget<TargetDetailPage>(find.byType(TargetDetailPage))
          .target
          .candidate
          .id,
      'NGC1976',
    );
  });

  testWidgets('a target that cannot be listed says why', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await ask(tester, 'C106 tonight');
    expect(find.byType(TargetDetailPage), findsNothing);
    expect(find.textContaining('below the horizon'), findsOneWidget);
    await ask(tester, 'NGC 7000 tonight');
    expect(find.textContaining('magnitude 12'), findsOneWidget);
  });

  testWidgets('a corrected sky brightness replaces the atlas value', (
    WidgetTester tester,
  ) async {
    final c = await pump(tester);
    expect(c.tonight.value.plan!.darkSky, SkyBrightness.fromBortle(3));
    await c.sites.put(
      c.sites.value.selected!.copyWith(
        skyOverride: SkyBrightness.fromBortle(8),
      ),
    );
    await tester.pumpAndSettle();
    expect(c.tonight.value.plan!.darkSky, SkyBrightness.fromBortle(8));
    expect(find.textContaining('set by you'), findsOneWidget);
  });

  testWidgets('the site editor saves and undoes a correction', (
    WidgetTester tester,
  ) async {
    final c = await pump(tester);
    Future<void> edit() async {
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => SiteEditorPage(site: c.sites.value.selected),
            ),
          );
      await tester.pumpAndSettle();
    }

    Future<void> save() async {
      final Finder button = find.widgetWithText(FilledButton, 'Save');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await edit();
    await tap(tester, 'sky-sqm');
    await tester.enterText(key('sky-sqm-field'), '40');
    await save();
    expect(find.byType(SiteEditorPage), findsOneWidget);
    await tester.enterText(key('sky-sqm-field'), '19.4');
    await save();
    expect(c.sites.value.selected!.skyOverride, SkyBrightness.fromSqm(19.4));

    await edit();
    await tap(tester, 'sky-auto');
    await save();
    expect(c.sites.value.selected!.skyOverride, isNull);
  });

  testWidgets('new controls fit a 360dp red-light screen with large text', (
    WidgetTester tester,
  ) async {
    final GlobalKey boundary = GlobalKey();
    final c = await pump(
      tester,
      size: const Size(360, 800),
      settings: const DisplaySettings(appearance: Appearance.red),
      textScale: 1.45,
      boundary: boundary,
    );

    Future<void> expectOnlyRed() async {
      final RenderRepaintBoundary render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ByteData? data = await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await render.toImage();
        try {
          return await image.toByteData();
        } finally {
          image.dispose();
        }
      });
      final Uint8List bytes = data!.buffer.asUint8List();
      int other = 0;
      for (int i = 0; i < bytes.length; i += 4) {
        if (bytes[i + 1] != 0 || bytes[i + 2] != 0) other++;
      }
      expect(other, 0);
    }

    await tap(tester, 'tonight-range-button');
    await expectOnlyRed();
    await tester.enterText(key('range-start'), '13:00');
    await tester.enterText(key('range-end'), '15:00');
    await tap(tester, 'range-apply');
    await expectOnlyRed();
    expect(c.tonight.value.timeRange, isNotNull);
    await tap(tester, 'tonight-pick-date');
    await expectOnlyRed();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('type preference fits a narrow screen and reaches the plan', (
    WidgetTester tester,
  ) async {
    final c = await pump(tester, size: const Size(360, 800), textScale: 1.45);
    Map<String, double> scores() => <String, double>{
      for (final PlannedTarget t in c.tonight.value.plan!.targets)
        t.candidate.id: t.bestScore,
    };
    final Map<String, double> before = scores();
    await c.equipment.setExperienceLevel(ExperienceLevel.advanced);
    await c.prefs.setWeights(
      ScoreWeights(preference: 2, preferredTypes: <String>{'nebula'}),
    );
    await tester.pumpAndSettle();
    final Map<String, double> after = scores();
    for (final String id in before.keys) {
      if (id == 'NGC1976' &&
          before[id]! >= TonightPlanner.visibleThreshold &&
          before[id]! < 100) {
        expect(after[id], greaterThan(before[id]!));
      } else {
        expect(after[id], before[id]);
      }
    }
    expect(TonightPlanner.visibleThreshold, ObservabilityModel.preferenceFloor);

    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(builder: (_) => const ScoreWeightsPage()),
          ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      key('score-type-variableStar'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(tester, 'score-type-variableStar');
    expect(c.prefs.weights.preferredTypes, <String>{'nebula', 'variableStar'});
    expect(tester.takeException(), isNull);
  });
}
