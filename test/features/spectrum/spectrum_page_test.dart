import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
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
    dataSource: _MemorySpectrumDataSource(_sampleCatalog()),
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
  });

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
}
