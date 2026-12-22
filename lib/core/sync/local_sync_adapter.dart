import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:math' show Random;

import 'package:drift/drift.dart';

import '../geo/horizon_profile.dart';
import '../journal/journal_entry.dart';
import '../store/user_database.dart';
import 'sync_models.dart';

/// Persisted metadata for one record that has already been synchronized.
class SyncedRecordEntry {
  const SyncedRecordEntry({
    required this.updatedAtMs,
    required this.isDeleted,
    required this.fingerprint,
  });

  factory SyncedRecordEntry.fromRecord(SyncRecord record) => SyncedRecordEntry(
    updatedAtMs: record.updatedAtMs,
    isDeleted: record.isDeleted,
    fingerprint: record.canonicalFingerprint(),
  );

  factory SyncedRecordEntry.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('synced record entry is not an object');
    }
    final Object? updated = json['u'];
    final Object? deleted = json['d'];
    final Object? fp = json['f'];
    if (updated is! int || deleted is! bool || fp is! String) {
      throw const FormatException('synced record entry has invalid fields');
    }
    return SyncedRecordEntry(
      updatedAtMs: updated,
      isDeleted: deleted,
      fingerprint: fp,
    );
  }

  final int updatedAtMs;
  final bool isDeleted;
  final String fingerprint;

  bool matches(SyncRecord record) =>
      record.updatedAtMs == updatedAtMs &&
      record.isDeleted == isDeleted &&
      record.canonicalFingerprint() == fingerprint;

  Map<String, Object?> toJson() => <String, Object?>{
    'u': updatedAtMs,
    'd': isDeleted,
    'f': fingerprint,
  };
}

/// Persisted retry/backoff metadata for failed sync attempts.
class SyncRetryState {
  const SyncRetryState({
    this.attemptCount = 0,
    this.nextRetryAtMs,
    this.lastErrorKind,
    this.lastErrorMessage,
  });

  factory SyncRetryState.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return const SyncRetryState();
    }
    final int attempts = json['attempts'] is int ? json['attempts']! as int : 0;
    final int? nextRetry = json['nextRetryAtMs'] is int
        ? json['nextRetryAtMs']! as int
        : null;
    final String? rawKind = json['lastErrorKind'] is String
        ? json['lastErrorKind']! as String
        : null;
    SyncErrorKind? kind;
    if (rawKind != null) {
      for (final SyncErrorKind k in SyncErrorKind.values) {
        if (k.name == rawKind) {
          kind = k;
          break;
        }
      }
    }
    final String? msg = json['lastErrorMessage'] is String
        ? json['lastErrorMessage']! as String
        : null;
    return SyncRetryState(
      attemptCount: attempts < 0 ? 0 : attempts,
      nextRetryAtMs: nextRetry,
      lastErrorKind: kind,
      lastErrorMessage: msg,
    );
  }

  final int attemptCount;
  final int? nextRetryAtMs;
  final SyncErrorKind? lastErrorKind;
  final String? lastErrorMessage;

  Map<String, Object?> toJson() => <String, Object?>{
    'attempts': attemptCount,
    if (nextRetryAtMs != null) 'nextRetryAtMs': nextRetryAtMs,
    if (lastErrorKind != null) 'lastErrorKind': lastErrorKind!.name,
    if (lastErrorMessage != null) 'lastErrorMessage': lastErrorMessage,
  };
}

/// Device-local preference keys used by the sync engine.
///
/// All keys start with [PreferenceKeys.localPrefix] (`local.`) so they are
/// strictly excluded from cloud replication.
abstract final class SyncMetaKeys {
  static const String deviceId = '${PreferenceKeys.localPrefix}sync.device_id';
  static const String pullCursor =
      '${PreferenceKeys.localPrefix}sync.pull_cursor';
  static const String syncedState =
      '${PreferenceKeys.localPrefix}sync.synced_state';
  static const String pendingQueue =
      '${PreferenceKeys.localPrefix}sync.pending_queue';
  static const String retryState =
      '${PreferenceKeys.localPrefix}sync.retry_state';
  static const String lastSyncedAt =
      '${PreferenceKeys.localPrefix}sync.last_synced_at';
}

/// Local journal attachment reference extracted for optional thumbnail upload.
class LocalJournalAttachmentRef {
  const LocalJournalAttachmentRef({
    required this.entryId,
    required this.attachment,
    required this.updatedAtMs,
  });

  final String entryId;
  final JournalAttachment attachment;
  final int updatedAtMs;
}

/// Bridges [UserDatabase] tables and `local.sync.*` metadata to [SyncRecord]s.
class LocalSyncAdapter {
  LocalSyncAdapter(this.db, {String? deviceId}) : _explicitDeviceId = deviceId;

  final UserDatabase db;
  final String? _explicitDeviceId;
  String? _cachedDeviceId;

