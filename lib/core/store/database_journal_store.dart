import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:drift/drift.dart';

import '../journal/journal_entry.dart';
import '../journal/journal_query.dart';
import '../journal/journal_store.dart';
import '../plan/tonight_plan.dart';
import 'user_database.dart';

/// SQLite-backed [JournalStore] over [UserDatabase].
///
/// Every record preserves sync metadata (`updatedAt` and soft-delete
/// `deletedAt` tombstones). Saving an entry identical to the active row leaves
/// `updatedAt` untouched so sync does not re-upload unchanged rows.
class DatabaseJournalStore implements JournalStore {
  DatabaseJournalStore(this.db);

  final UserDatabase db;

  @override
  Future<List<JournalEntry>> query([
    JournalQuery query = const JournalQuery(),
  ]) async {
    if (query.limit == 0) {
      return const <JournalEntry>[];
    }
    if (query.targetIds != null && query.targetIds!.isEmpty) {
      return const <JournalEntry>[];
    }

    final bool needsPostFilter =
        (query.searchText != null && query.searchText!.trim().isNotEmpty) ||
        query.hasAttachments != null;

    final SimpleSelectStatement<$UserJournalEntriesTable, UserJournalEntryRow>
    stmt = _buildSelect(query);

    if (!needsPostFilter && query.limit != null) {
      stmt.limit(query.limit!, offset: query.offset);
      final List<UserJournalEntryRow> rows = await stmt.get();
      // Unreadable rows are skipped, so a page may come back a little short.
      return <JournalEntry>[
        for (final UserJournalEntryRow row in rows) ?_tryRowToEntry(row),
      ];
    }

    final List<UserJournalEntryRow> rows = await stmt.get();
    final List<JournalEntry> entries = <JournalEntry>[
      for (final UserJournalEntryRow row in rows) ?_tryRowToEntry(row),
    ];
    final List<JournalEntry> filtered = needsPostFilter
        ? <JournalEntry>[
            for (final JournalEntry e in entries)
              if (query.matches(e)) e,
          ]
        : entries;

    if (query.offset >= filtered.length) {
      return const <JournalEntry>[];
    }
    final Iterable<JournalEntry> sliced = filtered.skip(query.offset);
    if (query.limit != null) {
      return sliced.take(query.limit!).toList(growable: false);
    }
    return sliced.toList(growable: false);
  }

  @override
  Future<JournalEntry?> findById(String id) async {
    final UserJournalEntryRow? row = await db.journalEntryRow(id);
    if (row == null || row.deletedAt != null) {
      return null;
    }
    return _tryRowToEntry(row);
  }

  @override
  Future<void> save(JournalEntry entry) async {
    await db.transaction(() async {
      final UserJournalEntryRow? existing = await db.journalEntryRow(entry.id);
      // A row this version cannot read counts as changed, so a correct entry
      // with the same id can overwrite it.
      if (existing != null && existing.deletedAt == null) {
        final JournalEntry? current = _tryRowToEntry(existing);
        if (current != null && current == entry) {
          return;
        }
      }
      final int now = db.nowEpochMs();
      await db
          .into(db.userJournalEntries)
          .insertOnConflictUpdate(_entryToCompanion(entry, now));
    });
  }

  @override
  Future<bool> delete(String id) async {
    return db.transaction(() async {
      final UserJournalEntryRow? existing = await db.journalEntryRow(id);
      if (existing == null || existing.deletedAt != null) {
        return false;
      }
      final int now = db.nowEpochMs();
      await (db.update(
        db.userJournalEntries,
      )..where((UserJournalEntries t) => t.id.equals(id))).write(
        UserJournalEntriesCompanion(
          updatedAt: Value<int>(now),
          deletedAt: Value<int?>(now),
        ),
      );
      return true;
    });
  }

  @override
  Future<int> count([JournalQuery query = const JournalQuery()]) async {
    final JournalQuery unbounded = JournalQuery(
      targetId: query.targetId,
      targetIds: query.targetIds,
      category: query.category,
      observationKind: query.observationKind,
      siteId: query.siteId,
      observingDate: query.observingDate,
      fromObservingDate: query.fromObservingDate,
      toObservingDate: query.toObservingDate,
      fromUtc: query.fromUtc,
      toUtc: query.toUtc,
      searchText: query.searchText,
      hasAttachments: query.hasAttachments,
      sortOrder: query.sortOrder,
    );
    final List<JournalEntry> items = await this.query(unbounded);
    return items.length;
  }

