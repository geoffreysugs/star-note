import 'dart:convert' show latin1, utf8;
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/export/export.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

import 'export_fixtures.dart';

ObservingSite _hehuanshan() => ObservingSite(
  id: 'hehuan',
  name: '合歡山昆陽',
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
  timeZoneId: 'Asia/Taipei',
);

ObservingSite _tromso() => ObservingSite(
  id: 'tromso',
  name: 'Tromso',
  latitudeDeg: 69.6492,
  longitudeDeg: 18.9553,
  elevationM: 10,
  timeZoneId: 'Europe/Berlin',
);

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
    id: 'M45',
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
    spectralType: 'A1V',
    raHours: 6.7525,
    decDeg: -16.7161,
    photometry: TargetPhotometry(magnitude: -1.46),
  ),
];

TonightPlan _buildPlan({
  ObservingSite? site,
  LocalDate date = const LocalDate(2026, 12, 14),
  List<CatalogCandidate>? candidates,
}) => TonightPlanner.build(
  site: site ?? _hehuanshan(),
  eveningDate: date,
  instrument: Instrument.telescope(apertureMm: 150),
  darkSky: SkyBrightness.fromBortle(3),
  candidates: candidates ?? _sampleCandidates(),
);

/// Minimal RFC 4180 CSV parser for verifying exported rows and escaping.
List<List<String>> _parseCsv(String text) {
  final List<List<String>> rows = <List<String>>[];
  List<String> row = <String>[];
  final StringBuffer field = StringBuffer();
  bool inQuotes = false;

  for (int i = 0; i < text.length; i++) {
    final String ch = text[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(ch);
      }
    } else {
      if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        row.add(field.toString());
        field.clear();
      } else if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
        i++;
      } else if (ch == '\n') {
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
      } else {
        field.write(ch);
      }
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

ByteData _readFontBytes(String relativePath) {
  final Uint8List bytes = File(relativePath).readAsBytesSync();
  return ByteData.sublistView(bytes);
}

