// Read-only star / deep-sky catalog shipped as assets/data/catalog.sqlite.
//
// The file is produced by tool/catalog/build_sqlite.py from the reviewable JSON
// sources; the table definitions here must match its SCHEMA. Both sides carry
// the schema version (PRAGMA user_version), and opening a file with another
// version fails instead of reading misaligned columns.

import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:sqlite3/sqlite3.dart';
import 'package:typed_data/typed_buffers.dart';

part 'catalog_database.g.dart';

/// Stores a list of strings as a compact JSON array.
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<Object?>).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// Key/value facts about the packed catalog (versions, sources, counts).
@DataClassName('CatalogMetaRow')
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};

  @override
  bool get withoutRowId => true;
}

/// Deep-sky objects from OpenNGC (NGC, IC, and named addendum entries).
@DataClassName('DsoRow')
class Dso extends Table {
  /// OpenNGC name, e.g. `NGC0224`.
  TextColumn get id => text()();

  /// Display designation, e.g. `NGC 224`.
  TextColumn get des => text()();
  IntColumn get messier => integer().nullable()();
  IntColumn get caldwell => integer().nullable()();

  /// OpenNGC object type code (`G`, `OCl`, `GCl`, `PN`, `HII`, ...).
  TextColumn get type => text()();

  /// J2000 right ascension, degrees.
  RealColumn get ra => real()();

  /// J2000 declination, degrees.
  RealColumn get dec => real()();
  TextColumn get con => text()();

  /// Major / minor axis, arcminutes.
  RealColumn get maj => real().nullable()();
  RealColumn get min => real().nullable()();

  /// Position angle, degrees.
  RealColumn get pa => real().nullable()();
  RealColumn get vmag => real().nullable()();
  RealColumn get bmag => real().nullable()();

  /// Surface brightness as given by OpenNGC (B band), mag/arcsec².
  RealColumn get sb => real().nullable()();
  TextColumn get hubble => text().nullable()();
  TextColumn get names => text().map(const StringListConverter()).nullable()();
  TextColumn get zh => text().nullable()();
  TextColumn get zhAlt => text().map(const StringListConverter()).nullable()();

  /// True while the Chinese name still awaits human proofreading.
  BoolColumn get zhDraft => boolean()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Stars brighter than the HYG magnitude limit recorded in [Meta].
@DataClassName('StarRow')
class Star extends Table {
  /// HYG id.
  IntColumn get id => integer()();
  IntColumn get hip => integer().nullable()();
  IntColumn get hr => integer().nullable()();
  IntColumn get hd => integer().nullable()();
  TextColumn get name => text().nullable()();
  TextColumn get bayer => text().nullable()();
  IntColumn get flam => integer().nullable()();
  TextColumn get con => text().nullable()();

  /// J2000 right ascension, degrees.
  RealColumn get ra => real()();

  /// J2000 declination, degrees.
  RealColumn get dec => real()();

  /// Visual magnitude.
  RealColumn get mag => real()();

  /// Spectral type as given by HYG, e.g. `A0m...`.
  TextColumn get sp => text().nullable()();

  /// B−V colour index.
  RealColumn get bv => real().nullable()();

  /// Proper motion, mas/yr.
  RealColumn get pmra => real().nullable()();
  RealColumn get pmdec => real().nullable()();

  /// Variable star designation (`var` is reserved in Dart).
  TextColumn get variable => text().named('var').nullable()();
  TextColumn get zh => text().nullable()();
  TextColumn get zhAlt => text().map(const StringListConverter()).nullable()();
  BoolColumn get zhDraft => boolean()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Double-star pairs from the Washington Double Star Catalog.
@DataClassName('DoubleStarRow')
class DoubleStar extends Table {
  TextColumn get id => text()();

  /// WDS coordinate designation, e.g. `19307+2758`.
  TextColumn get wds => text()();

  /// Discoverer code, e.g. `STF 205`.
  TextColumn get disc => text()();

  /// Component letters, e.g. `AB`; `null` for a simple pair.
  TextColumn get comp => text().nullable()();

  /// J2000 position of the primary, degrees.
  RealColumn get ra => real()();
  RealColumn get dec => real()();

  /// Magnitudes of the two components.
  RealColumn get mag1 => real()();
  RealColumn get mag2 => real()();

  /// Latest measured separation, arcseconds.
  RealColumn get sep => real()();

  /// Latest measured position angle, degrees East of North.
  RealColumn get pa => real().nullable()();

  /// Year of that measurement.
  IntColumn get year => integer().nullable()();
  TextColumn get sp => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Bright variable stars from the AAVSO International Variable Star Index.
@DataClassName('VariableStarRow')
class VariableStar extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// VSX variability type, e.g. `M`, `DCEP`, `EA/SD`.
  TextColumn get type => text()();

  /// J2000 position, degrees.
  RealColumn get ra => real()();
  RealColumn get dec => real()();

  /// Brightest and faintest magnitude of the usual range.
  RealColumn get maxMag => real().named('max')();
  RealColumn get minMag => real().named('min')();

  /// Period, days.
  RealColumn get period => real().nullable()();

  /// Julian date of maximum light (of minimum for eclipsing and rotating
  /// types).
  RealColumn get epoch => real().nullable()();
  TextColumn get sp => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// The packed catalog does not match the code reading it.
class CatalogVersionException implements Exception {
  const CatalogVersionException(this.found, this.expected);

  final int found;
  final int expected;

