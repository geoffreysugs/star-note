import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/content/target_notes.dart';
import 'package:star_note/core/content/tutorial.dart';
import 'package:star_note/core/data/sky_glow_atlas.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart' show LocalDate;
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/spectrum/spectral_catalog.dart';
import 'package:star_note/core/spectrum/spectral_lines.dart';
import 'package:star_note/core/spectrum/spectrum_plan.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/equipment/equipment_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/spectrum/reference_spectrum_chart.dart';
import 'package:star_note/features/spectrum/spectrum_controller.dart';
import 'package:star_note/features/spectrum/spectrum_detail_page.dart';
import 'package:star_note/features/spectrum/spectrum_page.dart';
import 'package:star_note/ui/content/target_notes_scope.dart';
import 'package:star_note/ui/theme/palette.dart';

final ObservingSite _taipeiSite = ObservingSite(
  id: 'taipei',
  name: '台北陽明山',
  latitudeDeg: 25.166,
  longitudeDeg: 121.565,
  elevationM: 750,
  timeZoneId: 'Asia/Taipei',
);

final ObservingSite _tromsoSite = ObservingSite(
  id: 'tromso',
  name: 'Tromsø',
  latitudeDeg: 69.649,
  longitudeDeg: 18.955,
  elevationM: 50,
  timeZoneId: 'Europe/Berlin',
);

