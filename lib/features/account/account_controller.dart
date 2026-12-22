import 'dart:async' show Completer;

import 'package:material_ui/material_ui.dart';

import '../../core/account/account.dart';

/// Typed non-sensitive status notifications emitted by [AccountController].
enum AccountFeedbackKind {
  signedIn,
  signedUp,
  signedOut,
  passwordResetSent,
  error,
}

/// Non-sensitive feedback payload shown on [AccountPage].
///
/// Security invariant: never carries passwords, ID tokens, or refresh tokens.
class AccountFeedback {
  const AccountFeedback._({
    required this.kind,
    required this.isError,
    this.error,
    this.email,
  });

  const AccountFeedback.signedIn()
    : this._(kind: AccountFeedbackKind.signedIn, isError: false);

  const AccountFeedback.signedUp()
    : this._(kind: AccountFeedbackKind.signedUp, isError: false);

  const AccountFeedback.signedOut()
    : this._(kind: AccountFeedbackKind.signedOut, isError: false);

  const AccountFeedback.passwordResetSent(String email)
    : this._(
        kind: AccountFeedbackKind.passwordResetSent,
        isError: false,
        email: email,
      );

  const AccountFeedback.error(AccountError error)
    : this._(kind: AccountFeedbackKind.error, isError: true, error: error);

  final AccountFeedbackKind kind;
  final bool isError;
  final AccountError? error;
  final String? email;
}

/// Manages the Star Note account session lifecycle for the UI layer.
class AccountController extends ChangeNotifier {
  AccountController({
    AccountService? service,
    this.configLoadResult,
    this.userConfigStore,
    this.sessionOnly = false,
    DateTime Function()? nowUtc,
  }) : _service =
           service ??
           MemoryAccountService(
             isConfigured: false,
             supportsGoogleSignIn: false,
           ),
       _nowUtc = nowUtc ?? _defaultNowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  final AccountService _service;

  /// Result from loading the local untracked `firebase.json` config, if any.
  final FirebaseConfigLoadResult? configLoadResult;

  /// Where users save their own Firebase project, or `null` when this app
  /// instance cannot store one.
  final UserFirebaseConfigStore? userConfigStore;

  final DateTime Function() _nowUtc;

  /// True when local preference storage fell back to memory for this session.
  final bool sessionOnly;

