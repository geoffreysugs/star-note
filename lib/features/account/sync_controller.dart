import 'dart:async' show Timer, unawaited;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/account/account.dart';
import '../../core/privacy/privacy.dart';
import '../../core/store/preference_store.dart';
import '../../core/store/user_database.dart';
import '../../core/sync/sync.dart';
import '../journal/journal_media.dart';
import '../privacy/privacy_controller.dart';
import 'account_controller.dart';

/// Device-local preference key for opt-in journal photo thumbnail sync.
///
/// Uses the `local.` prefix so the toggle stays per-device and is excluded from
/// cloud synchronization.
const String _syncPhotoThumbnailsKey =
    '${PreferenceKeys.localPrefix}sync.photo_thumbnails_v1';

/// Device-local preference key recording the UID of the last account that
/// successfully synced with this local database.
///
/// Uses the `local.` prefix so it is never synced, and is intentionally
/// preserved across sign-out so a different account signing in on the same
/// device must explicitly confirm before merging local records.
const String _syncOwnerUidKey =
    '${PreferenceKeys.localPrefix}sync.owner_uid_v1';

/// [SyncAuthTokenProvider] backed directly by [AccountController], sharing its
/// serialized token refresh queue and session revocation handling.
class AccountControllerTokenProvider implements SyncAuthTokenProvider {
  const AccountControllerTokenProvider({required this.accountController});

  final AccountController accountController;

  @override
  Future<SyncAuthCredentials?> getCredentials({
    bool forceRefresh = false,
  }) async {
    if (!accountController.isSignedIn) {
      return null;
    }
    final AccountResult<AuthSession> result = await accountController
        .ensureFreshSession(force: forceRefresh);
    switch (result) {
      case AccountSuccess<AuthSession>(:final AuthSession value):
        return SyncAuthCredentials(uid: value.user.uid, idToken: value.idToken);
      case AccountFailure<AuthSession>(:final AccountError error):
        throw SyncRemoteException(
          _mapAccountError(error.code),
          'token refresh failed (${error.code.name})',
        );
    }
  }

  static SyncErrorKind _mapAccountError(AccountErrorCode code) {
    return switch (code) {
      AccountErrorCode.networkError ||
      AccountErrorCode.cancelled => SyncErrorKind.offline,
      AccountErrorCode.tooManyRequests => SyncErrorKind.rateLimited,
      AccountErrorCode.serviceError => SyncErrorKind.serverError,
      AccountErrorCode.storageError => SyncErrorKind.unknown,
      AccountErrorCode.notConfigured ||
      AccountErrorCode.invalidEmail ||
      AccountErrorCode.weakPassword ||
      AccountErrorCode.emailAlreadyInUse ||
      AccountErrorCode.invalidCredentials ||
      AccountErrorCode.userDisabled ||
      AccountErrorCode.sessionExpired ||
      AccountErrorCode.oauthNotConfigured ||
      AccountErrorCode.oauthFailed => SyncErrorKind.unauthorized,
    };
  }
}

/// File-backed [SyncThumbnailStore] storing optional synced thumbnails inside
/// [JournalMediaStore.mediaDirectory].
///
/// Local photos are always decoded and re-encoded into a small PNG thumbnail
/// (<= `maxBytes`, default 64 KiB) so camera and GPS EXIF metadata are stripped
/// and original observing photos never leave the device.
class FileSyncThumbnailStore implements SyncThumbnailStore {
  FileSyncThumbnailStore(this.mediaStore, {DateTime Function()? nowUtc})
    : _nowUtc = nowUtc ?? _defaultNowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  /// Longest-edge pixel sizes tried in descending order until the re-encoded
  /// PNG fits within `maxBytes`.
  static const List<int> _candidateLongestEdges = <int>[256, 192, 128, 96];

  final JournalMediaStore mediaStore;
  final DateTime Function() _nowUtc;