/// Deterministic in-memory catalog covering all 7 MK classes plus bright A0V
/// calibration standards visible on a winter evening (2026-12-14) from Taipei.
SpectrumCatalogData _sampleCatalog() {
  SpectralTargetSpec star({
    required String id,
    required String designation,
    required String englishName,
    required String chineseName,
    required String con,
    required SpectralClass cls,
    required String sp,
    required double raHours,
    required double decDeg,
    required double mag,
  }) => SpectralTargetSpec(
    id: id,
    designation: designation,
    englishName: englishName,
    chineseName: chineseName,
    constellation: con,
    category: SpectralTargetCategory.obafgkmTour,
    spectralClass: cls,
    spectralType: sp,
    raHours: raHours,
    decDeg: decDeg,
    magnitude: mag,
    keyLines: SpectralLines.forClass(cls),
  );

  final SpectralTargetSpec mintaka = star(
    id: 'HYG25870',
    designation: 'δ Ori',
    englishName: 'Mintaka',
    chineseName: '參宿三',
    con: 'Ori',
    cls: SpectralClass.o,
    sp: 'O9.5II',
    raHours: 5.533,
    decDeg: -0.299,
    mag: 2.25,
  );
  final SpectralTargetSpec rigel = star(
    id: 'HYG24380',
    designation: 'β Ori',
    englishName: 'Rigel',
    chineseName: '參宿七',
    con: 'Ori',
    cls: SpectralClass.b,
    sp: 'B8Ia',
    raHours: 5.242,
    decDeg: -8.202,
    mag: 0.18,
  );
  final SpectralTargetSpec sirius = star(
    id: 'HYG32263',
    designation: 'α CMa',
    englishName: 'Sirius',
    chineseName: '天狼星',
    con: 'CMa',
    cls: SpectralClass.a,
    sp: 'A1V',
    raHours: 6.752,
    decDeg: -16.716,
    mag: -1.44,
  );
  final SpectralTargetSpec procyon = star(
    id: 'HYG37173',
    designation: 'α CMi',
    englishName: 'Procyon',
    chineseName: '南河三',
    con: 'CMi',
    cls: SpectralClass.f,
    sp: 'F5IV-V',
    raHours: 7.655,
    decDeg: 5.225,
    mag: 0.40,
  );
  final SpectralTargetSpec capella = star(
    id: 'HYG24542',
    designation: 'α Aur',
    englishName: 'Capella',
    chineseName: '五車二',
    con: 'Aur',
    cls: SpectralClass.g,
    sp: 'G8III',
    raHours: 5.278,
    decDeg: 45.998,
    mag: 0.08,
  );
  final SpectralTargetSpec aldebaran = star(
    id: 'HYG21368',
    designation: 'α Tau',
    englishName: 'Aldebaran',
    chineseName: '畢宿五',
    con: 'Tau',
    cls: SpectralClass.k,
    sp: 'K5III',
    raHours: 4.599,
    decDeg: 16.509,
    mag: 0.87,
  );
  final SpectralTargetSpec betelgeuse = star(
    id: 'HYG27919',
    designation: 'α Ori',
    englishName: 'Betelgeuse',
    chineseName: '參宿四',
    con: 'Ori',
    cls: SpectralClass.m,
    sp: 'M2Ib',
    raHours: 5.919,
    decDeg: 7.407,
    mag: 0.45,
  );

  final List<SpectralTargetSpec> a0vStandards = <SpectralTargetSpec>[
    star(
      id: 'HYG28315',
      designation: 'β Aur',
      englishName: 'Menkalinan',
      chineseName: '五車三',
      con: 'Aur',
      cls: SpectralClass.a,
      sp: 'A0V',
      raHours: 5.992,
      decDeg: 44.947,
      mag: 1.90,
    ),
    star(
      id: 'HYG31592',
      designation: 'γ Gem',
      englishName: 'Alhena',
      chineseName: '井宿三',
      con: 'Gem',
      cls: SpectralClass.a,
      sp: 'A0V',
      raHours: 6.629,
      decDeg: 16.399,
      mag: 1.93,
    ),
    star(
      id: 'HYG14576',
      designation: 'β Per',
      englishName: 'Algol-std',
      chineseName: '大陵五鄰星',
      con: 'Per',
      cls: SpectralClass.a,
      sp: 'A0V',
      raHours: 3.136,
      decDeg: 40.955,
      mag: 2.12,
    ),
  ];

  return SpectrumCatalogData(
    tourCandidatesByClass: <SpectralClass, List<SpectralTargetSpec>>{
      SpectralClass.o: <SpectralTargetSpec>[mintaka],
      SpectralClass.b: <SpectralTargetSpec>[rigel],
      SpectralClass.a: <SpectralTargetSpec>[sirius],
      SpectralClass.f: <SpectralTargetSpec>[procyon],
      SpectralClass.g: <SpectralTargetSpec>[capella],
      SpectralClass.k: <SpectralTargetSpec>[aldebaran],
      SpectralClass.m: <SpectralTargetSpec>[betelgeuse],
    },
    a0vStandards: a0vStandards,
  );
}

class _MemorySpectrumDataSource implements SpectrumDataSource {
  _MemorySpectrumDataSource(this.catalog);

  final SpectrumCatalogData catalog;

  @override
  Future<SpectrumCatalogData> loadCatalogData() async => catalog;

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromSqm(20.6), covered: true);

  @override
  Future<void> dispose() async {}
}

class _FakeSkyGlowAtlas implements SkyGlowAtlas {
  @override
  SkyGlowSample sample(double latitudeDeg, double longitudeDeg) =>
      const SkyGlowSample(artificialRatio: 0.5, covered: true);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ScriptedSpectrumDataSource implements SpectrumDataSource {
  _ScriptedSpectrumDataSource(this._onLoadCatalog);

  final Future<SpectrumCatalogData> Function(int callIndex) _onLoadCatalog;
  int _calls = 0;

  @override
  Future<SpectrumCatalogData> loadCatalogData() => _onLoadCatalog(++_calls);

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromSqm(20.6), covered: true);

  @override
  Future<void> dispose() async {}
}

