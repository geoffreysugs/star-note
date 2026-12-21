import '../secure/memory_secure_storage.dart';
import '../store/preference_store.dart';
import 'account_models.dart';
import 'account_service.dart';
import 'account_session_store.dart';

class _MemoryUserRecord {
  _MemoryUserRecord({
    required this.user,
    required this.password,
    this.disabled = false,
  });

  AccountUser user;
  String password;
  bool disabled;
}

/// Pure in-memory [AccountService] for tests and offline/unconfigured UI work.
class MemoryAccountService implements AccountService {
  MemoryAccountService({
    AccountSessionStore? sessionStore,
    DateTime Function()? nowUtc,
    this.isConfigured = true,
    bool supportsGoogleSignIn = true,
    this.tokenLifetime = const Duration(hours: 1),
    this.googleSignInEmail = 'stargazer@example.com',
    this.googleSignInDisplayName = 'Star Gazer',
    this.nextError,
  }) : _sessionStore =
           sessionStore ??
           AccountSessionStore(
             secureStorage: MemorySecureStorage(),
             preferences: MemoryPreferenceStore(),
           ),
       _nowUtc = nowUtc ?? _defaultNowUtc,
       _googleSignInEnabled = supportsGoogleSignIn;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  final AccountSessionStore _sessionStore;
  final DateTime Function() _nowUtc;
  @override
  final bool isConfigured;
  final bool _googleSignInEnabled;
  final Duration tokenLifetime;

  /// Account identity used by [signInWithGoogle] in memory.
  final String googleSignInEmail;
  final String? googleSignInDisplayName;

  /// Optional error injected for the next operation (cleared after one use
  /// when [consumeNextError] is true).
  AccountError? nextError;
  bool consumeNextError = true;

  final Map<String, _MemoryUserRecord> _usersByEmail =
      <String, _MemoryUserRecord>{};
  final Map<String, _MemoryUserRecord> _usersByUid =
      <String, _MemoryUserRecord>{};
  final Map<String, String> _uidByIdToken = <String, String>{};
  final Map<String, String> _uidByRefreshToken = <String, String>{};
  final List<String> _passwordResetEmailsSent = <String>[];

  int _counter = 0;

  /// Read-only list of emails that received a password reset request in tests.
  List<String> get passwordResetEmailsSent =>
      List<String>.unmodifiable(_passwordResetEmailsSent);

  @override
  bool get supportsGoogleSignIn => isConfigured && _googleSignInEnabled;

  /// Seeds a user record directly for test setup.
  AccountUser seedUser({
    required String email,
    required String password,
    String? displayName,
    bool emailVerified = false,
    AuthProviderKind provider = AuthProviderKind.password,
    bool disabled = false,
  }) {
    final String normalized = email.trim().toLowerCase();
    final String uid = 'mem-uid-${++_counter}';
    final AccountUser user = AccountUser(
      uid: uid,
      email: normalized,
      displayName: displayName?.trim().isEmpty ?? true
          ? null
          : displayName!.trim(),
      emailVerified: emailVerified,
      provider: provider,
      createdAtUtc: _nowUtc(),
    );
    final _MemoryUserRecord record = _MemoryUserRecord(
      user: user,
      password: password,
      disabled: disabled,
    );
    _usersByEmail[normalized] = record;
    _usersByUid[uid] = record;
    return user;
  }

  /// Revokes a refresh token to test `sessionExpired` handling.
  void revokeRefreshToken(String refreshToken) {
    _uidByRefreshToken.remove(refreshToken);
  }

