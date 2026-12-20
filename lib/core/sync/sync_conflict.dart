import 'sync_models.dart';

/// Outcome of comparing a local [SyncRecord] and a remote [SyncRecord] for the
/// same [SyncRecordKey].
class SyncConflictResolution {
  const SyncConflictResolution({
    required this.winner,
    required this.winningRecord,
    this.conflict,
  });

  final SyncConflictWinner winner;
  final SyncRecord winningRecord;

  /// Non-null when both records differed and a real LWW resolution occurred.
  final SyncConflict? conflict;

  bool get hadConflict => conflict != null;
}

/// Resolves a conflict between [local] and [remote] using deterministic
/// per-record Last-Write-Wins (LWW) ordering.
///
/// Order (strict total order on distinct record states, guaranteeing that any
/// number of devices converge to the exact same state regardless of sync
/// order):
/// 1. Higher `updatedAtMs` wins.
/// 2. On an exact millisecond tie, a deletion tombstone (`isDeleted == true`)
///    beats an active record so deletions do not resurrect.
/// 3. If both records have the same `updatedAtMs` and identical semantic
///    fingerprint, no conflict is recorded (remote wins so transport metadata
///    like `remoteRevision` is adopted).
/// 4. Otherwise, deterministic tie-breaker by `sourceDeviceId` (lexicographic)
///    and finally `canonicalFingerprint()` (lexicographic).
SyncConflictResolution resolveLwwConflict({
  required SyncRecord local,
  required SyncRecord remote,
}) {
  if (local.collection != remote.collection || local.id != remote.id) {
    throw ArgumentError(
      'cannot resolve conflict for different keys: ${local.key} vs ${remote.key}',
    );
  }

  final String localFp = local.canonicalFingerprint();
  final String remoteFp = remote.canonicalFingerprint();

  if (local.updatedAtMs == remote.updatedAtMs &&
      local.isDeleted == remote.isDeleted &&
      localFp == remoteFp) {
    return SyncConflictResolution(
      winner: SyncConflictWinner.remote,
      winningRecord: remote,
    );
  }

  final SyncConflictWinner winner = compareLwwPreference(local, remote) >= 0
      ? SyncConflictWinner.local
      : SyncConflictWinner.remote;

  return SyncConflictResolution(
    winner: winner,
    winningRecord: winner == SyncConflictWinner.local ? local : remote,
    conflict: SyncConflict(
      collection: local.collection,
      recordId: local.id,
      winner: winner,
      localUpdatedAtMs: local.updatedAtMs,
      remoteUpdatedAtMs: remote.updatedAtMs,
      localDeleted: local.isDeleted,
      remoteDeleted: remote.isDeleted,
    ),
  );
}

/// Strict total-order comparator used by both client and remote LWW merges.
///
/// Returns `> 0` if [a] wins over [b], `< 0` if [b] wins over [a], and `0`
/// only when both records are semantically identical with the same timestamp
/// and source device.
int compareLwwPreference(SyncRecord a, SyncRecord b) {
  final int timeCmp = a.updatedAtMs.compareTo(b.updatedAtMs);
  if (timeCmp != 0) {
    return timeCmp;
  }
  if (a.isDeleted != b.isDeleted) {
    return a.isDeleted ? 1 : -1;
  }
  final String fpA = a.canonicalFingerprint();
  final String fpB = b.canonicalFingerprint();
  if (fpA == fpB) {
    return 0;
  }
  final int deviceCmp = (a.sourceDeviceId ?? '').compareTo(
    b.sourceDeviceId ?? '',
  );
  if (deviceCmp != 0) {
    return deviceCmp;
  }
  return fpA.compareTo(fpB);
}