  @override
  Future<Set<String>> observedTargetIds({
    JournalQuery filter = const JournalQuery(),
  }) async {
    final JournalQuery unbounded = JournalQuery(
      targetId: filter.targetId,
      targetIds: filter.targetIds,
      category: filter.category,
      observationKind: filter.observationKind,
      siteId: filter.siteId,
      observingDate: filter.observingDate,
      fromObservingDate: filter.fromObservingDate,
      toObservingDate: filter.toObservingDate,
      fromUtc: filter.fromUtc,
      toUtc: filter.toUtc,
      searchText: filter.searchText,
      hasAttachments: filter.hasAttachments,
      sortOrder: filter.sortOrder,
    );
    final List<JournalEntry> items = await query(unbounded);
    return <String>{for (final JournalEntry e in items) e.target.id};
  }

  SimpleSelectStatement<$UserJournalEntriesTable, UserJournalEntryRow>
  _buildSelect(JournalQuery query) {
    final SimpleSelectStatement<$UserJournalEntriesTable, UserJournalEntryRow>
    stmt = db.select(db.userJournalEntries);

    stmt.where((UserJournalEntries t) {
      Expression<bool> expr = t.deletedAt.isNull();
      if (query.targetId != null) {
        expr = expr & t.targetId.lower().equals(query.targetId!.toLowerCase());
      }
      if (query.targetIds != null) {
        final List<String> lowered = <String>[
          for (final String id in query.targetIds!) id.toLowerCase(),
        ];
        expr = expr & t.targetId.lower().isIn(lowered);
      }
      if (query.category != null) {
        expr = expr & t.targetCategory.equals(query.category!.name);
      }
      if (query.observationKind != null) {
        expr = expr & t.observationKind.equals(query.observationKind!.name);
      }
      if (query.siteId != null) {
        expr = expr & t.siteId.equals(query.siteId!);
      }
      if (query.observingDate != null) {
        expr = expr & t.observingDate.equals(query.observingDate!.iso);
      }
      if (query.fromObservingDate != null) {
        expr =
            expr &
            t.observingDate.isBiggerOrEqualValue(query.fromObservingDate!.iso);
      }
      if (query.toObservingDate != null) {
        expr =
            expr &
            t.observingDate.isSmallerOrEqualValue(query.toObservingDate!.iso);
      }
      if (query.fromUtc != null) {
        expr =
            expr &
            t.observedAtMs.isBiggerOrEqualValue(
              query.fromUtc!.toUtc().millisecondsSinceEpoch,
            );
      }
      if (query.toUtc != null) {
        expr =
            expr &
            t.observedAtMs.isSmallerOrEqualValue(
              query.toUtc!.toUtc().millisecondsSinceEpoch,
            );
      }
      return expr;
    });

    stmt.orderBy(<OrderClauseGenerator<UserJournalEntries>>[
      (UserJournalEntries t) => switch (query.sortOrder) {
        JournalSortOrder.newestFirst => OrderingTerm.desc(t.observedAtMs),
        JournalSortOrder.oldestFirst => OrderingTerm.asc(t.observedAtMs),
      },
      (UserJournalEntries t) => switch (query.sortOrder) {
        JournalSortOrder.newestFirst => OrderingTerm.desc(t.id),
        JournalSortOrder.oldestFirst => OrderingTerm.asc(t.id),
      },
    ]);

    return stmt;
  }

  static UserJournalEntriesCompanion _entryToCompanion(
    JournalEntry entry,
    int now,
  ) => UserJournalEntriesCompanion(
    id: Value<String>(entry.id),
    observedAtMs: Value<int>(entry.observedAtUtc.millisecondsSinceEpoch),
    observingDate: Value<String>(entry.observingDate.iso),
    targetId: Value<String>(entry.target.id),
    targetDesignation: Value<String>(entry.target.designation),
    targetSecondaryDesignation: Value<String?>(
      entry.target.secondaryDesignation,
    ),
    targetEnglishName: Value<String?>(entry.target.englishName),
    targetChineseName: Value<String?>(entry.target.chineseName),
    targetCategory: Value<String?>(entry.target.category?.name),
    targetDsoType: Value<String?>(entry.target.dsoType),
    targetMessierNumber: Value<int?>(entry.target.messierNumber),
    targetCaldwellNumber: Value<int?>(entry.target.caldwellNumber),
    targetSpectralType: Value<String?>(entry.target.spectralType),
    observationKind: Value<String>(entry.target.observationKind.name),
    siteId: Value<String?>(entry.site.siteId),
    siteName: Value<String>(entry.site.name),
    siteLatitudeDeg: Value<double>(entry.site.latitudeDeg),
    siteLongitudeDeg: Value<double>(entry.site.longitudeDeg),
    siteElevationM: Value<double>(entry.site.elevationM),
    siteTimeZoneId: Value<String>(entry.site.timeZoneId),
    equipmentId: Value<String?>(entry.equipment.equipmentId),
    equipmentName: Value<String>(entry.equipment.name),
    equipmentJson: Value<String?>(jsonEncode(entry.equipment.toJson())),
    moonPhaseAngleDeg: Value<double>(entry.moon.phaseAngleDeg),
    moonIlluminatedFraction: Value<double>(entry.moon.illuminatedFraction),
    moonIsWaxing: Value<bool>(entry.moon.isWaxing),
    moonIsUp: Value<bool?>(entry.moon.isUp),
    moonAltitudeDeg: Value<double?>(entry.moon.altitudeDeg),
    weatherJson: Value<String?>(
      entry.weather == null ? null : jsonEncode(entry.weather!.toJson()),
    ),
    seeingRating: Value<int?>(entry.seeingRating),
    transparencyRating: Value<int?>(entry.transparencyRating),
    skyMpsas: Value<double?>(entry.skyMpsas),
    notes: Value<String>(entry.notes),
    attachmentsJson: Value<String>(
      jsonEncode(<Map<String, Object?>>[
        for (final JournalAttachment a in entry.attachments) a.toJson(),
      ]),
    ),
    updatedAt: Value<int>(now),
    deletedAt: const Value<int?>(null),
  );