  AccountError? _takeInjectedError() {
    final AccountError? err = nextError;
    if (err != null && consumeNextError) {
      nextError = null;
    }
    return err;
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Future<AccountResult<AuthSession>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (!isConfigured) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    final AccountError? injected = _takeInjectedError();
    if (injected != null) {
      return AccountFailure<AuthSession>(injected);
    }

    final String normalized = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(normalized)) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.invalidEmail, debugCode: 'INVALID_EMAIL'),
      );
    }
    if (password.length < 6) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.weakPassword, debugCode: 'WEAK_PASSWORD'),
      );
    }
    if (_usersByEmail.containsKey(normalized)) {
      return const AccountFailure<AuthSession>(
        AccountError(
          AccountErrorCode.emailAlreadyInUse,
          debugCode: 'EMAIL_EXISTS',
        ),
      );
    }

    final AccountUser user = seedUser(
      email: normalized,
      password: password,
      displayName: displayName,
    );
    return _issueAndSaveSession(user);
  }

  @override
  Future<AccountResult<AuthSession>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!isConfigured) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    final AccountError? injected = _takeInjectedError();
    if (injected != null) {
      return AccountFailure<AuthSession>(injected);
    }

    final String normalized = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(normalized)) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.invalidEmail, debugCode: 'INVALID_EMAIL'),
      );
    }
    final _MemoryUserRecord? record = _usersByEmail[normalized];
    if (record == null || record.password != password) {
      return const AccountFailure<AuthSession>(
        AccountError(
          AccountErrorCode.invalidCredentials,
          debugCode: 'INVALID_LOGIN_CREDENTIALS',
        ),
      );
    }
    if (record.disabled) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.userDisabled, debugCode: 'USER_DISABLED'),
      );
    }
    return _issueAndSaveSession(record.user);
  }

  @override
  Future<AccountResult<AuthSession>> signInWithGoogle({
    Future<void>? cancelSignal,
  }) async {
    if (!isConfigured) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    if (!supportsGoogleSignIn) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.oauthNotConfigured),
      );
    }
    final AccountError? injected = _takeInjectedError();
    if (injected != null) {
      return AccountFailure<AuthSession>(injected);
    }

    final String normalized = googleSignInEmail.trim().toLowerCase();
    final _MemoryUserRecord? existing = _usersByEmail[normalized];
    final AccountUser user;
    if (existing != null) {
      if (existing.disabled) {
        return const AccountFailure<AuthSession>(
          AccountError(
            AccountErrorCode.userDisabled,
            debugCode: 'USER_DISABLED',
          ),
        );
      }
      user = existing.user;
    } else {
      user = seedUser(
        email: normalized,
        password: '',
        displayName: googleSignInDisplayName,
        emailVerified: true,
        provider: AuthProviderKind.google,
      );
    }
    return _issueAndSaveSession(user);
  }

  @override
  Future<AccountResult<AuthSession>> refreshSession(AuthSession session) async {
    if (!isConfigured) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    final AccountError? injected = _takeInjectedError();
    if (injected != null) {
      return AccountFailure<AuthSession>(injected);
    }

    final String? uid = _uidByRefreshToken[session.refreshToken];
    if (uid == null) {
      return const AccountFailure<AuthSession>(
        AccountError(
          AccountErrorCode.sessionExpired,
          debugCode: 'INVALID_REFRESH_TOKEN',
        ),
      );
    }
    final _MemoryUserRecord? record = _usersByUid[uid];
    if (record == null) {
      return const AccountFailure<AuthSession>(
        AccountError(
          AccountErrorCode.sessionExpired,
          debugCode: 'USER_NOT_FOUND',
        ),
      );
    }
    if (record.disabled) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.userDisabled, debugCode: 'USER_DISABLED'),
      );
    }
    return _issueAndSaveSession(record.user);
  }

  @override
  Future<AccountResult<AccountUser>> lookupUser(String idToken) async {
    if (!isConfigured) {
      return const AccountFailure<AccountUser>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    final AccountError? injected = _takeInjectedError();
    if (injected != null) {
      return AccountFailure<AccountUser>(injected);
    }

    final String? uid = _uidByIdToken[idToken];
    final _MemoryUserRecord? record = uid == null ? null : _usersByUid[uid];
    if (record == null) {
      return const AccountFailure<AccountUser>(
        AccountError(
          AccountErrorCode.sessionExpired,
          debugCode: 'INVALID_ID_TOKEN',
        ),
      );
    }
    return AccountSuccess<AccountUser>(record.user);
  }

  @override
  Future<AccountResult<void>> sendPasswordResetEmail(String email) async {
    if (!isConfigured) {
      return const AccountFailure<void>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    final AccountError? injected = _takeInjectedError();
    if (injected != null) {
      return AccountFailure<void>(injected);
    }

    final String normalized = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(normalized)) {
      return const AccountFailure<void>(
        AccountError(AccountErrorCode.invalidEmail, debugCode: 'INVALID_EMAIL'),
      );
    }
    _passwordResetEmailsSent.add(normalized);
    return const AccountSuccess<void>(null);
  }

  @override
  Future<AccountResult<AuthSession?>> restoreSession() async {
    final AccountResult<AuthSession?> stored = await _sessionStore.read();
    switch (stored) {
      case AccountFailure<AuthSession?>(:final AccountError error):
        return AccountFailure<AuthSession?>(error);
      case AccountSuccess<AuthSession?>(:final AuthSession? value):
        if (value == null) {
          return const AccountSuccess<AuthSession?>(null);
        }
        if (!value.isExpiredAt(_nowUtc())) {
          return AccountSuccess<AuthSession?>(value);
        }
        final AccountResult<AuthSession> refreshed = await refreshSession(
          value,
        );
        switch (refreshed) {
          case AccountSuccess<AuthSession>(:final AuthSession value):
            return AccountSuccess<AuthSession?>(value);
          case AccountFailure<AuthSession>(:final AccountError error):
            if (error.code == AccountErrorCode.networkError ||
                error.code == AccountErrorCode.tooManyRequests ||
                error.code == AccountErrorCode.serviceError) {
              return AccountSuccess<AuthSession?>(value);
            }
            if (error.code == AccountErrorCode.sessionExpired ||
                error.code == AccountErrorCode.userDisabled) {
              await _sessionStore.clear();
            }
            return AccountFailure<AuthSession?>(error);
        }
    }
  }

  @override
  Future<AccountResult<void>> signOut() => _sessionStore.clear();

  Future<AccountResult<AuthSession>> _issueAndSaveSession(
    AccountUser user,
  ) async {
    final int seq = ++_counter;
    final String idToken = 'mem-id-token-${user.uid}-$seq';
    final String refreshToken = 'mem-refresh-token-${user.uid}-$seq';
    _uidByIdToken[idToken] = user.uid;
    _uidByRefreshToken[refreshToken] = user.uid;
    final AuthSession session = AuthSession(
      user: user,
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAtUtc: _nowUtc().add(tokenLifetime),
    );
    final AccountResult<void> saved = await _sessionStore.save(session);
    if (saved case AccountFailure<void>(:final AccountError error)) {
      return AccountFailure<AuthSession>(error);
    }
    return AccountSuccess<AuthSession>(session);
  }
}