  static const Set<String> _supportedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'bmp',
  };

  static const Map<String, String> _mimeToExt = <String, String>{
    'image/jpeg': 'jpg',
    'image/jpg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
    'image/gif': 'gif',
    'image/bmp': 'bmp',
  };

  static String _safeToken(String raw) {
    final String cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    if (cleaned.length <= 48) {
      return cleaned;
    }
    return cleaned.substring(0, 48);
  }

  String _baseFileName(String entryId, String attachmentId) =>
      'thumb_${_safeToken(entryId)}_${_safeToken(attachmentId)}';

  /// Decodes [sourceBytes] and re-encodes as a PNG thumbnail whose byte length
  /// is at most [maxBytes], stripping all container/EXIF metadata.
  static Future<Uint8List?> _encodePngThumbnail(
    Uint8List sourceBytes,
    int maxBytes,
  ) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(sourceBytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final int srcW = descriptor.width;
      final int srcH = descriptor.height;
      if (srcW <= 0 || srcH <= 0) {
        return null;
      }
      final int longest = srcW >= srcH ? srcW : srcH;
      final List<int> targets = <int>[];
      for (final int edge in _candidateLongestEdges) {
        final int clamped = longest < edge ? longest : edge;
        if (clamped > 0 && !targets.contains(clamped)) {
          targets.add(clamped);
        }
      }
      for (final int targetLongest in targets) {
        final int? targetWidth;
        final int? targetHeight;
        if (targetLongest == longest) {
          targetWidth = null;
          targetHeight = null;
        } else if (srcW >= srcH) {
          targetWidth = targetLongest;
          targetHeight = null;
        } else {
          targetWidth = null;
          targetHeight = targetLongest;
        }
        ui.Codec? codec;
        ui.FrameInfo? frame;
        try {
          codec = await descriptor.instantiateCodec(
            targetWidth: targetWidth,
            targetHeight: targetHeight,
          );
          frame = await codec.getNextFrame();
          final ByteData? data = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (data != null &&
              data.lengthInBytes > 0 &&
              data.lengthInBytes <= maxBytes) {
            return Uint8List.fromList(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            );
          }
        } finally {
          frame?.image.dispose();
          codec?.dispose();
        }
      }
      return null;
    } on Object {
      return null;
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  @override
  Future<SyncThumbnail?> readLocalThumbnail({
    required String entryId,
    required String attachmentId,
    required String localPath,
    required int maxBytes,
  }) async {
    if (maxBytes <= 0) {
      return null;
    }
    final String ext = JournalMediaStore.extensionOf(localPath);
    if (!_supportedExtensions.contains(ext)) {
      return null;
    }
    final File file = mediaStore.resolve(localPath);
    final Uint8List sourceBytes;
    try {
      if (!file.existsSync()) {
        return null;
      }
      final int length = await file.length();
      if (length <= 0 || length > mediaStore.maxBytes) {
        return null;
      }
      sourceBytes = await file.readAsBytes();
      if (sourceBytes.isEmpty || sourceBytes.length > mediaStore.maxBytes) {
        return null;
      }
    } on FileSystemException {
      return null;
    }
    final Uint8List? encoded = await _encodePngThumbnail(sourceBytes, maxBytes);
    if (encoded == null) {
      return null;
    }
    return SyncThumbnail(
      entryId: entryId,
      attachmentId: attachmentId,
      bytes: encoded,
      mimeType: 'image/png',
      updatedAtMs: _nowUtc().toUtc().millisecondsSinceEpoch,
    );
  }

  @override
  Future<String?> writeRemoteThumbnail(SyncThumbnail thumbnail) async {
    final String? ext = _mimeToExt[thumbnail.mimeType.trim().toLowerCase()];
    if (ext == null) {
      return null;
    }
    final String fileName =
        '${_baseFileName(thumbnail.entryId, thumbnail.attachmentId)}.$ext';
    final Directory dir = mediaStore.mediaDirectory;
    final File target = File('${dir.path}${Platform.pathSeparator}$fileName');
    final File partial = File('${target.path}.part');
    try {
      await dir.create(recursive: true);
      await partial.writeAsBytes(thumbnail.bytes, flush: true);
      if (target.existsSync()) {
        await target.delete();
      }
      await partial.rename(target.path);
      return '${JournalMediaStore.folderName}/$fileName';
    } on FileSystemException {
      try {
        if (partial.existsSync()) {
          await partial.delete();
        }
      } on FileSystemException {
        // Best-effort cleanup of temp file.
      }
      return null;
    }
  }

  @override
  Future<bool> hasLocalThumbnail({
    required String entryId,
    required String attachmentId,
  }) async {
    final String base = _baseFileName(entryId, attachmentId);
    final Directory dir = mediaStore.mediaDirectory;
    for (final String ext in const <String>[
      'jpg',
      'png',
      'webp',
      'gif',
      'bmp',
    ]) {
      final File f = File('${dir.path}${Platform.pathSeparator}$base.$ext');
      if (f.existsSync()) {
        return true;
      }
    }
    return false;
  }
}

