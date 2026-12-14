import 'dart:io';

import 'package:drift/drift.dart';

import '../geo/observing_site.dart';
import '../geo/site_store.dart';
import '../geo/time_zone_grid.dart';
import '../geo/time_zone_rules.dart';
import 'user_database.dart';

/// SQLite-backed [SiteStore] over [UserDatabase].
///
/// When [legacyDirectory] is provided, the first [load] migrates any existing
/// `sites.json` into `user.sqlite` while leaving the original file untouched.
/// If `sites.json` is unreadable (corrupt UTF-8 or JSON), [load] throws
/// [FormatException] and [setAsideUnreadable] renames it aside just like
/// [FileSiteStore] did.
class DatabaseSiteStore implements SiteStore {
  DatabaseSiteStore(this.db, {Directory? legacyDirectory})
    : _legacyStore = legacyDirectory == null
          ? null
          : FileSiteStore(legacyDirectory);

  final UserDatabase db;
  final FileSiteStore? _legacyStore;
  bool _pendingLegacyUnreadable = false;

  @override
  Future<SiteBook> load({ZoneReplaced? onZoneReplaced}) async {
    final SiteBook? imported = await _maybeImportLegacy(
      onZoneReplaced: onZoneReplaced,
    );
    if (imported != null) {
      return imported;
    }

    final List<UserSiteRow> rows = await db.activeSites();
    final String? selectedId = await db.getPreference(
      PreferenceKeys.selectedSiteId,
    );
    final List<ObservingSite> sites = <ObservingSite>[
      for (final UserSiteRow row in rows)
        _rowToSite(row, onZoneReplaced: onZoneReplaced),
    ];
    return SiteBook(sites: sites, selectedId: selectedId);
  }

  @override
  Future<void> save(SiteBook book) async {
    await db.transaction(() async {
      final int now = db.nowEpochMs();
      await _writeBookInTx(book, now);
      if (_legacyStore != null &&
          await db.getPreference(PreferenceKeys.legacyImportSites) == null) {
        await db.setPreference(
          PreferenceKeys.legacyImportSites,
          'skipped',
          timestampMs: now,
        );
      }
    });
  }

  @override
  Future<String?> setAsideUnreadable() async {
    final FileSiteStore? legacy = _legacyStore;
    if (!_pendingLegacyUnreadable || legacy == null) {
      return null;
    }
    _pendingLegacyUnreadable = false;
    final String? moved = await legacy.setAsideUnreadable();
    await db.setPreference(PreferenceKeys.legacyImportSites, 'unreadable');
    return moved;
  }

  Future<SiteBook?> _maybeImportLegacy({ZoneReplaced? onZoneReplaced}) async {
    final FileSiteStore? legacy = _legacyStore;
    if (legacy == null) {
      return null;
    }
    final String? status = await db.getPreference(
      PreferenceKeys.legacyImportSites,
    );
    if (status != null) {
      return null;
    }
    final List<UserSiteRow> existing = await db.allSitesIncludingDeleted();
    if (existing.isNotEmpty) {
      await db.setPreference(PreferenceKeys.legacyImportSites, 'skipped');
      return null;
    }
    if (!legacy.file.existsSync()) {
      await db.setPreference(PreferenceKeys.legacyImportSites, 'none');
      return null;
    }

    _pendingLegacyUnreadable = false;
    final SiteBook imported;
    try {
      imported = await legacy.load(onZoneReplaced: onZoneReplaced);
    } on FormatException {
      _pendingLegacyUnreadable = true;
      rethrow;
    }

    await db.transaction(() async {
      final int now = db.nowEpochMs();
      await _writeBookInTx(imported, now);
      await db.setPreference(
        PreferenceKeys.legacyImportSites,
        'imported',
        timestampMs: now,
      );
    });
    return imported;
  }

