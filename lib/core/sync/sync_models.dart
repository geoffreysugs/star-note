import 'dart:convert' show jsonEncode;
import 'dart:typed_data';

/// Logical collections replicated by the Star Note sync engine.
enum SyncCollection {
  sites,
  equipment,
  displaySettings,
  preferences,
  journalEntries,
}

/// Unique identifier for a record across all [SyncCollection]s.
class SyncRecordKey {
  const SyncRecordKey(this.collection, this.id);

  /// Parses the `<collection>:<id>` string format produced by [encoded].
  factory SyncRecordKey.parse(String raw) {
    final int sep = raw.indexOf(':');
    if (sep <= 0 || sep == raw.length - 1) {
      throw FormatException('invalid sync record key: "$raw"');
    }
    final String collectionName = raw.substring(0, sep);
    final String id = raw.substring(sep + 1);
    for (final SyncCollection c in SyncCollection.values) {
      if (c.name == collectionName) {
        return SyncRecordKey(c, id);
      }
    }
    throw FormatException('unknown sync collection: "$collectionName"');
  }

  final SyncCollection collection;
  final String id;

  String get encoded => '${collection.name}:$id';

  @override
  bool operator ==(Object other) =>
      other is SyncRecordKey &&
      other.collection == collection &&
      other.id == id;

  @override
  int get hashCode => Object.hash(collection, id);

  @override
  String toString() => encoded;
}

/// A single versioned record exchanged between the local database and a
/// [SyncRemote].
///
/// Active records carry a non-null [payload] and `deletedAtMs == null`.
/// Soft-deleted tombstones carry a non-null [deletedAtMs] and `payload == null`.
class SyncRecord {
  SyncRecord({
    required this.collection,
    required this.id,
    required this.updatedAtMs,
    this.deletedAtMs,
    Map<String, Object?>? payload,
    this.sourceDeviceId,
    this.remoteRevision,
  }) : payload = payload == null
           ? null
           : Map<String, Object?>.unmodifiable(_deepFreezeMap(payload)) {
    if (id.isEmpty) {
      throw ArgumentError('sync record id must not be empty');
    }
    if (updatedAtMs < 0) {
      throw ArgumentError('sync record updatedAtMs must be >= 0: $updatedAtMs');
    }
    if (deletedAtMs != null && deletedAtMs! < 0) {
      throw ArgumentError('sync record deletedAtMs must be >= 0: $deletedAtMs');
    }
    if (deletedAtMs == null && this.payload == null) {
      throw ArgumentError(
        'active sync record ${collection.name}:$id must include a payload',
      );
    }
  }