/// High-level cloud sync status rendered on `AccountPage`.
enum SyncUiStatus {
  /// Firebase or local database is not configured; app runs offline only.
  unconfigured,

  /// Firebase is configured, but no user is signed in.
  signedOut,

  /// Sync is currently in progress.
  syncing,

  /// Another account previously synced on this device; user must confirm
  /// before uploading local records to the currently signed-in account.
  needsMergeConfirmation,

  /// Signed in and synced with zero pending local changes.
  synced,

  /// Signed in with pending local changes waiting to sync (or never synced).
  pending,

  /// Last sync could not reach the server; local changes are safely queued.
  offlineQueued,

  /// Waiting for a retry backoff window after a transient error or rate limit.
  backoff,

  /// Session expired or unauthorized; user should sign in again.
  unauthorized,

  /// Non-offline sync error occurred.
  error,
}

/// Factory creating a one-shot [Timer] for debounce and retry scheduling
/// (injectable for deterministic tests).
typedef SyncTimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

/// Orchestrates cloud synchronization between [UserDatabase], [SyncEngine],
/// [PrivacyController] (coordinate fuzzing), and [AccountController].
class SyncController extends ChangeNotifier {
  SyncController({
    required this.accountController,
    required this.privacyController,
    UserDatabase? userDatabase,
    this.remote,
    PreferenceStore? preferences,
    this.thumbnailStore,
    this.onRemoteDataApplied,
    DateTime Function()? nowUtc,
    this.localChangeDebounce = defaultLocalChangeDebounce,
    List<Listenable> localChangeSources = const <Listenable>[],
    SyncTimerFactory? timerFactory,
  }) : _userDatabase = userDatabase,
       _preferences =
           preferences ??
           (userDatabase == null
               ? MemoryPreferenceStore()
               : DatabasePreferenceStore(userDatabase)),
       _nowUtc = nowUtc ?? _defaultNowUtc,
       _localChangeSources = List<Listenable>.unmodifiable(localChangeSources),
       _timerFactory = timerFactory ?? Timer.new {
    _observedUid = accountController.user?.uid;
    accountController.addListener(_onAccountChanged);
    privacyController.addListener(_onPrivacyChanged);
    for (final Listenable source in _localChangeSources) {
      source.addListener(_onLocalChangeSourceNotified);
    }
    _rebuildEngine();
  }

  /// Default debounce window after local data changes before triggering an
  /// automatic background sync.
  static const Duration defaultLocalChangeDebounce = Duration(seconds: 30);

  /// Minimum interval between the start of the previous sync and a foreground
  /// resume-triggered sync, preventing redundant requests on frequent desktop
  /// focus switches or system picker dialogs.
  static const Duration resumeSyncMinInterval = Duration(minutes: 2);

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  final AccountController accountController;
  final PrivacyController privacyController;
  final UserDatabase? _userDatabase;
  final SyncRemote? remote;
  final PreferenceStore _preferences;
  final SyncThumbnailStore? thumbnailStore;