  /// Returns a stable identifier for this device installation.
  Future<String> getOrCreateDeviceId() async {
    if (_explicitDeviceId != null && _explicitDeviceId.isNotEmpty) {
      return _explicitDeviceId;
    }
    if (_cachedDeviceId != null) {
      return _cachedDeviceId!;
    }
    final String? stored = await db.getPreference(SyncMetaKeys.deviceId);
    if (stored != null && stored.isNotEmpty) {
      _cachedDeviceId = stored;
      return stored;
    }
    final String generated = _generateDeviceId();
    await db.setPreference(SyncMetaKeys.deviceId, generated);
    _cachedDeviceId = generated;
    return generated;
  }

  // ---------------------------------------------------------------------------
  // Sync metadata persistence (stored under `local.sync.*` preferences)
  // ---------------------------------------------------------------------------

  Future<String?> readPullCursor() => db.getPreference(SyncMetaKeys.pullCursor);

  Future<void> writePullCursor(String? cursor) =>
      db.setPreference(SyncMetaKeys.pullCursor, cursor);

  Future<DateTime?> readLastSyncedAt() async {
    final String? raw = await db.getPreference(SyncMetaKeys.lastSyncedAt);
    final int? ms = raw == null ? null : int.tryParse(raw);
    return ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  Future<void> writeLastSyncedAt(DateTime utc) => db.setPreference(
    SyncMetaKeys.lastSyncedAt,
    utc.toUtc().millisecondsSinceEpoch.toString(),
  );

  Future<Map<SyncRecordKey, SyncedRecordEntry>> readSyncedState() async {
    final String? raw = await db.getPreference(SyncMetaKeys.syncedState);
    if (raw == null || raw.isEmpty) {
      return <SyncRecordKey, SyncedRecordEntry>{};
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        return <SyncRecordKey, SyncedRecordEntry>{};
      }
      final Map<SyncRecordKey, SyncedRecordEntry> out =
          <SyncRecordKey, SyncedRecordEntry>{};
      for (final MapEntry<String, Object?> entry in decoded.entries) {
        try {
          out[SyncRecordKey.parse(entry.key)] = SyncedRecordEntry.fromJson(
            entry.value,
          );
        } on FormatException {
          // Ignore malformed individual entries so sync can self-heal.
        }
      }
      return out;
    } on FormatException {
      return <SyncRecordKey, SyncedRecordEntry>{};
    }
  }

  Future<void> writeSyncedState(
    Map<SyncRecordKey, SyncedRecordEntry> state,
  ) async {
    final Map<String, Object?> encoded = <String, Object?>{
      for (final MapEntry<SyncRecordKey, SyncedRecordEntry> entry
          in state.entries)
        entry.key.encoded: entry.value.toJson(),
    };
    await db.setPreference(SyncMetaKeys.syncedState, jsonEncode(encoded));
  }