  /// Decodes [row], or returns `null` when it cannot be read (for example a
  /// value written by a newer app version or pulled in by sync). Such rows are
  /// left as they are in the table, never deleted or tombstoned.
  static JournalEntry? _tryRowToEntry(UserJournalEntryRow row) {
    try {
      return _rowToEntry(row);
    } on FormatException {
      return null;
      // JournalEntry and its parts validate with ArgumentError.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      return null;
    }
  }

  static JournalEntry _rowToEntry(UserJournalEntryRow row) {
    final TargetCategory? category = row.targetCategory == null
        ? null
        : _enumByNameOrNull(TargetCategory.values, row.targetCategory!);
    final JournalObservationKind observationKind =
        _enumByNameOrNull(JournalObservationKind.values, row.observationKind) ??
        JournalObservationKind.night;

    final JournalEquipmentSnapshot equipment = row.equipmentJson != null
        ? JournalEquipmentSnapshot.fromJson(jsonDecode(row.equipmentJson!))
        : JournalEquipmentSnapshot(
            equipmentId: row.equipmentId,
            name: row.equipmentName,
          );

    final JournalWeatherSnapshot? weather = row.weatherJson == null
        ? null
        : JournalWeatherSnapshot.fromJson(jsonDecode(row.weatherJson!));

    final List<JournalAttachment> attachments = <JournalAttachment>[];
    final Object? decodedAttachments = jsonDecode(row.attachmentsJson);
    if (decodedAttachments is List<Object?>) {
      for (final Object? item in decodedAttachments) {
        attachments.add(JournalAttachment.fromJson(item));
      }
    }

    final DateTime observedAtUtc = DateTime.fromMillisecondsSinceEpoch(
      row.observedAtMs,
      isUtc: true,
    );
    final LocalDate? observingDate = JournalEntry.parseLocalDateIso(
      row.observingDate,
    );

    return JournalEntry(
      id: row.id,
      observedAtUtc: observedAtUtc,
      observingDate: observingDate,
      target: JournalTarget(
        id: row.targetId,
        designation: row.targetDesignation,
        secondaryDesignation: row.targetSecondaryDesignation,
        englishName: row.targetEnglishName,
        chineseName: row.targetChineseName,
        category: category,
        dsoType: row.targetDsoType,
        messierNumber: row.targetMessierNumber,
        caldwellNumber: row.targetCaldwellNumber,
        spectralType: row.targetSpectralType,
        observationKind: observationKind,
      ),
      site: JournalSiteSnapshot(
        siteId: row.siteId,
        name: row.siteName,
        latitudeDeg: row.siteLatitudeDeg,
        longitudeDeg: row.siteLongitudeDeg,
        elevationM: row.siteElevationM,
        timeZoneId: row.siteTimeZoneId,
      ),
      equipment: equipment,
      moon: JournalMoonSnapshot(
        phaseAngleDeg: row.moonPhaseAngleDeg,
        illuminatedFraction: row.moonIlluminatedFraction,
        isWaxing: row.moonIsWaxing,
        isUp: row.moonIsUp,
        altitudeDeg: row.moonAltitudeDeg,
      ),
      weather: weather,
      seeingRating: row.seeingRating,
      transparencyRating: row.transparencyRating,
      skyMpsas: row.skyMpsas,
      notes: row.notes,
      attachments: attachments,
    );
  }

  static T? _enumByNameOrNull<T extends Enum>(List<T> values, String name) {
    for (final T value in values) {
      if (value.name == name) {
        return value;
      }
    }
    return null;
  }
}
