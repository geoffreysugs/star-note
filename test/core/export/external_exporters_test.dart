import 'dart:convert' show jsonDecode, utf8;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/export/export.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

import 'export_fixtures.dart';

TonightPlan _buildSamplePlan() {
  final ObservingSite site = ObservingSite(
    id: 'hehuan',
    name: 'Taipei Test',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 50,
    timeZoneId: 'Asia/Taipei',
  );
  return TonightPlanner.build(
    site: site,
    eveningDate: const LocalDate(2026, 12, 14),
    instrument: Instrument.telescope(apertureMm: 150),
    darkSky: SkyBrightness.fromBortle(4),
    candidates: const <CatalogCandidate>[
      CatalogCandidate(
        id: 'NGC1976',
        designation: 'M42',
        secondaryDesignation: 'NGC 1976',
        englishName: 'Orion Nebula',
        category: TargetCategory.nebula,
        dsoType: 'HII',
        constellation: 'Ori',
        raHours: 5.5881,
        decDeg: -5.3911,
        photometry: TargetPhotometry(
          magnitude: 4.0,
          majorArcmin: 85,
          minorArcmin: 60,
        ),
        messierNumber: 42,
      ),
      CatalogCandidate(
        id: 'NGC0224',
        designation: 'M31',
        secondaryDesignation: 'NGC 224',
        englishName: 'Andromeda Galaxy',
        category: TargetCategory.galaxy,
        dsoType: 'G',
        constellation: 'And',
        raHours: 0.7123,
        decDeg: 41.2688,
        photometry: TargetPhotometry(
          magnitude: 3.4,
          majorArcmin: 178,
          minorArcmin: 63,
        ),
        messierNumber: 31,
      ),
    ],
  );
}

ObservingSheetData _sheetWithRows(List<ExportTargetRow> rows) =>
    ObservingSheetData(
      plan: _buildSamplePlan(),
      equipmentLabel: '150 mm f/5',
      scopeLabel: 'Test list',
      labels: testExportLabelsEn,
      rows: rows,
      generatedAtUtc: DateTime.utc(2026, 12, 14, 12),
    );

