// Local user database (user.sqlite) backed by drift / SQLite.
//
// Stores observing sites, equipment profiles, display settings, and user
// preferences. Every record carries `id`, `updatedAt` (UTC epoch ms), and a
// nullable `deletedAt` tombstone so the P3 sync engine can track changes and
// resolve conflicts per record without rewriting the schema.

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

part 'user_database.g.dart';

/// Function returning the current instant (injected in tests for deterministic
/// `updatedAt` / `deletedAt` timestamps).
typedef Clock = DateTime Function();

/// Default UTC wall clock.
DateTime systemUtcClock() => DateTime.now().toUtc();

/// Well-known keys in [UserPreferences].
///
/// Keys starting with `local.` are device-local operational markers and are
/// excluded from cloud sync.
abstract final class PreferenceKeys {
  static const String selectedSiteId = 'selected_site_id';
  static const String selectedEquipmentId = 'selected_equipment_id';
  static const String experienceLevel = 'experience_level';
  static const String setupCompleted = 'setup_completed';

  /// Prefix for device-local keys that must not be synced across devices.
  static const String localPrefix = 'local.';

  static const String legacyImportSites = '${localPrefix}legacy_import.sites';
  static const String legacyImportEquipment =
      '${localPrefix}legacy_import.equipment';
  static const String legacyImportDisplay =
      '${localPrefix}legacy_import.display';

  static bool isLocalOnly(String key) => key.startsWith(localPrefix);
}

/// Thrown when opening a `user.sqlite` created by a newer schema version than
/// this version of Star Note understands.
class UserDatabaseVersionException implements Exception {
  const UserDatabaseVersionException(this.found, this.expected);

  final int found;
  final int expected;

  @override
  String toString() =>
      'UserDatabaseVersionException: user database schema $found is newer '
      'than supported version $expected';
}

/// Saved observing sites (`user_sites`).
@DataClassName('UserSiteRow')
class UserSites extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  RealColumn get latitudeDeg => real()();
  RealColumn get longitudeDeg => real()();
  RealColumn get elevationM => real()();
  TextColumn get timeZoneId => text()();
  BoolColumn get timeZoneManual =>
      boolean().withDefault(const Constant<bool>(false))();
  TextColumn get unknownTimeZoneId => text().nullable()();

  /// Optional JSON-encoded [HorizonProfile] (azimuth → obstruction altitude).
  TextColumn get horizonJson => text().nullable()();

  /// Sky brightness set by the user (`bortle:4`, `sqm:21.3`); null uses the
  /// light-pollution atlas.
  TextColumn get skyOverride => text().nullable()();

  IntColumn get sortOrder => integer().withDefault(const Constant<int>(0))();

  /// Last modification timestamp in UTC epoch milliseconds.
  IntColumn get updatedAt => integer()();

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Saved observing equipment profiles (`user_equipment`).
@DataClassName('UserEquipmentRow')
class UserEquipment extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get opticsKind => text()();
  RealColumn get apertureMm => real().nullable()();
  RealColumn get magnification => real().nullable()();
  RealColumn get focalLengthMm => real().nullable()();
  RealColumn get lightLossMag => real()();

  /// JSON array of eyepiece focal lengths in millimetres.
  TextColumn get eyepiecesJson =>
      text().withDefault(const Constant<String>('[]'))();

  /// Optional JSON object encoding [CameraSpec].
  TextColumn get cameraJson => text().nullable()();

  BoolColumn get hasEquatorialMount =>
      boolean().withDefault(const Constant<bool>(false))();
  BoolColumn get hasGuider =>
      boolean().withDefault(const Constant<bool>(false))();

  /// JSON array of [ObservingFilter] enum names.
  TextColumn get filtersJson =>
      text().withDefault(const Constant<String>('[]'))();

  TextColumn get spectrograph =>
      text().withDefault(const Constant<String>('none'))();
  IntColumn get sortOrder => integer().withDefault(const Constant<int>(0))();

  /// Last modification timestamp in UTC epoch milliseconds.
  IntColumn get updatedAt => integer()();

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Display preferences (`user_display_settings`), keyed by `id` (`'default'`).
@DataClassName('UserDisplaySettingsRow')
class UserDisplaySettings extends Table {
  TextColumn get id => text()();
  TextColumn get appearance => text()();
  RealColumn get redBrightness => real()();
  TextColumn get textSize => text()();
  TextColumn get lastNonRedAppearance => text()();
  BoolColumn get weatherForecastEnabled =>
      boolean().withDefault(const Constant<bool>(true))();