  AuthSession? _session;
  bool _loaded = false;
  bool _busy = false;
  bool _googleSignInPending = false;
  bool _disposed = false;
  Completer<void>? _googleCancelCompleter;
  Future<AccountResult<AuthSession>>? _pendingRefresh;
  AccountFeedback? _feedback;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Underlying [AccountService] (e.g. [FirebaseAuthClient] or
  /// [MemoryAccountService]).
  AccountService get service => _service;

  /// Whether Firebase authentication is configured and ready for sign-in.
  bool get isConfigured => _service.isConfigured;

  /// Whether a local `firebase.json` file was present but failed validation.
  bool get hasInvalidConfig =>
      configLoadResult?.status == FirebaseConfigLoadStatus.invalid;

  /// Whether Google system-browser sign-in is configured.
  bool get supportsGoogleSignIn => _service.supportsGoogleSignIn;

  /// Active authenticated session, or `null` when signed out / offline.
  AuthSession? get session => _session;

  /// Active signed-in user profile, or `null` when signed out.
  AccountUser? get user => _session?.user;

  /// Whether an authenticated session is currently active.
  bool get isSignedIn => _session != null;

  /// Whether the active session's ID token is expired and waiting for an
  /// online refresh (e.g. restored offline at startup).
  bool get isSessionRefreshPending =>
      _session != null && _session!.isExpiredAt(_nowUtc());

  /// Whether [load] has completed at least once.
  bool get isLoaded => _loaded;

  /// Whether an authentication operation is currently in progress.
  bool get isBusy => _busy;

  /// Whether interactive Google browser sign-in is currently waiting for a
  /// callback and can be cancelled via [cancelGoogleSignIn].
  bool get isGoogleSignInPending => _googleSignInPending;

  /// Most recent non-sensitive feedback for [AccountPage].
  AccountFeedback? get feedback => _feedback;

  /// Restores any previously persisted session. Never throws.
  Future<void> load() async {
    if (!isConfigured) {
      _session = null;
      _loaded = true;
      notifyListeners();
      return;
    }
    try {
      final AccountResult<AuthSession?> result = await _service
          .restoreSession();
      switch (result) {
        case AccountSuccess<AuthSession?>(:final AuthSession? value):
          _session = value;
        case AccountFailure<AuthSession?>(:final AccountError error):
          _session = null;
          if (error.code == AccountErrorCode.sessionExpired ||
              error.code == AccountErrorCode.storageError) {
            _feedback = AccountFeedback.error(error);
          }
      }
    } on Object {
      _session = null;
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  /// Clears the currently displayed feedback banner.
  void clearFeedback() {
    if (_feedback == null) {
      return;
    }
    _feedback = null;
    notifyListeners();
  }

  Future<void> _awaitPendingRefresh() async {
    final Future<AccountResult<AuthSession>>? pending = _pendingRefresh;
    if (pending != null) {
      try {
        await pending;
      } on Object {
        // Refresh failure does not block subsequent sign-out or sign-in.
      }
    }
  }

  /// Signs in with an existing [email] and [password].
  ///
  /// Returns `true` when sign-in succeeds.
  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (_busy) {
      return false;
    }
    _busy = true;
    _feedback = null;
    notifyListeners();
    try {
      await _awaitPendingRefresh();
      if (_disposed) {
        return false;
      }
      final AccountResult<AuthSession> result = await _service.signInWithEmail(
        email: email,
        password: password,
      );
      switch (result) {
        case AccountSuccess<AuthSession>(:final AuthSession value):
          _session = value;
          _feedback = const AccountFeedback.signedIn();
          return true;
        case AccountFailure<AuthSession>(:final AccountError error):
          _feedback = AccountFeedback.error(error);
          return false;
      }
    } finally {
      _busy = false;
      _safeNotify();
    }
  }

  /// Registers a new account with [email], [password], and optional
  /// [displayName].
  ///
  /// Returns `true` when registration succeeds.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (_busy) {
      return false;
    }
    _busy = true;
    _feedback = null;
    notifyListeners();
    try {
      await _awaitPendingRefresh();
      if (_disposed) {
        return false;
      }
      final AccountResult<AuthSession> result = await _service.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      switch (result) {
        case AccountSuccess<AuthSession>(:final AuthSession value):
          _session = value;
          _feedback = const AccountFeedback.signedUp();
          return true;
        case AccountFailure<AuthSession>(:final AccountError error):
          _feedback = AccountFeedback.error(error);
          return false;
      }
    } finally {
      _busy = false;
      _safeNotify();
    }
  }

  /// Runs interactive Google sign-in via the system browser.
  ///
  /// Returns `true` when sign-in succeeds. Can be cancelled while waiting for
  /// the browser callback via [cancelGoogleSignIn].
  Future<bool> signInWithGoogle() async {
    if (_busy) {
      return false;
    }
    final Completer<void> cancelCompleter = Completer<void>();
    _busy = true;
    _googleSignInPending = true;
    _googleCancelCompleter = cancelCompleter;
    _feedback = null;
    notifyListeners();
    try {
      await _awaitPendingRefresh();
      if (_disposed) {
        return false;
      }
      if (cancelCompleter.isCompleted) {
        _feedback = const AccountFeedback.error(
          AccountError(AccountErrorCode.cancelled, debugCode: 'USER_CANCELLED'),
        );
        return false;
      }
      final AccountResult<AuthSession> result = await _service.signInWithGoogle(
        cancelSignal: cancelCompleter.future,
      );
      switch (result) {
        case AccountSuccess<AuthSession>(:final AuthSession value):
          _session = value;
          _feedback = const AccountFeedback.signedIn();
          return true;
        case AccountFailure<AuthSession>(:final AccountError error):
          _feedback = AccountFeedback.error(error);
          return false;
      }
    } finally {
      _busy = false;
      _googleSignInPending = false;
      if (identical(_googleCancelCompleter, cancelCompleter)) {
        _googleCancelCompleter = null;
      }
      _safeNotify();
    }
  }

  /// Cancels an in-progress Google browser sign-in, if any.
  void cancelGoogleSignIn() {
    final Completer<void>? completer = _googleCancelCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    cancelGoogleSignIn();
    super.dispose();
  }

