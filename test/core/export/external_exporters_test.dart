import 'dart:convert' show jsonDecode, utf8;
import 'dart:io' show File;
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/export/export.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/tonight/export_dialog.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';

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
    candidates: <CatalogCandidate>[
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
        raHours: 5.5881,
        decDeg: -5.3911,
        photometry: TargetPhotometry(
          magnitude: 4.0,
          majorArcmin: 85,
          minorArcmin: 60,
        ),
        messierNumber: 42,
      ),
      const CatalogCandidate(
        id: 'NGC6720',
        designation: 'M57',
        secondaryDesignation: 'NGC 6720',
        englishName: 'Ring Nebula',
        chineseName: '環狀星雲',
        category: TargetCategory.nebula,
        dsoType: 'PN',
        constellation: 'Lyr',
        raHours: 18.8931,
        decDeg: 33.0292,
        photometry: TargetPhotometry(
          magnitude: 8.8,
          majorArcmin: 1.4,
          minorArcmin: 1.0,
        ),
        messierNumber: 57,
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
        raHours: 0.7123,
        decDeg: 41.2688,
        photometry: TargetPhotometry(
          magnitude: 3.4,
          majorArcmin: 178,
          minorArcmin: 63,
        ),
        messierNumber: 31,
      ),
      const CatalogCandidate(
        id: 'HIP91262',
        designation: 'HIP 91262',
        englishName: 'Vega',
        chineseName: '織女一',
        category: TargetCategory.star,
        constellation: 'Lyr',
        raHours: 18.6156,
        decDeg: 38.7837,
        photometry: TargetPhotometry(magnitude: 0.03),
      ),
      const CatalogCandidate(
        id: 'COMET_TEST',
        designation: 'C/2026 A1',
        englishName: 'Comet Test',
        chineseName: '測試彗星',
        category: TargetCategory.minorBody,
        dsoType: 'Comet',
        constellation: 'Ori',
        raHours: 5.5,
        decDeg: 10.0,
        photometry: TargetPhotometry(magnitude: 6.5),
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

ExportTargetRow _row({
  required String designation,
  required String name,
  required String objectType,
  ExportObjectKind? kind,
  String? secondaryDesignation,
  String? alternateName,
  String? constellation,
  double magnitude = 4.0,
  String raJ2000 = '05h 35m 17.3s',
  String decJ2000 = '-05° 23′ 28″',
  double? raDeg,
  double? decDeg,
  String? note,
}) => ExportTargetRow(
  designation: designation,
  secondaryDesignation: secondaryDesignation,
  name: name,
  alternateName: alternateName,
  objectType: objectType,
  kind: kind,
  constellation: constellation,
  magnitude: magnitude,
  raJ2000: raJ2000,
  decJ2000: decJ2000,
  raDeg: raDeg,
  decDeg: decDeg,
  bestTime: '22:00',
  altitudeDeg: 55,
  azimuthDeg: 180,
  compass: 'S',
  peakAltitudeDeg: 60,
  score: 90,
  note: note,
);

void main() {
  group('StellariumExporter', () {
    test('matches Stellarium 24.x ObsListDialog v2.0 schema fixture and omits site coordinates', () {
      final Map<String, Object?> fixture = jsonDecode(
        File('test/fixtures/stellarium_sol_schema.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final String fixtureOlud = fixture['defaultListOlud']! as String;
      final Map<String, Object?> fixtureLists =
          fixture['observingLists']! as Map<String, Object?>;
      final Map<String, Object?> fixtureList =
          fixtureLists[fixtureOlud]! as Map<String, Object?>;
      final Map<String, Object?> fixtureObj =
          (fixtureList['objects']! as List<Object?>).first!
              as Map<String, Object?>;

      final ObservingSheetData sheet = buildTestSheetData(
        plan: _buildSamplePlan(),
        equipmentLabel: '150 mm f/5',
        scopeLabel: 'All visible',
        labels: testExportLabelsEn,
      );

      final String raw = StellariumExporter.encodeString(sheet);
      final Map<String, Object?> decoded =
          jsonDecode(raw) as Map<String, Object?>;

      // Root keys match reference fixture exactly.
      expect(decoded.keys.toSet(), fixture.keys.toSet());
      expect(decoded['shortName'], 'Observing list for Stellarium');
      expect(decoded['version'], '2.0');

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

      // List keys match reference fixture exactly.
      final Map<String, Object?> list = lists[olud]! as Map<String, Object?>;
      expect(list.keys.toSet(), fixtureList.keys.toSet());
      expect(list['name'], contains('2026-12-14'));
      expect(list['creation date'], '2026-12-14 12:00:00');
      expect(list['last edit'], '2026-12-14 12:00:00');

      final List<Object?> objects = list['objects']! as List<Object?>;
      expect(objects.length, sheet.rows.length);

      // Every object matches reference fixture key set and never leaks coordinates.
      for (final Object? rawObj in objects) {
        final Map<String, Object?> obj = rawObj! as Map<String, Object?>;
        expect(obj.keys.toSet(), fixtureObj.keys.toSet());
        expect(obj['location'], '');
        expect(obj.containsKey('latitude'), isFalse);
        expect(obj.containsKey('longitude'), isFalse);
        expect(obj.containsKey('altitude'), isFalse);
      }

      // Raw JSON must not leak the observer's coordinates (25.033 / 121.565).
      expect(raw, isNot(contains('25.033')));
      expect(raw, isNot(contains('121.565')));

      final Map<String, Map<String, Object?>> byDesignation =
          <String, Map<String, Object?>>{
            for (final Object? o in objects)
              ((o! as Map<String, Object?>)['designation']! as String):
                  o as Map<String, Object?>,
          };
      expect(byDesignation.keys, containsAll(<String>['M 42', 'M 31']));
      expect(byDesignation['M 42']!['type'], 'Nebula');
      expect(byDesignation['M 42']!['constellation'], 'Ori');
      expect(byDesignation['M 42']!['isVisibleMarker'], isFalse);

      // Deterministic across repeated exports.
      expect(StellariumExporter.encodeString(sheet), raw);
      expect(utf8.decode(StellariumExporter.encodeBytes(sheet)), raw);
    });

    test('stars go out under a number Stellarium can look up', () {
      List<String> designations(List<ExportTargetRow> rows) {
        final Map<String, Object?> root = jsonDecode(
          StellariumExporter.encodeString(_sheetWithRows(rows)),
        ) as Map<String, Object?>;
        final Map<String, Object?> list =
            (root['observingLists']! as Map<String, Object?>).values.single!
                as Map<String, Object?>;
        return <String>[
          for (final Object? o in list['objects']! as List<Object?>)
            (o! as Map<String, Object?>)['designation']! as String,
        ];
      }

      ExportTargetRow star(String des, {String? second, String name = ''}) =>
          _row(
            designation: des,
            secondaryDesignation: second,
            name: name,
            objectType: 'Star',
            kind: ExportObjectKind.star,
          );
      expect(
        designations(<ExportTargetRow>[
          star('Alp Cyg', second: 'HR 7924', name: 'Deneb'),
          star('HIP 91262', name: 'Vega'),
          star('Alp Cyg', name: 'Deneb'),
        ]),
        <String>['HR 7924', 'HIP 91262', 'Deneb'],
      );
    });

    test('maps ExportObjectKind to Stellarium type classes', () {
      expect(
        StellariumExporter.stellariumObjectType(
          _row(
            designation: 'Jupiter',
            name: 'Jupiter',
            objectType: 'Planet',
            kind: ExportObjectKind.solarSystem,
          ),
        ),
        'Planet',
      );
      expect(
        StellariumExporter.stellariumObjectType(
          _row(
            designation: 'HIP 91262',
            name: '織女一',
            objectType: '亮星',
            kind: ExportObjectKind.star,
          ),
        ),
        'Star',
      );
      expect(
        StellariumExporter.stellariumObjectType(
          _row(
            designation: 'M57',
            name: '環狀星雲',
            objectType: '行星狀星雲',
            kind: ExportObjectKind.deepSky,
          ),
        ),
        'Nebula',
      );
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
      final ObservingSheetData sheet = _sheetWithRows(<ExportTargetRow>[
        _row(
          designation: 'M42',
          secondaryDesignation: 'NGC1976',
          name: 'Orion Nebula',
          objectType: 'nebula',
          kind: ExportObjectKind.deepSky,
          note: 'Line one\nLine two\r\nLine three',
        ),
        _row(
          designation: 'Vega',
          name: 'Vega',
          objectType: 'star',
          kind: ExportObjectKind.star,
          magnitude: 0.0,
          raJ2000: '18h 36m 56.3s',
          decJ2000: '+38° 47′ 01″',
        ),
        _row(
          designation: 'Jupiter',
          name: 'Jupiter',
          objectType: 'planet',
          kind: ExportObjectKind.solarSystem,
          magnitude: -2.5,
          raJ2000: '07h 00m 00.0s',
          decJ2000: '+22° 00′ 00″',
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

    test('spells names the way lists written by SkySafari do', () {
      List<String> ids(
        String designation,
        String name,
        ExportObjectKind kind, [
        String? secondary,
      ]) =>
          SkySafariExporter.encodeString(
                _sheetWithRows(<ExportTargetRow>[
                  _row(
                    designation: designation,
                    secondaryDesignation: secondary,
                    name: name,
                    objectType: '',
                    kind: kind,
                  ),
                ]),
              )
              .split('\n')
              .map((String l) => l.trim())
              .where(
                (String l) =>
                    l.startsWith('CatalogNumber=') ||
                    l.startsWith('CommonName='),
              )
              .toList();

      expect(ids('Alp Cyg', '天津四', ExportObjectKind.star, 'HR 7924'), <String>[
        r'CatalogNumber=$a Cyg',
        'CatalogNumber=HR 7924',
        'CommonName=天津四',
      ]);
      expect(SkySafariExporter.bayerCatalogNumber('Alp-2 Lib'), r'$a2 Lib');
      expect(SkySafariExporter.bayerCatalogNumber('Eta UMa'), r'$h UMa');
      expect(SkySafariExporter.bayerCatalogNumber('The Cen'), r'$q Cen');
      // No known code, or not a Bayer designation: left alone.
      for (final String other in <String>[
        'Del Cas',
        'HR 39',
        'AGC 1',
        'UV Cet',
      ]) {
        expect(SkySafariExporter.bayerCatalogNumber(other), isNull);
      }
      expect(ids('Del Cas', '閣道三', ExportObjectKind.star, 'HR 403'), <String>[
        'CatalogNumber=Del Cas',
        'CatalogNumber=HR 403',
        'CommonName=閣道三',
      ]);

      // Solar system bodies go by name, in English whatever the app language.
      expect(ids('♃', '木星', ExportObjectKind.solarSystem), <String>[
        'CommonName=Jupiter',
        'CommonName=木星',
      ]);
      expect(ids('(1) Ceres', 'Ceres', ExportObjectKind.solarSystem), <String>[
        'CatalogNumber=1',
        'CommonName=Ceres',
      ]);
      expect(
        ids('C/2026 A1', 'C/2026 A1 (Test)', ExportObjectKind.solarSystem),
        <String>['CommonName=C/2026 A1', 'CommonName=C/2026 A1 (Test)'],
      );
    });

    test('classifies planetary nebulae, Chinese stars, and comets correctly even when kind is null', () {
      expect(
        SkySafariExporter.objectTypeCode(
          _row(
            designation: 'M57',
            name: 'Ring Nebula',
            objectType: 'Planetary nebula',
          ),
        ),
        4,
      );
      expect(
        SkySafariExporter.objectTypeCode(
          _row(designation: 'M57', name: '環狀星雲', objectType: '行星狀星雲'),
        ),
        4,
      );
      expect(
        SkySafariExporter.objectTypeCode(
          _row(designation: 'HIP 91262', name: '織女一', objectType: '亮星'),
        ),
        2,
      );
      expect(
        SkySafariExporter.objectTypeCode(
          _row(
            designation: 'C/2026 A1',
            name: 'Comet Test',
            objectType: 'Comet',
          ),
        ),
        1,
      );
      expect(
        SkySafariExporter.objectTypeCode(
          _row(designation: 'C/2026 A1', name: '測試彗星', objectType: '彗星'),
        ),
        1,
      );
      // Solar symbols and Sun/Moon designations match as solar system.
      for (final String desig in const <String>[
        'Sun',
        'Moon',
        '☉',
        '☽',
        '太陽',
        '月球',
      ]) {
        expect(
          SkySafariExporter.objectTypeCode(
            _row(designation: desig, name: desig, objectType: 'Body'),
          ),
          1,
          reason: 'designation $desig should map to solar system',
        );
      }
      // Standalone word "moon" in objectType matches, but substrings do not.
      expect(
        SkySafariExporter.objectTypeCode(
          _row(designation: 'Io', name: 'Io', objectType: 'Jovian moon'),
        ),
        1,
      );
      expect(
        SkySafariExporter.objectTypeCode(
          _row(
            designation: 'NGC 6888',
            name: 'Crescent Nebula',
            objectType: 'Halfmoon nebula',
          ),
        ),
        4,
      );
      expect(
        SkySafariExporter.objectTypeCode(
          _row(designation: 'M31', name: '仙女座星系', objectType: '太陽系外星系'),
        ),
        4,
      );
    });

    test('produces identical ObjectID codes for English and Traditional Chinese localized sheets', () {
      final TonightPlan plan = _buildSamplePlan();
      final List<PlannedTarget> targets = plan.targets;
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

      const Locale enLocale = Locale('en');
      const Locale zhLocale = Locale('zh', 'TW');
      final ObservingSheetData enSheet = buildLocalizedSheetData(
        plan: plan,
        targets: targets,
        equipmentBook: eqBook,
        scopeLabel: 'All',
        l10n: lookupAppLocalizations(enLocale),
        locale: enLocale,
        generatedAtUtc: DateTime.utc(2026, 12, 14, 12),
      );
      final ObservingSheetData zhSheet = buildLocalizedSheetData(
        plan: plan,
        targets: targets,
        equipmentBook: eqBook,
        scopeLabel: '全部',
        l10n: lookupAppLocalizations(zhLocale),
        locale: zhLocale,
        generatedAtUtc: DateTime.utc(2026, 12, 14, 12),
      );

      final List<String> enIds = SkySafariExporter.encodeString(enSheet)
          .split('\n')
          .where((String l) => l.trim().startsWith('ObjectID='))
          .toList();
      final List<String> zhIds = SkySafariExporter.encodeString(zhSheet)
          .split('\n')
          .where((String l) => l.trim().startsWith('ObjectID='))
          .toList();

      expect(enIds, isNotEmpty);
      expect(zhIds, equals(enIds));

      // Spot-check M57 (planetary nebula) -> 4, Vega (star) -> 2,
      // Jupiter & comet -> 1 in both locales.
      final Map<String, int> zhCodeByDesig = <String, int>{
        for (final ExportTargetRow r in zhSheet.rows)
          SkySafariExporter.normalizeCatalogName(r.designation):
              SkySafariExporter.objectTypeCode(r),
      };
      expect(zhCodeByDesig['M 57'], 4);
      expect(zhCodeByDesig['M 42'], 4);
      expect(zhCodeByDesig['M 31'], 4);
      expect(zhCodeByDesig['HIP 91262'], 2);
      expect(zhCodeByDesig['Jupiter'], 1);
      expect(zhCodeByDesig['C/2026 A1'], 1);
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
        final ExportTargetRow row = _row(
          designation: 'M42',
          name: 'Orion Nebula',
          objectType: 'nebula',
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
    test('matches N.I.N.A. Advanced Sequencer JSON fixture with ObservableCollection wrappers', () {
      final Map<String, Object?> fixture = jsonDecode(
        File('test/fixtures/nina_sequence_schema.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final Map<String, Object?> fixtureItems =
          fixture['Items']! as Map<String, Object?>;
      final Map<String, Object?> fixtureDso =
          (fixtureItems[r'$values']! as List<Object?>).first!
              as Map<String, Object?>;
      final Map<String, Object?> fixtureTarget =
          fixtureDso['Target']! as Map<String, Object?>;
      final Map<String, Object?> fixtureCoords =
          fixtureTarget['InputCoordinates']! as Map<String, Object?>;

      final ObservingSheetData sheet = buildTestSheetData(
        plan: _buildSamplePlan(),
        equipmentLabel: '150 mm f/5',
        scopeLabel: 'All visible',
        labels: testExportLabelsEn,
      );

      final String raw = NinaExporter.encodeSequenceJson(sheet);
      final Map<String, Object?> decoded =
          jsonDecode(raw) as Map<String, Object?>;

      // Root keys and $type match fixture.
      expect(decoded.keys.toSet(), fixture.keys.toSet());
      expect(decoded[r'$type'], fixture[r'$type']);
      expect(decoded['Parent'], isNull);

      // Conditions, Items, Triggers use ObservableCollection + $values.
      for (final String key in const <String>[
        'Conditions',
        'Items',
        'Triggers',
      ]) {
        final Map<String, Object?> col = decoded[key]! as Map<String, Object?>;
        final Map<String, Object?> refCol =
            fixture[key]! as Map<String, Object?>;
        expect(col.keys.toSet(), refCol.keys.toSet());
        expect(col[r'$type'], refCol[r'$type']);
        expect(col[r'$values'], isA<List<Object?>>());
      }

      final List<Object?> items =
          (decoded['Items']! as Map<String, Object?>)[r'$values']!
              as List<Object?>;
      expect(items.length, sheet.rows.length);

      final Map<String, Object?> m42Container = items
          .cast<Map<String, Object?>>()
          .firstWhere(
            (Map<String, Object?> c) =>
                (c['Target']! as Map<String, Object?>)['TargetName'] == 'M42',
          );
      expect(m42Container.keys.toSet(), fixtureDso.keys.toSet());
      expect(m42Container[r'$type'], fixtureDso[r'$type']);
      expect(m42Container['Parent'], <String, Object?>{
        r'$ref': decoded[r'$id'],
      });

      final Map<String, Object?> target =
          m42Container['Target']! as Map<String, Object?>;
      expect(target.keys.toSet(), fixtureTarget.keys.toSet());
      expect(target[r'$type'], fixtureTarget[r'$type']);

      final Map<String, Object?> coords =
          target['InputCoordinates']! as Map<String, Object?>;
      expect(coords.keys.toSet(), fixtureCoords.keys.toSet());
      expect(coords[r'$type'], fixtureCoords[r'$type']);
      expect(coords['RAHours'], 5);
      expect(coords['RAMinutes'], 35);
      expect(coords['NegativeDec'], isTrue);
      // DecDegrees is signed (-5 for M42 at -5°23′).
      expect(coords['DecDegrees'], -5);
      expect(coords['DecMinutes'], 23);

      // NegativeDec must appear before DecDegrees in JSON key order.
      final List<String> coordKeys = coords.keys.toList();
      expect(
        coordKeys.indexOf('NegativeDec'),
        lessThan(coordKeys.indexOf('DecDegrees')),
      );
      expect(utf8.decode(NinaExporter.encodeSequenceJsonBytes(sheet)), raw);
    });

    test('serializes -0.5 deg declination with NegativeDec=true before DecDegrees=0', () {
      final ObservingSheetData sheet = _sheetWithRows(<ExportTargetRow>[
        _row(
          designation: 'TEST-NEG0',
          name: 'Near Equator South',
          objectType: 'nebula',
          raDeg: 90.0,
          decDeg: -0.5,
        ),
      ]);

      final String raw = NinaExporter.encodeSequenceJson(sheet);
      final Map<String, Object?> decoded =
          jsonDecode(raw) as Map<String, Object?>;
      final List<Object?> items =
          (decoded['Items']! as Map<String, Object?>)[r'$values']!
              as List<Object?>;
      final Map<String, Object?> container =
          items.single! as Map<String, Object?>;
      final Map<String, Object?> coords =
          (container['Target']! as Map<String, Object?>)['InputCoordinates']!
              as Map<String, Object?>;

      expect(coords['RAHours'], 6);
      expect(coords['RAMinutes'], 0);
      expect(coords['RASeconds'], 0.0);
      expect(coords['NegativeDec'], isTrue);
      expect(coords['DecDegrees'], 0);
      expect(coords['DecMinutes'], 30);
      expect(coords['DecSeconds'], 0.0);
      expect(
        raw.indexOf('"NegativeDec"'),
        lessThan(raw.indexOf('"DecDegrees"')),
      );
    });

    test('round-trips signed DecDegrees through N.I.N.A. setter order within 1 arcsec', () {
      double decodeViaNinaSetters(Map<String, Object?> coords) {
        bool negativeDec = false;
        int decDegrees = 0;
        int decMinutes = 0;
        double decSeconds = 0.0;
        double dec = 0.0;

        void updateDec() {
          if (negativeDec) {
            dec = decDegrees - decMinutes / 60.0 - decSeconds / 3600.0;
          } else {
            dec = decDegrees + decMinutes / 60.0 + decSeconds / 3600.0;
          }
        }

        for (final MapEntry<String, Object?> entry in coords.entries) {
          switch (entry.key) {
            case 'NegativeDec':
              negativeDec = entry.value! as bool;
              updateDec();
            case 'DecDegrees':
              decDegrees = (entry.value! as num).toInt();
              updateDec();
            case 'DecMinutes':
              decMinutes = (entry.value! as num).toInt();
              updateDec();
            case 'DecSeconds':
              decSeconds = (entry.value! as num).toDouble();
              updateDec();
          }
        }
        return dec;
      }

      const List<double> testDeclinations = <double>[-5.391, -0.5, 22.0];
      final ObservingSheetData sheet = _sheetWithRows(<ExportTargetRow>[
        for (int i = 0; i < testDeclinations.length; i++)
          _row(
            designation: 'TEST-$i',
            name: 'Declination $i',
            objectType: 'nebula',
            raDeg: 83.822,
            decDeg: testDeclinations[i],
          ),
      ]);

      final Map<String, Object?> decoded = jsonDecode(
        NinaExporter.encodeSequenceJson(sheet),
      ) as Map<String, Object?>;
      final List<Object?> items =
          (decoded['Items']! as Map<String, Object?>)[r'$values']!
              as List<Object?>;

      for (int i = 0; i < testDeclinations.length; i++) {
        final Map<String, Object?> container =
            items[i]! as Map<String, Object?>;
        final Map<String, Object?> coords =
            (container['Target']! as Map<String, Object?>)['InputCoordinates']!
                as Map<String, Object?>;
        final double roundTripped = decodeViaNinaSetters(coords);
        expect(
          (roundTripped - testDeclinations[i]).abs(),
          lessThan(1.0 / 3600.0),
          reason: 'dec ${testDeclinations[i]} decoded as $roundTripped',
        );
      }
    });
  });

  group('ExportFileNamer extensions', () {
    test('swaps between csv, pdf, sol, skylist, and json cleanly', () {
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
          ExportFormat.ninaJson,
        ),
        'tonight.json',
      );
      expect(
        ExportFileNamer.normalizeFileName('tonight.json', ExportFormat.pdf),
        'tonight.pdf',
      );
    });
  });
}
