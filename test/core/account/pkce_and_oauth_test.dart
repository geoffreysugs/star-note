import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/account/account.dart';

class _RecordingAccountTransport implements AccountHttpTransport {
  Uri? lastUri;
  Map<String, String>? lastHeaders;
  String? lastBody;
  AccountHttpResponse Function(Uri uri, String body)? handler;

  @override
  Future<AccountHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) async {
    lastUri = uri;
    lastHeaders = headers;
    lastBody = body;
    return handler!(uri, body);
  }
}

String _hex(List<int> bytes) =>
    bytes.map((int b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('SHA-256 & PKCE S256', () {
    test('matches NIST FIPS 180-4 test vectors', () {
      expect(
        _hex(sha256Bytes(utf8.encode(''))),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        _hex(sha256Bytes(utf8.encode('abc'))),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        _hex(
          sha256Bytes(
            utf8.encode(
              'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
            ),
          ),
        ),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });

    test('matches RFC 7636 Appendix B S256 vector', () {
      const String verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
      final PkcePair pair = PkcePair.fromVerifier(verifier);
      expect(pair.codeChallenge, 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
      expect(pair.toString(), isNot(contains(verifier)));
    });

    test('PkcePair.generate produces RFC 7636 compliant verifier', () {
      final PkcePair pair = PkcePair.generate();
      expect(pair.codeVerifier.length, inInclusiveRange(43, 128));
      expect(pair.codeVerifier, matches(RegExp(r'^[A-Za-z0-9._~-]+$')));
      expect(pair.codeChallenge, isNot(contains('=')));
      expect(pair.toString(), isNot(contains(pair.codeVerifier)));
    });

    test('constantTimeEquals compares accurately', () {
      expect(constantTimeEquals('abc-123', 'abc-123'), isTrue);
      expect(constantTimeEquals('abc-123', 'abc-124'), isFalse);
      expect(constantTimeEquals('abc', 'abcd'), isFalse);
    });
  });

  group('DartIoAccountTransport HTTPS guard', () {
    test('rejects non-https, empty host, and embedded credentials', () {
      expect(
        () => DartIoAccountTransport.assertSecureHttpsUri(
          Uri.parse('http://identitytoolkit.googleapis.com/v1/accounts:signUp'),
        ),
        throwsA(isA<HttpException>()),
      );
      expect(
        () => DartIoAccountTransport.assertSecureHttpsUri(
          Uri.parse('https://user:pass@identitytoolkit.googleapis.com/v1'),
        ),
        throwsA(isA<HttpException>()),
      );
      expect(
        () => DartIoAccountTransport.assertSecureHttpsUri(
          Uri.parse('https:///no-host'),
        ),
        throwsA(isA<HttpException>()),
      );
      // Valid HTTPS passes.
      DartIoAccountTransport.assertSecureHttpsUri(
        Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:signUp'),
      );
    });
  });

  group('LoopbackGoogleOAuthFlow (127.0.0.1 PKCE S256)', () {
    test('completes full loopback callback and PKCE token exchange', () async {
      final _RecordingAccountTransport transport = _RecordingAccountTransport()
        ..handler = (Uri uri, String body) {
          return AccountHttpResponse(
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{
              'id_token': 'google-id-jwt-123',
              'access_token': 'google-access-456',
              'token_type': 'Bearer',
            }),
          );
        };

      Uri? launchedAuthUri;
      Future<void>? callback;
      final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
        transport: transport,
        callbackTimeout: const Duration(seconds: 5),
        launchBrowser: (Uri authUri) async {
          launchedAuthUri = authUri;
          final Uri redirectUri = Uri.parse(
            authUri.queryParameters['redirect_uri']!,
          );
          final String state = authUri.queryParameters['state']!;
          // Simulate browser redirect back to 127.0.0.1:<port>/callback.
          callback = _sendLoopbackGet(
            redirectUri.replace(
              queryParameters: <String, String>{
                'code': 'auth-code-999',
                'state': state,
              },
            ),
          );
          return true;
        },
      );

      final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
        clientId: 'test-client-id.apps.googleusercontent.com',
        clientSecret: 'test-desktop-secret',
      );
      await callback;

      expect(result.isSuccess, isTrue);
      final GoogleOAuthTokens tokens = result.valueOrNull!;
      expect(tokens.idToken, 'google-id-jwt-123');
      expect(tokens.accessToken, 'google-access-456');
      expect(tokens.toString(), isNot(contains('google-id-jwt-123')));
      expect(tokens.toString(), isNot(contains('google-access-456')));

      // Verify authorization URL parameters.
      expect(launchedAuthUri, isNotNull);
      expect(launchedAuthUri!.scheme, 'https');
      expect(launchedAuthUri!.host, 'accounts.google.com');
      expect(launchedAuthUri!.queryParameters['code_challenge_method'], 'S256');
      expect(launchedAuthUri!.queryParameters['response_type'], 'code');
      final Uri redirectUri = Uri.parse(
        launchedAuthUri!.queryParameters['redirect_uri']!,
      );
      expect(redirectUri.host, '127.0.0.1');
      expect(redirectUri.path, '/callback');

      // Verify token exchange request sent matching PKCE verifier.
      expect(transport.lastUri, LoopbackGoogleOAuthFlow.defaultTokenEndpoint);
      final Map<String, String> sentFields = Uri.splitQueryString(
        transport.lastBody!,
      );
      expect(sentFields['code'], 'auth-code-999');
      expect(sentFields['grant_type'], 'authorization_code');
      expect(
        sentFields['client_id'],
        'test-client-id.apps.googleusercontent.com',
      );
      expect(sentFields['client_secret'], 'test-desktop-secret');
      final String sentVerifier = sentFields['code_verifier']!;
      final PkcePair derived = PkcePair.fromVerifier(sentVerifier);
      expect(
        derived.codeChallenge,
        launchedAuthUri!.queryParameters['code_challenge'],
      );
    });

    test(
      'ignores mismatched state callback and still succeeds on valid callback',
      () async {
        final _RecordingAccountTransport transport =
            _RecordingAccountTransport()
              ..handler = (Uri uri, String body) {
                return AccountHttpResponse(
                  statusCode: 200,
                  headers: const <String, String>{},
                  body: jsonEncode(<String, Object?>{
                    'id_token': 'google-id-after-stray',
                  }),
                );
              };

        int? wrongStateStatus;
        int? validStatus;
        Future<void>? callbacks;
        final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
          transport: transport,
          callbackTimeout: const Duration(seconds: 5),
          launchBrowser: (Uri authUri) async {
            final Uri redirectUri = Uri.parse(
              authUri.queryParameters['redirect_uri']!,
            );
            final String validState = authUri.queryParameters['state']!;
            callbacks = () async {
              final _LoopbackResponse badRes = await _sendLoopbackGet(
                redirectUri.replace(
                  queryParameters: const <String, String>{
                    'code': 'spoofed-code',
                    'state': 'tampered-state',
                  },
                ),
              );
              wrongStateStatus = badRes.statusCode;

              final _LoopbackResponse okRes = await _sendLoopbackGet(
                redirectUri.replace(
                  queryParameters: <String, String>{
                    'code': 'legit-code',
                    'state': validState,
                  },
                ),
              );
              validStatus = okRes.statusCode;
            }();
            return true;
          },
        );

        final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
          clientId: 'test-client-id',
        );
        await callbacks;
        expect(result.isSuccess, isTrue);
        expect(result.valueOrNull!.idToken, 'google-id-after-stray');
        expect(wrongStateStatus, HttpStatus.badRequest);
        expect(validStatus, HttpStatus.ok);
        final Map<String, String> sentFields = Uri.splitQueryString(
          transport.lastBody!,
        );
        expect(sentFields['code'], 'legit-code');
      },
    );

    test('ignores forged error=access_denied without valid state', () async {
      final _RecordingAccountTransport transport = _RecordingAccountTransport()
        ..handler = (Uri uri, String body) {
          return AccountHttpResponse(
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{
              'id_token': 'google-id-after-forged-error',
            }),
          );
        };

      int? missingStateStatus;
      int? wrongStateStatus;
      Future<void>? callbacks;
      final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
        transport: transport,
        callbackTimeout: const Duration(seconds: 5),
        launchBrowser: (Uri authUri) async {
          final Uri redirectUri = Uri.parse(
            authUri.queryParameters['redirect_uri']!,
          );
          final String validState = authUri.queryParameters['state']!;
          callbacks = () async {
            final _LoopbackResponse missingRes = await _sendLoopbackGet(
              redirectUri.replace(
                queryParameters: const <String, String>{
                  'error': 'access_denied',
                },
              ),
            );
            missingStateStatus = missingRes.statusCode;

            final _LoopbackResponse wrongRes = await _sendLoopbackGet(
              redirectUri.replace(
                queryParameters: const <String, String>{
                  'error': 'access_denied',
                  'state': 'forged-state',
                },
              ),
            );
            wrongStateStatus = wrongRes.statusCode;

            await _sendLoopbackGet(
              redirectUri.replace(
                queryParameters: <String, String>{
                  'code': 'real-code',
                  'state': validState,
                },
              ),
            );
          }();
          return true;
        },
      );

      final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
        clientId: 'test-client-id',
      );
      await callbacks;
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.idToken, 'google-id-after-forged-error');
      expect(missingStateStatus, HttpStatus.badRequest);
      expect(wrongStateStatus, HttpStatus.badRequest);
    });

    test('maps access_denied callback with valid state to cancelled', () async {
      Future<void>? callback;
      final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
        transport: _RecordingAccountTransport(),
        callbackTimeout: const Duration(seconds: 5),
        launchBrowser: (Uri authUri) async {
          final Uri redirectUri = Uri.parse(
            authUri.queryParameters['redirect_uri']!,
          );
          final String state = authUri.queryParameters['state']!;
          callback = _sendLoopbackGet(
            redirectUri.replace(
              queryParameters: <String, String>{
                'error': 'access_denied',
                'state': state,
              },
            ),
          );
          return true;
        },
      );

      final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
        clientId: 'test-client-id',
      );
      await callback;
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull!.code, AccountErrorCode.cancelled);
    });

    test('renders localized HTML loopback page with HTML escaping', () async {
      final _RecordingAccountTransport transport = _RecordingAccountTransport()
        ..handler = (Uri uri, String body) {
          return AccountHttpResponse(
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{'id_token': 'zh-id-token'}),
          );
        };

      _LoopbackResponse? badRes;
      _LoopbackResponse? okRes;
      Future<void>? callbacks;
      final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
        transport: transport,
        callbackTimeout: const Duration(seconds: 5),
        pages: const LoopbackPageStrings(
          languageTag: 'zh-TW',
          title: 'Star Note <Beta>',
          received: '已收到登入結果，請返回 Star Note。',
          verificationFailed: '驗證失敗 <script>&"test"',
        ),
        launchBrowser: (Uri authUri) async {
          final Uri redirectUri = Uri.parse(
            authUri.queryParameters['redirect_uri']!,
          );
          final String state = authUri.queryParameters['state']!;
          callbacks = () async {
            badRes = await _sendLoopbackGet(
              redirectUri.replace(
                queryParameters: const <String, String>{'state': 'wrong'},
              ),
            );
            okRes = await _sendLoopbackGet(
              redirectUri.replace(
                queryParameters: <String, String>{
                  'code': 'zh-code',
                  'state': state,
                },
              ),
            );
          }();
          return true;
        },
      );

      final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
        clientId: 'test-client-id',
      );
      expect(result.isSuccess, isTrue);
      // The flow completes as soon as the server has written the response;
      // wait for the client side to finish reading it before inspecting it.
      await callbacks;

      expect(badRes, isNotNull);
      expect(badRes!.statusCode, HttpStatus.badRequest);
      expect(badRes!.body, contains('<html lang="zh-TW">'));
      expect(badRes!.body, contains('<title>Star Note &lt;Beta&gt;</title>'));
      expect(
        badRes!.body,
        contains('驗證失敗 &lt;script&gt;&amp;&quot;test&quot;'),
      );
      expect(badRes!.body, isNot(contains('<script>')));

      expect(okRes, isNotNull);
      expect(okRes!.statusCode, HttpStatus.ok);
      expect(okRes!.body, contains('<html lang="zh-TW">'));
      expect(okRes!.body, contains('已收到登入結果，請返回 Star Note。'));
    });

    test('returns oauthFailed when browser fails to launch', () async {
      final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
        transport: _RecordingAccountTransport(),
        launchBrowser: (_) async => false,
      );

      final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
        clientId: 'test-client-id',
      );
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull!.code, AccountErrorCode.oauthFailed);
      expect(result.errorOrNull!.debugCode, 'BROWSER_LAUNCH_FAILED');
    });

    test('returns cancelled when callback times out', () async {
      final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
        transport: _RecordingAccountTransport(),
        callbackTimeout: const Duration(milliseconds: 50),
        launchBrowser: (_) async => true,
      );

      final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
        clientId: 'test-client-id',
      );
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull!.code, AccountErrorCode.cancelled);
      expect(result.errorOrNull!.debugCode, 'OAUTH_TIMEOUT');
    });

    test(
      'returns cancelled and closes loopback server when cancelSignal fires',
      () async {
        final Completer<void> cancel = Completer<void>();
        Uri? redirectUri;
        final LoopbackGoogleOAuthFlow flow = LoopbackGoogleOAuthFlow(
          transport: _RecordingAccountTransport(),
          launchBrowser: (Uri authUri) async {
            redirectUri = Uri.parse(authUri.queryParameters['redirect_uri']!);
            cancel.complete();
            return true;
          },
        );

        final AccountResult<GoogleOAuthTokens> result = await flow.authenticate(
          clientId: 'test-client-id',
          cancelSignal: cancel.future,
        );
        expect(result.isFailure, isTrue);
        expect(result.errorOrNull!.code, AccountErrorCode.cancelled);
        expect(result.errorOrNull!.debugCode, 'USER_CANCELLED');
        expect(redirectUri, isNotNull);

        // Loopback server must be closed after cancellation.
        await expectLater(
          _sendLoopbackGet(redirectUri!),
          throwsA(isA<SocketException>()),
        );
      },
    );
  });
}

class _LoopbackResponse {
  const _LoopbackResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

Future<_LoopbackResponse> _sendLoopbackGet(Uri uri) async {
  final HttpClient client = HttpClient();
  try {
    final HttpClientRequest req = await client.getUrl(uri);
    final HttpClientResponse res = await req.close();
    final String body = await utf8.decodeStream(res);
    return _LoopbackResponse(statusCode: res.statusCode, body: body);
  } finally {
    client.close(force: true);
  }
}