  /// Invoked after a sync pass pulls one or more remote records into
  /// [UserDatabase] so in-memory feature controllers can reload their views.
  final Future<void> Function()? onRemoteDataApplied;

  /// Debounce duration applied after local data changes before running an
  /// automatic sync.
  final Duration localChangeDebounce;

  final DateTime Function() _nowUtc;
  final List<Listenable> _localChangeSources;
  final SyncTimerFactory _timerFactory;

  SyncEngine? _engine;
  String? _observedUid;
  String? _ownerUid;
  bool _mergePromptDismissed = false;
  bool _loaded = false;
  bool _syncing = false;
  bool _syncPhotoThumbnails = false;
  bool _pendingResetAfterSync = false;
  bool _applyingRemoteData = false;
  bool _startupSyncTriggered = false;
  bool _resyncAfterCurrent = false;
  bool _disposed = false;
  Timer? _debounceTimer;
  Timer? _retryTimer;
  DateTime? _lastSyncStartedAtUtc;
  SyncStateSnapshot? _snapshot;
  SyncResult? _lastResult;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _rebuildEngine() {
    final UserDatabase? db = _userDatabase;
    final SyncRemote? activeRemote = remote;
    if (db == null || activeRemote == null) {
      _engine = null;
      return;
    }
    _engine = SyncEngine(
      db: db,
      remote: activeRemote,
      options: SyncOptions(syncPhotoThumbnails: _syncPhotoThumbnails),
      thumbnailStore: thumbnailStore,
      transform: privacyController.syncTransform,
      clock: _nowUtc,
    );
  }

  /// Whether cloud sync is wired to both a local database and a remote backend
  /// with Firebase configured.
  bool get isAvailable =>
      accountController.isConfigured && _userDatabase != null && remote != null;

  /// Whether an account session is currently active.
  bool get isSignedIn => accountController.isSignedIn;

  /// Whether [load] has completed at least once.
  bool get isLoaded => _loaded;

  /// Whether a sync run is currently in flight.
  bool get isSyncing => _syncing;

  /// Whether a debounced automatic sync is currently scheduled after local
  /// data changes.
  bool get hasPendingLocalChangeSync => _debounceTimer != null;

  /// Whether an automatic retry timer is currently armed for [nextRetryAtUtc].
  bool get hasScheduledRetry => _retryTimer != null;

  /// Whether optional journal photo thumbnail sync (<= 64 KiB) is enabled.
  /// Defaults to `false`.
  bool get syncPhotoThumbnails => _syncPhotoThumbnails;

  /// UID of the account that last successfully synced on this device, or `null`
  /// if no account has synced yet.
  String? get lastSyncedOwnerUid => _ownerUid;

  /// Whether another account previously synced on this device and the currently
  /// signed-in account differs from that owner.
  bool get hasAccountMismatch {
    final String? currentUid = accountController.user?.uid;
    return currentUid != null && _ownerUid != null && _ownerUid != currentUid;
  }

  /// Current effective coordinate precision applied to outbound sync payloads.
  CoordinatePrecision get effectiveSyncPrecision =>
      privacyController.settings.effectiveSyncPrecision;

  /// Latest inspected metadata snapshot from [SyncEngine], if available.
  SyncStateSnapshot? get snapshot => _snapshot;

  /// Most recent [SyncResult] from [syncNow], cleared on sign-out.
  SyncResult? get lastResult => _lastResult;

  /// Timestamp of the last completed sync in UTC, or `null` if never synced.
  DateTime? get lastSyncedAtUtc => _snapshot?.lastSyncedAtUtc;

  /// Number of local records waiting to be pushed on the next sync.
  int get pendingCount => _snapshot?.pendingCount ?? 0;

  /// Next retry timestamp when exponential backoff is active.
  DateTime? get nextRetryAtUtc =>
      _lastResult?.nextRetryAtUtc ?? _snapshot?.nextRetryAtUtc;

