import 'sync_models.dart';

/// One page of remote changes returned by [SyncRemote.pull].
class SyncPullPage {
  SyncPullPage({
    required List<SyncRecord> records,
    required this.latestRevision,
    this.nextCursor,
  }) : records = List<SyncRecord>.unmodifiable(records);

  final List<SyncRecord> records;

  /// Monotonic server revision covered up to this page.
  final int latestRevision;

  /// Opaque cursor for the next page, or `null` when no more pages remain.
  final String? nextCursor;
}

/// Outcome of pushing a batch of local records to [SyncRemote.push].
class SyncPushOutcome {
  SyncPushOutcome({
    List<SyncRecord> accepted = const <SyncRecord>[],
    List<SyncRecord> rejectedWithRemote = const <SyncRecord>[],
  }) : accepted = List<SyncRecord>.unmodifiable(accepted),
       rejectedWithRemote = List<SyncRecord>.unmodifiable(rejectedWithRemote);

  /// Records accepted by the remote (with server-assigned `remoteRevision`).
  final List<SyncRecord> accepted;

  /// Remote versions that beat the pushed records under LWW rules and must be
  /// merged back into the local database.
  final List<SyncRecord> rejectedWithRemote;
}

/// Transport-agnostic remote backend for Star Note cloud sync.
///
/// Implementations (such as the upcoming Firestore REST backend or
/// `MemorySyncRemote` in tests) throw [SyncRemoteException] on network, auth,
/// rate-limit, or server errors.
abstract interface class SyncRemote {
  /// Fetches records modified after [cursor] (or from the beginning when
  /// [cursor] is `null`), returning up to [limit] records per page.
  Future<SyncPullPage> pull({required int limit, String? cursor});

  /// Pushes a batch of local records to the remote.
  ///
  /// The remote applies the same LWW rules: records that win are persisted and
  /// returned in [SyncPushOutcome.accepted]; records beaten by a newer remote
  /// version are returned in [SyncPushOutcome.rejectedWithRemote].
  Future<SyncPushOutcome> push(List<SyncRecord> records);

  /// Uploads an optional compressed thumbnail for a journal attachment.
  Future<void> uploadThumbnail(SyncThumbnail thumbnail);

  /// Downloads an optional thumbnail for a journal attachment, returning
  /// `null` if none exists on the remote.
  Future<SyncThumbnail?> downloadThumbnail({
    required String entryId,
    required String attachmentId,
  });
}

/// Abstraction over local journal photo thumbnail storage.
///
/// Keeps `core/sync/` decoupled from image encoding and platform file pickers
/// while allowing opt-in thumbnail sync.
abstract interface class SyncThumbnailStore {
  /// Reads or generates a thumbnail of at most [maxBytes] for a local journal
  /// attachment. Returns `null` if the local file is missing or cannot be
  /// thumbnailed within [maxBytes].
  Future<SyncThumbnail?> readLocalThumbnail({
    required String entryId,
    required String attachmentId,
    required String localPath,
    required int maxBytes,
  });

  /// Persists a downloaded [thumbnail] locally and returns the local path to
  /// reference from `JournalAttachment.localPath`, or `null` if storage is
  /// skipped.
  Future<String?> writeRemoteThumbnail(SyncThumbnail thumbnail);

  /// Returns `true` if a local file or cached thumbnail already exists for
  /// this attachment.
  Future<bool> hasLocalThumbnail({
    required String entryId,
    required String attachmentId,
  });
}
