import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/store/preference_store.dart';

class _QueuedHttpRequest {
  const _QueuedHttpRequest({
    required this.uri,
    required this.headers,
    required this.body,
  });

  final Uri uri;
  final Map<String, String> headers;
  final String body;
}

class _FakeAccountTransport implements AccountHttpTransport {
  final List<_QueuedHttpRequest> requests = <_QueuedHttpRequest>[];
  final List<Future<AccountHttpResponse> Function()> _responses =
      <Future<AccountHttpResponse> Function()>[];

  void enqueueJson(int statusCode, Map<String, Object?> body) {
    _responses.add(
      () async => AccountHttpResponse(
        statusCode: statusCode,
        headers: const <String, String>{},
        body: jsonEncode(body),
      ),
    );
  }

  void enqueueError(Object error) {
    _responses.add(() => Future<AccountHttpResponse>.error(error));
  }

  @override
  Future<AccountHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) async {
    requests.add(_QueuedHttpRequest(uri: uri, headers: headers, body: body));
    if (_responses.isEmpty) {
      throw StateError('No stubbed response for ${uri.path}');
    }
    return _responses.removeAt(0)();
  }
}

class _FakeGoogleOAuthFlow implements GoogleOAuthFlow {
  _FakeGoogleOAuthFlow(this.result);

  AccountResult<GoogleOAuthTokens> result;
  String? lastClientId;
  String? lastClientSecret;

  @override
  Future<AccountResult<GoogleOAuthTokens>> authenticate({
    required String clientId,
    String? clientSecret,
    Future<void>? cancelSignal,
  }) async {
    lastClientId = clientId;
    lastClientSecret = clientSecret;
    return result;
  }
}

