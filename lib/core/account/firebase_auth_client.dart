import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'account_models.dart';
import 'account_service.dart';
import 'account_session_store.dart';
import 'account_transport.dart';
import 'firebase_config.dart';
import 'google_oauth_loopback.dart';

/// Production [AccountService] backed by Firebase Identity Toolkit REST API
/// and Google Secure Token REST API over `dart:io` [HttpClient].
///
/// Security guarantees:
/// - All network requests go through [AccountHttpTransport] (strict `https://`,
///   redirects disabled, explicit timeouts and response size caps).
/// - Passwords, ID tokens, refresh tokens, and API keys are never included in
///   [AccountError] or thrown exceptions.
/// - Tokens are persisted exclusively through [AccountSessionStore] (which
///   writes secrets to [SecureStorage] and non-secret metadata to local prefs).
class FirebaseAuthClient implements AccountService {
  FirebaseAuthClient({
    required this.config,
    required this.sessionStore,
    AccountHttpTransport? transport,
    this.googleOAuthFlow,
    DateTime Function()? nowUtc,
    this.connectTimeout = const Duration(seconds: 15),
    this.requestTimeout = const Duration(seconds: 20),
    this.maxResponseBytes = 256 * 1024,
    Uri? identityToolkitBaseUri,
    Uri? secureTokenBaseUri,
  }) : _transport = transport ?? const DartIoAccountTransport(),
       _nowUtc = nowUtc ?? _defaultNowUtc,
       identityToolkitBaseUri =
           identityToolkitBaseUri ?? defaultIdentityToolkitBaseUri,
       secureTokenBaseUri = secureTokenBaseUri ?? defaultSecureTokenBaseUri;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  static final Uri defaultIdentityToolkitBaseUri = Uri.parse(
    'https://identitytoolkit.googleapis.com/v1',
  );
  static final Uri defaultSecureTokenBaseUri = Uri.parse(
    'https://securetoken.googleapis.com/v1',
  );

  /// Local Firebase config, or `null` when Firebase is not configured.
  final FirebaseConfig? config;
  final AccountSessionStore sessionStore;
  final AccountHttpTransport _transport;
  final GoogleOAuthFlow? googleOAuthFlow;
  final DateTime Function() _nowUtc;
  final Duration connectTimeout;
  final Duration requestTimeout;
  final int maxResponseBytes;
  final Uri identityToolkitBaseUri;
  final Uri secureTokenBaseUri;

  @override
  bool get isConfigured => config != null;

  @override
  bool get supportsGoogleSignIn =>
      config != null && config!.supportsGoogleSignIn && googleOAuthFlow != null;

