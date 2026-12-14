import 'dart:async' show unawaited;
import 'dart:convert' show latin1, utf8;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/export/export.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/export_dialog.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/ui/theme/palette.dart';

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
];

final ObservingSite _site = ObservingSite(
  id: 'hehuan',
  name: '合歡山昆陽',
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
  timeZoneId: 'Asia/Taipei',
);

final DateTime _now = DateTime.utc(2026, 12, 14, 13, 30);

Future<void> _pumpTonightWithExport(
  WidgetTester tester, {
  required MemoryExportWriter writer,
  Appearance appearance = Appearance.night,
  Locale locale = const Locale('en'),
  Size surfaceSize = const Size(1440, 900),
  double textScale = 1.0,
  GlobalKey? boundaryKey,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_site], selectedId: 'hehuan'),
    ),
  );
  await sites.load();

  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(
      EquipmentBook(
        profiles: <EquipmentProfile>[
          EquipmentProfile(
            id: 'newton150',
            name: '150 mm f/5',
            opticsKind: OpticsKind.telescope,
            apertureMm: 150,
            focalLengthMm: 750,
          ),
        ],
        selectedId: 'newton150',
      ),
    ),
  );
  await equipment.load();

  final TonightController tonight = TonightController(
    dataSource: _FakeDataSource(_candidates()),
    useIsolate: false,
    clock: () => _now,
  );
  addTearDown(() {
    tonight.dispose();
    sites.dispose();
    equipment.dispose();
  });

  final AppearanceController appCtrl = AppearanceController(appearance);
  final LocaleController localeCtrl = LocaleController(locale);
  addTearDown(() {
    appCtrl.dispose();
    localeCtrl.dispose();
  });

  Widget app = StarNoteApp(
    appearanceController: appCtrl,
    localeController: localeCtrl,
    siteController: sites,
    equipmentController: equipment,
    home: TonightPage(
      controller: tonight,
      now: _now,
      liveNow: false,
      exportWriter: writer,
      pdfFontsLoader: () async => PdfFontBundle.builtIn(),
    ),
  );

  if (textScale != 1.0) {
    app = MediaQuery(
      data: MediaQueryData(
        size: surfaceSize,
        textScaler: TextScaler.linear(textScale),
      ),
      child: app,
    );
  }
  if (boundaryKey != null) {
    app = RepaintBoundary(key: boundaryKey, child: app);
  }

  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('exports CSV with UTF-8 BOM and PDF from TonightPage dialog', (
    WidgetTester tester,
  ) async {
    final MemoryExportWriter writer = MemoryExportWriter();
    await _pumpTonightWithExport(tester, writer: writer);

    // Open export dialog.
    final Finder exportBtn = find.byKey(
      const ValueKey<String>('tonight-export-button'),
    );
    expect(exportBtn, findsOneWidget);
    await tester.tap(exportBtn);
    await tester.pumpAndSettle();

    // Default format is PDF; filename ends with .pdf.
    final TextField nameField = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('export-filename-field')),
    );
    expect(nameField.controller!.text, endsWith('.pdf'));

    // Export PDF first.
    await tester.tap(
      find.byKey(const ValueKey<String>('export-submit-button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('export-success-banner')),
      findsOneWidget,
    );
    expect(writer.lastResult, isNotNull);
    expect(writer.lastResult!.format, ExportFormat.pdf);
    final Uint8List pdfBytes = writer.files[writer.lastResult!.path]!;
    expect(latin1.decode(pdfBytes.sublist(0, 8)), startsWith('%PDF-'));

    // Switch to CSV — filename extension automatically updates to .csv.
    await tester.tap(find.byKey(const ValueKey<String>('export-format-csv')));
    await tester.pumpAndSettle();
    expect(nameField.controller!.text, endsWith('.csv'));

    // Switch scope to All visible and export CSV.
    await tester.tap(
      find.byKey(const ValueKey<String>('export-scope-allVisible')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('export-submit-button')),
    );
    await tester.pumpAndSettle();

    expect(writer.lastResult!.format, ExportFormat.csv);
    final Uint8List csvBytes = writer.files[writer.lastResult!.path]!;
    expect(csvBytes.sublist(0, 3), equals(ObservingCsvExporter.utf8Bom));
    final String csvText = utf8.decode(csvBytes.sublist(3));
    expect(csvText, contains('M42'));
    expect(csvText, contains('Orion Nebula'));
  });

  testWidgets('validates empty destination folder before writing', (
    WidgetTester tester,
  ) async {
    final MemoryExportWriter writer = MemoryExportWriter();
    await _pumpTonightWithExport(tester, writer: writer);

    await tester.tap(
      find.byKey(const ValueKey<String>('tonight-export-button')),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('export-folder-field')),
      '   ',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('export-submit-button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('export-error-banner')),
      findsOneWidget,
    );
    expect(writer.files, isEmpty);
  });

  testWidgets(
    'export dialog renders without overflow at 360dp width with 145% text scale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final MemoryExportWriter writer = MemoryExportWriter();
      final TonightPlan plan = TonightPlanner.build(
        site: _site,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: Instrument.telescope(apertureMm: 150),
        darkSky: SkyBrightness.fromBortle(3),
        candidates: _candidates(),
      );
      final EquipmentBook eqBook = EquipmentBook(
        profiles: <EquipmentProfile>[
          EquipmentProfile(
            id: 'newton150',
            name: '150 mm f/5',
            opticsKind: OpticsKind.telescope,
            apertureMm: 150,
            focalLengthMm: 750,
          ),
        ],
        selectedId: 'newton150',
      );
      final AppearanceController appCtrl = AppearanceController();
      final LocaleController localeCtrl = LocaleController(
        const Locale('zh', 'TW'),
      );
      addTearDown(() {
        appCtrl.dispose();
        localeCtrl.dispose();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.45),
          ),
          child: StarNoteApp(
            appearanceController: appCtrl,
            localeController: localeCtrl,
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    key: const ValueKey<String>('open-export-360'),
                    onPressed: () {
                      unawaited(
                        showExportObservingListDialog(
                          context,
                          plan: plan,
                          currentTargets: plan.query(),
                          equipmentBook: eqBook,
                          writer: writer,
                          pdfFontsLoader: () async => PdfFontBundle.builtIn(),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('open-export-360')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('export-submit-button')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'export dialog emits zero green or blue pixels in red-light mode',
    (WidgetTester tester) async {
      final GlobalKey boundaryKey = GlobalKey();
      final MemoryExportWriter writer = MemoryExportWriter();
      await _pumpTonightWithExport(
        tester,
        writer: writer,
        appearance: Appearance.red,
        surfaceSize: const Size(960, 960),
        boundaryKey: boundaryKey,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-export-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('export-submit-button')),
        findsOneWidget,
      );

      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ui.Image image =
          await tester.runAsync<ui.Image>(boundary.toImage) as ui.Image;
      final ByteData? rgba = await tester.runAsync<ByteData?>(image.toByteData);
      expect(rgba, isNotNull);

      final Uint8List bytes = rgba!.buffer.asUint8List();
      int nonRedPixels = 0;
      for (int i = 0; i < bytes.length; i += 4) {
        final int g = bytes[i + 1];
        final int b = bytes[i + 2];
        if (g != 0 || b != 0) {
          nonRedPixels++;
        }
      }
      expect(nonRedPixels, 0, reason: 'Red-light mode must have G=0 and B=0');
    },
  );
}