  /// Most recent error kind persisted or returned by [SyncEngine].
  SyncErrorKind? get lastErrorKind {
    final SyncResult? result = _lastResult;
    if (result != null) {
      return switch (result.status) {
        SyncStatus.success || SyncStatus.alreadyRunning => null,
        SyncStatus.offline => SyncErrorKind.offline,
        SyncStatus.timeout => SyncErrorKind.timeout,
        SyncStatus.rateLimited => SyncErrorKind.rateLimited,
        SyncStatus.unauthorized => SyncErrorKind.unauthorized,
        SyncStatus.serverError => SyncErrorKind.serverError,
        SyncStatus.invalidData => SyncErrorKind.invalidData,
        SyncStatus.backoff => _snapshot?.lastErrorKind,
        SyncStatus.unknown => SyncErrorKind.unknown,
      };
    }
    return _snapshot?.lastErrorKind;
  }

  /// Derived UI status for rendering the sync ledger on `AccountPage`.
  SyncUiStatus get uiStatus {
    if (!isAvailable) {
      return SyncUiStatus.unconfigured;
    }
    if (!isSignedIn) {
      return SyncUiStatus.signedOut;
    }
    if (_syncing) {
      return SyncUiStatus.syncing;
    }
    if (hasAccountMismatch && !_mergePromptDismissed) {
      return SyncUiStatus.needsMergeConfirmation;
    }
    final SyncErrorKind? err = lastErrorKind;
    if (err == SyncErrorKind.unauthorized) {
      return SyncUiStatus.unauthorized;
    }
    if (err == SyncErrorKind.offline || err == SyncErrorKind.timeout) {
      return SyncUiStatus.offlineQueued;
    }
    if (err == SyncErrorKind.rateLimited) {
      return SyncUiStatus.backoff;
    }
    if (err != null) {
      return SyncUiStatus.error;
    }
    final DateTime? retryAt = nextRetryAtUtc;
    if (retryAt != null && retryAt.isAfter(_nowUtc())) {
      return SyncUiStatus.backoff;
    }
    if (pendingCount > 0 || lastSyncedAtUtc == null) {
      return SyncUiStatus.pending;
    }
    return SyncUiStatus.synced;
  }

  /// Loads persisted local sync preferences and inspects current pending state.
  Future<void> load() async {
    try {
      final bool? storedThumb = await _preferences.getBool(
        _syncPhotoThumbnailsKey,
      );
      _syncPhotoThumbnails = storedThumb ?? false;
      final String? storedOwner = await _preferences.getString(
        _syncOwnerUidKey,
      );
      _ownerUid = storedOwner == null || storedOwner.isEmpty
          ? null
          : storedOwner;
      _rebuildEngine();
      if (isAvailable && isSignedIn) {
        await _inspectInternal();
      }
    } on Object {
      // Fall back safely to defaults.
    } finally {
      _loaded = true;
      _safeNotify();
    }
  }

  /// Refreshes [snapshot] (pending count, last synced time, retry state) from
  /// the local database without contacting the remote.
  Future<void> refreshState() async {
    if (_disposed || !isAvailable || !isSignedIn) {
      return;
    }
    try {
      await _inspectInternal();
    } on Object {
      // Ignore transient DB inspection failures.
    } finally {
      _safeNotify();
    }
  }

  Future<void> _inspectInternal() async {
    final SyncEngine? engine = _engine;
    if (engine == null) {
      return;
    }
    _snapshot = await engine.inspectState();
  }

