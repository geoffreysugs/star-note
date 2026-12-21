import 'dart:async' show TimeoutException;
import 'dart:io' show SocketException;

import '../store/user_database.dart';
import 'local_sync_adapter.dart';
import 'sync_conflict.dart';
import 'sync_models.dart';
import 'sync_remote.dart';

/// Offline-first, per-record Last-Write-Wins synchronization engine over
/// [UserDatabase] and a pluggable [SyncRemote].
///
/// The local SQLite database remains the single source of truth. Each [sync]
/// run:
/// 1. Pulls incremental remote changes since the stored cursor and merges them
///    using deterministic LWW conflict resolution.
/// 2. Detects local inserts, updates, and soft-delete tombstones by comparing
///    current local rows against persisted synced fingerprints, coalescing any
///    previously queued offline changes.
/// 3. Pushes local changes in batches, resolving any push-time conflicts
///    returned by the remote.
/// 4. Persists remaining changes in the offline retry queue with exponential
///    backoff if a transient failure occurs.
class SyncEngine {
  SyncEngine({
    required UserDatabase db,
    required this.remote,
    this.options = const SyncOptions(),
    this.thumbnailStore,
    this.transform = const PassThroughSyncTransform(),
    String? deviceId,
    Clock? clock,
  }) : _adapter = LocalSyncAdapter(db, deviceId: deviceId),
       _clock = clock ?? db.clock;

  final SyncRemote remote;
  final SyncOptions options;
  final SyncThumbnailStore? thumbnailStore;
  final SyncPayloadTransform transform;

  final LocalSyncAdapter _adapter;
  final Clock _clock;
  bool _running = false;