  /// Last modification timestamp in UTC epoch milliseconds.
  IntColumn get updatedAt => integer()();

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Key/value user preferences (`user_preferences`).
@DataClassName('UserPreferenceRow')
class UserPreferences extends Table {
  /// Preference key (primary key, serves as the record's sync `id`).
  TextColumn get id => text()();
  TextColumn get value => text().nullable()();

  /// Last modification timestamp in UTC epoch milliseconds.
  IntColumn get updatedAt => integer()();

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Logged astronomical observations (`user_journal_entries`).
@DataClassName('UserJournalEntryRow')
class UserJournalEntries extends Table {
  TextColumn get id => text()();

  /// Exact observation timestamp in UTC epoch milliseconds.
  IntColumn get observedAtMs => integer()();

  /// Local observing evening date (`YYYY-MM-DD`, using the 06:00 local cutoff).
  TextColumn get observingDate => text()();

  /// Target identity & metadata.
  TextColumn get targetId => text()();
  TextColumn get targetDesignation => text()();
  TextColumn get targetSecondaryDesignation => text().nullable()();
  TextColumn get targetEnglishName => text().nullable()();
  TextColumn get targetChineseName => text().nullable()();
  TextColumn get targetCategory => text().nullable()();
  TextColumn get targetDsoType => text().nullable()();
  IntColumn get targetMessierNumber => integer().nullable()();
  IntColumn get targetCaldwellNumber => integer().nullable()();
  TextColumn get targetSpectralType => text().nullable()();
  TextColumn get observationKind =>
      text().withDefault(const Constant<String>('night'))();

  /// Site reference & snapshot.
  TextColumn get siteId => text().nullable()();
  TextColumn get siteName => text()();
  RealColumn get siteLatitudeDeg => real()();
  RealColumn get siteLongitudeDeg => real()();
  RealColumn get siteElevationM => real()();
  TextColumn get siteTimeZoneId => text()();

  /// Equipment reference & snapshot.
  TextColumn get equipmentId => text().nullable()();
  TextColumn get equipmentName => text()();
  TextColumn get equipmentJson => text().nullable()();

  /// Moon snapshot.
  RealColumn get moonPhaseAngleDeg => real()();
  RealColumn get moonIlluminatedFraction => real()();
  BoolColumn get moonIsWaxing => boolean()();
  BoolColumn get moonIsUp => boolean().nullable()();
  RealColumn get moonAltitudeDeg => real().nullable()();

  /// Optional weather snapshot JSON.
  TextColumn get weatherJson => text().nullable()();

  /// Observer ratings, sky brightness, and notes.
  IntColumn get seeingRating => integer().nullable()();
  IntColumn get transparencyRating => integer().nullable()();
  RealColumn get skyMpsas => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant<String>(''))();

  /// JSON array of [JournalAttachment] (local paths only).
  TextColumn get attachmentsJson =>
      text().withDefault(const Constant<String>('[]'))();

  /// Last modification timestamp in UTC epoch milliseconds.
  IntColumn get updatedAt => integer()();

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DriftDatabase(
  tables: <Type>[
    UserSites,
    UserEquipment,
    UserDisplaySettings,
    UserPreferences,
    UserJournalEntries,
  ],
)
class UserDatabase extends _$UserDatabase {
  UserDatabase(super.executor, {this.clock = systemUtcClock});