  /// Toggles optional journal photo thumbnail synchronization (<= 64 KiB).
  ///
  /// Saved strictly locally under `local.sync.photo_thumbnails_v1`.
  Future<void> setSyncPhotoThumbnails(bool enabled) async {
    if (_syncPhotoThumbnails == enabled || _syncing) {
      return;
    }
    _syncPhotoThumbnails = enabled;
    _rebuildEngine();
    _safeNotify();
    try {
      await _preferences.setBool(_syncPhotoThumbnailsKey, enabled);
    } on Object {
      // Keep in-memory choice even if persistence fails.
    }
    if (enabled && isAvailable && isSignedIn) {
      try {
        await _engine?.requeueJournalThumbnails();
      } on Object {
        // Best-effort requeue; toggle remains saved.
      }
      notifyLocalDataChanged();
    }
    if (isAvailable && isSignedIn) {
      await refreshState();
    }
  }

  /// Dismisses the cross-account merge confirmation prompt for now without
  /// syncing. The prompt will reappear if the user later requests a sync.
  void dismissAccountMergePrompt() {
    if (_disposed || _mergePromptDismissed) {
      return;
    }
    _mergePromptDismissed = true;
    _safeNotify();
  }

  /// Runs a one-time automatic sync pass after app startup.
  ///
  /// Respects retry backoff (`force: false`) and cross-account merge
  /// confirmation. If a persisted retry window is still in the future, arms the
  /// automatic retry timer for [nextRetryAtUtc].
  Future<SyncResult?> syncOnStartup() async {
    if (_disposed || _startupSyncTriggered) {
      return null;
    }
    _startupSyncTriggered = true;
    if (!isAvailable || !isSignedIn) {
      return null;
    }
    return syncAuto();
  }

  /// Invoked when the app returns to the foreground (`AppLifecycleState.resumed`).
  ///
  /// Triggers an automatic sync (`force: false`) so remote changes are pulled
  /// and any expired retry/offline queue recovers promptly, while throttling
  /// repeated focus/resume events within [resumeSyncMinInterval] of the last
  /// sync start.
  Future<SyncResult?> onAppResumed() {
    if (_disposed || !isAvailable || !isSignedIn) {
      return Future<SyncResult?>.value();
    }
    final DateTime? last = _lastSyncStartedAtUtc;
    if (last != null) {
      final Duration elapsed = _nowUtc().difference(last);
      if (elapsed >= Duration.zero && elapsed < resumeSyncMinInterval) {
        return Future<SyncResult?>.value();
      }
    }
    return syncAuto();
  }