  /// Returns a snapshot of the persisted sync metadata and pending change
  /// count without contacting the remote.
  Future<SyncStateSnapshot> inspectState() async {
    final String deviceId = await _adapter.getOrCreateDeviceId();
    final String? cursor = await _adapter.readPullCursor();
    final DateTime? lastSynced = await _adapter.readLastSyncedAt();
    final SyncRetryState retry = await _adapter.readRetryState();
    final List<SyncRecord> dirty = await pendingLocalChanges();

    return SyncStateSnapshot(
      deviceId: deviceId,
      pendingCount: dirty.length,
      attemptCount: retry.attemptCount,
      pullCursor: cursor,
      lastSyncedAtUtc: lastSynced,
      nextRetryAtUtc: retry.nextRetryAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              retry.nextRetryAtMs!,
              isUtc: true,
            ),
      lastErrorKind: retry.lastErrorKind,
      lastErrorMessage: retry.lastErrorMessage,
    );
  }

  /// Computes all local records (including tombstones) that have not yet been
  /// synced in their current state, merged with any persisted offline queue
  /// entries.
  Future<List<SyncRecord>> pendingLocalChanges() async {
    final Map<SyncRecordKey, SyncedRecordEntry> synced = await _adapter
        .readSyncedState();
    final Set<SyncRecordKey> queuedKeys = await _adapter.readPendingQueue();
    final Map<SyncRecordKey, SyncRecord> local = await _adapter
        .readAllLocalRecords(
          includeAttachmentMetadata: options.syncPhotoThumbnails,
        );

    final List<SyncRecord> dirty = <SyncRecord>[];

    for (final SyncRecord record in local.values) {
      final SyncedRecordEntry? prev = synced[record.key];
      if (prev == null ||
          !prev.matches(record) ||
          queuedKeys.contains(record.key)) {
        dirty.add(record);
      }
    }

    // Ensure deterministic ordering (oldest updatedAt first, then key).
    dirty.sort((SyncRecord a, SyncRecord b) {
      final int t = a.updatedAtMs.compareTo(b.updatedAtMs);
      if (t != 0) {
        return t;
      }
      return a.key.encoded.compareTo(b.key.encoded);
    });
    return dirty;
  }

  /// Runs a full pull-then-push sync pass.
  ///
  /// Never throws network or remote exceptions; all failures are returned as a
  /// typed [SyncResult]. When [force] is `false`, respects any active retry
  /// backoff window and returns [SyncStatus.backoff] early without contacting
  /// the remote.
  Future<SyncResult> sync({bool force = false}) async {
    final DateTime startUtc = _clock().toUtc();
    if (_running) {
      final List<SyncRecord> dirty = await pendingLocalChanges();
      return SyncResult(
        status: SyncStatus.alreadyRunning,
        completedAtUtc: startUtc,
        pendingCount: dirty.length,
      );
    }

    _running = true;
    int pulledCount = 0;
    int pushedCount = 0;
    int skippedCount = 0;
    int thumbnailsUploaded = 0;
    int thumbnailsDownloaded = 0;
    final List<SyncConflict> conflicts = <SyncConflict>[];
    SyncRetryState retryState = const SyncRetryState();
    Map<SyncRecordKey, SyncedRecordEntry>? syncedState;

    try {
      retryState = await _adapter.readRetryState();
      if (!force && retryState.nextRetryAtMs != null) {
        final int nowMs = startUtc.millisecondsSinceEpoch;
        if (nowMs < retryState.nextRetryAtMs!) {
          final List<SyncRecord> dirty = await pendingLocalChanges();
          return SyncResult(
            status: SyncStatus.backoff,
            completedAtUtc: startUtc,
            pendingCount: dirty.length,
            nextRetryAtUtc: DateTime.fromMillisecondsSinceEpoch(
              retryState.nextRetryAtMs!,
              isUtc: true,
            ),
            errorMessage: retryState.lastErrorMessage,
          );
        }
      }

      syncedState = await _adapter.readSyncedState();
      Set<SyncRecordKey> pendingQueue = await _adapter.readPendingQueue();
      await _adapter.getOrCreateDeviceId();

      // -----------------------------------------------------------------------
      // Phase 1: Pull incremental remote changes and merge with LWW
      // -----------------------------------------------------------------------
      String? cursor = await _adapter.readPullCursor();
      while (true) {
        final SyncPullPage page = await remote.pull(
          cursor: cursor,
          limit: options.pullPageSize,
        );

        for (final SyncRecord rawRemote in page.records) {
          final SyncRecord remoteRecord = transform.afterPull(rawRemote);
          if (remoteRecord.collection == SyncCollection.preferences &&
              PreferenceKeys.isLocalOnly(remoteRecord.id)) {
            skippedCount++;
            continue;
          }

          final SyncRecord? localRecord = await _adapter.readLocalRecord(
            remoteRecord.key,
            includeAttachmentMetadata: options.syncPhotoThumbnails,
          );

          if (localRecord == null) {
            if (remoteRecord.isDeleted) {
              // Tombstone for a record absent on this device: record it in
              // syncedState so we know we already observed it.
              syncedState[remoteRecord.key] = SyncedRecordEntry.fromRecord(
                remoteRecord,
              );
              pendingQueue.remove(remoteRecord.key);
              continue;
            }
            final SyncRecord toApply = transform.reconcileIncoming(
              local: null,
              remote: remoteRecord,
            );
            final _ApplyOutcome outcome = await _applyRemoteWithThumbnails(
              toApply,
            );
            if (outcome.applied) {
              pulledCount++;
              thumbnailsDownloaded += outcome.thumbnailsDownloaded;
              final SyncRecord? stored = await _adapter.readLocalRecord(
                remoteRecord.key,
                includeAttachmentMetadata: options.syncPhotoThumbnails,
              );
              syncedState[remoteRecord.key] = SyncedRecordEntry.fromRecord(
                stored ?? toApply,
              );
              pendingQueue.remove(remoteRecord.key);
            } else {
              skippedCount++;
            }
            continue;
          }

          // Detect our own push echoed back by the remote, or a remote record
          // whose fuzzed payload matches our exact local record at the same
          // timestamp (e.g. after reconcileIncoming preserved exact coords).
          if (rawRemote.updatedAtMs == localRecord.updatedAtMs &&
              rawRemote.isDeleted == localRecord.isDeleted &&
              transform.beforePush(localRecord).canonicalFingerprint() ==
                  rawRemote.canonicalFingerprint()) {
            syncedState[remoteRecord.key] = SyncedRecordEntry.fromRecord(
              localRecord,
            );
            pendingQueue.remove(remoteRecord.key);
            continue;
          }

          final SyncConflictResolution resolution = resolveLwwConflict(
            local: localRecord,
            remote: remoteRecord,
          );

          if (!resolution.hadConflict) {
            // Identical semantic state (e.g. echoing our own push): mark
            // synced without rewriting local DB or counting as a pull.
            syncedState[remoteRecord.key] = SyncedRecordEntry.fromRecord(
              localRecord,
            );
            pendingQueue.remove(remoteRecord.key);
            continue;
          }

          conflicts.add(resolution.conflict!);
          if (resolution.winner == SyncConflictWinner.remote) {
            final SyncRecord toApply = transform.reconcileIncoming(
              local: localRecord,
              remote: remoteRecord,
            );
            final _ApplyOutcome outcome = await _applyRemoteWithThumbnails(
              toApply,
            );
            if (outcome.applied) {
              pulledCount++;
              thumbnailsDownloaded += outcome.thumbnailsDownloaded;
              final SyncRecord? stored = await _adapter.readLocalRecord(
                remoteRecord.key,
                includeAttachmentMetadata: options.syncPhotoThumbnails,
              );
              syncedState[remoteRecord.key] = SyncedRecordEntry.fromRecord(
                stored ?? toApply,
              );
              pendingQueue.remove(remoteRecord.key);
            } else {
              skippedCount++;
            }
          } else {
            // Local won: ensure it is queued for Phase 2 push.
            pendingQueue.add(localRecord.key);
          }
        }

        // Persist pull progress after each page.
        if (page.nextCursor != null) {
          cursor = page.nextCursor;
        } else if (page.latestRevision > 0) {
          cursor = page.latestRevision.toString();
        }
        await _adapter.writePullCursor(cursor);
        await _adapter.writeSyncedState(syncedState);
        await _adapter.writePendingQueue(pendingQueue);

        if (page.nextCursor == null) {
          break;
        }
      }

      // -----------------------------------------------------------------------
      // Phase 2: Detect local dirty changes, coalesce with queue, and push
      // -----------------------------------------------------------------------
      final Map<SyncRecordKey, SyncRecord> allLocal = await _adapter
          .readAllLocalRecords(
            includeAttachmentMetadata: options.syncPhotoThumbnails,
          );
      final List<SyncRecord> toPush = <SyncRecord>[];
      final Set<SyncRecordKey> toPushKeys = <SyncRecordKey>{};

      for (final SyncRecord localRecord in allLocal.values) {
        final SyncedRecordEntry? prev = syncedState[localRecord.key];
        final bool changed = prev == null || !prev.matches(localRecord);
        if (changed || pendingQueue.contains(localRecord.key)) {
          toPush.add(localRecord);
          toPushKeys.add(localRecord.key);
        }
      }

      // Drop stale queued keys that no longer exist in local DB.
      pendingQueue = pendingQueue.intersection(allLocal.keys.toSet())
        ..addAll(toPushKeys);
      await _adapter.writePendingQueue(pendingQueue);

      toPush.sort((SyncRecord a, SyncRecord b) {
        final int t = a.updatedAtMs.compareTo(b.updatedAtMs);
        if (t != 0) {
          return t;
        }
        return a.key.encoded.compareTo(b.key.encoded);
      });

      for (
        int offset = 0;
        offset < toPush.length;
        offset += options.pushBatchSize
      ) {
        final int end = (offset + options.pushBatchSize).clamp(
          0,
          toPush.length,
        );
        final List<SyncRecord> localBatch = toPush.sublist(offset, end);
        final Map<SyncRecordKey, SyncRecord> localByKey =
            <SyncRecordKey, SyncRecord>{
              for (final SyncRecord r in localBatch) r.key: r,
            };
        final List<SyncRecord> outboundBatch = <SyncRecord>[
          for (final SyncRecord r in localBatch) transform.beforePush(r),
        ];

        final SyncPushOutcome outcome = await remote.push(outboundBatch);

        for (final SyncRecord accepted in outcome.accepted) {
          final SyncRecord? localOriginal = localByKey[accepted.key];
          if (localOriginal != null) {
            if (options.syncPhotoThumbnails &&
                thumbnailStore != null &&
                localOriginal.collection == SyncCollection.journalEntries &&
                !localOriginal.isDeleted) {
              thumbnailsUploaded += await _uploadEntryThumbnails(
                localOriginal.id,
              );
            }
            syncedState[accepted.key] = SyncedRecordEntry.fromRecord(
              localOriginal,
            );
            pendingQueue.remove(accepted.key);
            pushedCount++;
          }
        }

        for (final SyncRecord rawRejectedRemote in outcome.rejectedWithRemote) {
          final SyncRecord remoteRecord = transform.afterPull(
            rawRejectedRemote,
          );
          final SyncRecord? localOriginal = localByKey[remoteRecord.key];
          if (localOriginal != null) {
            final SyncConflictResolution resolution = resolveLwwConflict(
              local: localOriginal,
              remote: remoteRecord,
            );
            if (resolution.hadConflict) {
              conflicts.add(resolution.conflict!);
            }
            if (resolution.winner == SyncConflictWinner.remote) {
              final SyncRecord toApply = transform.reconcileIncoming(
                local: localOriginal,
                remote: remoteRecord,
              );
              final _ApplyOutcome applied = await _applyRemoteWithThumbnails(
                toApply,
              );
              if (applied.applied) {
                pulledCount++;
                thumbnailsDownloaded += applied.thumbnailsDownloaded;
                final SyncRecord? stored = await _adapter.readLocalRecord(
                  remoteRecord.key,
                  includeAttachmentMetadata: options.syncPhotoThumbnails,
                );
                syncedState[remoteRecord.key] = SyncedRecordEntry.fromRecord(
                  stored ?? toApply,
                );
                pendingQueue.remove(remoteRecord.key);
              } else {
                skippedCount++;
              }
            }
          }
        }

        await _adapter.writeSyncedState(syncedState);
        await _adapter.writePendingQueue(pendingQueue);
      }

      final DateTime finishedUtc = _clock().toUtc();
      await _adapter.writeLastSyncedAt(finishedUtc);
      await _adapter.writeRetryState(const SyncRetryState());

      return SyncResult(
        status: SyncStatus.success,
        completedAtUtc: finishedUtc,
        pulledCount: pulledCount,
        pushedCount: pushedCount,
        skippedCount: skippedCount,
        conflicts: conflicts,
        thumbnailsUploaded: thumbnailsUploaded,
        thumbnailsDownloaded: thumbnailsDownloaded,
        pendingCount: pendingQueue.length,
      );
    } on SyncRemoteException catch (e) {
      if (syncedState != null) {
        await _adapter.writeSyncedState(syncedState);
      }
      return _handleFailure(
        kind: e.kind,
        message: e.message,
        retryAfter: e.retryAfter,
        previousRetry: retryState,
        pulledCount: pulledCount,
        pushedCount: pushedCount,
        skippedCount: skippedCount,
        conflicts: conflicts,
        thumbnailsUploaded: thumbnailsUploaded,
        thumbnailsDownloaded: thumbnailsDownloaded,
      );
    } on SocketException catch (e) {
      if (syncedState != null) {
        await _adapter.writeSyncedState(syncedState);
      }
      return _handleFailure(
        kind: SyncErrorKind.offline,
        message: e.message,
        previousRetry: retryState,
        pulledCount: pulledCount,
        pushedCount: pushedCount,
        skippedCount: skippedCount,
        conflicts: conflicts,
        thumbnailsUploaded: thumbnailsUploaded,
        thumbnailsDownloaded: thumbnailsDownloaded,
      );
    } on TimeoutException catch (e) {
      if (syncedState != null) {
        await _adapter.writeSyncedState(syncedState);
      }
      return _handleFailure(
        kind: SyncErrorKind.timeout,
        message: e.message ?? 'sync request timed out',
        previousRetry: retryState,
        pulledCount: pulledCount,
        pushedCount: pushedCount,
        skippedCount: skippedCount,
        conflicts: conflicts,
        thumbnailsUploaded: thumbnailsUploaded,
        thumbnailsDownloaded: thumbnailsDownloaded,
      );
    } on Object catch (e) {
      if (syncedState != null) {
        await _adapter.writeSyncedState(syncedState);
      }
      return _handleFailure(
        kind: SyncErrorKind.unknown,
        message: e.runtimeType.toString(),
        previousRetry: retryState,
        pulledCount: pulledCount,
        pushedCount: pushedCount,
        skippedCount: skippedCount,
        conflicts: conflicts,
        thumbnailsUploaded: thumbnailsUploaded,
        thumbnailsDownloaded: thumbnailsDownloaded,
      );
    } finally {
      _running = false;
    }
  }

  /// Marks all active (non-deleted) sites and journal entries with a fresh
  /// timestamp (without changing their contents) so the next [sync] re-uploads
  /// them at the current privacy precision and wins LWW on the remote.
  Future<int> requeueLocationRecords() {
    final int nowMs = _clock().toUtc().millisecondsSinceEpoch;
    return _adapter.touchLocationRecords(nowMs);
  }

  /// Marks all active (non-deleted) journal entries that have local
  /// attachments with a fresh timestamp so enabling thumbnail sync uploads
  /// their attachment metadata and thumbnails on the next [sync].
  Future<int> requeueJournalThumbnails() {
    final int nowMs = _clock().toUtc().millisecondsSinceEpoch;
    return _adapter.touchJournalEntriesWithAttachments(nowMs);
  }

  /// Clears all persisted sync cursors, synced fingerprints, and retry queues
  /// (for example on sign-out or account switch). Local user data is untouched.
  Future<void> resetSyncState() => _adapter.clearAllSyncMetadata();

  Future<SyncResult> _handleFailure({
    required SyncErrorKind kind,
    required String message,
    required SyncRetryState previousRetry,
    required int pulledCount,
    required int pushedCount,
    required int skippedCount,
    required List<SyncConflict> conflicts,
    required int thumbnailsUploaded,
    required int thumbnailsDownloaded,
    Duration? retryAfter,
  }) async {
    final DateTime nowUtc = _clock().toUtc();
    final List<SyncRecord> remaining = await pendingLocalChanges();
    await _adapter.writePendingQueue(<SyncRecordKey>{
      for (final SyncRecord r in remaining) r.key,
    });

    final int nextAttempt = previousRetry.attemptCount + 1;
    int? nextRetryAtMs;
    if (kind.isRetryable && nextAttempt <= options.retryPolicy.maxAttempts) {
      final Duration backoff =
          retryAfter ?? options.retryPolicy.delayForAttempt(nextAttempt);
      nextRetryAtMs = nowUtc.add(backoff).millisecondsSinceEpoch;
    }

    await _adapter.writeRetryState(
      SyncRetryState(
        attemptCount: nextAttempt,
        nextRetryAtMs: nextRetryAtMs,
        lastErrorKind: kind,
        lastErrorMessage: message,
      ),
    );

    return SyncResult(
      status: _statusForError(kind),
      completedAtUtc: nowUtc,
      pulledCount: pulledCount,
      pushedCount: pushedCount,
      skippedCount: skippedCount,
      conflicts: conflicts,
      thumbnailsUploaded: thumbnailsUploaded,
      thumbnailsDownloaded: thumbnailsDownloaded,
      pendingCount: remaining.length,
      nextRetryAtUtc: nextRetryAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(nextRetryAtMs, isUtc: true),
      errorMessage: message,
    );
  }

  Future<_ApplyOutcome> _applyRemoteWithThumbnails(
    SyncRecord remoteRecord,
  ) async {
    final Map<String, String> downloadedPaths = <String, String>{};
    int downloadedCount = 0;

    if (options.syncPhotoThumbnails &&
        thumbnailStore != null &&
        remoteRecord.collection == SyncCollection.journalEntries &&
        !remoteRecord.isDeleted) {
      final List<LocalJournalAttachmentRef> existingLocal = await _adapter
          .readLocalJournalAttachments(remoteRecord.id);
      final Set<String> existingLocalIds = <String>{
        for (final LocalJournalAttachmentRef ref in existingLocal)
          ref.attachment.id,
      };
      final List<Map<String, Object?>> descriptors =
          LocalSyncAdapter.remoteAttachmentDescriptors(remoteRecord);
      for (final Map<String, Object?> desc in descriptors) {
        final String attachmentId = desc['id']! as String;
        if (existingLocalIds.contains(attachmentId)) {
          continue;
        }
        final bool alreadyLocal = await thumbnailStore!.hasLocalThumbnail(
          entryId: remoteRecord.id,
          attachmentId: attachmentId,
        );
        if (alreadyLocal) {
          continue;
        }
        final SyncThumbnail? thumb = await remote.downloadThumbnail(
          entryId: remoteRecord.id,
          attachmentId: attachmentId,
        );
        if (thumb == null || thumb.byteLength > options.maxThumbnailBytes) {
          continue;
        }
        final String? savedPath = await thumbnailStore!.writeRemoteThumbnail(
          thumb,
        );
        if (savedPath != null && savedPath.trim().isNotEmpty) {
          downloadedPaths[attachmentId] = savedPath;
          downloadedCount++;
        }
      }
    }

    try {
      await _adapter.applyRemoteRecord(
        remoteRecord,
        syncPhotoThumbnails: options.syncPhotoThumbnails,
        downloadedThumbnailPaths: downloadedPaths,
      );
      return _ApplyOutcome(
        applied: true,
        thumbnailsDownloaded: downloadedCount,
      );
    } on FormatException {
      return const _ApplyOutcome(applied: false, thumbnailsDownloaded: 0);
    }
  }

  Future<int> _uploadEntryThumbnails(String entryId) async {
    final SyncThumbnailStore? store = thumbnailStore;
    if (store == null) {
      return 0;
    }
    final List<LocalJournalAttachmentRef> attachments = await _adapter
        .readLocalJournalAttachments(entryId);
    int uploaded = 0;
    for (final LocalJournalAttachmentRef ref in attachments) {
      final SyncThumbnail? thumb = await store.readLocalThumbnail(
        entryId: entryId,
        attachmentId: ref.attachment.id,
        localPath: ref.attachment.localPath,
        maxBytes: options.maxThumbnailBytes,
      );
      if (thumb == null || thumb.byteLength > options.maxThumbnailBytes) {
        continue;
      }
      await remote.uploadThumbnail(thumb);
      uploaded++;
    }
    return uploaded;
  }

  static SyncStatus _statusForError(SyncErrorKind kind) => switch (kind) {
    SyncErrorKind.offline => SyncStatus.offline,
    SyncErrorKind.timeout => SyncStatus.timeout,
    SyncErrorKind.rateLimited => SyncStatus.rateLimited,
    SyncErrorKind.unauthorized => SyncStatus.unauthorized,
    SyncErrorKind.serverError => SyncStatus.serverError,
    SyncErrorKind.invalidData => SyncStatus.invalidData,
    SyncErrorKind.unknown => SyncStatus.unknown,
  };
}

class _ApplyOutcome {
  const _ApplyOutcome({
    required this.applied,
    required this.thumbnailsDownloaded,
  });

  final bool applied;
  final int thumbnailsDownloaded;
}