  Future<Set<SyncRecordKey>> readPendingQueue() async {
    final String? raw = await db.getPreference(SyncMetaKeys.pendingQueue);
    if (raw == null || raw.isEmpty) {
      return <SyncRecordKey>{};
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return <SyncRecordKey>{};
      }
      final Set<SyncRecordKey> out = <SyncRecordKey>{};
      for (final Object? item in decoded) {
        if (item is String) {
          try {
            out.add(SyncRecordKey.parse(item));
          } on FormatException {
            // Skip malformed key.
          }
        }
      }
      return out;
    } on FormatException {
      return <SyncRecordKey>{};
    }
  }

  Future<void> writePendingQueue(Set<SyncRecordKey> keys) async {
    final List<String> encoded = <String>[
      for (final SyncRecordKey k in keys) k.encoded,
    ]..sort();
    await db.setPreference(SyncMetaKeys.pendingQueue, jsonEncode(encoded));
  }

  Future<SyncRetryState> readRetryState() async {
    final String? raw = await db.getPreference(SyncMetaKeys.retryState);
    if (raw == null || raw.isEmpty) {
      return const SyncRetryState();
    }
    try {
      return SyncRetryState.fromJson(jsonDecode(raw));
    } on FormatException {
      return const SyncRetryState();
    }
  }

  Future<void> writeRetryState(SyncRetryState state) =>
      db.setPreference(SyncMetaKeys.retryState, jsonEncode(state.toJson()));

  Future<void> clearAllSyncMetadata() async {
    await db.transaction(() async {
      await db.setPreference(SyncMetaKeys.pullCursor, null);
      await db.setPreference(SyncMetaKeys.syncedState, null);
      await db.setPreference(SyncMetaKeys.pendingQueue, null);
      await db.setPreference(SyncMetaKeys.retryState, null);
      await db.setPreference(SyncMetaKeys.lastSyncedAt, null);
    });
  }

  /// Bumps `updated_at` (without modifying record contents) for every active
  /// (non-deleted) observing site and journal entry so the next sync pass
  /// re-uploads them and wins LWW conflict resolution on the remote.
  ///
  /// Returns the number of records touched.
  Future<int> touchLocationRecords(int updatedAtMs) async {
    int count = 0;
    await db.transaction(() async {
      final List<UserSiteRow> sites = await (db.select(
        db.userSites,
      )..where((UserSites t) => t.deletedAt.isNull())).get();
      for (final UserSiteRow row in sites) {
        final int nextTs = row.updatedAt >= updatedAtMs
            ? row.updatedAt + 1
            : updatedAtMs;
        await (db.update(db.userSites)
              ..where((UserSites t) => t.id.equals(row.id)))
            .write(UserSitesCompanion(updatedAt: Value<int>(nextTs)));
        count++;
      }

      final List<UserJournalEntryRow> entries = await (db.select(
        db.userJournalEntries,
      )..where((UserJournalEntries t) => t.deletedAt.isNull())).get();
      for (final UserJournalEntryRow row in entries) {
        final int nextTs = row.updatedAt >= updatedAtMs
            ? row.updatedAt + 1
            : updatedAtMs;
        await (db.update(db.userJournalEntries)
              ..where((UserJournalEntries t) => t.id.equals(row.id)))
            .write(UserJournalEntriesCompanion(updatedAt: Value<int>(nextTs)));
        count++;
      }
    });
    return count;
  }

  /// Bumps `updatedAt` on all active (non-deleted) journal entries that have
  /// local attachments so enabling optional thumbnail sync re-uploads those
  /// entries and their thumbnails with a strictly newer LWW timestamp.
  Future<int> touchJournalEntriesWithAttachments(int updatedAtMs) async {
    int count = 0;
    await db.transaction(() async {
      final List<UserJournalEntryRow> entries = await (db.select(
        db.userJournalEntries,
      )..where((UserJournalEntries t) => t.deletedAt.isNull())).get();
      for (final UserJournalEntryRow row in entries) {
        final String trimmed = row.attachmentsJson.trim();
        if (trimmed.isEmpty || trimmed == '[]') {
          continue;
        }
        final int nextTs = row.updatedAt >= updatedAtMs
            ? row.updatedAt + 1
            : updatedAtMs;
        await (db.update(db.userJournalEntries)
              ..where((UserJournalEntries t) => t.id.equals(row.id)))
            .write(UserJournalEntriesCompanion(updatedAt: Value<int>(nextTs)));
        count++;
      }
    });
    return count;
  }

  // ---------------------------------------------------------------------------
  // Reading local tables as SyncRecords
  // ---------------------------------------------------------------------------

  /// Reads all syncable records across all five user tables (including
  /// tombstones, excluding `local.*` preferences).
  Future<Map<SyncRecordKey, SyncRecord>> readAllLocalRecords({
    required bool includeAttachmentMetadata,
  }) async {
    final String deviceId = await getOrCreateDeviceId();
    final Map<SyncRecordKey, SyncRecord> out = <SyncRecordKey, SyncRecord>{};

    for (final UserSiteRow row in await db.allSitesIncludingDeleted()) {
      final SyncRecord rec = _siteRowToRecord(row, deviceId);
      out[rec.key] = rec;
    }

    for (final UserEquipmentRow row
        in await db.allEquipmentIncludingDeleted()) {
      final SyncRecord rec = _equipmentRowToRecord(row, deviceId);
      out[rec.key] = rec;
    }

    final UserDisplaySettingsRow? displayRow = await db
        .displaySettingsRowIncludingDeleted();
    if (displayRow != null) {
      final SyncRecord rec = _displayRowToRecord(displayRow, deviceId);
      out[rec.key] = rec;
    }

    for (final UserPreferenceRow row
        in await db.allPreferencesIncludingDeleted()) {
      if (PreferenceKeys.isLocalOnly(row.id)) {
        continue;
      }
      final SyncRecord rec = _preferenceRowToRecord(row, deviceId);
      out[rec.key] = rec;
    }

    for (final UserJournalEntryRow row
        in await db.allJournalEntriesIncludingDeleted()) {
      final SyncRecord rec = _journalRowToRecord(
        row,
        deviceId,
        includeAttachmentMetadata: includeAttachmentMetadata,
      );
      out[rec.key] = rec;
    }

    return out;
  }

  /// Reads a single local record by [key], or `null` if absent.
  Future<SyncRecord?> readLocalRecord(
    SyncRecordKey key, {
    required bool includeAttachmentMetadata,
  }) async {
    final String deviceId = await getOrCreateDeviceId();
    switch (key.collection) {
      case SyncCollection.sites:
        final UserSiteRow? row = await (db.select(
          db.userSites,
        )..where((UserSites t) => t.id.equals(key.id))).getSingleOrNull();
        return row == null ? null : _siteRowToRecord(row, deviceId);

      case SyncCollection.equipment:
        final UserEquipmentRow? row = await (db.select(
          db.userEquipment,
        )..where((UserEquipment t) => t.id.equals(key.id))).getSingleOrNull();
        return row == null ? null : _equipmentRowToRecord(row, deviceId);

      case SyncCollection.displaySettings:
        final UserDisplaySettingsRow? row =
            await (db.select(db.userDisplaySettings)
                  ..where((UserDisplaySettings t) => t.id.equals(key.id)))
                .getSingleOrNull();
        return row == null ? null : _displayRowToRecord(row, deviceId);

      case SyncCollection.preferences:
        if (PreferenceKeys.isLocalOnly(key.id)) {
          return null;
        }
        final UserPreferenceRow? row = await db.preferenceRow(key.id);
        return row == null ? null : _preferenceRowToRecord(row, deviceId);

      case SyncCollection.journalEntries:
        final UserJournalEntryRow? row = await db.journalEntryRow(key.id);
        return row == null
            ? null
            : _journalRowToRecord(
                row,
                deviceId,
                includeAttachmentMetadata: includeAttachmentMetadata,
              );
    }
  }

  /// Returns local attachments for an active journal entry (with their device
  /// `localPath`) so opt-in thumbnail sync can read them.
  Future<List<LocalJournalAttachmentRef>> readLocalJournalAttachments(
    String entryId,
  ) async {
    final UserJournalEntryRow? row = await db.journalEntryRow(entryId);
    if (row == null || row.deletedAt != null) {
      return const <LocalJournalAttachmentRef>[];
    }
    final List<JournalAttachment> parsed = _parseAttachmentsJson(
      row.attachmentsJson,
    );
    return <LocalJournalAttachmentRef>[
      for (final JournalAttachment a in parsed)
        LocalJournalAttachmentRef(
          entryId: entryId,
          attachment: a,
          updatedAtMs: row.updatedAt,
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Applying remote records into UserDatabase (preserving remote timestamps)
  // ---------------------------------------------------------------------------

  /// Applies [record] into [UserDatabase], preserving `updatedAtMs` and
  /// `deletedAtMs` verbatim.
  ///
  /// For journal entries, [downloadedThumbnailPaths] maps `attachmentId` to a
  /// freshly downloaded local thumbnail path; existing local attachments on
  /// this device keep their original `localPath` so full-resolution local
  /// photos are never overwritten.
  Future<void> applyRemoteRecord(
    SyncRecord record, {
    required bool syncPhotoThumbnails,
    Map<String, String> downloadedThumbnailPaths = const <String, String>{},
  }) async {
    switch (record.collection) {
      case SyncCollection.sites:
        await _applySite(record);
      case SyncCollection.equipment:
        await _applyEquipment(record);
      case SyncCollection.displaySettings:
        await _applyDisplaySettings(record);
      case SyncCollection.preferences:
        if (PreferenceKeys.isLocalOnly(record.id)) {
          return;
        }
        await _applyPreference(record);
      case SyncCollection.journalEntries:
        await _applyJournalEntry(
          record,
          syncPhotoThumbnails: syncPhotoThumbnails,
          downloadedThumbnailPaths: downloadedThumbnailPaths,
        );
    }
  }

  Future<void> _applySite(SyncRecord record) async {
    if (record.isDeleted) {
      await (db.update(
        db.userSites,
      )..where((UserSites t) => t.id.equals(record.id))).write(
        UserSitesCompanion(
          updatedAt: Value<int>(record.updatedAtMs),
          deletedAt: Value<int?>(record.deletedAtMs),
        ),
      );
      return;
    }
    final Map<String, Object?> p = record.payload!;
    final Object? rawHorizon = p['horizonJson'];
    final String? horizonJson;
    if (rawHorizon == null || (rawHorizon is String && rawHorizon.isEmpty)) {
      horizonJson = null;
    } else if (rawHorizon is String && _isValidHorizonJson(rawHorizon)) {
      horizonJson = rawHorizon;
    } else {
      // Unreadable or future-version horizon JSON: preserve any existing local
      // horizon (or null for a new row) so the site itself remains readable.
      final UserSiteRow? existing = await db.siteRow(record.id);
      horizonJson = existing?.horizonJson;
    }
    await db
        .into(db.userSites)
        .insertOnConflictUpdate(
          UserSitesCompanion(
            id: Value<String>(record.id),
            name: Value<String>(_reqString(p, 'name')),
            latitudeDeg: Value<double>(_reqDouble(p, 'latitudeDeg')),
            longitudeDeg: Value<double>(_reqDouble(p, 'longitudeDeg')),
            elevationM: Value<double>(_reqDouble(p, 'elevationM')),
            timeZoneId: Value<String>(_reqString(p, 'timeZoneId')),
            timeZoneManual: Value<bool>(_optBool(p, 'timeZoneManual') ?? false),
            unknownTimeZoneId: Value<String?>(
              _optString(p, 'unknownTimeZoneId'),
            ),
            horizonJson: Value<String?>(horizonJson),
            skyOverride: Value<String?>(_optString(p, 'skyOverride')),
            sortOrder: Value<int>(_optInt(p, 'sortOrder') ?? 0),
            updatedAt: Value<int>(record.updatedAtMs),
            deletedAt: const Value<int?>(null),
          ),
        );
  }

  Future<void> _applyEquipment(SyncRecord record) async {
    if (record.isDeleted) {
      await (db.update(
        db.userEquipment,
      )..where((UserEquipment t) => t.id.equals(record.id))).write(
        UserEquipmentCompanion(
          updatedAt: Value<int>(record.updatedAtMs),
          deletedAt: Value<int?>(record.deletedAtMs),
        ),
      );
      return;
    }
    final Map<String, Object?> p = record.payload!;
    await db
        .into(db.userEquipment)
        .insertOnConflictUpdate(
          UserEquipmentCompanion(
            id: Value<String>(record.id),
            name: Value<String>(_reqString(p, 'name')),
            opticsKind: Value<String>(_reqString(p, 'opticsKind')),
            apertureMm: Value<double?>(_optDouble(p, 'apertureMm')),
            magnification: Value<double?>(_optDouble(p, 'magnification')),
            focalLengthMm: Value<double?>(_optDouble(p, 'focalLengthMm')),
            lightLossMag: Value<double>(_reqDouble(p, 'lightLossMag')),
            eyepiecesJson: Value<String>(
              _optString(p, 'eyepiecesJson') ?? '[]',
            ),
            cameraJson: Value<String?>(_optString(p, 'cameraJson')),
            hasEquatorialMount: Value<bool>(
              _optBool(p, 'hasEquatorialMount') ?? false,
            ),
            hasGuider: Value<bool>(_optBool(p, 'hasGuider') ?? false),
            filtersJson: Value<String>(_optString(p, 'filtersJson') ?? '[]'),
            spectrograph: Value<String>(
              _optString(p, 'spectrograph') ?? 'none',
            ),
            sortOrder: Value<int>(_optInt(p, 'sortOrder') ?? 0),
            updatedAt: Value<int>(record.updatedAtMs),
            deletedAt: const Value<int?>(null),
          ),
        );
  }

  Future<void> _applyDisplaySettings(SyncRecord record) async {
    if (record.isDeleted) {
      await (db.update(
        db.userDisplaySettings,
      )..where((UserDisplaySettings t) => t.id.equals(record.id))).write(
        UserDisplaySettingsCompanion(
          updatedAt: Value<int>(record.updatedAtMs),
          deletedAt: Value<int?>(record.deletedAtMs),
        ),
      );
      return;
    }
    final Map<String, Object?> p = record.payload!;
    await db
        .into(db.userDisplaySettings)
        .insertOnConflictUpdate(
          UserDisplaySettingsCompanion(
            id: Value<String>(record.id),
            appearance: Value<String>(_reqString(p, 'appearance')),
            redBrightness: Value<double>(_reqDouble(p, 'redBrightness')),
            textSize: Value<String>(_reqString(p, 'textSize')),
            lastNonRedAppearance: Value<String>(
              _reqString(p, 'lastNonRedAppearance'),
            ),
            weatherForecastEnabled: Value<bool>(
              _optBool(p, 'weatherForecastEnabled') ?? true,
            ),
            updatedAt: Value<int>(record.updatedAtMs),
            deletedAt: const Value<int?>(null),
          ),
        );
  }

  Future<void> _applyPreference(SyncRecord record) async {
    if (record.isDeleted) {
      final UserPreferenceRow? existing = await db.preferenceRow(record.id);
      if (existing != null) {
        await (db.update(
          db.userPreferences,
        )..where((UserPreferences t) => t.id.equals(record.id))).write(
          UserPreferencesCompanion(
            value: const Value<String?>(null),
            updatedAt: Value<int>(record.updatedAtMs),
            deletedAt: Value<int?>(record.deletedAtMs),
          ),
        );
      }
      return;
    }
    final Map<String, Object?> p = record.payload!;
    await db
        .into(db.userPreferences)
        .insertOnConflictUpdate(
          UserPreferencesCompanion(
            id: Value<String>(record.id),
            value: Value<String?>(_optString(p, 'value')),
            updatedAt: Value<int>(record.updatedAtMs),
            deletedAt: const Value<int?>(null),
          ),
        );
  }

  Future<void> _applyJournalEntry(
    SyncRecord record, {
    required bool syncPhotoThumbnails,
    required Map<String, String> downloadedThumbnailPaths,
  }) async {
    if (record.isDeleted) {
      await (db.update(
        db.userJournalEntries,
      )..where((UserJournalEntries t) => t.id.equals(record.id))).write(
        UserJournalEntriesCompanion(
          updatedAt: Value<int>(record.updatedAtMs),
          deletedAt: Value<int?>(record.deletedAtMs),
        ),
      );
      return;
    }

    final Map<String, Object?> p = record.payload!;
    final UserJournalEntryRow? existing = await db.journalEntryRow(record.id);
    final List<JournalAttachment> existingAttachments = existing == null
        ? const <JournalAttachment>[]
        : _parseAttachmentsJson(existing.attachmentsJson);

    final String mergedAttachmentsJson = _mergeJournalAttachments(
      existingLocal: existingAttachments,
      remotePayloadAttachments: p['attachments'],
      syncPhotoThumbnails: syncPhotoThumbnails,
      downloadedThumbnailPaths: downloadedThumbnailPaths,
    );

    await db
        .into(db.userJournalEntries)
        .insertOnConflictUpdate(
          UserJournalEntriesCompanion(
            id: Value<String>(record.id),
            observedAtMs: Value<int>(_reqInt(p, 'observedAtMs')),
            observingDate: Value<String>(_reqString(p, 'observingDate')),
            targetId: Value<String>(_reqString(p, 'targetId')),
            targetDesignation: Value<String>(
              _reqString(p, 'targetDesignation'),
            ),
            targetSecondaryDesignation: Value<String?>(
              _optString(p, 'targetSecondaryDesignation'),
            ),
            targetEnglishName: Value<String?>(
              _optString(p, 'targetEnglishName'),
            ),
            targetChineseName: Value<String?>(
              _optString(p, 'targetChineseName'),
            ),
            targetCategory: Value<String?>(_optString(p, 'targetCategory')),
            targetDsoType: Value<String?>(_optString(p, 'targetDsoType')),
            targetMessierNumber: Value<int?>(_optInt(p, 'targetMessierNumber')),
            targetCaldwellNumber: Value<int?>(
              _optInt(p, 'targetCaldwellNumber'),
            ),
            targetSpectralType: Value<String?>(
              _optString(p, 'targetSpectralType'),
            ),
            observationKind: Value<String>(
              _optString(p, 'observationKind') ?? 'night',
            ),
            siteId: Value<String?>(_optString(p, 'siteId')),
            siteName: Value<String>(_reqString(p, 'siteName')),
            siteLatitudeDeg: Value<double>(_reqDouble(p, 'siteLatitudeDeg')),
            siteLongitudeDeg: Value<double>(_reqDouble(p, 'siteLongitudeDeg')),
            siteElevationM: Value<double>(_reqDouble(p, 'siteElevationM')),
            siteTimeZoneId: Value<String>(_reqString(p, 'siteTimeZoneId')),
            equipmentId: Value<String?>(_optString(p, 'equipmentId')),
            equipmentName: Value<String>(_reqString(p, 'equipmentName')),
            equipmentJson: Value<String?>(_optString(p, 'equipmentJson')),
            moonPhaseAngleDeg: Value<double>(
              _reqDouble(p, 'moonPhaseAngleDeg'),
            ),
            moonIlluminatedFraction: Value<double>(
              _reqDouble(p, 'moonIlluminatedFraction'),
            ),
            moonIsWaxing: Value<bool>(_reqBool(p, 'moonIsWaxing')),
            moonIsUp: Value<bool?>(_optBool(p, 'moonIsUp')),
            moonAltitudeDeg: Value<double?>(_optDouble(p, 'moonAltitudeDeg')),
            weatherJson: Value<String?>(_optString(p, 'weatherJson')),
            seeingRating: Value<int?>(_optInt(p, 'seeingRating')),
            transparencyRating: Value<int?>(_optInt(p, 'transparencyRating')),
            skyMpsas: Value<double?>(_optDouble(p, 'skyMpsas')),
            notes: Value<String>(_optString(p, 'notes') ?? ''),
            attachmentsJson: Value<String>(mergedAttachmentsJson),
            updatedAt: Value<int>(record.updatedAtMs),
            deletedAt: const Value<int?>(null),
          ),
        );
  }

  /// Extracts remote attachment descriptors (`id`, `kind`, `caption`,
  /// `capturedAtUtc`) from a journal [SyncRecord] payload.
  static List<Map<String, Object?>> remoteAttachmentDescriptors(
    SyncRecord record,
  ) {
    if (record.collection != SyncCollection.journalEntries ||
        record.isDeleted ||
        record.payload == null) {
      return const <Map<String, Object?>>[];
    }
    final Object? raw = record.payload!['attachments'];
    if (raw is! List<Object?>) {
      return const <Map<String, Object?>>[];
    }
    return <Map<String, Object?>>[
      for (final Object? item in raw)
        if (item is Map<String, Object?> &&
            item['id'] is String &&
            (item['id']! as String).isNotEmpty)
          item,
    ];
  }

  static String _mergeJournalAttachments({
    required List<JournalAttachment> existingLocal,
    required Object? remotePayloadAttachments,
    required bool syncPhotoThumbnails,
    required Map<String, String> downloadedThumbnailPaths,
  }) {
    // When photo thumbnail sync is disabled, photos stay strictly local:
    // preserve whatever attachments already exist on this device without
    // wiping local files when another device edits the entry's text notes.
    if (!syncPhotoThumbnails) {
      return jsonEncode(<Map<String, Object?>>[
        for (final JournalAttachment a in existingLocal) a.toJson(),
      ]);
    }

    if (remotePayloadAttachments is! List<Object?>) {
      return jsonEncode(<Map<String, Object?>>[
        for (final JournalAttachment a in existingLocal) a.toJson(),
      ]);
    }

    final Map<String, JournalAttachment> localById =
        <String, JournalAttachment>{
          for (final JournalAttachment a in existingLocal) a.id: a,
        };

    final List<Map<String, Object?>> merged = <Map<String, Object?>>[];
    for (final Object? item in remotePayloadAttachments) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      final Object? rawId = item['id'];
      final Object? rawKind = item['kind'];
      if (rawId is! String || rawId.isEmpty || rawKind is! String) {
        continue;
      }
      final JournalAttachment? existing = localById[rawId];
      final String? path =
          existing?.localPath ?? downloadedThumbnailPaths[rawId];
      if (path == null || path.trim().isEmpty) {
        // No local photo and no downloaded thumbnail available on this device.
        continue;
      }
      merged.add(<String, Object?>{
        'id': rawId,
        'kind': rawKind,
        'localPath': path,
        if (item['caption'] is String) 'caption': item['caption'],
        if (item['capturedAtUtc'] is String)
          'capturedAtUtc': item['capturedAtUtc'],
      });
    }
    return jsonEncode(merged);
  }

  // ---------------------------------------------------------------------------
  // Row -> SyncRecord conversions
  // ---------------------------------------------------------------------------

  static SyncRecord _siteRowToRecord(UserSiteRow row, String deviceId) =>
      SyncRecord(
        collection: SyncCollection.sites,
        id: row.id,
        updatedAtMs: row.updatedAt,
        deletedAtMs: row.deletedAt,
        sourceDeviceId: deviceId,
        payload: row.deletedAt != null
            ? null
            : <String, Object?>{
                'name': row.name,
                'latitudeDeg': row.latitudeDeg,
                'longitudeDeg': row.longitudeDeg,
                'elevationM': row.elevationM,
                'timeZoneId': row.timeZoneId,
                'timeZoneManual': row.timeZoneManual,
                if (row.unknownTimeZoneId != null)
                  'unknownTimeZoneId': row.unknownTimeZoneId,
                if (row.horizonJson != null) 'horizonJson': row.horizonJson,
                if (row.skyOverride != null) 'skyOverride': row.skyOverride,
                'sortOrder': row.sortOrder,
              },
      );

  static SyncRecord _equipmentRowToRecord(
    UserEquipmentRow row,
    String deviceId,
  ) => SyncRecord(
    collection: SyncCollection.equipment,
    id: row.id,
    updatedAtMs: row.updatedAt,
    deletedAtMs: row.deletedAt,
    sourceDeviceId: deviceId,
    payload: row.deletedAt != null
        ? null
        : <String, Object?>{
            'name': row.name,
            'opticsKind': row.opticsKind,
            if (row.apertureMm != null) 'apertureMm': row.apertureMm,
            if (row.magnification != null) 'magnification': row.magnification,
            if (row.focalLengthMm != null) 'focalLengthMm': row.focalLengthMm,
            'lightLossMag': row.lightLossMag,
            'eyepiecesJson': row.eyepiecesJson,
            if (row.cameraJson != null) 'cameraJson': row.cameraJson,
            'hasEquatorialMount': row.hasEquatorialMount,
            'hasGuider': row.hasGuider,
            'filtersJson': row.filtersJson,
            'spectrograph': row.spectrograph,
            'sortOrder': row.sortOrder,
          },
  );

  static SyncRecord _displayRowToRecord(
    UserDisplaySettingsRow row,
    String deviceId,
  ) => SyncRecord(
    collection: SyncCollection.displaySettings,
    id: row.id,
    updatedAtMs: row.updatedAt,
    deletedAtMs: row.deletedAt,
    sourceDeviceId: deviceId,
    payload: row.deletedAt != null
        ? null
        : <String, Object?>{
            'appearance': row.appearance,
            'redBrightness': row.redBrightness,
            'textSize': row.textSize,
            'lastNonRedAppearance': row.lastNonRedAppearance,
            'weatherForecastEnabled': row.weatherForecastEnabled,
          },
  );

  static SyncRecord _preferenceRowToRecord(
    UserPreferenceRow row,
    String deviceId,
  ) => SyncRecord(
    collection: SyncCollection.preferences,
    id: row.id,
    updatedAtMs: row.updatedAt,
    deletedAtMs: row.deletedAt,
    sourceDeviceId: deviceId,
    payload: row.deletedAt != null
        ? null
        : <String, Object?>{'value': row.value},
  );

  static SyncRecord _journalRowToRecord(
    UserJournalEntryRow row,
    String deviceId, {
    required bool includeAttachmentMetadata,
  }) {
    if (row.deletedAt != null) {
      return SyncRecord(
        collection: SyncCollection.journalEntries,
        id: row.id,
        updatedAtMs: row.updatedAt,
        deletedAtMs: row.deletedAt,
        sourceDeviceId: deviceId,
      );
    }

    // Never leak device-local file paths to the remote backend.
    final List<Map<String, Object?>> remoteAttachments =
        includeAttachmentMetadata
        ? <Map<String, Object?>>[
            for (final JournalAttachment a in _parseAttachmentsJson(
              row.attachmentsJson,
            ))
              <String, Object?>{
                'id': a.id,
                'kind': a.kind.name,
                if (a.caption != null) 'caption': a.caption,
                if (a.capturedAtUtc != null)
                  'capturedAtUtc': a.capturedAtUtc!.toIso8601String(),
              },
          ]
        : const <Map<String, Object?>>[];

    return SyncRecord(
      collection: SyncCollection.journalEntries,
      id: row.id,
      updatedAtMs: row.updatedAt,
      sourceDeviceId: deviceId,
      payload: <String, Object?>{
        'observedAtMs': row.observedAtMs,
        'observingDate': row.observingDate,
        'targetId': row.targetId,
        'targetDesignation': row.targetDesignation,
        if (row.targetSecondaryDesignation != null)
          'targetSecondaryDesignation': row.targetSecondaryDesignation,
        if (row.targetEnglishName != null)
          'targetEnglishName': row.targetEnglishName,
        if (row.targetChineseName != null)
          'targetChineseName': row.targetChineseName,
        if (row.targetCategory != null) 'targetCategory': row.targetCategory,
        if (row.targetDsoType != null) 'targetDsoType': row.targetDsoType,
        if (row.targetMessierNumber != null)
          'targetMessierNumber': row.targetMessierNumber,
        if (row.targetCaldwellNumber != null)
          'targetCaldwellNumber': row.targetCaldwellNumber,
        if (row.targetSpectralType != null)
          'targetSpectralType': row.targetSpectralType,
        'observationKind': row.observationKind,
        if (row.siteId != null) 'siteId': row.siteId,
        'siteName': row.siteName,
        'siteLatitudeDeg': row.siteLatitudeDeg,
        'siteLongitudeDeg': row.siteLongitudeDeg,
        'siteElevationM': row.siteElevationM,
        'siteTimeZoneId': row.siteTimeZoneId,
        if (row.equipmentId != null) 'equipmentId': row.equipmentId,
        'equipmentName': row.equipmentName,
        if (row.equipmentJson != null) 'equipmentJson': row.equipmentJson,
        'moonPhaseAngleDeg': row.moonPhaseAngleDeg,
        'moonIlluminatedFraction': row.moonIlluminatedFraction,
        'moonIsWaxing': row.moonIsWaxing,
        if (row.moonIsUp != null) 'moonIsUp': row.moonIsUp,
        if (row.moonAltitudeDeg != null) 'moonAltitudeDeg': row.moonAltitudeDeg,
        if (row.weatherJson != null) 'weatherJson': row.weatherJson,
        if (row.seeingRating != null) 'seeingRating': row.seeingRating,
        if (row.transparencyRating != null)
          'transparencyRating': row.transparencyRating,
        if (row.skyMpsas != null) 'skyMpsas': row.skyMpsas,
        'notes': row.notes,
        if (includeAttachmentMetadata) 'attachments': remoteAttachments,
      },
    );
  }

  static List<JournalAttachment> _parseAttachmentsJson(String raw) {
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return const <JournalAttachment>[];
      }
      final List<JournalAttachment> out = <JournalAttachment>[];
      for (final Object? item in decoded) {
        try {
          out.add(JournalAttachment.fromJson(item));
        } on FormatException {
          // Skip malformed attachment entry.
          // ignore: avoid_catching_errors
        } on ArgumentError {
          // Skip invalid attachment entry.
        }
      }
      return out;
    } on FormatException {
      return const <JournalAttachment>[];
    }
  }

  static bool _isValidHorizonJson(String raw) {
    try {
      HorizonProfile.parseJsonString(raw);
      return true;
    } on FormatException {
      return false;
      // ignore: avoid_catching_errors
    } on ArgumentError {
      return false;
    }
  }

  static String _generateDeviceId() {
    final Random rng = Random.secure();
    final StringBuffer buf = StringBuffer('dev-');
    for (int i = 0; i < 16; i++) {
      buf.write(rng.nextInt(16).toRadixString(16));
    }
    return buf.toString();
  }

  // ---------------------------------------------------------------------------
  // Strict payload field readers
  // ---------------------------------------------------------------------------

  static String _reqString(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value is String) {
      return value;
    }
    throw FormatException('sync payload field "$key" must be a String');
  }

  static String? _optString(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value == null) {
      return null;
    }
    if (value is String) {
      return value;
    }
    throw FormatException('sync payload field "$key" must be a String or null');
  }

  static double _reqDouble(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value is num && value.isFinite) {
      return value.toDouble();
    }
    throw FormatException('sync payload field "$key" must be a finite number');
  }

  static double? _optDouble(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value == null) {
      return null;
    }
    if (value is num && value.isFinite) {
      return value.toDouble();
    }
    throw FormatException(
      'sync payload field "$key" must be a finite number or null',
    );
  }

  static int _reqInt(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value is int) {
      return value;
    }
    throw FormatException('sync payload field "$key" must be an int');
  }

  static int? _optInt(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    throw FormatException('sync payload field "$key" must be an int or null');
  }

  static bool _reqBool(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value is bool) {
      return value;
    }
    throw FormatException('sync payload field "$key" must be a bool');
  }

  static bool? _optBool(Map<String, Object?> map, String key) {
    final Object? value = map[key];
    if (value == null) {
      return null;
    }
    if (value is bool) {
      return value;
    }
    throw FormatException('sync payload field "$key" must be a bool or null');
  }
}