void main() {
  group('StellariumExporter', () {
    test('encodes valid .sol JSON matching ObsListDialog schema', () {
      final ObservingSheetData sheet = buildTestSheetData(
        plan: _buildSamplePlan(),
        equipmentLabel: '150 mm f/5',
        scopeLabel: 'All visible (2)',
        labels: testExportLabelsEn,
      );

      final String raw = StellariumExporter.encodeString(sheet);
      final Map<String, Object?> decoded =
          jsonDecode(raw) as Map<String, Object?>;

      final String olud = decoded['defaultListOlud']! as String;
      expect(
        olud,
        matches(
          RegExp(
            r'^\{[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\}$',
          ),
        ),
      );

      final Map<String, Object?> lists =
          decoded['observingLists']! as Map<String, Object?>;
      expect(lists.containsKey(olud), isTrue);

      final Map<String, Object?> list = lists[olud]! as Map<String, Object?>;
      expect(list['name'], contains('2026-12-14'));
      expect(list['creation date'], '2026-12-14 12:00:00');
      expect(list['last edit'], '2026-12-14 12:00:00');

      final List<Object?> objects = list['objects']! as List<Object?>;
      expect(objects.length, sheet.rows.length);

      final Set<String> names = objects
          .map((Object? o) => (o! as Map<String, Object?>)['name']! as String)
          .toSet();
      expect(names, containsAll(<String>['M 42', 'M 31']));

      final Map<String, Object?> firstObj =
          objects.first! as Map<String, Object?>;
      expect(firstObj['planet'], 'Earth');
      expect(firstObj['useLocation'], isFalse);
      expect(firstObj['useTime'], isFalse);
      expect(firstObj['useFOV'], isFalse);
      expect(firstObj['useLandscape'], isFalse);
      // 2026-12-14 12:00:00 UTC corresponds to JD 2461389.0
      expect(firstObj['jd'], closeTo(2461389.0, 0.01));

      // Deterministic across repeated exports.
      expect(StellariumExporter.encodeString(sheet), raw);
      expect(utf8.decode(StellariumExporter.encodeBytes(sheet)), raw);
    });

    test('normalizes compact catalog designations', () {
      expect(StellariumExporter.normalizeCatalogName('M42'), 'M 42');
      expect(StellariumExporter.normalizeCatalogName('ngc7000'), 'NGC 7000');
      expect(StellariumExporter.normalizeCatalogName('IC1805'), 'IC 1805');
      expect(StellariumExporter.normalizeCatalogName('C20'), 'C 20');
      expect(StellariumExporter.normalizeCatalogName('Jupiter'), 'Jupiter');
    });

    test('handles empty target list cleanly', () {
      final ObservingSheetData empty = _sheetWithRows(
        const <ExportTargetRow>[],
      );
      final Map<String, Object?> decoded = jsonDecode(
        StellariumExporter.encodeString(empty),
      ) as Map<String, Object?>;
      final String olud = decoded['defaultListOlud']! as String;
      final Map<String, Object?> lists =
          decoded['observingLists']! as Map<String, Object?>;
      final Map<String, Object?> list = lists[olud]! as Map<String, Object?>;
      expect(list['objects'], isEmpty);
    });
  });

  group('SkySafariExporter', () {
    test('encodes v3.0 .skylist blocks with catalog IDs and type codes', () {
      final ObservingSheetData sheet = _sheetWithRows(const <ExportTargetRow>[
        ExportTargetRow(
          designation: 'M42',
          secondaryDesignation: 'NGC1976',
          name: 'Orion Nebula',
          objectType: 'nebula',
          magnitude: 4.0,
          raJ2000: '05h 35m 17.3s',
          decJ2000: '-05° 23′ 28″',
          bestTime: '22:00',
          altitudeDeg: 55,
          azimuthDeg: 180,
          compass: 'S',
          peakAltitudeDeg: 60,
          score: 90,
          note: 'Line one\nLine two\r\nLine three',
        ),
        ExportTargetRow(
          designation: 'Vega',
          name: 'Vega',
          objectType: 'star',
          magnitude: 0.0,
          raJ2000: '18h 36m 56.3s',
          decJ2000: '+38° 47′ 01″',
          bestTime: '19:30',
          altitudeDeg: 40,
          azimuthDeg: 300,
          compass: 'NW',
          peakAltitudeDeg: 75,
          score: 80,
        ),
        ExportTargetRow(
          designation: 'Jupiter',
          name: 'Jupiter',
          objectType: 'planet',
          magnitude: -2.5,
          raJ2000: '07h 00m 00.0s',
          decJ2000: '+22° 00′ 00″',
          bestTime: '23:00',
          altitudeDeg: 70,
          azimuthDeg: 160,
          compass: 'SSE',
          peakAltitudeDeg: 80,
          score: 95,
        ),
      ]);

      final String text = SkySafariExporter.encodeString(sheet);
      expect(text, startsWith('SkySafariObservingListVersion=3.0\n'));
      expect(text, contains('SortedBy=Default Order\n'));
      expect(text, contains('ObjectID=4,-1,-1\n'));
      expect(text, contains('CatalogNumber=M 42\n'));
      expect(text, contains('CatalogNumber=NGC 1976\n'));
      expect(text, contains('CommonName=Orion Nebula\n'));
      expect(text, contains('Comment=Line one Line two Line three\n'));
      expect(text, contains('ObjectID=2,-1,-1\n'));
      expect(text, contains('ObjectID=1,-1,-1\n'));
      expect(text, contains('DefaultIndex=0\n'));
      expect(text, contains('DefaultIndex=2\n'));
      expect('SkyObject=BeginObject'.allMatches(text).length, 3);
      expect('EndObject=SkyObject'.allMatches(text).length, 3);
      expect(utf8.decode(SkySafariExporter.encodeBytes(sheet)), text);
    });
  });

  group('NinaCoordinates', () {
    test(
      'converts positive, negative, and near-zero negative declinations',
      () {
        final NinaCoordinates m42 = NinaCoordinates.fromDegrees(
          raDeg: 5.5881 * 15.0,
          decDeg: -5.3911,
        );
        expect(m42.raHours, 5);
        expect(m42.raMinutes, 35);
        expect(m42.raSeconds, closeTo(17.16, 0.05));
        expect(m42.negativeDec, isTrue);
        expect(m42.decDegrees, 5);
        expect(m42.decMinutes, 23);
        expect(m42.decSeconds, closeTo(28.0, 0.2));

        final NinaCoordinates nearZeroNeg = NinaCoordinates.fromDegrees(
          raDeg: 0,
          decDeg: -0.5,
        );
        expect(nearZeroNeg.negativeDec, isTrue);
        expect(nearZeroNeg.decDegrees, 0);
        expect(nearZeroNeg.decMinutes, 30);
        expect(nearZeroNeg.decSeconds, 0.0);
      },
    );

    test(
      'carries rounding overflow without emitting 60 seconds or minutes',
      () {
        final NinaCoordinates carry = NinaCoordinates.fromDegrees(
          raDeg: 359.99999999,
          decDeg: 41.999999,
        );
        expect(carry.raHours, 0);
        expect(carry.raMinutes, 0);
        expect(carry.raSeconds, 0.0);
        expect(carry.decDegrees, 42);
        expect(carry.decMinutes, 0);
        expect(carry.decSeconds, 0.0);
      },
    );

    test(
      'falls back to parsing raJ2000/decJ2000 strings when degrees are null',
      () {
        const ExportTargetRow row = ExportTargetRow(
          designation: 'M42',
          name: 'Orion Nebula',
          objectType: 'nebula',
          magnitude: 4.0,
          raJ2000: '05h 35m 17.3s',
          decJ2000: '-05° 23′ 28″',
          bestTime: '22:00',
          altitudeDeg: 55,
          azimuthDeg: 180,
          compass: 'S',
          peakAltitudeDeg: 60,
          score: 90,
        );
        final NinaCoordinates coords = NinaCoordinates.fromRow(row);
        expect(coords.raHours, 5);
        expect(coords.raMinutes, 35);
        expect(coords.raSeconds, closeTo(17.3, 0.05));
        expect(coords.negativeDec, isTrue);
        expect(coords.decDegrees, 5);
        expect(coords.decMinutes, 23);
        expect(coords.decSeconds, closeTo(28.0, 0.2));
      },
    );
  });

  group('NinaExporter', () {
    test('encodes escaped legacy XML target list', () {
      final ObservingSheetData sheet = _sheetWithRows(const <ExportTargetRow>[
        ExportTargetRow(
          designation: 'NGC 1976',
          name: 'Orion & Trapezium <Core>',
          objectType: 'nebula',
          magnitude: 4.0,
          raJ2000: '05h 35m 17.3s',
          decJ2000: '-05° 23′ 28″',
          raDeg: 83.8221,
          decDeg: -5.3911,
          bestTime: '22:00',
          altitudeDeg: 55,
          azimuthDeg: 180,
          compass: 'S',
          peakAltitudeDeg: 60,
          score: 90,
        ),
      ]);

      final String xml = NinaExporter.encodeTargetListXml(sheet);
      expect(xml, startsWith('<?xml version="1.0" encoding="utf-8"?>'));
      expect(xml, contains('<ArrayOfCaptureSequenceViewModel'));
      expect(xml, contains('<CaptureSequenceViewModel>'));
      expect(
        xml,
        contains(
          '<TargetName>NGC 1976 - Orion &amp; Trapezium &lt;Core&gt;</TargetName>',
        ),
      );
      expect(xml, contains('<RAHours>5</RAHours>'));
      expect(xml, contains('<RAMinutes>35</RAMinutes>'));
      expect(xml, contains('<DecDegrees>5</DecDegrees>'));
      expect(xml, contains('<NegativeDec>true</NegativeDec>'));
      expect(xml, contains('<Exposures />'));
      expect(xml, contains('</ArrayOfCaptureSequenceViewModel>'));
      expect(utf8.decode(NinaExporter.encodeTargetListXmlBytes(sheet)), xml);
    });

    test('encodes valid Advanced Sequencer JSON template', () {
      final ObservingSheetData sheet = buildTestSheetData(
        plan: _buildSamplePlan(),
        equipmentLabel: '150 mm f/5',
        scopeLabel: 'All visible (2)',
        labels: testExportLabelsEn,
      );

      final String raw = NinaExporter.encodeSequenceJson(sheet);
      final Map<String, Object?> decoded =
          jsonDecode(raw) as Map<String, Object?>;

      expect(
        decoded[r'$type'],
        'NINA.Sequencer.Container.SequentialContainer, NINA.Sequencer',
      );
      final List<Object?> items = decoded['Items']! as List<Object?>;
      expect(items.length, sheet.rows.length);

      final Map<String, Object?> m42Container = items
          .cast<Map<String, Object?>>()
          .firstWhere(
            (Map<String, Object?> c) =>
                (c['Target']! as Map<String, Object?>)['TargetName'] == 'M42',
          );
      expect(
        m42Container[r'$type'],
        'NINA.Sequencer.Container.DeepSkyObjectContainer, NINA.Sequencer',
      );
      final Map<String, Object?> target =
          m42Container['Target']! as Map<String, Object?>;
      final Map<String, Object?> coords =
          target['InputCoordinates']! as Map<String, Object?>;
      expect(coords['Epoch'], 'J2000');
      expect(coords['RAHours'], 5);
      expect(coords['RAMinutes'], 35);
      expect(coords['NegativeDec'], isTrue);
      expect(coords['DecDegrees'], -5);
      expect(utf8.decode(NinaExporter.encodeSequenceJsonBytes(sheet)), raw);
    });
  });

  group('ExportFileNamer extensions', () {
    test('swaps between csv, pdf, sol, skylist, xml, and json cleanly', () {
      expect(
        ExportFileNamer.normalizeFileName(
          'tonight.csv',
          ExportFormat.stellarium,
        ),
        'tonight.sol',
      );
      expect(
        ExportFileNamer.normalizeFileName(
          'tonight.sol',
          ExportFormat.skysafari,
        ),
        'tonight.skylist',
      );
      expect(
        ExportFileNamer.normalizeFileName(
          'tonight.skylist',
          ExportFormat.ninaXml,
        ),
        'tonight.xml',
      );
      expect(
        ExportFileNamer.normalizeFileName('tonight.xml', ExportFormat.ninaJson),
        'tonight.json',
      );
      expect(
        ExportFileNamer.normalizeFileName('tonight.json', ExportFormat.pdf),
        'tonight.pdf',
      );
    });
  });
}
