import 'dart:collection';

import 'sync_conflict.dart';
import 'sync_models.dart';
import 'sync_remote.dart';

/// In-memory [SyncRemote] implementation for tests and offline simulation.
///
/// Enforces the exact same per-record Last-Write-Wins rules as the client,
/// assigns strictly monotonic server revisions for cursor-based incremental
/// pulls, stores optional thumbnails, and supports injectable transient or
/// permanent errors.
class MemorySyncRemote implements SyncRemote {
  final Map<SyncRecordKey, SyncRecord> _records = <SyncRecordKey, SyncRecord>{};
  final Map<String, SyncThumbnail> _thumbnails = <String, SyncThumbnail>{};
  int _revision = 0;

  /// Number of `pull` calls received.
  int pullCalls = 0;

  /// Number of `push` calls received.
  int pushCalls = 0;

  /// Number of `uploadThumbnail` calls received.
  int thumbnailUploadCalls = 0;

  /// Number of `downloadThumbnail` calls received.
  int thumbnailDownloadCalls = 0;

  /// If non-null, thrown on the next [pull] call (or on every call while
  /// [failCallsRemaining] is null or > 0).
  SyncRemoteException? pullError;

  /// If non-null, thrown on the next [push] call (or on every call while
  /// [failCallsRemaining] is null or > 0).
  SyncRemoteException? pushError;

  /// If non-null, thrown on thumbnail operations.
  SyncRemoteException? thumbnailError;

  /// Optional counter limiting how many consecutive calls throw [pullError] /
  /// [pushError]. When `null`, errors persist until cleared manually.
  int? failCallsRemaining;

  /// Current server revision counter.
  int get latestRevision => _revision;

  /// Read-only snapshot of all records currently stored on the remote.
  Map<SyncRecordKey, SyncRecord> get storedRecords =>
      UnmodifiableMapView<SyncRecordKey, SyncRecord>(_records);

  /// Read-only snapshot of all uploaded thumbnails (`<entryId>/<attachmentId>`).
  Map<String, SyncThumbnail> get storedThumbnails =>
      UnmodifiableMapView<String, SyncThumbnail>(_thumbnails);

  /// Convenience helper to toggle simulated offline mode on both pull & push.
  void setOffline(bool offline, {String message = 'simulated offline'}) {
    if (offline) {
      final SyncRemoteException err = SyncRemoteException(
        SyncErrorKind.offline,
        message,
      );
      pullError = err;
      pushError = err;
      thumbnailError = err;
      failCallsRemaining = null;
    } else {
      pullError = null;
      pushError = null;
      thumbnailError = null;
      failCallsRemaining = null;
    }
  }

  /// Directly inserts or merges a record into the remote (test helper).
  SyncRecord seedRecord(SyncRecord record) {
    final SyncRecord stored = record.copyWith(remoteRevision: ++_revision);
    _records[stored.key] = stored;
    return stored;
  }

  void _maybeThrow(SyncRemoteException? error) {
    if (error == null) {
      return;
    }
    final int? remaining = failCallsRemaining;
    if (remaining != null) {
      if (remaining <= 0) {
        return;
      }
      failCallsRemaining = remaining - 1;
    }
    throw error;
  }

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) async {
    pullCalls++;
    _maybeThrow(pullError);

    final int afterRev = cursor == null ? 0 : _parseCursor(cursor);
    final List<SyncRecord> changed =
        <SyncRecord>[
          for (final SyncRecord r in _records.values)
            if ((r.remoteRevision ?? 0) > afterRev) r,
        ]..sort(
          (SyncRecord a, SyncRecord b) =>
              (a.remoteRevision ?? 0).compareTo(b.remoteRevision ?? 0),
        );

    if (changed.length <= limit) {
      final int rev = changed.isEmpty
          ? (afterRev > _revision ? afterRev : _revision)
          : changed.last.remoteRevision!;
      return SyncPullPage(records: changed, latestRevision: rev);
    }

    final List<SyncRecord> page = changed.sublist(0, limit);
    final int pageLastRev = page.last.remoteRevision!;
    return SyncPullPage(
      records: page,
      latestRevision: pageLastRev,
      nextCursor: pageLastRev.toString(),
    );
  }

  @override
  Future<SyncPushOutcome> push(List<SyncRecord> records) async {
    pushCalls++;
    _maybeThrow(pushError);

    final List<SyncRecord> accepted = <SyncRecord>[];
    final List<SyncRecord> rejectedWithRemote = <SyncRecord>[];

    for (final SyncRecord incoming in records) {
      final SyncRecord? existing = _records[incoming.key];
      if (existing != null) {
        final int cmp = compareLwwPreference(incoming, existing);
        if (cmp < 0) {
          rejectedWithRemote.add(existing);
          continue;
        }
        if (cmp == 0) {
          // Identical state already stored; accept without bumping revision.
          accepted.add(existing);
          continue;
        }
      }

      final SyncRecord stored = incoming.copyWith(remoteRevision: ++_revision);
      _records[stored.key] = stored;
      accepted.add(stored);
    }

    return SyncPushOutcome(
      accepted: accepted,
      rejectedWithRemote: rejectedWithRemote,
    );
  }

  @override
  Future<void> uploadThumbnail(SyncThumbnail thumbnail) async {
    thumbnailUploadCalls++;
    _maybeThrow(thumbnailError);
    _thumbnails[_thumbKey(thumbnail.entryId, thumbnail.attachmentId)] =
        thumbnail;
  }

  @override
  Future<SyncThumbnail?> downloadThumbnail({
    required String entryId,
    required String attachmentId,
  }) async {
    thumbnailDownloadCalls++;
    _maybeThrow(thumbnailError);
    return _thumbnails[_thumbKey(entryId, attachmentId)];
  }

  static int _parseCursor(String cursor) {
    final int? parsed = int.tryParse(cursor);
    if (parsed == null || parsed < 0) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'invalid pull cursor: "$cursor"',
      );
    }
    return parsed;
  }

  static String _thumbKey(String entryId, String attachmentId) =>
      '$entryId/$attachmentId';
}
