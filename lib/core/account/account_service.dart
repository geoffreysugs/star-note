import 'account_models.dart';

/// Contract for Star Note account authentication and session lifecycle.
///
/// Implementations:
/// - [FirebaseAuthClient]: production Identity Toolkit + Secure Token REST
///   client over `dart:io` [HttpClient] with [AccountSessionStore] persistence.
/// - [MemoryAccountService]: pure in-memory implementation for unit/widget
///   tests and offline previews.
abstract interface class AccountService {
  /// Whether Firebase authentication is configured and ready for network calls.
  bool get isConfigured;

  /// Whether Google system-browser sign-in is configured.
  bool get supportsGoogleSignIn;

  /// Registers a new account with [email] and [password] and persists the session.
  Future<AccountResult<AuthSession>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  /// Signs in with an existing [email] and [password] and persists the session.
  Future<AccountResult<AuthSession>> signInWithEmail({
    required String email,
    required String password,
  });

  /// Runs interactive Google OAuth sign-in, exchanges the credential with
  /// Firebase `signInWithIdp`, and persists the session.
  ///
  /// When [cancelSignal] completes before browser authentication finishes,
  /// returns `AccountFailure(AccountError(AccountErrorCode.cancelled))`.
  Future<AccountResult<AuthSession>> signInWithGoogle({
    Future<void>? cancelSignal,
  });

  /// Exchanges [session.refreshToken] for a fresh ID token and persists the
  /// updated session.
  Future<AccountResult<AuthSession>> refreshSession(AuthSession session);

  /// Fetches the latest [AccountUser] profile for [idToken] (`accounts:lookup`).
  Future<AccountResult<AccountUser>> lookupUser(String idToken);

  /// Sends a password reset email via Firebase `accounts:sendOobCode`.
  Future<AccountResult<void>> sendPasswordResetEmail(String email);

  /// Restores a previously saved session from [AccountSessionStore].
  ///
  /// Returns `AccountSuccess(null)` when no session is stored. If the stored
  /// ID token is expired, automatically attempts [refreshSession]:
  /// - If refresh succeeds, returns the refreshed session.
  /// - If refresh fails with a transient error (`networkError`,
  ///   `tooManyRequests`, or `serviceError`), keeps the stored session intact
  ///   and returns `AccountSuccess(storedSession)` so offline users stay signed
  ///   in until connectivity returns.
  /// - If the refresh token has been revoked (`sessionExpired`) or the account
  ///   is disabled (`userDisabled`), clears local storage and returns
  ///   `AccountFailure`.
  Future<AccountResult<AuthSession?>> restoreSession();

  /// Clears stored tokens and session metadata from local storage.
  Future<AccountResult<void>> signOut();
}