  factory SyncRecord.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('sync record is not a JSON object');
    }
    final Object? rawCollection = json['collection'];
    if (rawCollection is! String) {
      throw const FormatException('sync record "collection" is missing');
    }
    SyncCollection? collection;
    for (final SyncCollection c in SyncCollection.values) {
      if (c.name == rawCollection) {
        collection = c;
        break;
      }
    }
    if (collection == null) {
      throw FormatException('unknown sync collection "$rawCollection"');
    }

    final Object? rawId = json['id'];
    if (rawId is! String || rawId.isEmpty) {
      throw const FormatException('sync record "id" is invalid');
    }
    final Object? rawUpdatedAt = json['updatedAtMs'];
    if (rawUpdatedAt is! int || rawUpdatedAt < 0) {
      throw const FormatException('sync record "updatedAtMs" is invalid');
    }
    final Object? rawDeletedAt = json['deletedAtMs'];
    if (rawDeletedAt != null && (rawDeletedAt is! int || rawDeletedAt < 0)) {
      throw const FormatException('sync record "deletedAtMs" is invalid');
    }
    final Object? rawPayload = json['payload'];
    Map<String, Object?>? payload;
    if (rawPayload != null) {
      if (rawPayload is! Map<String, Object?>) {
        throw const FormatException('sync record "payload" is not an object');
      }
      payload = rawPayload;
    }
    if (rawDeletedAt == null && payload == null) {
      throw const FormatException('active sync record is missing "payload"');
    }
    final Object? rawDevice = json['sourceDeviceId'];
    if (rawDevice != null && rawDevice is! String) {
      throw const FormatException('sync record "sourceDeviceId" is mistyped');
    }
    final Object? rawRevision = json['remoteRevision'];
    if (rawRevision != null && rawRevision is! int) {
      throw const FormatException('sync record "remoteRevision" is mistyped');
    }

    return SyncRecord(
      collection: collection,
      id: rawId,
      updatedAtMs: rawUpdatedAt,
      deletedAtMs: rawDeletedAt as int?,
      payload: rawDeletedAt != null ? null : payload,
      sourceDeviceId: rawDevice as String?,
      remoteRevision: rawRevision as int?,
    );
  }

  static const Object _keep = Object();

  final SyncCollection collection;
  final String id;
  final int updatedAtMs;
  final int? deletedAtMs;
  final Map<String, Object?>? payload;
  final String? sourceDeviceId;
  final int? remoteRevision;

  SyncRecordKey get key => SyncRecordKey(collection, id);

  bool get isDeleted => deletedAtMs != null;

  SyncRecord copyWith({
    int? updatedAtMs,
    Object? deletedAtMs = _keep,
    Object? payload = _keep,
    Object? sourceDeviceId = _keep,
    Object? remoteRevision = _keep,
  }) => SyncRecord(
    collection: collection,
    id: id,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    deletedAtMs: identical(deletedAtMs, _keep)
        ? this.deletedAtMs
        : deletedAtMs as int?,
    payload: identical(payload, _keep)
        ? this.payload
        : payload as Map<String, Object?>?,
    sourceDeviceId: identical(sourceDeviceId, _keep)
        ? this.sourceDeviceId
        : sourceDeviceId as String?,
    remoteRevision: identical(remoteRevision, _keep)
        ? this.remoteRevision
        : remoteRevision as int?,
  );

  /// Deterministic canonical JSON representation of the record's semantic
  /// content (ignoring transport-only fields like [remoteRevision] and
  /// [sourceDeviceId]). Used for change detection and tie-breaking.
  String canonicalFingerprint() {
    if (isDeleted) {
      return 'DEL:$deletedAtMs';
    }
    return 'ACT:${jsonEncode(_canonicalizeValue(payload))}';
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'collection': collection.name,
    'id': id,
    'updatedAtMs': updatedAtMs,
    if (deletedAtMs != null) 'deletedAtMs': deletedAtMs,
    if (payload != null) 'payload': payload,
    if (sourceDeviceId != null) 'sourceDeviceId': sourceDeviceId,
    if (remoteRevision != null) 'remoteRevision': remoteRevision,
  };

  @override
  String toString() =>
      'SyncRecord(${collection.name}:$id, updatedAt=$updatedAtMs, '
      'deleted=$isDeleted, rev=$remoteRevision)';
}

/// Optional journal attachment thumbnail payload synced only when the user
/// opts in (`SyncOptions.syncPhotoThumbnails == true`).
class SyncThumbnail {
  SyncThumbnail({
    required this.entryId,
    required this.attachmentId,
    required Uint8List bytes,
    required this.mimeType,
    required this.updatedAtMs,
  }) : bytes = Uint8List.fromList(bytes) {
    if (entryId.isEmpty || attachmentId.isEmpty) {
      throw ArgumentError(
        'thumbnail entryId and attachmentId must not be empty',
      );
    }
    if (bytes.isEmpty) {
      throw ArgumentError('thumbnail bytes must not be empty');
    }
    if (mimeType.trim().isEmpty) {
      throw ArgumentError('thumbnail mimeType must not be empty');
    }
  }

  final String entryId;
  final String attachmentId;
  final Uint8List bytes;
  final String mimeType;
  final int updatedAtMs;

  int get byteLength => bytes.length;
}

/// Which side won a per-record Last-Write-Wins conflict.
enum SyncConflictWinner { local, remote }

/// Audit entry describing a conflict resolved during a sync pass.
class SyncConflict {
  const SyncConflict({
    required this.collection,
    required this.recordId,
    required this.winner,
    required this.localUpdatedAtMs,
    required this.remoteUpdatedAtMs,
    required this.localDeleted,
    required this.remoteDeleted,
  });