  /// Notifies the controller that local user data may have changed and
  /// schedules (or resets) a debounced automatic sync after
  /// [localChangeDebounce].
  ///
  /// Ignored while applying pulled remote data, when offline/signed out, when
  /// awaiting cross-account merge confirmation, or after an unauthorized error.
  void notifyLocalDataChanged() {
    if (_disposed ||
        !isAvailable ||
        !isSignedIn ||
        _applyingRemoteData ||
        hasAccountMismatch ||
        lastErrorKind == SyncErrorKind.unauthorized) {
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = _timerFactory(localChangeDebounce, _onDebounceTimerFired);
  }

  /// Runs an automatic pull-then-push sync pass that respects retry backoff
  /// (`force: false`) and never bypasses cross-account merge confirmation.
  ///
  /// Returns `null` when sync is unavailable, signed out, already running,
  /// unauthorized, or awaiting cross-account merge confirmation.
  Future<SyncResult?> syncAuto() =>
      _runSync(force: false, confirmAccountMerge: false);

  /// Runs a manual pull-then-push sync pass immediately (bypassing backoff).
  ///
  /// When another account previously synced on this device, returns `null` and
  /// surfaces [SyncUiStatus.needsMergeConfirmation] unless
  /// [confirmAccountMerge] is `true`.
  ///
  /// Returns `null` when sync is unavailable, signed out, already running, or
  /// awaiting cross-account merge confirmation.
  Future<SyncResult?> syncNow({bool confirmAccountMerge = false}) =>
      _runSync(force: true, confirmAccountMerge: confirmAccountMerge);

  Future<SyncResult?> _runSync({
    required bool force,
    required bool confirmAccountMerge,
  }) async {
    if (_disposed || !isAvailable || !isSignedIn || _syncing) {
      return null;
    }
    final SyncEngine? engine = _engine;
    if (engine == null) {
      return null;
    }
    final String? startUid = accountController.user?.uid;
    if (startUid == null) {
      return null;
    }
    if (!force && lastErrorKind == SyncErrorKind.unauthorized) {
      _cancelTimers();
      return null;
    }

    if (!_loaded && _ownerUid == null) {
      try {
        final String? storedOwner = await _preferences.getString(
          _syncOwnerUidKey,
        );
        if (storedOwner != null && storedOwner.isNotEmpty) {
          _ownerUid = storedOwner;
        }
      } on Object {
        // Proceed with in-memory state if preference read fails.
      }
      if (_disposed || _syncing || accountController.user?.uid != startUid) {
        return null;
      }
    }

    if (_ownerUid != null && _ownerUid != startUid && !confirmAccountMerge) {
      _cancelTimers();
      if (force) {
        _mergePromptDismissed = false;
      }
      _safeNotify();
      return null;
    }

    _cancelTimers();
    _resyncAfterCurrent = false;
    _lastSyncStartedAtUtc = _nowUtc();
    _syncing = true;
    if (force) {
      _mergePromptDismissed = false;
    }
    _safeNotify();

    try {
      // Record the owner UID before invoking engine.sync(): pull applies
      // remote records incrementally and push runs in batches, so even an
      // interrupted or failed sync mixes this device's local database with
      // startUid's cloud data.
      if (_ownerUid != startUid) {
        _ownerUid = startUid;
        try {
          await _preferences.setString(_syncOwnerUidKey, startUid);
        } on Object {
          // Keep in-memory owner UID even if preference write fails.
        }
      }
      if (_disposed) {
        return null;
      }
      if (_pendingResetAfterSync || accountController.user?.uid != startUid) {
        _pendingResetAfterSync = false;
        await _resetMetadataOnly();
        return null;
      }

      final SyncResult result = await engine.sync(force: force);
      if (_disposed) {
        return result;
      }

      // If the user signed out or switched accounts while sync was in flight,
      // discard the stale result and clear sync metadata without touching local
      // user data. Keep _ownerUid as startUid because local data may already
      // contain records pulled from startUid.
      if (_pendingResetAfterSync || accountController.user?.uid != startUid) {
        _pendingResetAfterSync = false;
        await _resetMetadataOnly();
        return result;
      }

      _lastResult = result;
      await _inspectInternal();

      if (result.pulledCount > 0 && onRemoteDataApplied != null) {
        _applyingRemoteData = true;
        try {
          await onRemoteDataApplied!();
        } on Object {
          // Reload failures do not negate the completed sync.
        } finally {
          _applyingRemoteData = false;
        }
      }

      return result;
    } finally {
      _syncing = false;
      _scheduleRetryTimerIfNeeded();
      final bool shouldResync =
          _resyncAfterCurrent &&
          !_disposed &&
          isAvailable &&
          isSignedIn &&
          !hasAccountMismatch &&
          lastErrorKind != SyncErrorKind.unauthorized &&
          _retryTimer == null;
      _resyncAfterCurrent = false;
      _safeNotify();
      if (shouldResync) {
        unawaited(_syncIfLocalPending());
      }
    }
  }

  void _cancelTimers() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _scheduleRetryTimerIfNeeded() {
    _retryTimer?.cancel();
    _retryTimer = null;
    if (_disposed ||
        !isAvailable ||
        !isSignedIn ||
        hasAccountMismatch ||
        lastErrorKind == SyncErrorKind.unauthorized) {
      return;
    }
    final DateTime? retryAt = nextRetryAtUtc;
    if (retryAt == null) {
      return;
    }
    final Duration remaining = retryAt.difference(_nowUtc());
    if (remaining <= Duration.zero) {
      return;
    }
    _retryTimer = _timerFactory(remaining, _onRetryTimerFired);
  }

  void _onDebounceTimerFired() {
    _debounceTimer = null;
    if (_disposed ||
        !isAvailable ||
        !isSignedIn ||
        hasAccountMismatch ||
        lastErrorKind == SyncErrorKind.unauthorized) {
      return;
    }
    if (_syncing) {
      _resyncAfterCurrent = true;
      return;
    }
    unawaited(_syncIfLocalPending());
  }

  void _onRetryTimerFired() {
    _retryTimer = null;
    if (_disposed ||
        !isAvailable ||
        !isSignedIn ||
        hasAccountMismatch ||
        lastErrorKind == SyncErrorKind.unauthorized) {
      return;
    }
    if (_syncing) {
      _resyncAfterCurrent = true;
      return;
    }
    unawaited(syncAuto());
  }

  Future<SyncResult?> _syncIfLocalPending() async {
    final SyncEngine? engine = _engine;
    if (_disposed || engine == null || !isAvailable || !isSignedIn) {
      return null;
    }
    try {
      final List<SyncRecord> dirty = await engine.pendingLocalChanges();
      if (_disposed || dirty.isEmpty) {
        return null;
      }
    } on Object {
      // Proceed to syncAuto so failures are surfaced consistently.
    }
    return syncAuto();
  }

  void _onLocalChangeSourceNotified() {
    notifyLocalDataChanged();
  }

  void _onAccountChanged() {
    if (_disposed) {
      return;
    }
    final String? nextUid = accountController.user?.uid;
    final String? prevUid = _observedUid;
    _observedUid = nextUid;

    if (prevUid != null && nextUid != prevUid) {
      // Signed out or switched to a different account: stop syncing and clear
      // sync metadata while preserving all local user data and _ownerUid.
      _cancelTimers();
      _resyncAfterCurrent = false;
      _lastSyncStartedAtUtc = null;
      _lastResult = null;
      _snapshot = null;
      _mergePromptDismissed = false;
      if (_syncing) {
        _pendingResetAfterSync = true;
      } else {
        unawaited(_resetMetadataOnly(reloadAfter: nextUid != null));
      }
      _safeNotify();
      return;
    }

    if (prevUid == null && nextUid != null) {
      _cancelTimers();
      _resyncAfterCurrent = false;
      _lastSyncStartedAtUtc = null;
      _lastResult = null;
      _mergePromptDismissed = false;
      unawaited(refreshState());
    }
    _safeNotify();
  }

  void _onPrivacyChanged() {
    if (_disposed) {
      return;
    }
    if (!_applyingRemoteData && isAvailable && isSignedIn) {
      notifyLocalDataChanged();
      if (!_syncing) {
        unawaited(refreshState());
      }
    }
    _safeNotify();
  }

  Future<void> _resetMetadataOnly({bool reloadAfter = false}) async {
    final SyncEngine? engine = _engine;
    _cancelTimers();
    _resyncAfterCurrent = false;
    _lastSyncStartedAtUtc = null;
    _lastResult = null;
    _snapshot = null;
    if (engine != null) {
      try {
        await engine.resetSyncState();
      } on Object {
        // Best-effort cleanup of sync cursors/fingerprints.
      }
    }
    if (reloadAfter && !_disposed && isAvailable && isSignedIn) {
      await refreshState();
    } else {
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimers();
    accountController.removeListener(_onAccountChanged);
    privacyController.removeListener(_onPrivacyChanged);
    for (final Listenable source in _localChangeSources) {
      source.removeListener(_onLocalChangeSourceNotified);
    }
    super.dispose();
  }
}

/// Exposes [SyncController] to descendants.
class SyncScope extends InheritedNotifier<SyncController> {
  const SyncScope({
    required SyncController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static SyncController of(BuildContext context) {
    final SyncScope? scope = context
        .dependOnInheritedWidgetOfExactType<SyncScope>();
    assert(scope != null, 'SyncScope not found in widget tree');
    return scope!.notifier!;
  }

  static SyncController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SyncScope>()?.notifier;
  }
}