PdfFontBundle _loadDiskFonts() => PdfFontBundle.fromBytes(
  serif: _readFontBytes('assets/fonts/Fraunces-Regular.ttf'),
  serifBold: _readFontBytes('assets/fonts/Fraunces-SemiBold.ttf'),
  sans: _readFontBytes('assets/fonts/IBMPlexSans-Regular.ttf'),
  sansBold: _readFontBytes('assets/fonts/IBMPlexSans-SemiBold.ttf'),
  mono: _readFontBytes('assets/fonts/IBMPlexMono-Regular.ttf'),
  monoBold: _readFontBytes('assets/fonts/IBMPlexMono-Medium.ttf'),
  cjk: _readFontBytes('assets/fonts/NotoSerifTC-Medium.ttf'),
  cjkBold: _readFontBytes('assets/fonts/NotoSerifTC-SemiBold.ttf'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExportFileNamer', () {
    test('suggests clean filenames for CJK and English site names', () {
      final TonightPlan plan = _buildPlan();
      expect(
        ExportFileNamer.suggest(plan, ExportFormat.csv),
        'star-note_2026-12-14_合歡山昆陽.csv',
      );
      expect(
        ExportFileNamer.suggest(plan, ExportFormat.pdf),
        'star-note_2026-12-14_合歡山昆陽.pdf',
      );
    });

    test('sanitizes invalid characters, path separators, and extensions', () {
      expect(
        ExportFileNamer.sanitizeSegment('  Site: A/B*C? "Test"... '),
        'Site_A_B_C_Test',
      );
      expect(
        ExportFileNamer.normalizeFileName(
          '../../evil:name.csv',
          ExportFormat.pdf,
        ),
        'evil_name.pdf',
      );
      expect(
        ExportFileNamer.normalizeFileName('my_list', ExportFormat.csv),
        'my_list.csv',
      );
      expect(
        ExportFileNamer.normalizeFileName('   ...   ', ExportFormat.csv),
        isNull,
      );
    });

    test('uniqueFileName appends _2, _3 suffixes without overwriting', () {
      final Set<String> existing = <String>{
        'tonight.csv',
        'tonight_2.csv',
        'notes',
      };
      expect(
        ExportFileNamer.uniqueFileName('fresh.csv', existing.contains),
        'fresh.csv',
      );
      expect(
        ExportFileNamer.uniqueFileName('tonight.csv', existing.contains),
        'tonight_3.csv',
      );
      expect(
        ExportFileNamer.uniqueFileName('notes', existing.contains),
        'notes_2',
      );
    });
  });

  group('ObservingCsvExporter', () {
    test('encodes UTF-8 with BOM, CRLF endings, and 25 structured columns', () {
      final TonightPlan plan = _buildPlan();
      final ObservingSheetData data = buildTestSheetData(
        plan: plan,
        equipmentLabel: '150 mm f/5 Newtonian',
        scopeLabel: 'All visible',
        labels: testExportLabelsZhTw,
        preferChinese: true,
      );

      final Uint8List bytes = ObservingCsvExporter.encodeBytes(data);
      // Must begin with UTF-8 BOM (EF BB BF) for Excel compatibility.
      expect(bytes.sublist(0, 3), equals(ObservingCsvExporter.utf8Bom));

      final String decoded = utf8.decode(bytes.sublist(3));
      expect(decoded, contains('\r\n'));
      expect(decoded, contains('獵戶座大星雲'));
      expect(decoded, contains('仙女座星系'));

      final List<List<String>> parsed = _parseCsv(decoded);
      expect(parsed.length, data.rows.length + 1);
      expect(parsed.first.length, 25);
      expect(parsed.first[0], '順序');
      expect(parsed.first[1], '編號');
      expect(parsed.first[3], '名稱');
      expect(parsed.first[6], '星等');
      expect(parsed.first[11], '赤經 (°)');
      expect(parsed.first[12], '赤緯 (°)');
      expect(parsed.first[21], '評分');

      for (int i = 1; i < parsed.length; i++) {
        final List<String> row = parsed[i];
        expect(row.length, 25);
        // Magnitude, RA deg, Dec deg, Altitude, Azimuth, Peak Alt, Score parse as numbers.
        expect(double.tryParse(row[6]), isNotNull);
        expect(double.tryParse(row[11]), isNotNull);
        expect(double.tryParse(row[12]), isNotNull);
        expect(double.tryParse(row[15]), isNotNull);
        expect(double.tryParse(row[16]), isNotNull);
        expect(double.tryParse(row[18]), isNotNull);
        expect(int.tryParse(row[21]), inInclusiveRange(0, 100));
      }
    });

    test('neutralizes spreadsheet formula prefixes in text cells while keeping numeric columns sortable', () {
      final TonightPlan plan = _buildPlan();
      final ObservingSheetData data = ObservingSheetData(
        plan: plan,
        equipmentLabel: '150 mm Newtonian',
        scopeLabel: 'All',
        labels: testExportLabelsEn,
        generatedAtUtc: DateTime.utc(2026, 12, 14, 12),
        rows: const <ExportTargetRow>[
          ExportTargetRow(
            scheduleOrder: 1,
            designation: 'M1',
            name: '=CMD|calc',
            objectType: '@Nebula',
            magnitude: -1.5,
            raJ2000: '05h 34m 31.9s',
            decJ2000: '+22° 00′ 52″',
            raDeg: 83.6331,
            decDeg: 22.0145,
            bestTime: '22:00',
            altitudeDeg: 70.0,
            azimuthDeg: 180.0,
            compass: 'S',
            peakAltitudeDeg: 75.0,
            score: 90,
            note: '-SUM(A1:A2)',
          ),
          ExportTargetRow(
            scheduleOrder: 2,
            designation: 'M42',
            name: '\tTabLeading',
            objectType: 'Nebula',
            magnitude: 4.0,
            raJ2000: '05h 35m 17.3s',
            decJ2000: '-05° 23′ 28″',
            raDeg: 83.8221,
            decDeg: -5.3911,
            bestTime: '23:00',
            altitudeDeg: 60.0,
            azimuthDeg: 185.0,
            compass: 'S',
            peakAltitudeDeg: 60.5,
            score: 92,
            note: '\rCRLeading',
          ),
        ],
      );

      final String csv = ObservingCsvExporter.encodeString(data);
      final List<List<String>> parsed = _parseCsv(csv);
      expect(parsed.length, 3);

      // Text columns must have leading =/+/-/@/\t/\r neutralized with '.
      expect(parsed[1][3], "'=CMD|calc");
      expect(parsed[1][4], "'@Nebula");
      expect(parsed[1][10], "'+22° 00′ 52″");
      expect(parsed[1][24], "'-SUM(A1:A2)");
      expect(parsed[2][3], "'\tTabLeading");
      expect(parsed[2][10], "'-05° 23′ 28″");
      expect(parsed[2][24], "'\rCRLeading");

      // Dedicated numeric columns stay pure numbers.
      expect(parsed[1][6], '-1.5');
      expect(parsed[1][11], '83.6331');
      expect(parsed[1][12], '22.0145');
      expect(parsed[2][12], '-5.3911');

      // Verify no non-numeric text cell starts with =, +, -, @, \t, or \r.
      const Set<int> numericIndices = <int>{
        0,
        6,
        7,
        11,
        12,
        15,
        16,
        18,
        20,
        21,
      };
      const String dangerous = '=+-@\t\r';
      for (final List<String> row in parsed) {
        for (int col = 0; col < row.length; col++) {
          if (numericIndices.contains(col) || row[col].isEmpty) {
            continue;
          }
          expect(
            dangerous.contains(row[col][0]),
            isFalse,
            reason: 'Text column $col started with formula prefix: ${row[col]}',
          );
        }
      }
    });

    test('RFC 4180 quotes commas, double quotes, and newlines in cells', () {
      final TonightPlan plan = _buildPlan();
      final ObservingSheetData data = ObservingSheetData(
        plan: plan,
        equipmentLabel: '80 mm refractor',
        scopeLabel: 'Current',
        labels: testExportLabelsEn,
        generatedAtUtc: DateTime.utc(2026, 12, 14, 12),
        rows: const <ExportTargetRow>[
          ExportTargetRow(
            scheduleOrder: 1,
            designation: 'M42',
            name: 'Orion, "Great" Nebula',
            objectType: 'Emission nebula',
            magnitude: 4.0,
            raJ2000: '05h 35m 17.3s',
            decJ2000: '−05° 23′ 28″',
            raDeg: 83.8221,
            decDeg: -5.3911,
            bestTime: '23:10',
            altitudeDeg: 60.4,
            azimuthDeg: 180.0,
            compass: 'S',
            peakAltitudeDeg: 60.5,
            score: 92,
            note: 'Line 1\nLine 2, with "quotes"',
          ),
        ],
      );

      final String csv = ObservingCsvExporter.encodeString(data);
      final List<List<String>> parsed = _parseCsv(csv);
      expect(parsed.length, 2);
      expect(parsed[1][3], 'Orion, "Great" Nebula');
      expect(parsed[1][24], 'Line 1\nLine 2, with "quotes"');
    });

    test('handles empty target list cleanly with header row only', () {
      final TonightPlan plan = _buildPlan();
      final ObservingSheetData data = ObservingSheetData(
        plan: plan,
        equipmentLabel: '80 mm refractor',
        scopeLabel: 'Empty',
        labels: testExportLabelsEn,
        generatedAtUtc: DateTime.utc(2026, 12, 14, 12),
        rows: const <ExportTargetRow>[],
      );

      final List<List<String>> parsed = _parseCsv(
        ObservingCsvExporter.encodeString(data),
      );
      expect(parsed.length, 1);
      expect(parsed.first.length, 25);
    });
  });

  group('ObservingPdfExporter', () {
    test(
      'produces valid PDF bytes for English plan with built-in fonts',
      () async {
        final TonightPlan plan = _buildPlan(
          site: ObservingSite(
            id: 'taipei',
            name: 'Yangmingshan',
            latitudeDeg: 25.166,
            longitudeDeg: 121.565,
            elevationM: 740,
            timeZoneId: 'Asia/Taipei',
          ),
        );
        final ObservingSheetData data = buildTestSheetData(
          plan: plan,
          equipmentLabel: '150 mm f/5 Newtonian',
          scopeLabel: 'All visible',
          labels: testExportLabelsEn,
        );

        final Uint8List pdfBytes = await ObservingPdfExporter.encodeBytes(data);
        expect(pdfBytes.length, greaterThan(1024));
        final String head = latin1.decode(pdfBytes.sublist(0, 8));
        final String tail = latin1.decode(
          pdfBytes.sublist(pdfBytes.length - 16),
        );
        expect(head, startsWith('%PDF-'));
        expect(tail, contains('%%EOF'));
      },
    );

    test(
      'embeds bundled TTF and NotoSerifTC fonts for Traditional Chinese PDF',
      () async {
        final TonightPlan plan = _buildPlan();
        final ObservingSheetData data = buildTestSheetData(
          plan: plan,
          equipmentLabel: '150 mm f/5 牛頓反射鏡 · 150 mm · 750 mm',
          scopeLabel: '全部可見目標',
          labels: testExportLabelsZhTw,
          preferChinese: true,
        );

        final PdfFontBundle fonts = _loadDiskFonts();
        final Uint8List pdfBytes = await ObservingPdfExporter.encodeBytes(
          data,
          fonts: fonts,
        );
        expect(pdfBytes.length, greaterThan(4096));
        expect(latin1.decode(pdfBytes.sublist(0, 8)), startsWith('%PDF-'));
        expect(
          latin1.decode(pdfBytes.sublist(pdfBytes.length - 16)),
          contains('%%EOF'),
        );
      },
    );

    test('paginates cleanly across multiple pages for large lists', () async {
      final TonightPlan plan = _buildPlan();
      final List<ExportTargetRow> manyRows = <ExportTargetRow>[
        for (int i = 1; i <= 48; i++)
          ExportTargetRow(
            scheduleOrder: i <= 10 ? i : null,
            designation: 'M$i',
            secondaryDesignation: 'NGC ${1000 + i}',
            name: 'Target $i',
            objectType: 'Open cluster',
            constellation: 'Ori',
            magnitude: 3.0 + (i % 7) * 0.5,
            raJ2000: '05h 35m 17.3s',
            decJ2000: '+22° 00′ 52″',
            raDeg: 83.8221,
            decDeg: 22.0144,
            scheduledWindow: i <= 10 ? '21:00–21:15' : null,
            bestTime: '22:30',
            altitudeDeg: 55.0,
            azimuthDeg: 180.0,
            compass: 'S',
            peakAltitudeDeg: 62.0,
            airmass: 1.13,
            score: 80 - (i % 30),
            visibleWindows: '20:30–02:10',
          ),
      ];
      final ObservingSheetData data = ObservingSheetData(
        plan: plan,
        equipmentLabel: '150 mm Newtonian',
        scopeLabel: 'All visible (48)',
        labels: testExportLabelsEn,
        rows: manyRows,
        generatedAtUtc: DateTime.utc(2026, 12, 14, 12),
      );

      final Uint8List pdfBytes = await ObservingPdfExporter.encodeBytes(data);
      final String raw = latin1.decode(pdfBytes, allowInvalid: true);
      expect(raw, startsWith('%PDF-'));
      // Expect multiple /Type /Page objects across the generated multi-page doc.
      final int pageMatches = RegExp(r'/Type\s*/Page\b').allMatches(raw).length;
      expect(pageMatches, greaterThanOrEqualTo(2));
    });

    test('handles empty list and polar-day plan without error', () async {
      final TonightPlan polarPlan = _buildPlan(
        site: _tromso(),
        date: const LocalDate(2026, 6, 21),
      );
      final ObservingSheetData emptyData = ObservingSheetData(
        plan: polarPlan,
        equipmentLabel: 'Default 80 mm refractor',
        scopeLabel: 'Current list (0)',
        labels: testExportLabelsEn,
        rows: const <ExportTargetRow>[],
        generatedAtUtc: DateTime.utc(2026, 6, 21, 12),
      );

      final Uint8List pdfBytes = await ObservingPdfExporter.encodeBytes(
        emptyData,
      );
      expect(latin1.decode(pdfBytes.sublist(0, 8)), startsWith('%PDF-'));
    });
  });

  group('FileExportWriter', () {
    test('writes atomically, creates nested directories, and never overwrites existing files', () async {
      final Directory tempRoot = await Directory.systemTemp.createTemp(
        'star_note_export_test_',
      );
      addTearDown(() async {
        if (tempRoot.existsSync()) {
          await tempRoot.delete(recursive: true);
        }
      });

      final String nestedDir =
          '${tempRoot.path}${Platform.pathSeparator}sub${Platform.pathSeparator}exports';
      final FileExportWriter writer = FileExportWriter();
      final TonightPlan plan = _buildPlan();
      final ObservingSheetData data = buildTestSheetData(
        plan: plan,
        equipmentLabel: '150 mm Newtonian',
        scopeLabel: 'All visible',
        labels: testExportLabelsEn,
      );

      final Uint8List csvBytes = ObservingCsvExporter.encodeBytes(data);
      final ExportWriteResult? first = await writer.write(
        directoryPath: nestedDir,
        fileName: 'tonight_plan.csv',
        bytes: csvBytes,
        format: ExportFormat.csv,
        targetCount: data.rows.length,
      );
      expect(first, isNotNull);
      final File written = File(first!.path);
      expect(written.existsSync(), isTrue);
      expect(File('${first.path}.tmp').existsSync(), isFalse);
      expect(written.readAsBytesSync(), equals(csvBytes));
      expect(first.byteCount, csvBytes.length);
      expect(first.targetCount, data.rows.length);

      // Writing with the same name must produce _2 instead of overwriting.
      final Uint8List secondBytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final ExportWriteResult? second = await writer.write(
        directoryPath: nestedDir,
        fileName: 'tonight_plan.csv',
        bytes: secondBytes,
        format: ExportFormat.csv,
        targetCount: 1,
      );
      expect(second, isNotNull);
      expect(second!.path, endsWith('tonight_plan_2.csv'));
      expect(File(first.path).readAsBytesSync(), equals(csvBytes));
      expect(File(second.path).readAsBytesSync(), equals(secondBytes));
    });

    test('uses redirected Windows Documents folder from documentsDirectoryProvider', () async {
      if (!Platform.isWindows) {
        return;
      }
      final FileExportWriter writer = FileExportWriter(
        documentsDirectoryProvider: () async => r'D:\OneDrive\Documents',
      );
      expect(
        await writer.defaultDirectoryPath(),
        r'D:\OneDrive\Documents\Star Note',
      );
    });

    test('rejects empty directory or invalid filename', () async {
      final FileExportWriter writer = FileExportWriter();
      await expectLater(
        writer.write(
          directoryPath: '   ',
          fileName: 'ok.csv',
          bytes: Uint8List(4),
          format: ExportFormat.csv,
          targetCount: 0,
        ),
        throwsA(isA<FileSystemException>()),
      );
      await expectLater(
        writer.write(
          directoryPath: Directory.systemTemp.path,
          fileName: '...',
          bytes: Uint8List(4),
          format: ExportFormat.csv,
          targetCount: 0,
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('AndroidSafExportWriter', () {
    const MethodChannel testChannel = MethodChannel('io.starnote/export_test');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, null);
    });

    test('saves document via SAF channel and returns display name', () async {
      MethodCall? receivedCall;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (MethodCall call) async {
            receivedCall = call;
            return <String, String>{
              'uri': 'content://com.android.externalstorage.documents/doc/1',
              'displayName': 'star-note_2026-12-14.pdf',
            };
          });

      final AndroidSafExportWriter writer = AndroidSafExportWriter(
        channel: testChannel,
      );
      expect(writer.picksDestinationAtSave, isTrue);
      expect(await writer.defaultDirectoryPath(), isNull);

      final Uint8List payload = Uint8List.fromList(<int>[
        0x25,
        0x50,
        0x44,
        0x46,
      ]);
      final ExportWriteResult? result = await writer.write(
        directoryPath: '',
        fileName: 'star-note_2026-12-14.pdf',
        bytes: payload,
        format: ExportFormat.pdf,
        targetCount: 5,
      );

      expect(receivedCall?.method, 'saveDocument');
      final Map<Object?, Object?> args =
          receivedCall!.arguments as Map<Object?, Object?>;
      expect(args['fileName'], 'star-note_2026-12-14.pdf');
      expect(args['mimeType'], 'application/pdf');
      expect(args['bytes'], equals(payload));

      expect(result, isNotNull);
      expect(result!.path, 'star-note_2026-12-14.pdf');
      expect(result.byteCount, 4);
      expect(result.format, ExportFormat.pdf);
      expect(result.targetCount, 5);
    });

    test('keeps .sol and .skylist from gaining a second extension', () async {
      final List<Object?> types = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (MethodCall call) async {
            types.add((call.arguments as Map<Object?, Object?>)['mimeType']);
            return null;
          });
      final AndroidSafExportWriter writer = AndroidSafExportWriter(
        channel: testChannel,
      );
      for (final (String name, ExportFormat format) in <(String, ExportFormat)>[
        ('a.sol', ExportFormat.stellarium),
        ('a.skylist', ExportFormat.skysafari),
      ]) {
        await writer.write(
          directoryPath: '',
          fileName: name,
          bytes: Uint8List(1),
          format: format,
          targetCount: 1,
        );
      }
      expect(types, everyElement('application/octet-stream'));
      expect(types, hasLength(2));
    });

    test('returns null without error when user cancels SAF picker', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (MethodCall call) async {
            return null;
          });

      final AndroidSafExportWriter writer = AndroidSafExportWriter(
        channel: testChannel,
      );
      final ExportWriteResult? result = await writer.write(
        directoryPath: '',
        fileName: 'tonight.csv',
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        format: ExportFormat.csv,
        targetCount: 2,
      );
      expect(result, isNull);
    });

    test('propagates PlatformException when SAF write fails', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (MethodCall call) async {
            throw PlatformException(
              code: 'write_failed',
              message: 'Storage full',
            );
          });

      final AndroidSafExportWriter writer = AndroidSafExportWriter(
        channel: testChannel,
      );
      await expectLater(
        writer.write(
          directoryPath: '',
          fileName: 'tonight.csv',
          bytes: Uint8List.fromList(<int>[1, 2, 3]),
          format: ExportFormat.csv,
          targetCount: 2,
        ),
        throwsA(isA<PlatformException>()),
      );
    });
  });
}
