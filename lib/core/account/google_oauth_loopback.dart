import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'account_models.dart';
import 'account_transport.dart';
import 'pkce.dart';

/// Tokens returned by Google's OAuth 2.0 token endpoint after PKCE exchange.
///
/// Security invariant: [toString] never prints [idToken] or [accessToken].
class GoogleOAuthTokens {
  const GoogleOAuthTokens({required this.idToken, this.accessToken});

  final String idToken;
  final String? accessToken;

  @override
  String toString() =>
      'GoogleOAuthTokens(idToken=[redacted], '
      'hasAccessToken=${accessToken != null && accessToken!.isNotEmpty})';
}

/// Localized strings rendered on the local `127.0.0.1` OAuth callback page.
class LoopbackPageStrings {
  const LoopbackPageStrings({
    this.languageTag = 'en',
    this.title = 'Star Note',
    this.received =
        'Sign-in received. You may close this tab and return to Star Note.',
    this.cancelled = 'Sign-in was cancelled. You may close this tab and return to Star Note.',
    this.failed = 'Sign-in could not be completed. You may close this tab and return to Star Note.',
    this.verificationFailed =
        'Sign-in verification failed. Please retry from Star Note.',
    this.alreadyCompleted =
        'Sign-in has already completed. You may close this tab.',
  });

  /// BCP 47 language tag placed on the HTML root element (e.g. `zh-TW`, `en`).
  final String languageTag;

  /// Document `<title>` shown in the browser tab.
  final String title;

  /// Body shown when a valid authorization code is received.
  final String received;

  /// Body shown when the user cancels sign-in (`error=access_denied`).
  final String cancelled;

  /// Body shown when the provider returns an error or omits the code.
  final String failed;

  /// Body shown when the callback `state` parameter is missing or mismatched.
  final String verificationFailed;

  /// Body shown if the callback URL is reloaded after sign-in already finished.
  final String alreadyCompleted;
}

/// Callback used to open an authorization `https://` URI in the system browser.
typedef BrowserLauncher = Future<bool> Function(Uri authUri);

/// Interface for performing interactive Google OAuth sign-in.
///
/// Injectable so tests can drive [FirebaseAuthClient.signInWithGoogle] without
/// launching a browser.
abstract interface class GoogleOAuthFlow {
  Future<AccountResult<GoogleOAuthTokens>> authenticate({
    required String clientId,
    String? clientSecret,
    Future<void>? cancelSignal,
  });
}

/// RFC 8252 native-app loopback (`127.0.0.1`) OAuth 2.0 + PKCE `S256` flow for
/// Google Sign-In using the system browser.
///
/// Security guarantees:
/// - Binds exclusively to `127.0.0.1` (`InternetAddress.loopbackIPv4`) on an
///   ephemeral port so the callback listener is never reachable from the LAN.
/// - Always uses PKCE `S256` and a fresh 256-bit `state` parameter verified in
///   constant time.
/// - Exchanges the authorization code over strict `https://` with redirects
///   disabled.
/// - Always closes the loopback HTTP server in `finally`.
class LoopbackGoogleOAuthFlow implements GoogleOAuthFlow {
  LoopbackGoogleOAuthFlow({
    required this.launchBrowser,
    AccountHttpTransport? transport,
    this.pages = const LoopbackPageStrings(),
    this.callbackTimeout = const Duration(minutes: 3),
    this.connectTimeout = const Duration(seconds: 15),
    this.requestTimeout = const Duration(seconds: 20),
    this.maxResponseBytes = 256 * 1024,
    this.random,
    Uri? authorizationEndpoint,
    Uri? tokenEndpoint,
  }) : _transport = transport ?? const DartIoAccountTransport(),
       authorizationEndpoint =
           authorizationEndpoint ?? defaultAuthorizationEndpoint,
       tokenEndpoint = tokenEndpoint ?? defaultTokenEndpoint;

  static final Uri defaultAuthorizationEndpoint = Uri.parse(
    'https://accounts.google.com/o/oauth2/v2/auth',
  );
  static final Uri defaultTokenEndpoint = Uri.parse(
    'https://oauth2.googleapis.com/token',
  );

  static const String callbackPath = '/callback';

  final BrowserLauncher launchBrowser;
  final AccountHttpTransport _transport;
  final LoopbackPageStrings pages;
  final Duration callbackTimeout;
  final Duration connectTimeout;
  final Duration requestTimeout;
  final int maxResponseBytes;
  final Random? random;
  final Uri authorizationEndpoint;
  final Uri tokenEndpoint;

  /// Builds the Google OAuth 2.0 PKCE `S256` authorization URI.
  Uri buildAuthorizationUri({
    required String clientId,
    required Uri redirectUri,
    required PkcePair pkce,
    required String state,
  }) {
    return authorizationEndpoint.replace(
      queryParameters: <String, String>{
        'client_id': clientId,
        'redirect_uri': redirectUri.toString(),
        'response_type': 'code',
        'scope': 'openid email profile',
        'state': state,
        'code_challenge': pkce.codeChallenge,
        'code_challenge_method': PkcePair.codeChallengeMethod,
        'prompt': 'select_account',
      },
    );
  }