  final SyncCollection collection;
  final String recordId;
  final SyncConflictWinner winner;
  final int localUpdatedAtMs;
  final int remoteUpdatedAtMs;
  final bool localDeleted;
  final bool remoteDeleted;

  SyncRecordKey get key => SyncRecordKey(collection, recordId);

  @override
  String toString() =>
      'SyncConflict(${collection.name}:$recordId, winner=${winner.name}, '
      'local=$localUpdatedAtMs, remote=$remoteUpdatedAtMs)';
}

/// Classified error kinds returned by a [SyncRemote].
enum SyncErrorKind {
  offline,
  timeout,
  rateLimited,
  unauthorized,
  serverError,
  invalidData,
  unknown;

  /// Whether retrying with exponential backoff makes sense for this error.
  bool get isRetryable => switch (this) {
    SyncErrorKind.offline ||
    SyncErrorKind.timeout ||
    SyncErrorKind.rateLimited ||
    SyncErrorKind.serverError => true,
    SyncErrorKind.unauthorized ||
    SyncErrorKind.invalidData ||
    SyncErrorKind.unknown => false,
  };
}

/// Exception thrown by [SyncRemote] implementations and caught by `SyncEngine`.
class SyncRemoteException implements Exception {
  const SyncRemoteException(this.kind, this.message, {this.retryAfter});

  final SyncErrorKind kind;
  final String message;

  /// Optional server-requested retry delay (e.g. from HTTP `Retry-After`).
  final Duration? retryAfter;

  @override
  String toString() => 'SyncRemoteException(${kind.name}): $message';
}

/// High-level outcome of a `SyncEngine.sync` call.
enum SyncStatus {
  success,
  offline,
  timeout,
  rateLimited,
  unauthorized,
  serverError,
  invalidData,
  backoff,
  alreadyRunning,
  unknown,
}

/// Typed result returned by `SyncEngine.sync` (sync never throws network
/// errors into callers).
class SyncResult {
  SyncResult({
    required this.status,
    required DateTime completedAtUtc,
    this.pulledCount = 0,
    this.pushedCount = 0,
    this.skippedCount = 0,
    List<SyncConflict> conflicts = const <SyncConflict>[],
    this.thumbnailsUploaded = 0,
    this.thumbnailsDownloaded = 0,
    this.pendingCount = 0,
    DateTime? nextRetryAtUtc,
    this.errorMessage,
  }) : completedAtUtc = completedAtUtc.toUtc(),
       nextRetryAtUtc = nextRetryAtUtc?.toUtc(),
       conflicts = List<SyncConflict>.unmodifiable(conflicts);

  final SyncStatus status;
  final DateTime completedAtUtc;
  final int pulledCount;
  final int pushedCount;
  final int skippedCount;
  final List<SyncConflict> conflicts;
  final int thumbnailsUploaded;
  final int thumbnailsDownloaded;
  final int pendingCount;
  final DateTime? nextRetryAtUtc;
  final String? errorMessage;

  bool get isSuccess => status == SyncStatus.success;

  int get conflictCount => conflicts.length;
}

/// Read-only snapshot of persisted sync engine state.
class SyncStateSnapshot {
  SyncStateSnapshot({
    required this.deviceId,
    required this.pendingCount,
    required this.attemptCount,
    this.pullCursor,
    DateTime? lastSyncedAtUtc,
    DateTime? nextRetryAtUtc,
    this.lastErrorKind,
    this.lastErrorMessage,
  }) : lastSyncedAtUtc = lastSyncedAtUtc?.toUtc(),
       nextRetryAtUtc = nextRetryAtUtc?.toUtc();

  final String deviceId;
  final int pendingCount;
  final int attemptCount;
  final String? pullCursor;
  final DateTime? lastSyncedAtUtc;
  final DateTime? nextRetryAtUtc;
  final SyncErrorKind? lastErrorKind;
  final String? lastErrorMessage;
}

/// Exponential backoff configuration for retrying failed sync runs.
class SyncRetryPolicy {
  const SyncRetryPolicy({
    this.initialDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
    this.backoffMultiplier = 2.0,
    this.maxAttempts = 5,
  }) : assert(backoffMultiplier >= 1.0),
       assert(maxAttempts >= 1);