  @override
  String toString() =>
      'CatalogVersionException: catalog schema $found, app expects $expected';
}

/// Versions recorded in the packed catalog.
typedef CatalogInfo = ({
  int schemaVersion,
  String dataVersion,
  int dsoCount,
  int starCount,
});

@DriftDatabase(tables: <Type>[Meta, Dso, Star, DoubleStar, VariableStar])
class CatalogDatabase extends _$CatalogDatabase {
  CatalogDatabase._(super.executor, this._vfs);

  /// Opens a catalog from the bytes of a SQLite file, entirely in memory.
  ///
  /// Assets cannot be opened in place, and copying to disk would need a
  /// platform plugin for the app directory plus stale-file handling; the file
  /// is a few MB, so it is served from memory through a private sqlite VFS.
  factory CatalogDatabase.fromBytes(Uint8List bytes) {
    final InMemoryFileSystem vfs = InMemoryFileSystem(
      name: 'star-note-catalog-${_vfsCounter++}',
    );
    vfs.fileData[_fileName] = Uint8Buffer()..addAll(bytes);
    sqlite3.registerVirtualFileSystem(vfs);
    final Database db;
    try {
      db = sqlite3.open(_fileName, vfs: vfs.name, mode: OpenMode.readOnly);
      // SQLite takes read-only-ness from the flags the VFS reports back, and
      // InMemoryFileSystem reports none, so OpenMode alone does not stop
      // writes. query_only does.
      db.execute('PRAGMA query_only = ON');
    } on Object {
      sqlite3.unregisterVirtualFileSystem(vfs);
      rethrow;
    }
    return CatalogDatabase._(NativeDatabase.opened(db), vfs);
  }

  /// Bumped together with SCHEMA_VERSION in tool/catalog/build_sqlite.py.
  static const int expectedSchemaVersion = 2;

  static const String assetPath = 'assets/data/catalog.sqlite';
  static const String _fileName = '/catalog.sqlite';
  static int _vfsCounter = 0;

  final InMemoryFileSystem _vfs;

  /// Loads the bundled catalog asset.
  static Future<CatalogDatabase> openAsset([AssetBundle? bundle]) async {
    final ByteData data = await (bundle ?? rootBundle).load(assetPath);
    return CatalogDatabase.fromBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }

  @override
  int get schemaVersion => expectedSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // The file is built offline and opened read-only; drift must never try to
    // create or migrate it. user_version 0 (no schema) or any other version
    // than ours means the wrong file is bundled.
    onCreate: (Migrator m) async =>
        throw const CatalogVersionException(0, expectedSchemaVersion),
    onUpgrade: (Migrator m, int from, int to) async =>
        throw CatalogVersionException(from, to),
  );

  @override
  Future<void> close() async {
    await super.close();
    sqlite3.unregisterVirtualFileSystem(_vfs);
  }

  Future<String> _meta(String key) async => (await (select(
    meta,
  )..where((Meta t) => t.key.equals(key))).getSingle()).value;

  Future<CatalogInfo> info() async => (
    schemaVersion: int.parse(await _meta('schema_version')),
    dataVersion: await _meta('data_version'),
    dsoCount: int.parse(await _meta('dso_count')),
    starCount: int.parse(await _meta('star_count')),
  );

  Future<DsoRow?> messierObject(int number) => (select(
    dso,
  )..where((Dso t) => t.messier.equals(number))).getSingleOrNull();

  Future<DsoRow?> caldwellObject(int number) => (select(
    dso,
  )..where((Dso t) => t.caldwell.equals(number))).getSingleOrNull();

  /// Stars at or brighter than [limit], brightest first.
  Future<List<StarRow>> starsBrighterThan(double limit) =>
      (select(star)
            ..where((Star t) => t.mag.isSmallerOrEqualValue(limit))
            ..orderBy(<OrderClauseGenerator<Star>>[
              (Star t) => OrderingTerm.asc(t.mag),
              (Star t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  /// Pairs whose primary is at or brighter than [limit], brightest first.
  Future<List<DoubleStarRow>> doubleStarsBrighterThan(double limit) =>
      (select(doubleStar)
            ..where((DoubleStar t) => t.mag1.isSmallerOrEqualValue(limit))
            ..orderBy(<OrderClauseGenerator<DoubleStar>>[
              (DoubleStar t) => OrderingTerm.asc(t.mag1),
              (DoubleStar t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  /// Variables that reach [limit] or brighter at maximum, brightest first.
  Future<List<VariableStarRow>> variableStarsBrighterThan(double limit) =>
      (select(variableStar)
            ..where((VariableStar t) => t.maxMag.isSmallerOrEqualValue(limit))
            ..orderBy(<OrderClauseGenerator<VariableStar>>[
              (VariableStar t) => OrderingTerm.asc(t.maxMag),
              (VariableStar t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  /// Deep-sky candidates for nightly planning: all Messier and Caldwell
  /// entries plus other catalogued objects brighter than [maxMag].
  Future<List<DsoRow>> dsoCandidates({double maxMag = 12.0}) =>
      (select(dso)
            ..where(
              (Dso t) =>
                  t.messier.isNotNull() |
                  t.caldwell.isNotNull() |
                  t.vmag.isSmallerOrEqualValue(maxMag) |
                  (t.vmag.isNull() &
                      t.bmag.isSmallerOrEqualValue(maxMag + 0.8)),
            )
            ..orderBy(<OrderClauseGenerator<Dso>>[
              (Dso t) => OrderingTerm.asc(t.id),
            ]))
          .get();
}
