// The packed SQLite catalog must hold exactly what the reviewed JSON sources
// hold, and must refuse to open when its schema version is not ours.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/data/catalog_database.dart';

typedef _Rec = Map<String, Object?>;

List<_Rec> _objects(String path) =>
    ((jsonDecode(File(path).readAsStringSync())
                as Map<String, Object?>)['objects']!
            as List<Object?>)
        .cast<_Rec>();

double? _real(_Rec r, String key) => (r[key] as num?)?.toDouble();

Uint8List _assetBytes() => File(CatalogDatabase.assetPath).readAsBytesSync();

/// Copy of [bytes] with the SQLite header's user_version (offset 60, big-endian) replaced.
Uint8List _withUserVersion(Uint8List bytes, int version) {
  final Uint8List copy = Uint8List.fromList(bytes);
  ByteData.sublistView(copy).setUint32(60, version);
  return copy;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Each CatalogDatabase has its own in-memory file and executor, so drift's
  // "same database class opened twice" warning does not apply here.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('bundled catalog', () {
    late CatalogDatabase db;
    setUpAll(() => db = CatalogDatabase.fromBytes(_assetBytes()));
    tearDownAll(() => db.close());

    test('records its versions and counts', () async {
      final CatalogInfo info = await db.info();
      expect(info.schemaVersion, CatalogDatabase.expectedSchemaVersion);
      expect(info.dataVersion, matches(RegExp(r'^[0-9a-f]{16}$')));
      expect(info.dsoCount, await db.dso.count().getSingle());
      expect(info.starCount, await db.star.count().getSingle());
    });

    test('dso table matches dso.json field by field', () async {
      final List<_Rec> json = _objects('assets/data/dso.json');
      final Map<String, DsoRow> rows = <String, DsoRow>{
        for (final DsoRow r in await db.select(db.dso).get()) r.id: r,
      };
      expect(rows.length, json.length);
      for (final _Rec j in json) {
        final DsoRow r = rows[j['id']]!;
        final String why = j['id']! as String;
        expect(r.des, j['des'], reason: why);
        expect(r.messier, j['m'], reason: why);
        expect(r.caldwell, j['c'], reason: why);
        expect(r.type, j['type'], reason: why);
        expect(r.ra, _real(j, 'ra'), reason: why);
        expect(r.dec, _real(j, 'dec'), reason: why);
        expect(r.con, j['con'], reason: why);
        expect(r.maj, _real(j, 'maj'), reason: why);
        expect(r.min, _real(j, 'min'), reason: why);
        expect(r.pa, _real(j, 'pa'), reason: why);
        expect(r.vmag, _real(j, 'vmag'), reason: why);
        expect(r.bmag, _real(j, 'bmag'), reason: why);
        expect(r.sb, _real(j, 'sb'), reason: why);
        expect(r.hubble, j['hubble'], reason: why);
        expect(r.names, j['names'], reason: why);
        expect(r.zh, j['zh'], reason: why);
        expect(r.zhAlt, j['zhAlt'], reason: why);
        expect(r.zhDraft, j['zhDraft'] ?? false, reason: why);
      }
    });

    test('star table matches stars.json field by field', () async {
      final List<_Rec> json = _objects('assets/data/stars.json');
      final Map<int, StarRow> rows = <int, StarRow>{
        for (final StarRow r in await db.select(db.star).get()) r.id: r,
      };
      expect(rows.length, json.length);
      for (final _Rec j in json) {
        final StarRow r = rows[j['id']]!;
        final String why = 'HYG ${j['id']}';
        expect(r.hip, j['hip'], reason: why);
        expect(r.hr, j['hr'], reason: why);
        expect(r.hd, j['hd'], reason: why);
        expect(r.name, j['name'], reason: why);
        expect(r.bayer, j['bayer'], reason: why);
        expect(r.flam, j['flam'], reason: why);
        expect(r.con, j['con'], reason: why);
        expect(r.ra, _real(j, 'ra'), reason: why);
        expect(r.dec, _real(j, 'dec'), reason: why);
        expect(r.mag, _real(j, 'mag'), reason: why);
        expect(r.sp, j['sp'], reason: why);
        expect(r.bv, _real(j, 'bv'), reason: why);
        expect(r.pmra, _real(j, 'pmra'), reason: why);
        expect(r.pmdec, _real(j, 'pmdec'), reason: why);
        expect(r.variable, j['var'], reason: why);
        expect(r.zh, j['zh'], reason: why);
        expect(r.zhAlt, j['zhAlt'], reason: why);
        expect(r.zhDraft, j['zhDraft'] ?? false, reason: why);
      }
    });

    test('double_star table matches doubles.json field by field', () async {
      final List<_Rec> json = _objects('assets/data/doubles.json');
      final Map<String, DoubleStarRow> rows = <String, DoubleStarRow>{
        for (final DoubleStarRow r in await db.select(db.doubleStar).get())
          r.id: r,
      };
      expect(rows.length, json.length);
      for (final _Rec j in json) {
        final String why = j['id']! as String;
        final DoubleStarRow r = rows[why]!;
        expect(r.wds, j['wds'], reason: why);
        expect(r.disc, j['disc'], reason: why);
        expect(r.comp, j['comp'], reason: why);
        expect(r.ra, _real(j, 'ra'), reason: why);
        expect(r.dec, _real(j, 'dec'), reason: why);
        expect(r.mag1, _real(j, 'mag1'), reason: why);
        expect(r.mag2, _real(j, 'mag2'), reason: why);
        expect(r.sep, _real(j, 'sep'), reason: why);
        expect(r.pa, _real(j, 'pa'), reason: why);
        expect(r.year, j['year'], reason: why);
        expect(r.sp, j['sp'], reason: why);
      }
    });

    test('variable_star table matches variables.json field by field', () async {
      final List<_Rec> json = _objects('assets/data/variables.json');
      final Map<String, VariableStarRow> rows = <String, VariableStarRow>{
        for (final VariableStarRow r in await db.select(db.variableStar).get())
          r.id: r,
      };
      expect(rows.length, json.length);
      for (final _Rec j in json) {
        final String why = j['id']! as String;
        final VariableStarRow r = rows[why]!;
        expect(r.name, j['name'], reason: why);
        expect(r.type, j['type'], reason: why);
        expect(r.ra, _real(j, 'ra'), reason: why);
        expect(r.dec, _real(j, 'dec'), reason: why);
        expect(r.maxMag, _real(j, 'max'), reason: why);
        expect(r.minMag, _real(j, 'min'), reason: why);
        expect(r.period, _real(j, 'period'), reason: why);
        expect(r.epoch, _real(j, 'epoch'), reason: why);
        expect(r.sp, j['sp'], reason: why);
      }
    });

    test(
      'double and variable stars come brightest first within limit',
      () async {
        final List<DoubleStarRow> doubles = await db.doubleStarsBrighterThan(
          3.5,
        );
        expect(doubles.first.disc, 'AGC 1'); // Sirius
        expect(
          doubles.any(
            (DoubleStarRow d) => d.disc == 'STFA 43' && d.sep == 34.3,
          ),
          isTrue, // Albireo
        );
        for (int i = 1; i < doubles.length; i++) {
          expect(doubles[i].mag1, inInclusiveRange(doubles[i - 1].mag1, 3.5));
        }
        final List<VariableStarRow> variables = await db
            .variableStarsBrighterThan(2.5);
        expect(
          variables.map((VariableStarRow v) => v.name),
          contains('bet Per'),
        );
        for (int i = 1; i < variables.length; i++) {
          expect(
            variables[i].maxMag,
            inInclusiveRange(variables[i - 1].maxMag, 2.5),
          );
        }
      },
    );

    test('Messier and Caldwell lookups', () async {
      final DsoRow? m42 = await db.messierObject(42);
      expect(m42?.id, 'NGC1976');
      expect(m42?.zh, isNotNull);
      expect((await db.messierObject(102))?.id, 'NGC5866');
      expect(await db.messierObject(111), isNull);
      expect((await db.caldwellObject(14))?.id, isNotNull);
    });

    test('bright stars come brightest first', () async {
      final List<StarRow> stars = await db.starsBrighterThan(1.0);
      expect(stars.first.name, 'Sirius');
      expect(stars.every((StarRow s) => s.mag <= 1.0), isTrue);
      for (int i = 1; i < stars.length; i++) {
        expect(stars[i].mag, greaterThanOrEqualTo(stars[i - 1].mag));
      }
    });

    test(
      'spectral types that contradict the star colour are corrected',
      () async {
        final Map<String?, String?> types = <String?, String?>{
          for (final StarRow s in await db.starsBrighterThan(3.6)) s.name: s.sp,
        };
        expect(types['Capella'], startsWith('G'));
        expect(types['Dubhe'], startsWith('K'));
        expect(types['Almach'], startsWith('K'));
        expect(types['Izar'], startsWith('K'));
        expect(types['Mebsuta'], startsWith('G'));
        expect(types['Sadalbari'], startsWith('G'));
      },
    );

    test('is read-only', () async {
      await expectLater(
        db.customStatement("DELETE FROM meta WHERE key = 'epoch'"),
        throwsA(anything),
      );
    });
  });

  test('loads through the asset bundle', () async {
    final CatalogDatabase db = await CatalogDatabase.openAsset();
    addTearDown(db.close);
    expect((await db.messierObject(31))?.id, 'NGC0224');
  });

  test('several catalogs can be open at once', () async {
    final CatalogDatabase a = CatalogDatabase.fromBytes(_assetBytes());
    final CatalogDatabase b = CatalogDatabase.fromBytes(_assetBytes());
    addTearDown(a.close);
    addTearDown(b.close);
    expect((await a.info()).dataVersion, (await b.info()).dataVersion);
  });

  group('refuses a catalog with another schema version', () {
    for (final int version in <int>[
      0,
      CatalogDatabase.expectedSchemaVersion + 1,
    ]) {
      test('user_version $version', () async {
        final CatalogDatabase db = CatalogDatabase.fromBytes(
          _withUserVersion(_assetBytes(), version),
        );
        addTearDown(db.close);
        await expectLater(db.info(), throwsA(isA<CatalogVersionException>()));
      });
    }
  });
}