  final Duration initialDelay;
  final Duration maxDelay;
  final double backoffMultiplier;
  final int maxAttempts;

  /// Returns the delay to wait after failure number [attempt] (1-indexed).
  Duration delayForAttempt(int attempt) {
    if (attempt <= 1) {
      return initialDelay <= maxDelay ? initialDelay : maxDelay;
    }
    double ms = initialDelay.inMilliseconds.toDouble();
    final int maxMs = maxDelay.inMilliseconds;
    for (int i = 1; i < attempt; i++) {
      ms *= backoffMultiplier;
      if (ms >= maxMs) {
        return maxDelay;
      }
    }
    return Duration(milliseconds: ms.round().clamp(0, maxMs));
  }
}

/// Configuration for `SyncEngine`.
class SyncOptions {
  const SyncOptions({
    this.syncPhotoThumbnails = false,
    this.maxThumbnailBytes = defaultMaxThumbnailBytes,
    this.pullPageSize = 200,
    this.pushBatchSize = 100,
    this.retryPolicy = const SyncRetryPolicy(),
  }) : assert(maxThumbnailBytes > 0),
       assert(pullPageSize > 0),
       assert(pushBatchSize > 0);

  /// Default thumbnail size cap (64 KiB) to keep remote bandwidth and storage
  /// predictable.
  static const int defaultMaxThumbnailBytes = 64 * 1024;

  /// Whether journal photo thumbnails are synced. Defaults to `false` so
  /// photos stay strictly local unless the user opts in.
  final bool syncPhotoThumbnails;

  /// Maximum thumbnail payload size in bytes when [syncPhotoThumbnails] is on.
  final int maxThumbnailBytes;

  /// Maximum records requested per `SyncRemote.pull` page.
  final int pullPageSize;

  /// Maximum records sent per `SyncRemote.push` batch.
  final int pushBatchSize;

  /// Retry backoff policy for transient failures.
  final SyncRetryPolicy retryPolicy;
}

/// Optional hook for transforming record payloads on the sync boundary (for
/// example coordinate fuzzing in privacy settings).
abstract interface class SyncPayloadTransform {
  SyncRecord beforePush(SyncRecord record);
  SyncRecord afterPull(SyncRecord record);

  /// Reconciles an incoming [remote] record against the existing [local]
  /// record (if any) right before persisting [remote] into the local database.
  ///
  /// Implementations such as coordinate fuzzing can preserve exact local
  /// coordinates when [remote] only carries the fuzzed form of [local].
  SyncRecord reconcileIncoming({
    required SyncRecord? local,
    required SyncRecord remote,
  });
}

/// Default no-op [SyncPayloadTransform].
class PassThroughSyncTransform implements SyncPayloadTransform {
  const PassThroughSyncTransform();

  @override
  SyncRecord beforePush(SyncRecord record) => record;

  @override
  SyncRecord afterPull(SyncRecord record) => record;

  @override
  SyncRecord reconcileIncoming({
    required SyncRecord? local,
    required SyncRecord remote,
  }) => remote;
}

Map<String, Object?> _deepFreezeMap(Map<String, Object?> input) =>
    <String, Object?>{
      for (final MapEntry<String, Object?> entry in input.entries)
        entry.key: _deepFreezeValue(entry.value),
    };

Object? _deepFreezeValue(Object? value) {
  if (value is Map<String, Object?>) {
    return Map<String, Object?>.unmodifiable(_deepFreezeMap(value));
  }
  if (value is List<Object?>) {
    return List<Object?>.unmodifiable(<Object?>[
      for (final Object? item in value) _deepFreezeValue(item),
    ]);
  }
  return value;
}

Object? _canonicalizeValue(Object? value) {
  if (value is Map<String, Object?>) {
    final List<String> keys = value.keys.toList()..sort();
    return <String, Object?>{
      for (final String key in keys) key: _canonicalizeValue(value[key]),
    };
  }
  if (value is List<Object?>) {
    return <Object?>[
      for (final Object? item in value) _canonicalizeValue(item),
    ];
  }
  return value;
}