  @override
  Future<AccountResult<GoogleOAuthTokens>> authenticate({
    required String clientId,
    String? clientSecret,
    Future<void>? cancelSignal,
  }) async {
    if (clientId.trim().isEmpty) {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(AccountErrorCode.oauthNotConfigured),
      );
    }

    final HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    } on SocketException {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(
          AccountErrorCode.oauthFailed,
          debugCode: 'LOOPBACK_BIND_FAILED',
        ),
      );
    }

    StreamSubscription<HttpRequest>? subscription;
    try {
      final Uri redirectUri = Uri(
        scheme: 'http',
        host: '127.0.0.1',
        port: server.port,
        path: callbackPath,
      );
      final PkcePair pkce = PkcePair.generate(random: random);
      final String expectedState = generateOAuthState(random: random);
      final Uri authUri = buildAuthorizationUri(
        clientId: clientId.trim(),
        redirectUri: redirectUri,
        pkce: pkce,
        state: expectedState,
      );

      final Completer<AccountResult<String>> codeCompleter =
          Completer<AccountResult<String>>();

      if (cancelSignal != null) {
        unawaited(
          cancelSignal.then((_) {
            if (!codeCompleter.isCompleted) {
              codeCompleter.complete(
                const AccountFailure<String>(
                  AccountError(
                    AccountErrorCode.cancelled,
                    debugCode: 'USER_CANCELLED',
                  ),
                ),
              );
            }
          }),
        );
      }

      subscription = server.listen((HttpRequest request) async {
        await _handleLoopbackRequest(
          request: request,
          expectedState: expectedState,
          completer: codeCompleter,
        );
      });

      final bool launched = await launchBrowser(authUri);
      if (!launched && !codeCompleter.isCompleted) {
        return const AccountFailure<GoogleOAuthTokens>(
          AccountError(
            AccountErrorCode.oauthFailed,
            debugCode: 'BROWSER_LAUNCH_FAILED',
          ),
        );
      }

      final AccountResult<String> codeResult;
      try {
        codeResult = await codeCompleter.future.timeout(callbackTimeout);
      } on TimeoutException {
        return const AccountFailure<GoogleOAuthTokens>(
          AccountError(AccountErrorCode.cancelled, debugCode: 'OAUTH_TIMEOUT'),
        );
      }

      final String authCode;
      switch (codeResult) {
        case AccountFailure<String>(:final AccountError error):
          return AccountFailure<GoogleOAuthTokens>(error);
        case AccountSuccess<String>(:final String value):
          authCode = value;
      }

      return await _exchangeCodeForTokens(
        clientId: clientId.trim(),
        clientSecret: clientSecret?.trim(),
        code: authCode,
        codeVerifier: pkce.codeVerifier,
        redirectUri: redirectUri,
      );
    } finally {
      await subscription?.cancel();
      await server.close(force: true);
    }
  }

  Future<void> _handleLoopbackRequest({
    required HttpRequest request,
    required String expectedState,
    required Completer<AccountResult<String>> completer,
  }) async {
    if (request.method != 'GET' || request.uri.path != callbackPath) {
      request.response.statusCode = HttpStatus.notFound;
      _applySecurityHeaders(request.response);
      request.response.write('Not found.');
      await request.response.close();
      return;
    }

    if (completer.isCompleted) {
      await _writeHtmlResponse(
        request.response,
        statusCode: HttpStatus.ok,
        title: pages.title,
        body: pages.alreadyCompleted,
        languageTag: pages.languageTag,
      );
      return;
    }

    final Map<String, String> params = request.uri.queryParameters;
    final String? errorParam = params['error'];
    final String? returnedState = params['state'];
    final String? code = params['code'];

    // Per RFC 8252, verify `state` before acting on any query parameters
    // (including `error=`), and ignore mismatched requests without aborting
    // the pending sign-in flow so stray local requests cannot DoS it.
    if (returnedState == null ||
        !constantTimeEquals(returnedState, expectedState)) {
      await _writeHtmlResponse(
        request.response,
        statusCode: HttpStatus.badRequest,
        title: pages.title,
        body: pages.verificationFailed,
        languageTag: pages.languageTag,
      );
      return;
    }

    if (errorParam != null && errorParam.isNotEmpty) {
      final bool isCancelled = errorParam == 'access_denied';
      await _writeHtmlResponse(
        request.response,
        statusCode: HttpStatus.ok,
        title: pages.title,
        body: isCancelled ? pages.cancelled : pages.failed,
        languageTag: pages.languageTag,
      );
      completer.complete(
        AccountFailure<String>(
          AccountError(
            isCancelled
                ? AccountErrorCode.cancelled
                : AccountErrorCode.oauthFailed,
            debugCode: _sanitizeOAuthCode(errorParam),
          ),
        ),
      );
      return;
    }

    if (code == null || code.isEmpty) {
      await _writeHtmlResponse(
        request.response,
        statusCode: HttpStatus.badRequest,
        title: pages.title,
        body: pages.failed,
        languageTag: pages.languageTag,
      );
      completer.complete(
        const AccountFailure<String>(
          AccountError(AccountErrorCode.oauthFailed, debugCode: 'MISSING_CODE'),
        ),
      );
      return;
    }

    await _writeHtmlResponse(
      request.response,
      statusCode: HttpStatus.ok,
      title: pages.title,
      body: pages.received,
      languageTag: pages.languageTag,
    );
    completer.complete(AccountSuccess<String>(code));
  }

  Future<AccountResult<GoogleOAuthTokens>> _exchangeCodeForTokens({
    required String clientId,
    required String? clientSecret,
    required String code,
    required String codeVerifier,
    required Uri redirectUri,
  }) async {
    final Map<String, String> fields = <String, String>{
      'client_id': clientId,
      if (clientSecret != null && clientSecret.isNotEmpty)
        'client_secret': clientSecret,
      'code': code,
      'code_verifier': codeVerifier,
      'grant_type': 'authorization_code',
      'redirect_uri': redirectUri.toString(),
    };
    final String formBody = Uri(queryParameters: fields).query;

    final AccountHttpResponse response;
    try {
      response = await _transport.post(
        uri: tokenEndpoint,
        headers: const <String, String>{
          HttpHeaders.contentTypeHeader: 'application/x-www-form-urlencoded',
          HttpHeaders.acceptHeader: 'application/json',
        },
        body: formBody,
        connectTimeout: connectTimeout,
        requestTimeout: requestTimeout,
        maxResponseBytes: maxResponseBytes,
      );
    } on SocketException {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(AccountErrorCode.networkError, debugCode: 'SOCKET_ERROR'),
      );
    } on HandshakeException {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(AccountErrorCode.networkError, debugCode: 'TLS_ERROR'),
      );
    } on TimeoutException {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(AccountErrorCode.networkError, debugCode: 'TIMEOUT'),
      );
    } on HttpException {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(AccountErrorCode.networkError, debugCode: 'HTTP_ERROR'),
      );
    } on FormatException {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(
          AccountErrorCode.serviceError,
          debugCode: 'RESPONSE_TOO_LARGE',
        ),
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return AccountFailure<GoogleOAuthTokens>(
        AccountError(
          AccountErrorCode.oauthFailed,
          debugCode: 'TOKEN_EXCHANGE_HTTP_${response.statusCode}',
        ),
      );
    }

    try {
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map<String, Object?>) {
        return const AccountFailure<GoogleOAuthTokens>(
          AccountError(
            AccountErrorCode.oauthFailed,
            debugCode: 'INVALID_TOKEN_RESPONSE',
          ),
        );
      }
      final Object? idToken = decoded['id_token'];
      final Object? accessToken = decoded['access_token'];
      if (idToken is! String || idToken.isEmpty) {
        return const AccountFailure<GoogleOAuthTokens>(
          AccountError(
            AccountErrorCode.oauthFailed,
            debugCode: 'MISSING_ID_TOKEN',
          ),
        );
      }
      return AccountSuccess<GoogleOAuthTokens>(
        GoogleOAuthTokens(
          idToken: idToken,
          accessToken: accessToken is String && accessToken.isNotEmpty
              ? accessToken
              : null,
        ),
      );
    } on FormatException {
      return const AccountFailure<GoogleOAuthTokens>(
        AccountError(
          AccountErrorCode.oauthFailed,
          debugCode: 'MALFORMED_TOKEN_JSON',
        ),
      );
    }
  }

  static void _applySecurityHeaders(HttpResponse response) {
    response.headers.set('content-security-policy', "default-src 'none'");
    response.headers.set('cache-control', 'no-store');
    response.headers.set('x-content-type-options', 'nosniff');
  }

  static const HtmlEscape _htmlEscape = HtmlEscape();

  static Future<void> _writeHtmlResponse(
    HttpResponse response, {
    required int statusCode,
    required String title,
    required String body,
    required String languageTag,
  }) async {
    response.statusCode = statusCode;
    response.headers.contentType = ContentType.html;
    _applySecurityHeaders(response);
    final String safeLang = _htmlEscape.convert(languageTag);
    final String safeTitle = _htmlEscape.convert(title);
    final String safeBody = _htmlEscape.convert(body);
    response.write(
      '<!doctype html><html lang="$safeLang"><head><meta charset="utf-8">'
      '<title>$safeTitle</title></head><body><p>$safeBody</p></body></html>',
    );
    await response.close();
  }

  static final RegExp _safeCodePattern = RegExp(r'^[A-Za-z0-9_.-]{1,48}$');

  static String _sanitizeOAuthCode(String raw) {
    final String trimmed = raw.trim();
    if (_safeCodePattern.hasMatch(trimmed)) {
      return trimmed.toUpperCase();
    }
    return 'OAUTH_ERROR';
  }
}