  @override
  Future<AccountResult<AuthSession>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final FirebaseConfig? cfg = config;
    if (cfg == null) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }

    final String trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.invalidEmail, debugCode: 'INVALID_EMAIL'),
      );
    }
    if (password.length < 6) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.weakPassword, debugCode: 'WEAK_PASSWORD'),
      );
    }

    final AccountResult<Map<String, Object?>> res = await _postJson(
      _identityUri(cfg, 'accounts:signUp'),
      <String, Object?>{
        'email': trimmedEmail,
        'password': password,
        'returnSecureToken': true,
      },
    );

    final Map<String, Object?> payload;
    switch (res) {
      case AccountFailure<Map<String, Object?>>(:final AccountError error):
        return AccountFailure<AuthSession>(error);
      case AccountSuccess<Map<String, Object?>>(
        :final Map<String, Object?> value,
      ):
        payload = value;
    }

    final AuthSession? parsed = _parseAuthPayload(
      payload,
      fallbackEmail: trimmedEmail,
      provider: AuthProviderKind.password,
    );
    if (parsed == null) {
      return const AccountFailure<AuthSession>(
        AccountError(
          AccountErrorCode.serviceError,
          debugCode: 'INVALID_SIGNUP_PAYLOAD',
        ),
      );
    }

    AuthSession finalSession = parsed;
    final String? cleanDisplayName = displayName?.trim();
    if (cleanDisplayName != null && cleanDisplayName.isNotEmpty) {
      final AccountResult<Map<String, Object?>> updateRes = await _postJson(
        _identityUri(cfg, 'accounts:update'),
        <String, Object?>{
          'idToken': parsed.idToken,
          'displayName': cleanDisplayName,
          'returnSecureToken': false,
        },
      );
      if (updateRes is AccountSuccess<Map<String, Object?>>) {
        finalSession = parsed.copyWith(
          user: parsed.user.copyWith(displayName: cleanDisplayName),
        );
      }
    }

    return _persistSession(finalSession);
  }

  @override
  Future<AccountResult<AuthSession>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final FirebaseConfig? cfg = config;
    if (cfg == null) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }

    final String trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.invalidEmail, debugCode: 'INVALID_EMAIL'),
      );
    }
    if (password.isEmpty) {
      return const AccountFailure<AuthSession>(
        AccountError(
          AccountErrorCode.invalidCredentials,
          debugCode: 'MISSING_PASSWORD',
        ),
      );
    }

    final AccountResult<Map<String, Object?>> res = await _postJson(
      _identityUri(cfg, 'accounts:signInWithPassword'),
      <String, Object?>{
        'email': trimmedEmail,
        'password': password,
        'returnSecureToken': true,
      },
    );

    switch (res) {
      case AccountFailure<Map<String, Object?>>(:final AccountError error):
        return AccountFailure<AuthSession>(error);
      case AccountSuccess<Map<String, Object?>>(
        :final Map<String, Object?> value,
      ):
        final AuthSession? parsed = _parseAuthPayload(
          value,
          fallbackEmail: trimmedEmail,
          provider: AuthProviderKind.password,
        );
        if (parsed == null) {
          return const AccountFailure<AuthSession>(
            AccountError(
              AccountErrorCode.serviceError,
              debugCode: 'INVALID_SIGNIN_PAYLOAD',
            ),
          );
        }
        return _persistSession(parsed);
    }
  }

  @override
  Future<AccountResult<AuthSession>> signInWithGoogle({
    Future<void>? cancelSignal,
  }) async {
    final FirebaseConfig? cfg = config;
    if (cfg == null) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    final String? clientId = cfg.googleOAuthClientId;
    final GoogleOAuthFlow? flow = googleOAuthFlow;
    if (clientId == null || clientId.isEmpty || flow == null) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.oauthNotConfigured),
      );
    }

    final AccountResult<GoogleOAuthTokens> oauthResult = await flow
        .authenticate(
          clientId: clientId,
          clientSecret: cfg.googleOAuthClientSecret,
          cancelSignal: cancelSignal,
        );
    final GoogleOAuthTokens googleTokens;
    switch (oauthResult) {
      case AccountFailure<GoogleOAuthTokens>(:final AccountError error):
        return AccountFailure<AuthSession>(error);
      case AccountSuccess<GoogleOAuthTokens>(:final GoogleOAuthTokens value):
        googleTokens = value;
    }

    final String postBody = Uri(
      queryParameters: <String, String>{
        'id_token': googleTokens.idToken,
        'providerId': 'google.com',
      },
    ).query;

    final AccountResult<Map<String, Object?>> res = await _postJson(
      _identityUri(cfg, 'accounts:signInWithIdp'),
      <String, Object?>{
        'postBody': postBody,
        'requestUri': 'http://127.0.0.1',
        'returnIdpCredential': true,
        'returnSecureToken': true,
      },
    );

    switch (res) {
      case AccountFailure<Map<String, Object?>>(:final AccountError error):
        return AccountFailure<AuthSession>(error);
      case AccountSuccess<Map<String, Object?>>(
        :final Map<String, Object?> value,
      ):
        final AuthSession? parsed = _parseAuthPayload(
          value,
          provider: AuthProviderKind.google,
        );
        if (parsed == null) {
          return const AccountFailure<AuthSession>(
            AccountError(
              AccountErrorCode.serviceError,
              debugCode: 'INVALID_IDP_PAYLOAD',
            ),
          );
        }
        return _persistSession(parsed);
    }
  }

  @override
  Future<AccountResult<AuthSession>> refreshSession(AuthSession session) async {
    final FirebaseConfig? cfg = config;
    if (cfg == null) {
      return const AccountFailure<AuthSession>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    if (session.refreshToken.isEmpty) {
      return const AccountFailure<AuthSession>(
        AccountError(
          AccountErrorCode.sessionExpired,
          debugCode: 'MISSING_REFRESH_TOKEN',
        ),
      );
    }

    final AccountResult<Map<String, Object?>> res = await _postForm(
      _secureTokenUri(cfg, 'token'),
      <String, String>{
        'grant_type': 'refresh_token',
        'refresh_token': session.refreshToken,
      },
    );

    switch (res) {
      case AccountFailure<Map<String, Object?>>(:final AccountError error):
        return AccountFailure<AuthSession>(error);
      case AccountSuccess<Map<String, Object?>>(
        :final Map<String, Object?> value,
      ):
        final Object? nextIdToken = value['id_token'];
        final Object? nextRefreshToken = value['refresh_token'];
        final int expiresInSec = _parseExpiresInSeconds(value['expires_in']);
        final Object? userId = value['user_id'];
        if (nextIdToken is! String ||
            nextIdToken.isEmpty ||
            nextRefreshToken is! String ||
            nextRefreshToken.isEmpty) {
          return const AccountFailure<AuthSession>(
            AccountError(
              AccountErrorCode.serviceError,
              debugCode: 'INVALID_REFRESH_PAYLOAD',
            ),
          );
        }
        final AccountUser nextUser = userId is String && userId.isNotEmpty
            ? session.user.copyWith(uid: userId)
            : session.user;
        final AuthSession updated = AuthSession(
          user: nextUser,
          idToken: nextIdToken,
          refreshToken: nextRefreshToken,
          expiresAtUtc: _nowUtc().add(Duration(seconds: expiresInSec)),
        );
        return _persistSession(updated);
    }
  }

  /// Returns [session] if its ID token is still fresh, otherwise refreshes it.
  Future<AccountResult<AuthSession>> ensureFreshSession(
    AuthSession session, {
    Duration skew = const Duration(minutes: 2),
  }) async {
    if (!session.isExpiredAt(_nowUtc(), skew: skew)) {
      return AccountSuccess<AuthSession>(session);
    }
    return refreshSession(session);
  }

  @override
  Future<AccountResult<AccountUser>> lookupUser(String idToken) async {
    final FirebaseConfig? cfg = config;
    if (cfg == null) {
      return const AccountFailure<AccountUser>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    if (idToken.isEmpty) {
      return const AccountFailure<AccountUser>(
        AccountError(
          AccountErrorCode.sessionExpired,
          debugCode: 'INVALID_ID_TOKEN',
        ),
      );
    }

    final AccountResult<Map<String, Object?>> res = await _postJson(
      _identityUri(cfg, 'accounts:lookup'),
      <String, Object?>{'idToken': idToken},
    );

    switch (res) {
      case AccountFailure<Map<String, Object?>>(:final AccountError error):
        return AccountFailure<AccountUser>(error);
      case AccountSuccess<Map<String, Object?>>(
        :final Map<String, Object?> value,
      ):
        final Object? usersRaw = value['users'];
        if (usersRaw is! List<Object?> || usersRaw.isEmpty) {
          return const AccountFailure<AccountUser>(
            AccountError(
              AccountErrorCode.sessionExpired,
              debugCode: 'USER_NOT_FOUND',
            ),
          );
        }
        final Object? first = usersRaw.first;
        if (first is! Map<String, Object?>) {
          return const AccountFailure<AccountUser>(
            AccountError(
              AccountErrorCode.serviceError,
              debugCode: 'INVALID_LOOKUP_PAYLOAD',
            ),
          );
        }
        final AccountUser? user = _parseLookupUser(first);
        if (user == null) {
          return const AccountFailure<AccountUser>(
            AccountError(
              AccountErrorCode.serviceError,
              debugCode: 'INVALID_LOOKUP_USER',
            ),
          );
        }
        return AccountSuccess<AccountUser>(user);
    }
  }

  @override
  Future<AccountResult<void>> sendPasswordResetEmail(String email) async {
    final FirebaseConfig? cfg = config;
    if (cfg == null) {
      return const AccountFailure<void>(
        AccountError(AccountErrorCode.notConfigured),
      );
    }
    final String trimmed = email.trim();
    if (trimmed.isEmpty) {
      return const AccountFailure<void>(
        AccountError(AccountErrorCode.invalidEmail, debugCode: 'INVALID_EMAIL'),
      );
    }

    final AccountResult<Map<String, Object?>> res = await _postJson(
      _identityUri(cfg, 'accounts:sendOobCode'),
      <String, Object?>{'requestType': 'PASSWORD_RESET', 'email': trimmed},
    );

    return switch (res) {
      AccountFailure<Map<String, Object?>>(:final AccountError error) =>
        AccountFailure<void>(error),
      AccountSuccess<Map<String, Object?>>() => const AccountSuccess<void>(
        null,
      ),
    };
  }

  @override
  Future<AccountResult<AuthSession?>> restoreSession() async {
    final AccountResult<AuthSession?> stored = await sessionStore.read();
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
        if (!isConfigured) {
          return const AccountFailure<AuthSession?>(
            AccountError(AccountErrorCode.notConfigured),
          );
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
              await sessionStore.clear();
            }
            return AccountFailure<AuthSession?>(error);
        }
    }
  }

  @override
  Future<AccountResult<void>> signOut() => sessionStore.clear();

  Future<AccountResult<AuthSession>> _persistSession(
    AuthSession session,
  ) async {
    final AccountResult<void> saved = await sessionStore.save(session);
    if (saved case AccountFailure<void>(:final AccountError error)) {
      return AccountFailure<AuthSession>(error);
    }
    return AccountSuccess<AuthSession>(session);
  }

  Uri _identityUri(FirebaseConfig cfg, String pathSegment) {
    final String basePath = identityToolkitBaseUri.path.endsWith('/')
        ? identityToolkitBaseUri.path
        : '${identityToolkitBaseUri.path}/';
    return identityToolkitBaseUri.replace(
      path: '$basePath$pathSegment',
      queryParameters: <String, String>{'key': cfg.webApiKey},
    );
  }

  Uri _secureTokenUri(FirebaseConfig cfg, String pathSegment) {
    final String basePath = secureTokenBaseUri.path.endsWith('/')
        ? secureTokenBaseUri.path
        : '${secureTokenBaseUri.path}/';
    return secureTokenBaseUri.replace(
      path: '$basePath$pathSegment',
      queryParameters: <String, String>{'key': cfg.webApiKey},
    );
  }

  Future<AccountResult<Map<String, Object?>>> _postJson(
    Uri uri,
    Map<String, Object?> payload,
  ) {
    return _sendPost(
      uri: uri,
      headers: const <String, String>{
        HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
        HttpHeaders.acceptHeader: 'application/json',
      },
      body: jsonEncode(payload),
    );
  }

  Future<AccountResult<Map<String, Object?>>> _postForm(
    Uri uri,
    Map<String, String> fields,
  ) {
    return _sendPost(
      uri: uri,
      headers: const <String, String>{
        HttpHeaders.contentTypeHeader: 'application/x-www-form-urlencoded',
        HttpHeaders.acceptHeader: 'application/json',
      },
      body: Uri(queryParameters: fields).query,
    );
  }

  Future<AccountResult<Map<String, Object?>>> _sendPost({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
  }) async {
    final AccountHttpResponse response;
    try {
      response = await _transport.post(
        uri: uri,
        headers: headers,
        body: body,
        connectTimeout: connectTimeout,
        requestTimeout: requestTimeout,
        maxResponseBytes: maxResponseBytes,
      );
    } on SocketException {
      return const AccountFailure<Map<String, Object?>>(
        AccountError(AccountErrorCode.networkError, debugCode: 'SOCKET_ERROR'),
      );
    } on HandshakeException {
      return const AccountFailure<Map<String, Object?>>(
        AccountError(AccountErrorCode.networkError, debugCode: 'TLS_ERROR'),
      );
    } on TimeoutException {
      return const AccountFailure<Map<String, Object?>>(
        AccountError(AccountErrorCode.networkError, debugCode: 'TIMEOUT'),
      );
    } on HttpException {
      return const AccountFailure<Map<String, Object?>>(
        AccountError(AccountErrorCode.networkError, debugCode: 'HTTP_ERROR'),
      );
    } on FormatException {
      return const AccountFailure<Map<String, Object?>>(
        AccountError(
          AccountErrorCode.serviceError,
          debugCode: 'RESPONSE_TOO_LARGE',
        ),
      );
    }

    Map<String, Object?>? decoded;
    try {
      final Object? raw = jsonDecode(response.body);
      if (raw is Map<String, Object?>) {
        decoded = raw;
      }
    } on FormatException {
      decoded = null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return AccountFailure<Map<String, Object?>>(
        _mapErrorResponse(response.statusCode, decoded),
      );
    }

    if (decoded == null) {
      return const AccountFailure<Map<String, Object?>>(
        AccountError(
          AccountErrorCode.serviceError,
          debugCode: 'MALFORMED_JSON',
        ),
      );
    }
    return AccountSuccess<Map<String, Object?>>(decoded);
  }

  AuthSession? _parseAuthPayload(
    Map<String, Object?> json, {
    required AuthProviderKind provider,
    String? fallbackEmail,
  }) {
    final Object? uid = json['localId'];
    final Object? idToken = json['idToken'];
    final Object? refreshToken = json['refreshToken'];
    if (uid is! String ||
        uid.isEmpty ||
        idToken is! String ||
        idToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty) {
      return null;
    }
    final Object? emailRaw = json['email'];
    final String email = emailRaw is String && emailRaw.isNotEmpty
        ? emailRaw
        : (fallbackEmail ?? '');
    if (email.isEmpty) {
      return null;
    }
    final Object? displayNameRaw = json['displayName'];
    final Object? emailVerifiedRaw = json['emailVerified'];
    final int expiresInSec = _parseExpiresInSeconds(json['expiresIn']);

    final AccountUser user = AccountUser(
      uid: uid,
      email: email,
      displayName: displayNameRaw is String && displayNameRaw.isNotEmpty
          ? displayNameRaw
          : null,
      emailVerified: emailVerifiedRaw is bool && emailVerifiedRaw,
      provider: provider,
    );
    return AuthSession(
      user: user,
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAtUtc: _nowUtc().add(Duration(seconds: expiresInSec)),
    );
  }

  AccountUser? _parseLookupUser(Map<String, Object?> json) {
    final Object? uid = json['localId'];
    final Object? email = json['email'];
    if (uid is! String || uid.isEmpty || email is! String || email.isEmpty) {
      return null;
    }
    final Object? displayNameRaw = json['displayName'];
    final Object? emailVerifiedRaw = json['emailVerified'];
    final Object? createdAtRaw = json['createdAt'];
    DateTime? createdAtUtc;
    if (createdAtRaw is String) {
      final int? ms = int.tryParse(createdAtRaw);
      if (ms != null) {
        createdAtUtc = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
      }
    } else if (createdAtRaw is int) {
      createdAtUtc = DateTime.fromMillisecondsSinceEpoch(
        createdAtRaw,
        isUtc: true,
      );
    }

    AuthProviderKind provider = AuthProviderKind.password;
    final Object? providerInfo = json['providerUserInfo'];
    if (providerInfo is List<Object?>) {
      for (final Object? entry in providerInfo) {
        if (entry is Map<String, Object?> &&
            entry['providerId'] == 'google.com') {
          provider = AuthProviderKind.google;
          break;
        }
      }
    }

    return AccountUser(
      uid: uid,
      email: email,
      displayName: displayNameRaw is String && displayNameRaw.isNotEmpty
          ? displayNameRaw
          : null,
      emailVerified: emailVerifiedRaw is bool && emailVerifiedRaw,
      provider: provider,
      createdAtUtc: createdAtUtc,
    );
  }

  static int _parseExpiresInSeconds(Object? raw) {
    if (raw is int && raw > 0) {
      return raw;
    }
    if (raw is String) {
      final int? parsed = int.tryParse(raw);
      if (parsed != null && parsed > 0) {
        return parsed;
      }
    }
    return 3600;
  }

  static final RegExp _tokenExtractor = RegExp(r'^([A-Z0-9_]{2,64})');

  static AccountError _mapErrorResponse(
    int statusCode,
    Map<String, Object?>? decoded,
  ) {
    String? firebaseMessage;
    final Object? errorObj = decoded?['error'];
    if (errorObj is Map<String, Object?>) {
      final Object? msg = errorObj['message'];
      if (msg is String && msg.isNotEmpty) {
        firebaseMessage = msg;
      }
    } else if (errorObj is String && errorObj.isNotEmpty) {
      firebaseMessage = errorObj;
    }

    final String? token = firebaseMessage == null
        ? null
        : _tokenExtractor.firstMatch(firebaseMessage.trim())?.group(1);

    if (token != null) {
      final AccountErrorCode? mapped = switch (token) {
        'INVALID_EMAIL' => AccountErrorCode.invalidEmail,
        'WEAK_PASSWORD' => AccountErrorCode.weakPassword,
        'EMAIL_EXISTS' => AccountErrorCode.emailAlreadyInUse,
        'EMAIL_NOT_FOUND' ||
        'INVALID_PASSWORD' ||
        'INVALID_LOGIN_CREDENTIALS' ||
        'MISSING_PASSWORD' => AccountErrorCode.invalidCredentials,
        'USER_DISABLED' => AccountErrorCode.userDisabled,
        'TOO_MANY_ATTEMPTS_TRY_LATER' ||
        'QUOTA_EXCEEDED' => AccountErrorCode.tooManyRequests,
        'TOKEN_EXPIRED' ||
        'INVALID_REFRESH_TOKEN' ||
        'INVALID_ID_TOKEN' ||
        'USER_NOT_FOUND' ||
        'INVALID_GRANT' => AccountErrorCode.sessionExpired,
        'INVALID_IDP_RESPONSE' ||
        'FEDERATED_USER_ID_ALREADY_LINKED' => AccountErrorCode.oauthFailed,
        _ => null,
      };
      if (mapped != null) {
        return AccountError(mapped, debugCode: token);
      }
      return AccountError(AccountErrorCode.serviceError, debugCode: token);
    }

    if (statusCode == 429) {
      return const AccountError(
        AccountErrorCode.tooManyRequests,
        debugCode: 'HTTP_429',
      );
    }
    return AccountError(
      AccountErrorCode.serviceError,
      debugCode: 'HTTP_$statusCode',
    );
  }
}