  /// Sends a password reset email to [email].
  ///
  /// Returns `true` when the reset request succeeds.
  Future<bool> sendPasswordResetEmail(String email) async {
    if (_busy) {
      return false;
    }
    _busy = true;
    _feedback = null;
    notifyListeners();
    try {
      final String trimmed = email.trim();
      final AccountResult<void> result = await _service.sendPasswordResetEmail(
        trimmed,
      );
      switch (result) {
        case AccountSuccess<void>():
          _feedback = AccountFeedback.passwordResetSent(trimmed);
          return true;
        case AccountFailure<void>(:final AccountError error):
          _feedback = AccountFeedback.error(error);
          return false;
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Ensures the active session has a fresh ID token, refreshing if needed.
  ///
  /// When [force] is `true` (for example after an HTTP 401 from Firestore),
  /// refreshes the token even if it has not yet reached its local expiry
  /// timestamp. Concurrent calls while a refresh is already in flight share the
  /// same request. Transient errors (such as being offline) keep the existing
  /// session intact without surfacing an error banner.
  Future<AccountResult<AuthSession>> ensureFreshSession({bool force = false}) {
    final AuthSession? current = _session;
    if (current == null) {
      return Future<AccountResult<AuthSession>>.value(
        const AccountFailure<AuthSession>(
          AccountError(AccountErrorCode.sessionExpired),
        ),
      );
    }
    if (!force && !current.isExpiredAt(_nowUtc())) {
      return Future<AccountResult<AuthSession>>.value(
        AccountSuccess<AuthSession>(current),
      );
    }
    final Future<AccountResult<AuthSession>>? existing = _pendingRefresh;
    if (existing != null) {
      return existing;
    }
    if (_busy) {
      return Future<AccountResult<AuthSession>>.value(
        const AccountFailure<AuthSession>(
          AccountError(AccountErrorCode.cancelled, debugCode: 'AUTH_BUSY'),
        ),
      );
    }
    late final Future<AccountResult<AuthSession>> pending;
    pending = _runSessionRefresh(current).whenComplete(() {
      if (identical(_pendingRefresh, pending)) {
        _pendingRefresh = null;
      }
    });
    _pendingRefresh = pending;
    return pending;
  }

  Future<AccountResult<AuthSession>> _runSessionRefresh(
    AuthSession current,
  ) async {
    final AccountResult<AuthSession> refreshed = await _service.refreshSession(
      current,
    );
    if (_disposed ||
        _session == null ||
        _session!.user.uid != current.user.uid) {
      return refreshed;
    }
    switch (refreshed) {
      case AccountSuccess<AuthSession>(:final AuthSession value):
        _session = value;
        _safeNotify();
        return refreshed;
      case AccountFailure<AuthSession>(:final AccountError error):
        if (error.code == AccountErrorCode.sessionExpired ||
            error.code == AccountErrorCode.userDisabled) {
          _session = null;
          _feedback = AccountFeedback.error(error);
          try {
            await _service.signOut();
          } on Object {
            // Best-effort cleanup of revoked tokens on disk.
          }
          _safeNotify();
        }
        return refreshed;
    }
  }

  /// Signs out of the current account and clears local tokens.
  ///
  /// Local observing sites, equipment, and journal entries remain untouched.
  Future<bool> signOut() async {
    if (_busy) {
      return false;
    }
    _busy = true;
    _feedback = null;
    notifyListeners();
    try {
      await _awaitPendingRefresh();
      final AccountResult<void> result = await _service.signOut();
      _session = null;
      switch (result) {
        case AccountSuccess<void>():
          _feedback = const AccountFeedback.signedOut();
          return true;
        case AccountFailure<void>(:final AccountError error):
          _feedback = AccountFeedback.error(error);
          return false;
      }
    } finally {
      _busy = false;
      _safeNotify();
    }
  }
}

/// Provides [AccountController] to descendants.
class AccountScope extends InheritedNotifier<AccountController> {
  const AccountScope({
    required AccountController controller,
    required super.child,
    this.entriesVisible = kAccountsEnabled,
    super.key,
  }) : super(notifier: controller);

  /// Whether screens show ways into, and mentions of, accounts and sync.
  final bool entriesVisible;

  static bool showsEntries(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AccountScope>()
          ?.entriesVisible ??
      false;

  static AccountController of(BuildContext context) {
    final AccountScope? scope = context
        .dependOnInheritedWidgetOfExactType<AccountScope>();
    assert(scope != null, 'AccountScope not found in widget tree');
    return scope!.notifier!;
  }

  static AccountController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AccountScope>()?.notifier;
  }
}