  /// Opens `<directory>/user.sqlite`, creating [directory] on first access.
  factory UserDatabase.openDirectory(
    Directory directory, {
    Clock clock = systemUtcClock,
  }) => UserDatabase.openFile(
    File('${directory.path}${Platform.pathSeparator}$fileName'),
    clock: clock,
  );

  /// Opens an on-disk SQLite database at [file] with WAL mode and busy timeout.
  factory UserDatabase.openFile(File file, {Clock clock = systemUtcClock}) {
    final LazyDatabase executor = LazyDatabase(() async {
      await file.parent.create(recursive: true);
      return NativeDatabase(file, setup: _configureSqlite);
    });
    return UserDatabase(executor, clock: clock);
  }

  /// Opens an isolated in-memory SQLite database (for unit and widget tests).
  factory UserDatabase.inMemory({Clock clock = systemUtcClock}) => UserDatabase(
    NativeDatabase.memory(setup: _configureSqlite),
    clock: clock,
  );

  /// File name inside the application storage directory.
  static const String fileName = 'user.sqlite';

  /// Current schema version stored in `PRAGMA user_version`.
  static const int currentSchemaVersion = 4;

  /// Primary key of the singleton display settings record.
  static const String defaultDisplayId = 'default';

  /// Clock used to stamp `updatedAt` and `deletedAt` in UTC milliseconds.
  final Clock clock;

  int nowEpochMs() => clock().toUtc().millisecondsSinceEpoch;

  static void _configureSqlite(Database db) {
    db.execute('PRAGMA foreign_keys = ON;');
    db.execute('PRAGMA busy_timeout = 5000;');
    // WAL fails silently or is ignored on in-memory databases, which is fine;
    // on disk it gives atomic commits and safe concurrent reads.
    db.execute('PRAGMA journal_mode = WAL;');
  }

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _createJournalIndexes();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from > to) {
        throw UserDatabaseVersionException(from, to);
      }
      if (from < 1) {
        await m.createAll();
      } else {
        if (from < 2) {
          await m.createTable(userJournalEntries);
        }
        if (from < 3) {
          await m.addColumn(userSites, userSites.horizonJson);
        }
        if (from < 4) {
          await m.addColumn(userSites, userSites.skyOverride);
        }
      }
      if (from < 2) {
        await _createJournalIndexes();
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

  Future<void> _createJournalIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_journal_observed_at '
      'ON user_journal_entries (observed_at_ms DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_journal_target_id '
      'ON user_journal_entries (target_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_journal_site_id '
      'ON user_journal_entries (site_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_journal_observing_date '
      'ON user_journal_entries (observing_date)',
    );
  }

  // ---------------------------------------------------------------------------
  // Sites
  // ---------------------------------------------------------------------------

  Future<UserSiteRow?> siteRow(String id) => (select(
    userSites,
  )..where((UserSites t) => t.id.equals(id))).getSingleOrNull();

