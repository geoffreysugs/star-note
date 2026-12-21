/// Sign-in provider associated with a Star Note account session.
enum AuthProviderKind {
  password,
  google;

  static AuthProviderKind fromWire(String? value) {
    return switch (value) {
      'google' || 'google.com' => AuthProviderKind.google,
      _ => AuthProviderKind.password,
    };
  }
}

/// Non-secret profile metadata for a signed-in Star Note user.
class AccountUser {
  const AccountUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.emailVerified = false,
    this.provider = AuthProviderKind.password,
    this.createdAtUtc,
  });

  final String uid;
  final String email;
  final String? displayName;
  final bool emailVerified;
  final AuthProviderKind provider;
  final DateTime? createdAtUtc;

  AccountUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    bool clearDisplayName = false,
    bool? emailVerified,
    AuthProviderKind? provider,
    DateTime? createdAtUtc,
  }) {
    return AccountUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: clearDisplayName ? null : (displayName ?? this.displayName),
      emailVerified: emailVerified ?? this.emailVerified,
      provider: provider ?? this.provider,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'uid': uid,
    'email': email,
    if (displayName != null) 'displayName': displayName,
    'emailVerified': emailVerified,
    'provider': provider.name,
    if (createdAtUtc != null)
      'createdAtUtcMs': createdAtUtc!.toUtc().millisecondsSinceEpoch,
  };

  static AccountUser fromJson(Map<String, Object?> json) {
    final Object? uid = json['uid'];
    final Object? email = json['email'];
    if (uid is! String || uid.isEmpty || email is! String || email.isEmpty) {
      throw const FormatException('AccountUser requires non-empty uid/email.');
    }
    final Object? displayName = json['displayName'];
    final Object? emailVerified = json['emailVerified'];
    final Object? provider = json['provider'];
    final Object? createdAtMs = json['createdAtUtcMs'];
    return AccountUser(
      uid: uid,
      email: email,
      displayName: displayName is String && displayName.isNotEmpty
          ? displayName
          : null,
      emailVerified: emailVerified is bool && emailVerified,
      provider: AuthProviderKind.fromWire(provider is String ? provider : null),
      createdAtUtc: createdAtMs is int
          ? DateTime.fromMillisecondsSinceEpoch(createdAtMs, isUtc: true)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AccountUser &&
            other.uid == uid &&
            other.email == email &&
            other.displayName == displayName &&
            other.emailVerified == emailVerified &&
            other.provider == provider &&
            other.createdAtUtc == createdAtUtc;
  }

  @override
  int get hashCode => Object.hash(
    uid,
    email,
    displayName,
    emailVerified,
    provider,
    createdAtUtc,
  );

  @override
  String toString() =>
      'AccountUser(uid=$uid, provider=${provider.name}, '
      'emailVerified=$emailVerified)';
}

/// Active authenticated session holding short-lived ID token and refresh token.
///
/// Security invariant: [toString] MUST NEVER include [idToken] or
/// [refreshToken].
class AuthSession {
  const AuthSession({
    required this.user,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAtUtc,
  });

  final AccountUser user;
  final String idToken;
  final String refreshToken;
  final DateTime expiresAtUtc;

  /// Returns `true` when [idToken] is expired or within [skew] of expiry.
  bool isExpiredAt(
    DateTime nowUtc, {
    Duration skew = const Duration(minutes: 2),
  }) {
    return !expiresAtUtc.toUtc().isAfter(nowUtc.toUtc().add(skew));
  }

  AuthSession copyWith({
    AccountUser? user,
    String? idToken,
    String? refreshToken,
    DateTime? expiresAtUtc,
  }) {
    return AuthSession(
      user: user ?? this.user,
      idToken: idToken ?? this.idToken,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresAtUtc: expiresAtUtc ?? this.expiresAtUtc,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AuthSession &&
            other.user == user &&
            other.idToken == idToken &&
            other.refreshToken == refreshToken &&
            other.expiresAtUtc == expiresAtUtc;
  }

  @override
  int get hashCode => Object.hash(user, idToken, refreshToken, expiresAtUtc);

  @override
  String toString() =>
      'AuthSession(uid=${user.uid}, expiresAtUtc=${expiresAtUtc.toUtc().toIso8601String()}, '
      'idToken=[redacted], refreshToken=[redacted])';
}

/// Typed failure categories returned by [AccountService].
enum AccountErrorCode {
  /// Firebase configuration file is missing or invalid.
  notConfigured,

  /// Email address syntax is invalid.
  invalidEmail,

  /// Password does not meet minimum strength rules (at least 6 characters).
  weakPassword,

  /// Email is already registered to another account.
  emailAlreadyInUse,

  /// Email/password combination is incorrect or account was not found.
  invalidCredentials,

  /// Account has been disabled by an administrator.
  userDisabled,

  /// Too many failed attempts; caller should back off.
  tooManyRequests,

  /// Stored session or refresh token is expired or revoked; user must sign in again.
  sessionExpired,

  /// Device is offline, DNS/TLS failed, or the request timed out.
  networkError,

  /// Interactive sign-in (such as Google OAuth) was cancelled or timed out.
  cancelled,

  /// Google OAuth client ID is not configured in [FirebaseConfig].
  oauthNotConfigured,

  /// OAuth callback validation or token exchange failed.
  oauthFailed,

  /// Local secure storage read/write failed.
  storageError,

  /// Remote service returned an unexpected status or malformed payload.
  serviceError,
}

/// Typed, secret-free error value returned in [AccountFailure].
///
/// Security invariant: [debugCode] is restricted to short non-secret error
/// identifiers (e.g. `EMAIL_EXISTS` or `HTTP_503`). Passwords, ID tokens,
/// refresh tokens, and API keys are never stored here.
class AccountError {
  const AccountError(this.code, {this.debugCode});

  final AccountErrorCode code;

  /// Optional sanitized diagnostic code (never raw payload or credentials).
  final String? debugCode;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AccountError &&
            other.code == code &&
            other.debugCode == debugCode;
  }

  @override
  int get hashCode => Object.hash(code, debugCode);

  @override
  String toString() {
    if (debugCode == null) {
      return 'AccountError(${code.name})';
    }
    return 'AccountError(${code.name}, debugCode=$debugCode)';
  }
}

/// Sealed result returned by all [AccountService] methods.
sealed class AccountResult<T> {
  const AccountResult();

  bool get isSuccess => this is AccountSuccess<T>;
  bool get isFailure => this is AccountFailure<T>;

  T? get valueOrNull => switch (this) {
    AccountSuccess<T>(:final T value) => value,
    AccountFailure<T>() => null,
  };

  AccountError? get errorOrNull => switch (this) {
    AccountSuccess<T>() => null,
    AccountFailure<T>(:final AccountError error) => error,
  };
}

/// Successful [AccountResult] carrying [value].
final class AccountSuccess<T> extends AccountResult<T> {
  const AccountSuccess(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountSuccess<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'AccountSuccess($value)';
}

/// Failed [AccountResult] carrying a secret-free [AccountError].
final class AccountFailure<T> extends AccountResult<T> {
  const AccountFailure(this.error);

  final AccountError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountFailure<T> && other.error == error;

  @override
  int get hashCode => error.hashCode;

  @override
  String toString() => 'AccountFailure($error)';
}