  Future<void> _writeBookInTx(SiteBook book, int now) async {
    final Map<String, UserSiteRow> existingById = <String, UserSiteRow>{
      for (final UserSiteRow row in await db.allSitesIncludingDeleted())
        row.id: row,
    };
    final Set<String> activeIds = <String>{};

    for (int i = 0; i < book.sites.length; i++) {
      final ObservingSite site = book.sites[i];
      activeIds.add(site.id);
      final UserSiteRow? existing = existingById[site.id];
      if (existing != null &&
          existing.deletedAt == null &&
          _matchesSite(existing, site, i)) {
        continue;
      }
      await db
          .into(db.userSites)
          .insertOnConflictUpdate(
            UserSitesCompanion(
              id: Value<String>(site.id),
              name: Value<String>(site.name),
              latitudeDeg: Value<double>(site.latitudeDeg),
              longitudeDeg: Value<double>(site.longitudeDeg),
              elevationM: Value<double>(site.elevationM),
              timeZoneId: Value<String>(site.timeZoneId),
              timeZoneManual: Value<bool>(site.timeZoneManual),
              unknownTimeZoneId: Value<String?>(site.unknownTimeZoneId),
              sortOrder: Value<int>(i),
              updatedAt: Value<int>(now),
              deletedAt: const Value<int?>(null),
            ),
          );
    }

    for (final UserSiteRow row in existingById.values) {
      if (row.deletedAt == null && !activeIds.contains(row.id)) {
        await (db.update(
          db.userSites,
        )..where((UserSites t) => t.id.equals(row.id))).write(
          UserSitesCompanion(
            updatedAt: Value<int>(now),
            deletedAt: Value<int?>(now),
          ),
        );
      }
    }

    await db.setPreference(
      PreferenceKeys.selectedSiteId,
      book.selectedId,
      timestampMs: now,
    );
  }

  static bool _matchesSite(
    UserSiteRow row,
    ObservingSite site,
    int sortOrder,
  ) =>
      row.name == site.name &&
      row.latitudeDeg == site.latitudeDeg &&
      row.longitudeDeg == site.longitudeDeg &&
      row.elevationM == site.elevationM &&
      row.timeZoneId == site.timeZoneId &&
      row.timeZoneManual == site.timeZoneManual &&
      row.unknownTimeZoneId == site.unknownTimeZoneId &&
      row.sortOrder == sortOrder;

  static ObservingSite _rowToSite(
    UserSiteRow row, {
    ZoneReplaced? onZoneReplaced,
  }) {
    final String? savedUnknown =
        (row.unknownTimeZoneId != null && row.unknownTimeZoneId!.isNotEmpty)
        ? row.unknownTimeZoneId
        : null;
    final bool zoneKnown = TimeZoneRules.isKnown(row.timeZoneId);
    final String? recoveredZone =
        (savedUnknown != null && TimeZoneRules.isKnown(savedUnknown))
        ? savedUnknown
        : null;
    final String zone =
        recoveredZone ??
        (zoneKnown
            ? row.timeZoneId
            : (row.longitudeDeg.isFinite
                  ? TimeZoneGrid.nauticalZone(row.longitudeDeg)
                  : row.timeZoneId));
    final String? unverifiedUnknown = recoveredZone != null
        ? null
        : (!zoneKnown ? (savedUnknown ?? row.timeZoneId) : savedUnknown);

    final SiteProblem? problem = ObservingSite.validate(
      name: row.name,
      latitudeDeg: row.latitudeDeg,
      longitudeDeg: row.longitudeDeg,
      elevationM: row.elevationM,
      timeZoneId: zone,
    );
    if (row.id.isEmpty || problem != null) {
      throw FormatException(
        'site "${row.id}" is invalid: ${problem ?? 'empty id'}',
      );
    }

    final ObservingSite site = ObservingSite(
      id: row.id,
      name: row.name,
      latitudeDeg: row.latitudeDeg,
      longitudeDeg: row.longitudeDeg,
      elevationM: row.elevationM,
      timeZoneId: zone,
      timeZoneManual:
          zoneKnown && unverifiedUnknown == null && row.timeZoneManual,
      unknownTimeZoneId: unverifiedUnknown,
    );
    if (unverifiedUnknown != null) {
      onZoneReplaced?.call(site, unverifiedUnknown);
    }
    return site;
  }
}