void main() {
  const FirebaseConfig testConfig = FirebaseConfig(
    projectId: 'star-note-test',
    webApiKey: 'AIzaSyTestApiKeySecret999',
    googleOAuthClientId: 'google-client-id.apps.googleusercontent.com',
    googleOAuthClientSecret: 'google-client-secret-777',
  );

  group('FirebaseAuthClient (mock HTTP)', () {
    late MemorySecureStorage secure;
    late MemoryPreferenceStore prefs;
    late AccountSessionStore sessionStore;
    late _FakeAccountTransport transport;
    late DateTime nowUtc;

    setUp(() {
      secure = MemorySecureStorage();
      prefs = MemoryPreferenceStore();
      sessionStore = AccountSessionStore(
        secureStorage: secure,
        preferences: prefs,
      );
      transport = _FakeAccountTransport();
      nowUtc = DateTime.utc(2026, 12, 21, 12);
    });

    FirebaseAuthClient buildClient({
      FirebaseConfig? config = testConfig,
      GoogleOAuthFlow? googleOAuthFlow,
    }) {
      return FirebaseAuthClient(
        config: config,
        sessionStore: sessionStore,
        transport: transport,
        googleOAuthFlow: googleOAuthFlow,
        nowUtc: () => nowUtc,
      );
    }

    test(
      'returns notConfigured when config is null without calling network',
      () async {
        final FirebaseAuthClient client = buildClient(config: null);
        expect(client.isConfigured, isFalse);
        expect(client.supportsGoogleSignIn, isFalse);

        expect(
          (await client.signInWithEmail(
            email: 'a@b.com',
            password: 'password123',
          )).errorOrNull!.code,
          AccountErrorCode.notConfigured,
        );
        expect(
          (await client.signUpWithEmail(
            email: 'a@b.com',
            password: 'password123',
          )).errorOrNull!.code,
          AccountErrorCode.notConfigured,
        );
        expect(
          (await client.signInWithGoogle()).errorOrNull!.code,
          AccountErrorCode.notConfigured,
        );
        expect(
          (await client.sendPasswordResetEmail('a@b.com')).errorOrNull!.code,
          AccountErrorCode.notConfigured,
        );
        expect(
          (await client.lookupUser('tok')).errorOrNull!.code,
          AccountErrorCode.notConfigured,
        );
        expect(transport.requests, isEmpty);
      },
    );

    test('signUpWithEmail creates account, updates displayName, and persists '
        'tokens in SecureStorage', () async {
      transport
        ..enqueueJson(200, <String, Object?>{
          'localId': 'uid-new-1',
          'email': 'nova@example.com',
          'idToken': 'id-tok-signup',
          'refreshToken': 'ref-tok-signup',
          'expiresIn': '3600',
        })
        ..enqueueJson(200, <String, Object?>{
          'localId': 'uid-new-1',
          'displayName': 'Nova',
        });

      final FirebaseAuthClient client = buildClient();
      final AccountResult<AuthSession> res = await client.signUpWithEmail(
        email: 'nova@example.com',
        password: 'super-secret-password',
        displayName: 'Nova',
      );

      expect(res.isSuccess, isTrue);
      final AuthSession session = res.valueOrNull!;
      expect(session.user.uid, 'uid-new-1');
      expect(session.user.email, 'nova@example.com');
      expect(session.user.displayName, 'Nova');
      expect(session.expiresAtUtc, DateTime.utc(2026, 12, 21, 13));

      expect(transport.requests.length, 2);
      expect(transport.requests[0].uri.path, '/v1/accounts:signUp');
      expect(
        transport.requests[0].uri.queryParameters['key'],
        testConfig.webApiKey,
      );
      expect(transport.requests[1].uri.path, '/v1/accounts:update');

      expect(
        await secure.read(SecureStorageKeys.accountIdToken),
        'id-tok-signup',
      );
      expect(
        await secure.read(SecureStorageKeys.accountRefreshToken),
        'ref-tok-signup',
      );
    });

    test(
      'signInWithEmail posts signInWithPassword and saves session',
      () async {
        transport.enqueueJson(200, <String, Object?>{
          'localId': 'uid-99',
          'email': 'vega@example.com',
          'displayName': 'Vega',
          'idToken': 'id-tok-login',
          'refreshToken': 'ref-tok-login',
          'expiresIn': '3600',
          'registered': true,
        });

        final FirebaseAuthClient client = buildClient();
        final AccountResult<AuthSession> res = await client.signInWithEmail(
          email: 'vega@example.com',
          password: 'my-password-123',
        );

        expect(res.isSuccess, isTrue);
        expect(res.valueOrNull!.user.uid, 'uid-99');
        expect(
          transport.requests.single.uri.path,
          '/v1/accounts:signInWithPassword',
        );
        expect(
          await secure.read(SecureStorageKeys.accountIdToken),
          'id-tok-login',
        );
      },
    );

    test(
      'signInWithGoogle exchanges Google ID token via accounts:signInWithIdp',
      () async {
        final _FakeGoogleOAuthFlow oauth = _FakeGoogleOAuthFlow(
          const AccountSuccess<GoogleOAuthTokens>(
            GoogleOAuthTokens(idToken: 'google-oidc-jwt-555'),
          ),
        );
        transport.enqueueJson(200, <String, Object?>{
          'localId': 'uid-google-1',
          'email': 'sirius@example.com',
          'displayName': 'Sirius',
          'emailVerified': true,
          'idToken': 'fb-id-from-google',
          'refreshToken': 'fb-ref-from-google',
          'expiresIn': '3600',
        });

        final FirebaseAuthClient client = buildClient(googleOAuthFlow: oauth);
        expect(client.supportsGoogleSignIn, isTrue);

        final AccountResult<AuthSession> res = await client.signInWithGoogle();
        expect(res.isSuccess, isTrue);
        final AuthSession session = res.valueOrNull!;
        expect(session.user.provider, AuthProviderKind.google);
        expect(session.user.emailVerified, isTrue);
        expect(oauth.lastClientId, testConfig.googleOAuthClientId);
        expect(oauth.lastClientSecret, testConfig.googleOAuthClientSecret);

        expect(
          transport.requests.single.uri.path,
          '/v1/accounts:signInWithIdp',
        );
        final Map<String, Object?> sent =
            jsonDecode(transport.requests.single.body) as Map<String, Object?>;
        expect(sent['postBody'], contains('id_token=google-oidc-jwt-555'));
        expect(sent['postBody'], contains('providerId=google.com'));
      },
    );

    test('refreshSession exchanges refresh token via securetoken API and '
        'updates stored tokens', () async {
      final AuthSession oldSession = AuthSession(
        user: const AccountUser(uid: 'uid-99', email: 'vega@example.com'),
        idToken: 'old-id-tok',
        refreshToken: 'old-ref-tok',
        expiresAtUtc: DateTime.utc(2026, 12, 21, 11),
      );
      await sessionStore.save(oldSession);

      transport.enqueueJson(200, <String, Object?>{
        'id_token': 'new-id-tok',
        'refresh_token': 'new-ref-tok',
        'expires_in': '3600',
        'user_id': 'uid-99',
      });

      final FirebaseAuthClient client = buildClient();
      final AccountResult<AuthSession> res = await client.refreshSession(
        oldSession,
      );

      expect(res.isSuccess, isTrue);
      expect(res.valueOrNull!.idToken, 'new-id-tok');
      expect(res.valueOrNull!.refreshToken, 'new-ref-tok');
      expect(transport.requests.single.uri.host, 'securetoken.googleapis.com');
      expect(transport.requests.single.uri.path, '/v1/token');
      final Map<String, String> form = Uri.splitQueryString(
        transport.requests.single.body,
      );
      expect(form['grant_type'], 'refresh_token');
      expect(form['refresh_token'], 'old-ref-tok');
      expect(await secure.read(SecureStorageKeys.accountIdToken), 'new-id-tok');
      expect(
        await secure.read(SecureStorageKeys.accountRefreshToken),
        'new-ref-tok',
      );
    });

    test('lookupUser parses profile, provider, and createdAt', () async {
      transport.enqueueJson(200, <String, Object?>{
        'users': <Object?>[
          <String, Object?>{
            'localId': 'uid-7',
            'email': 'altair@example.com',
            'displayName': 'Altair',
            'emailVerified': true,
            'createdAt': '1766275200000',
            'providerUserInfo': <Object?>[
              <String, Object?>{'providerId': 'google.com'},
            ],
          },
        ],
      });

      final FirebaseAuthClient client = buildClient();
      final AccountResult<AccountUser> res = await client.lookupUser(
        'valid-id-token',
      );

      expect(res.isSuccess, isTrue);
      final AccountUser user = res.valueOrNull!;
      expect(user.uid, 'uid-7');
      expect(user.email, 'altair@example.com');
      expect(user.displayName, 'Altair');
      expect(user.emailVerified, isTrue);
      expect(user.provider, AuthProviderKind.google);
      expect(user.createdAtUtc, isNotNull);
      expect(transport.requests.single.uri.path, '/v1/accounts:lookup');
    });

    test('sendPasswordResetEmail posts accounts:sendOobCode', () async {
      transport.enqueueJson(200, <String, Object?>{
        'email': 'deneb@example.com',
      });

      final FirebaseAuthClient client = buildClient();
      final AccountResult<void> res = await client.sendPasswordResetEmail(
        'deneb@example.com',
      );

      expect(res.isSuccess, isTrue);
      expect(transport.requests.single.uri.path, '/v1/accounts:sendOobCode');
      final Map<String, Object?> body =
          jsonDecode(transport.requests.single.body) as Map<String, Object?>;
      expect(body['requestType'], 'PASSWORD_RESET');
      expect(body['email'], 'deneb@example.com');
    });

    test(
      'restoreSession refreshes expired tokens and clears revoked ones',
      () async {
        final AuthSession expired = AuthSession(
          user: const AccountUser(uid: 'uid-exp', email: 'exp@example.com'),
          idToken: 'expired-id',
          refreshToken: 'revoked-ref',
          expiresAtUtc: nowUtc.subtract(const Duration(minutes: 5)),
        );
        await sessionStore.save(expired);

        // 1) Offline network error keeps stored session intact and returns it
        // so the user remains signed in until connectivity returns.
        transport.enqueueError(const SocketException('offline'));
        final FirebaseAuthClient client = buildClient();
        final AccountResult<AuthSession?> offlineRes = await client
            .restoreSession();
        expect(offlineRes.isSuccess, isTrue);
        expect(offlineRes.valueOrNull, isNotNull);
        expect(offlineRes.valueOrNull!.idToken, 'expired-id');
        expect(offlineRes.valueOrNull!.refreshToken, 'revoked-ref');
        expect(
          await secure.containsKey(SecureStorageKeys.accountRefreshToken),
          isTrue,
        );

        // 2) Revoked refresh token clears local SecureStorage + metadata.
        transport.enqueueJson(400, <String, Object?>{
          'error': <String, Object?>{
            'code': 400,
            'message': 'INVALID_REFRESH_TOKEN',
          },
        });
        final AccountResult<AuthSession?> revokedRes = await client
            .restoreSession();
        expect(revokedRes.isFailure, isTrue);
        expect(revokedRes.errorOrNull!.code, AccountErrorCode.sessionExpired);
        expect(
          await secure.containsKey(SecureStorageKeys.accountIdToken),
          isFalse,
        );
        expect(
          await secure.containsKey(SecureStorageKeys.accountRefreshToken),
          isFalse,
        );
      },
    );

    test(
      'maps Firebase error tokens and never leaks passwords or keys',
      () async {
        final Map<String, AccountErrorCode> cases = <String, AccountErrorCode>{
          'EMAIL_EXISTS': AccountErrorCode.emailAlreadyInUse,
          'WEAK_PASSWORD : Password should be at least 6 characters':
              AccountErrorCode.weakPassword,
          'INVALID_LOGIN_CREDENTIALS': AccountErrorCode.invalidCredentials,
          'USER_DISABLED': AccountErrorCode.userDisabled,
          'TOO_MANY_ATTEMPTS_TRY_LATER': AccountErrorCode.tooManyRequests,
          'TOKEN_EXPIRED': AccountErrorCode.sessionExpired,
        };

        final FirebaseAuthClient client = buildClient();
        for (final MapEntry<String, AccountErrorCode> entry in cases.entries) {
          transport.enqueueJson(400, <String, Object?>{
            'error': <String, Object?>{'code': 400, 'message': entry.key},
          });
          final AccountResult<AuthSession> res = await client.signInWithEmail(
            email: 'user@example.com',
            password: 'UltraSecretPassword!123',
          );
          expect(res.isFailure, isTrue, reason: entry.key);
          expect(res.errorOrNull!.code, entry.value, reason: entry.key);
          final String rendered = res.toString();
          expect(rendered, isNot(contains('UltraSecretPassword!123')));
          expect(rendered, isNot(contains(testConfig.webApiKey)));
        }
      },
    );

    test('maps network exceptions cleanly without leaking details', () async {
      final FirebaseAuthClient client = buildClient();

      transport.enqueueError(const HandshakeException('TLS cert failed'));
      expect(
        (await client.signInWithEmail(
          email: 'u@e.com',
          password: 'password123',
        )).errorOrNull!.code,
        AccountErrorCode.networkError,
      );

      transport.enqueueError(TimeoutException('timed out'));
      expect(
        (await client.signInWithEmail(
          email: 'u@e.com',
          password: 'password123',
        )).errorOrNull!.code,
        AccountErrorCode.networkError,
      );
    });

    test('signOut wipes stored tokens', () async {
      await sessionStore.save(
        AuthSession(
          user: const AccountUser(uid: 'u1', email: 'u1@example.com'),
          idToken: 't1',
          refreshToken: 'r1',
          expiresAtUtc: nowUtc.add(const Duration(hours: 1)),
        ),
      );

      final FirebaseAuthClient client = buildClient();
      final AccountResult<void> res = await client.signOut();
      expect(res.isSuccess, isTrue);
      expect(
        await secure.containsKey(SecureStorageKeys.accountIdToken),
        isFalse,
      );
      expect(
        await secure.containsKey(SecureStorageKeys.accountRefreshToken),
        isFalse,
      );
    });
  });

  group('MemoryAccountService', () {
    test('supports full lifecycle: signUp, signIn, lookup, refresh, reset, '
        'restore, signOut', () async {
      DateTime clock = DateTime.utc(2026, 12, 21, 12);
      final MemoryAccountService service = MemoryAccountService(
        nowUtc: () => clock,
      );

      // Sign up
      final AccountResult<AuthSession> up = await service.signUpWithEmail(
        email: 'Orion@Example.com',
        password: 'password123',
        displayName: 'Orion',
      );
      expect(up.isSuccess, isTrue);
      expect(up.valueOrNull!.user.email, 'orion@example.com');

      // Duplicate email rejected
      final AccountResult<AuthSession> dup = await service.signUpWithEmail(
        email: 'orion@example.com',
        password: 'password123',
      );
      expect(dup.errorOrNull!.code, AccountErrorCode.emailAlreadyInUse);

      // Wrong password rejected
      final AccountResult<AuthSession> badPw = await service.signInWithEmail(
        email: 'orion@example.com',
        password: 'wrong-password',
      );
      expect(badPw.errorOrNull!.code, AccountErrorCode.invalidCredentials);

      // Lookup works
      final AccountResult<AccountUser> lookedUp = await service.lookupUser(
        up.valueOrNull!.idToken,
      );
      expect(lookedUp.valueOrNull!.uid, up.valueOrNull!.user.uid);

      // Advance clock past expiry -> restoreSession auto-refreshes
      clock = clock.add(const Duration(hours: 2));
      final AccountResult<AuthSession?> restored = await service
          .restoreSession();
      expect(restored.isSuccess, isTrue);
      expect(restored.valueOrNull!.idToken, isNot(up.valueOrNull!.idToken));

      // Password reset recorded
      final AccountResult<void> reset = await service.sendPasswordResetEmail(
        'orion@example.com',
      );
      expect(reset.isSuccess, isTrue);
      expect(service.passwordResetEmailsSent, <String>['orion@example.com']);

      // Google sign-in
      final AccountResult<AuthSession> google = await service
          .signInWithGoogle();
      expect(google.isSuccess, isTrue);
      expect(google.valueOrNull!.user.provider, AuthProviderKind.google);

      // Sign out clears restored session
      await service.signOut();
      expect((await service.restoreSession()).valueOrNull, isNull);
    });
  });
}