Future<void> _assertPureRedPixels(WidgetTester tester, Key boundaryKey) async {
  final RenderRepaintBoundary boundary = tester.renderObject(
    find.byKey(boundaryKey),
  );
  final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
    final ui.Image image = await boundary.toImage();
    final ByteData? data = await image.toByteData();
    image.dispose();
    return data;
  });
  expect(bytes, isNotNull);

  final Uint8List rgba = bytes!.buffer.asUint8List();
  int nonRed = 0;
  int redLit = 0;
  for (int i = 0; i < rgba.length; i += 4) {
    if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
      nonRed++;
    }
    if (rgba[i] > 0) {
      redLit++;
    }
  }
  expect(nonRed, 0, reason: 'Red-light mode must have zero green/blue pixels');
  expect(redLit, greaterThan(0));
}

Future<void> _pumpSpectrumApp(
  WidgetTester tester, {
  required ObservingSite? site,
  required EquipmentProfile? equipment,
  required DateTime nowUtc,
  ExperienceLevel level = ExperienceLevel.beginner,
  Locale locale = const Locale('en'),
  DisplaySettings display = const DisplaySettings(),
  Key? repaintBoundaryKey,
  SpectrumDataSource? dataSource,
}) async {
  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(
        sites: site == null ? const <ObservingSite>[] : <ObservingSite>[site],
        selectedId: site?.id,
      ),
    ),
  );
  await sites.load();

  final EquipmentController eqCtrl = EquipmentController(
    MemoryEquipmentStore(
      EquipmentBook(
        profiles: equipment == null
            ? const <EquipmentProfile>[]
            : <EquipmentProfile>[equipment],
        selectedId: equipment?.id,
        experienceLevel: level,
      ),
    ),
  );
  await eqCtrl.load();

  final SpectrumController spectrumCtrl = SpectrumController(
    dataSource: dataSource ?? _MemorySpectrumDataSource(_sampleCatalog()),
    clock: () => nowUtc,
    useIsolate: false,
  );

  Widget home = SpectrumPage(
    controller: spectrumCtrl,
    now: nowUtc,
    liveNow: false,
  );
  if (repaintBoundaryKey != null) {
    home = RepaintBoundary(key: repaintBoundaryKey, child: home);
  }

  await tester.pumpWidget(
    StarNoteApp(
      localeController: LocaleController(locale),
      displayController: DisplayController(null, display),
      siteController: sites,
      equipmentController: eqCtrl,
      spectrumController: spectrumCtrl,
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final DateTime winterNight = DateTime.utc(2026, 12, 14, 13);

  testWidgets(
    'displays OBAFGKM tour, special stars, emission nebulae, A0V standard, and default grating banner',
    (WidgetTester tester) async {
      final EquipmentProfile noSpecScope = EquipmentProfile(
        id: 'dob200',
        name: '200mm Dob',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
      );

      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: noSpecScope,
        nowUtc: winterNight,
      );

      // Default grating banner is visible when no spectrograph is set.
      expect(
        find.byKey(const ValueKey<String>('spectrum-default-grating-banner')),
        findsOneWidget,
      );
      expect(find.textContaining('R ≈ 100'), findsWidgets);

      // All three sections and representative targets render.
      expect(find.text('OBAFGKM spectral-type tour'), findsOneWidget);
      expect(find.text('Special spectral stars'), findsOneWidget);
      expect(find.text('Emission-line targets'), findsOneWidget);
      expect(find.text('Mintaka'), findsOneWidget);
      expect(find.text('Sirius'), findsOneWidget);
      expect(find.textContaining('Calibration star (A0V):'), findsWidgets);

      // Tapping Equipment settings in the banner navigates to EquipmentPage.
      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-open-equipment')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EquipmentPage), findsOneWidget);
    },
  );

  testWidgets(
    'hides default grating banner when spectrograph is configured and toggles beginner/advanced mode',
    (WidgetTester tester) async {
      final EquipmentProfile slitScope = EquipmentProfile(
        id: 'slit200',
        name: '200mm + Slit',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
        spectrograph: SpectrographKind.highResSpectrograph,
      );

      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: slitScope,
        nowUtc: winterNight,
      );

      expect(
        find.byKey(const ValueKey<String>('spectrum-default-grating-banner')),
        findsNothing,
      );
      expect(find.textContaining('R ≈ 1000+'), findsWidgets);
      expect(find.textContaining('Calibration star (A0V):'), findsWidgets);

      // Switch to Advanced mode.
      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-mode-toggle')),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('A0V std:'), findsWidgets);
      expect(find.textContaining('Δalt'), findsWidgets);
    },
  );

  testWidgets('section filters and detail page navigation work', (
    WidgetTester tester,
  ) async {
    final EquipmentProfile gratingScope = EquipmentProfile(
      id: 'sa100',
      name: '102mm + SA100',
      opticsKind: OpticsKind.telescope,
      apertureMm: 102,
      focalLengthMm: 714,
      spectrograph: SpectrographKind.transmissionGrating,
    );

    await _pumpSpectrumApp(
      tester,
      site: _taipeiSite,
      equipment: gratingScope,
      nowUtc: winterNight,
    );

    // Filter to OBAFGKM only.
    await tester.tap(
      find.byKey(const ValueKey<String>('spectrum-filter-tour')),
    );
    await tester.pumpAndSettle();
    expect(find.text('OBAFGKM spectral-type tour'), findsOneWidget);
    expect(find.text('Special spectral stars'), findsNothing);
    expect(find.text('Emission-line targets'), findsNothing);

    // Tap Sirius row to open detail page.
    final Finder siriusRow = find.byKey(
      const ValueKey<String>('spectrum-row-HYG32263'),
    );
    await tester.ensureVisible(siriusRow);
    await tester.pumpAndSettle();
    await tester.tap(siriusRow);
    await tester.pumpAndSettle();

    expect(find.byType(SpectrumTargetDetailPage), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('spectrum-detail-chart')),
      findsOneWidget,
    );
    expect(find.byType(ReferenceSpectrumChart), findsOneWidget);
    expect(find.text('A0V calibration standard'), findsOneWidget);
    expect(find.text('Key spectral features'), findsOneWidget);
  });

  testWidgets('polar day shows calm notice without crashing', (
    WidgetTester tester,
  ) async {
    await _pumpSpectrumApp(
      tester,
      site: _tromsoSite,
      equipment: null,
      nowUtc: DateTime.utc(2026, 6, 21, 22),
    );

    expect(
      find.byKey(const ValueKey<String>('spectrum-polar-day-notice')),
      findsOneWidget,
    );
    expect(
      find.text(
        'The Sun stays above the horizon all day on this date (midnight sun), '
        'so there is no dark window for stellar spectroscopy.',
      ),
      findsOneWidget,
    );
  });

  test('AssetSpectrumDataSource clears failed cache so syncInputs(force: true) recovers', () async {
    int catalogAttempts = 0;
    int atlasAttempts = 0;
    final AssetSpectrumDataSource ds = AssetSpectrumDataSource(
      loadCatalog: () async {
        catalogAttempts++;
        if (catalogAttempts == 1) {
          throw StateError('transient catalog I/O failure');
        }
        return _sampleCatalog();
      },
      loadAtlas: () async {
        atlasAttempts++;
        if (atlasAttempts == 1) {
          throw StateError('transient atlas I/O failure');
        }
        return _FakeSkyGlowAtlas();
      },
    );

    final SpectrumController ctrl = SpectrumController(
      dataSource: ds,
      clock: () => winterNight,
      useIsolate: false,
    );
    addTearDown(ctrl.dispose);

    // 1st attempt: catalog fails -> plan is null, error is set.
    await ctrl.syncInputs(site: _taipeiSite, equipment: null);
    expect(ctrl.value.plan, isNull);
    expect(ctrl.value.error, isA<StateError>());
    expect(catalogAttempts, 1);

    // 2nd attempt: catalog succeeds (cached), atlas fails -> error is set.
    await ctrl.syncInputs(site: _taipeiSite, equipment: null, force: true);
    expect(ctrl.value.plan, isNull);
    expect(ctrl.value.error, isA<StateError>());
    expect(catalogAttempts, 2);
    expect(atlasAttempts, 1);

    // 3rd attempt: catalog uses cache (still 2), atlas succeeds -> plan built, error cleared.
    await ctrl.syncInputs(site: _taipeiSite, equipment: null, force: true);
    expect(ctrl.value.plan, isNotNull);
    expect(ctrl.value.error, isNull);
    expect(catalogAttempts, 2);
    expect(atlasAttempts, 2);
  });

  testWidgets(
    'shows inline loading feedback while changing nights with an existing plan',
    (WidgetTester tester) async {
      final Completer<SpectrumCatalogData> nextNightCompleter =
          Completer<SpectrumCatalogData>();
      final _ScriptedSpectrumDataSource ds = _ScriptedSpectrumDataSource((
        int call,
      ) {
        if (call == 1) {
          return Future<SpectrumCatalogData>.value(_sampleCatalog());
        }
        return nextNightCompleter.future;
      });

      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: null,
        nowUtc: winterNight,
        dataSource: ds,
      );
      expect(find.text('2026-12-14'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('spectrum-inline-loading')),
        findsNothing,
      );

      // Tap next night: inline loading notice and target date appear while plan stays visible.
      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-next-night')),
      );
      await tester.pump();
      expect(find.text('2026-12-15'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('spectrum-inline-loading')),
        findsOneWidget,
      );
      expect(
        find.text('Calculating the spectroscopy list for this night…'),
        findsOneWidget,
      );
      expect(find.text('Mintaka'), findsOneWidget);

      // Complete computation: loading indicator clears and date updates.
      nextNightCompleter.complete(_sampleCatalog());
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('spectrum-inline-loading')),
        findsNothing,
      );
      expect(find.text('2026-12-15'), findsOneWidget);
    },
  );

  testWidgets(
    'shows inline error and retry when night change fails with an existing plan',
    (WidgetTester tester) async {
      final _ScriptedSpectrumDataSource ds = _ScriptedSpectrumDataSource((
        int call,
      ) async {
        if (call == 2 || call == 4) {
          throw StateError('night switch failure');
        }
        return _sampleCatalog();
      });

      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: null,
        nowUtc: winterNight,
        dataSource: ds,
      );
      expect(find.text('2026-12-14'), findsOneWidget);

      // Tap next night -> fails on 2nd call -> inline error + retry shown for the new date.
      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-next-night')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('spectrum-inline-error')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Could not build the spectroscopy list. Check your location and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('2026-12-15'), findsOneWidget);
      expect(find.text('2026-12-14'), findsNothing);

      // Tap previous night -> returns to the original night (3rd call succeeds).
      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-prev-night')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('spectrum-inline-error')),
        findsNothing,
      );
      expect(find.text('2026-12-14'), findsOneWidget);

      // Tap next night again -> fails on 4th call -> inline retry recovers on 5th call.
      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-next-night')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('spectrum-inline-error')),
        findsOneWidget,
      );
      expect(find.text('2026-12-15'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-inline-retry')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('spectrum-inline-error')),
        findsNothing,
      );
      expect(find.text('2026-12-15'), findsOneWidget);
    },
  );

  testWidgets(
    'missing tour classes note mentions both altitude and equipment reach',
    (WidgetTester tester) async {
      final SpectrumCatalogData full = _sampleCatalog();
      final Map<SpectralClass, List<SpectralTargetSpec>> withoutO =
          Map<SpectralClass, List<SpectralTargetSpec>>.of(
            full.tourCandidatesByClass,
          )..remove(SpectralClass.o);
      final SpectrumCatalogData partial = SpectrumCatalogData(
        tourCandidatesByClass: withoutO,
        a0vStandards: full.a0vStandards,
      );

      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: null,
        nowUtc: winterNight,
        dataSource: _MemorySpectrumDataSource(partial),
      );

      expect(
        find.text(
          "No feasible representative tonight (below 15° or beyond your setup's reach): O",
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'no overflow at 360dp phone (with 145% text) and 1440px desktop',
    (WidgetTester tester) async {
      final EquipmentProfile scope = EquipmentProfile(
        id: 'ed80',
        name: '80mm ED',
        opticsKind: OpticsKind.telescope,
        apertureMm: 80,
        focalLengthMm: 480,
      );

      // 360dp phone with extra-large text
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: scope,
        nowUtc: winterNight,
        locale: const Locale('zh', 'TW'),
        display: const DisplaySettings(textSize: TextSizeMode.extraLarge),
      );
      expect(tester.takeException(), isNull);

      // 1440px Windows desktop
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'red-light mode has strictly zero green/blue pixels on list and detail',
    (WidgetTester tester) async {
      const Key listBoundary = ValueKey<String>('spectrum-list-red-boundary');
      final EquipmentProfile scope = EquipmentProfile(
        id: 'sa200',
        name: '200mm + SA100',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
        spectrograph: SpectrographKind.transmissionGrating,
      );

      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: scope,
        nowUtc: winterNight,
        locale: const Locale('zh', 'TW'),
        display: const DisplaySettings(appearance: Appearance.red),
        repaintBoundaryKey: listBoundary,
      );
      await _assertPureRedPixels(tester, listBoundary);

      // Navigate to detail page and check red-light pixels there too.
      final Finder siriusRow = find.byKey(
        const ValueKey<String>('spectrum-row-HYG32263'),
      );
      await tester.ensureVisible(siriusRow);
      await tester.pumpAndSettle();
      await tester.tap(siriusRow);
      await tester.pumpAndSettle();
      expect(find.byType(SpectrumTargetDetailPage), findsOneWidget);

      // Capture the detail page via its nearest ancestor RepaintBoundary.
      final Element detailElement = tester.element(
        find.byType(SpectrumTargetDetailPage),
      );
      RenderObject? ro = detailElement.renderObject;
      while (ro != null && ro is! RenderRepaintBoundary) {
        ro = ro.parent;
      }
      expect(ro, isA<RenderRepaintBoundary>());
      final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await (ro! as RenderRepaintBoundary).toImage();
        final ByteData? data = await image.toByteData();
        image.dispose();
        return data;
      });
      expect(bytes, isNotNull);
      final Uint8List rgba = bytes!.buffer.asUint8List();
      int nonRed = 0;
      int redLit = 0;
      for (int i = 0; i < rgba.length; i += 4) {
        if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
          nonRed++;
        }
        if (rgba[i] > 0) {
          redLit++;
        }
      }
      expect(nonRed, 0);
      expect(redLit, greaterThan(0));
    },
  );

  testWidgets(
    'SpectrumTargetDetailPage displays curated spectral notes by depth and falls back smoothly for unannotated targets',
    (WidgetTester tester) async {
      final EquipmentProfile scope = EquipmentProfile(
        id: 'sa200',
        name: '200mm + SA100',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
        spectrograph: SpectrographKind.transmissionGrating,
      );

      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(
            sites: <ObservingSite>[_taipeiSite],
            selectedId: _taipeiSite.id,
          ),
        ),
      );
      await sites.load();
      addTearDown(sites.dispose);

      final EquipmentController eqCtrl = EquipmentController(
        MemoryEquipmentStore(
          EquipmentBook(
            profiles: <EquipmentProfile>[scope],
            selectedId: scope.id,
          ),
        ),
      );
      await eqCtrl.load();
      addTearDown(eqCtrl.dispose);

      final TargetNotesController notesCtrl = TargetNotesController(
        reader: (String path) =>
            Future<String>.value(File(path).readAsStringSync()),
      );
      await notesCtrl.load();
      addTearDown(notesCtrl.dispose);

      final SpectrumPlan plan = SpectrumPlanner.build(
        site: _taipeiSite,
        eveningDate: const LocalDate(2026, 12, 14),
        darkSky: SkyBrightness.fromSqm(20.6),
        catalog: _sampleCatalog(),
        equipment: scope,
      );
      // Betelgeuse (HYG27919) has a curated spectral note in target_notes.json.
      final PlannedSpectrumTarget betelgeuse = plan.obafgkmTour.firstWhere(
        (PlannedSpectrumTarget t) => t.target.id == 'HYG27919',
      );
      final TargetNote betNote = notesCtrl.value!.byId('HYG27919')!;
      final TargetNoteCopy begZh = betNote.copyFor(
        lang: ContentLang.zhTW,
        depth: TargetNoteDepth.beginner,
      );
      final TargetNoteCopy advZh = betNote.copyFor(
        lang: ContentLang.zhTW,
        depth: TargetNoteDepth.advanced,
      );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('zh', 'TW')),
          siteController: sites,
          equipmentController: eqCtrl,
          targetNotesController: notesCtrl,
          home: SpectrumTargetDetailPage(
            plan: plan,
            item: betelgeuse,
            now: winterNight,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Beginner curated spectral note is displayed.
      expect(
        find.byKey(const ValueKey<String>('spectrum-detail-curated-summary')),
        findsOneWidget,
      );
      expect(find.text(begZh.summary), findsOneWidget);
      expect(find.text(begZh.observing), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('spectrum-detail-fallback-note')),
        findsNothing,
      );

      // Toggle to Advanced mode -> curated spectral note switches to advanced depth.
      await tester.tap(
        find.byKey(const ValueKey<String>('spectrum-detail-mode-toggle')),
      );
      await tester.pumpAndSettle();

      expect(find.text(advZh.summary), findsOneWidget);
      expect(find.text(advZh.observing), findsOneWidget);
      expect(find.text(begZh.summary), findsNothing);

      // Unannotated target (IC0418 planetary nebula) smoothly falls back to
      // SpectrumFormat.observingNote.
      final PlannedSpectrumTarget unannotated = plan.emissionTargets.firstWhere(
        (PlannedSpectrumTarget t) => t.target.id == 'IC0418',
      );
      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          equipmentController: eqCtrl,
          targetNotesController: notesCtrl,
          home: SpectrumTargetDetailPage(
            plan: plan,
            item: unannotated,
            now: winterNight,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('spectrum-detail-curated-summary')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('spectrum-detail-fallback-note')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'syncInputs recomputes spectrum plan when only site horizon changes',
    () async {
      final EquipmentProfile scope = EquipmentProfile(
        id: 'sa200',
        name: '200mm + SA100',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
        spectrograph: SpectrographKind.transmissionGrating,
      );
      final SpectrumController controller = SpectrumController(
        dataSource: _MemorySpectrumDataSource(_sampleCatalog()),
        clock: () => winterNight,
        useIsolate: false,
      );
      addTearDown(controller.dispose);

      await controller.syncInputs(site: _taipeiSite, equipment: scope);
      final SpectrumPlan? clearPlan = controller.value.plan;
      expect(clearPlan, isNotNull);

      final List<PlannedSpectrumTarget> initiallyFeasible = clearPlan!
          .obafgkmTour
          .where(
            (PlannedSpectrumTarget t) =>
                t.infeasibleReason == SpectrumInfeasibleReason.none,
          )
          .toList();
      expect(initiallyFeasible, isNotEmpty);
      expect(
        clearPlan.obafgkmTour.any(
          (PlannedSpectrumTarget t) => t.target.id == 'HYG32263',
        ),
        isTrue,
      );
      expect(
        clearPlan.obafgkmTour.any(
          (PlannedSpectrumTarget t) => t.target.id == 'HYG27919',
        ),
        isTrue,
      );

      // Same site id, only the horizon obstruction profile changes.
      final ObservingSite obstructedSite = _taipeiSite.copyWith(
        horizon: HorizonProfile.uniform(80),
      );
      await controller.syncInputs(site: obstructedSite, equipment: scope);
      final SpectrumPlan? obstructedPlan = controller.value.plan;
      expect(obstructedPlan, isNotNull);
      expect(identical(clearPlan, obstructedPlan), isFalse);
      expect(obstructedPlan!.site.horizon, HorizonProfile.uniform(80));

      // Targets peaking at or below 80° (such as Sirius and Betelgeuse from
      // Taipei) are excluded from the feasible tour and filtered out.
      expect(
        obstructedPlan.obafgkmTour.any(
          (PlannedSpectrumTarget t) => t.target.id == 'HYG32263',
        ),
        isFalse,
      );
      expect(
        obstructedPlan.obafgkmTour.any(
          (PlannedSpectrumTarget t) => t.target.id == 'HYG27919',
        ),
        isFalse,
      );
      expect(
        obstructedPlan.missingTourClasses,
        containsAll(<SpectralClass>[SpectralClass.a, SpectralClass.m]),
      );
      expect(
        obstructedPlan.filteredOutCount,
        greaterThan(clearPlan.filteredOutCount),
      );

      // Verify the underlying infeasibility reason for previously feasible
      // special/emission targets is specifically belowMinAltitude.
      final PlannedSpectrumTarget previouslyFeasibleSpecial =
          clearPlan.specialTargets.first;
      expect(
        previouslyFeasibleSpecial.infeasibleReason,
        SpectrumInfeasibleReason.none,
      );
      final SpectrumPlan fullObstructed = SpectrumPlanner.build(
        site: obstructedSite,
        eveningDate: obstructedPlan.eveningDate,
        darkSky: obstructedPlan.darkSky,
        catalog: _sampleCatalog(),
        equipment: scope,
        includeInfeasible: true,
      );
      final PlannedSpectrumTarget obstructedSpecial = fullObstructed
          .specialTargets
          .firstWhere(
            (PlannedSpectrumTarget t) =>
                t.target.id == previouslyFeasibleSpecial.target.id,
          );
      expect(
        obstructedSpecial.infeasibleReason,
        SpectrumInfeasibleReason.belowMinAltitude,
      );
    },
  );

  testWidgets(
    'planets and moonlight section at 360dp, 145% text and red light',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      const Key boundary = ValueKey<String>('spectrum-planets-boundary');
      final EquipmentProfile slit = EquipmentProfile(
        id: 'slit',
        name: '200mm + slit',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
        spectrograph: SpectrographKind.highResSpectrograph,
      );
      await _pumpSpectrumApp(
        tester,
        site: _taipeiSite,
        equipment: slit,
        nowUtc: winterNight,
        locale: const Locale('zh', 'TW'),
        display: const DisplaySettings(
          appearance: Appearance.red,
          textSize: TextSizeMode.extraLarge,
        ),
        repaintBoundaryKey: boundary,
      );
      final Finder chip = find.byKey(
        const ValueKey<String>('spectrum-filter-planets'),
      );
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.text('行星與月光'), findsWidgets);
      expect(tester.takeException(), isNull);
      await _assertPureRedPixels(tester, boundary);

      final Finder jupiter = find.byKey(
        const ValueKey<String>('spectrum-row-body:jupiter'),
      );
      await tester.ensureVisible(jupiter);
      await tester.pumpAndSettle();
      await tester.tap(jupiter);
      await tester.pumpAndSettle();
      expect(find.byType(SpectrumTargetDetailPage), findsOneWidget);
      expect(find.textContaining('甲烷'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('726.6'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