  Future<List<UserSiteRow>> activeSites() =>
      (select(userSites)
            ..where((UserSites t) => t.deletedAt.isNull())
            ..orderBy(<OrderClauseGenerator<UserSites>>[
              (UserSites t) => OrderingTerm.asc(t.sortOrder),
              (UserSites t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  Future<List<UserSiteRow>> allSitesIncludingDeleted() =>
      (select(userSites)..orderBy(<OrderClauseGenerator<UserSites>>[
            (UserSites t) => OrderingTerm.asc(t.sortOrder),
            (UserSites t) => OrderingTerm.asc(t.id),
          ]))
          .get();

  // ---------------------------------------------------------------------------
  // Equipment
  // ---------------------------------------------------------------------------

  Future<List<UserEquipmentRow>> activeEquipment() =>
      (select(userEquipment)
            ..where((UserEquipment t) => t.deletedAt.isNull())
            ..orderBy(<OrderClauseGenerator<UserEquipment>>[
              (UserEquipment t) => OrderingTerm.asc(t.sortOrder),
              (UserEquipment t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  Future<List<UserEquipmentRow>> allEquipmentIncludingDeleted() =>
      (select(userEquipment)..orderBy(<OrderClauseGenerator<UserEquipment>>[
            (UserEquipment t) => OrderingTerm.asc(t.sortOrder),
            (UserEquipment t) => OrderingTerm.asc(t.id),
          ]))
          .get();

  // ---------------------------------------------------------------------------
  // Display settings
  // ---------------------------------------------------------------------------

  Future<UserDisplaySettingsRow?> activeDisplaySettings() =>
      (select(userDisplaySettings)..where(
            (UserDisplaySettings t) =>
                t.id.equals(defaultDisplayId) & t.deletedAt.isNull(),
          ))
          .getSingleOrNull();

  Future<UserDisplaySettingsRow?> displaySettingsRowIncludingDeleted() =>
      (select(userDisplaySettings)
            ..where((UserDisplaySettings t) => t.id.equals(defaultDisplayId)))
          .getSingleOrNull();

  // ---------------------------------------------------------------------------
  // Preferences
  // ---------------------------------------------------------------------------

  Future<UserPreferenceRow?> preferenceRow(String key) => (select(
    userPreferences,
  )..where((UserPreferences t) => t.id.equals(key))).getSingleOrNull();

  Future<String?> getPreference(String key) async {
    final UserPreferenceRow? row = await preferenceRow(key);
    if (row == null || row.deletedAt != null) {
      return null;
    }
    return row.value;
  }

  /// Writes [value] for [key], bumping `updatedAt` only when the active value
  /// actually changes. Passing `null` soft-deletes the preference key.
  Future<void> setPreference(
    String key,
    String? value, {
    int? timestampMs,
  }) async {
    final UserPreferenceRow? existing = await preferenceRow(key);
    final int now = timestampMs ?? nowEpochMs();
    if (value == null) {
      if (existing == null || existing.deletedAt != null) {
        return;
      }
      await (update(
        userPreferences,
      )..where((UserPreferences t) => t.id.equals(key))).write(
        UserPreferencesCompanion(
          value: const Value<String?>(null),
          updatedAt: Value<int>(now),
          deletedAt: Value<int?>(now),
        ),
      );
      return;
    }
    if (existing != null &&
        existing.deletedAt == null &&
        existing.value == value) {
      return;
    }
    await into(userPreferences).insertOnConflictUpdate(
      UserPreferencesCompanion(
        id: Value<String>(key),
        value: Value<String?>(value),
        updatedAt: Value<int>(now),
        deletedAt: const Value<int?>(null),
      ),
    );
  }

  Future<List<UserPreferenceRow>> allPreferencesIncludingDeleted() =>
      (select(userPreferences)..orderBy(<OrderClauseGenerator<UserPreferences>>[
            (UserPreferences t) => OrderingTerm.asc(t.id),
          ]))
          .get();

  // ---------------------------------------------------------------------------
  // Journal entries
  // ---------------------------------------------------------------------------

  Future<UserJournalEntryRow?> journalEntryRow(String id) => (select(
    userJournalEntries,
  )..where((UserJournalEntries t) => t.id.equals(id))).getSingleOrNull();

  Future<List<UserJournalEntryRow>> activeJournalEntries() =>
      (select(userJournalEntries)
            ..where((UserJournalEntries t) => t.deletedAt.isNull())
            ..orderBy(<OrderClauseGenerator<UserJournalEntries>>[
              (UserJournalEntries t) => OrderingTerm.desc(t.observedAtMs),
              (UserJournalEntries t) => OrderingTerm.desc(t.id),
            ]))
          .get();

  Future<List<UserJournalEntryRow>> allJournalEntriesIncludingDeleted() =>
      (select(userJournalEntries)
            ..orderBy(<OrderClauseGenerator<UserJournalEntries>>[
              (UserJournalEntries t) => OrderingTerm.desc(t.observedAtMs),
              (UserJournalEntries t) => OrderingTerm.desc(t.id),
            ]))
          .get();
}
