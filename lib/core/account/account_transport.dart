import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:io';

/// Low-level HTTP response returned by [AccountHttpTransport].
class AccountHttpResponse {
  const AccountHttpResponse({
    required this.statusCode,
    required this.headers,
    required this.body,
  });

  final int statusCode;

  /// Lowercased HTTP header names mapped to their joined value.
  final Map<String, String> headers;
  final String body;
}

/// Injectable HTTP transport for Firebase Auth and Google OAuth REST calls.
///
/// Tests inject a fake implementation so unit tests never touch the network.
abstract interface class AccountHttpTransport {
  Future<AccountHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  });
}

/// Production `dart:io` [HttpClient] transport for account endpoints.
///
/// Security guarantees:
/// - Strictly requires `https://` with a non-empty host and no embedded userInfo.
/// - Disables HTTP redirects (`followRedirects = false`) so API keys, passwords,
///   and OAuth tokens can never be forwarded to a third-party host.
/// - Enforces explicit connection timeout, request timeout, and response byte cap.
class DartIoAccountTransport implements AccountHttpTransport {
  const DartIoAccountTransport({this.userAgent = defaultUserAgent});

  static const String defaultUserAgent = 'StarNote/1.0 (AccountClient)';

  final String userAgent;

  /// Validates that [uri] is a clean `https://` URL with no embedded userInfo.
  static void assertSecureHttpsUri(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const HttpException('Account endpoint must be a clean https URL');
    }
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
    assertSecureHttpsUri(uri);
    final HttpClient client = HttpClient()..connectionTimeout = connectTimeout;
    try {
      final HttpClientRequest request = await client
          .postUrl(uri)
          .timeout(requestTimeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.userAgentHeader, userAgent);
      headers.forEach(request.headers.set);
      final List<int> bodyBytes = utf8.encode(body);
      request.headers.contentLength = bodyBytes.length;
      request.add(bodyBytes);

      final HttpClientResponse response = await request.close().timeout(
        requestTimeout,
      );
      final Map<String, String> responseHeaders = _flattenHeaders(
        response.headers,
      );
      final List<int> bytes = await _readCapped(
        response.timeout(requestTimeout),
        maxResponseBytes,
      );
      return AccountHttpResponse(
        statusCode: response.statusCode,
        headers: responseHeaders,
        body: utf8.decode(bytes, allowMalformed: true),
      );
    } finally {
      client.close(force: true);
    }
  }

  static Map<String, String> _flattenHeaders(HttpHeaders headers) {
    final Map<String, String> out = <String, String>{};
    headers.forEach((String name, List<String> values) {
      out[name.toLowerCase()] = values.join(', ');
    });
    return out;
  }

  static Future<List<int>> _readCapped(
    Stream<List<int>> stream,
    int maxBytes,
  ) async {
    final List<int> out = <int>[];
    await for (final List<int> chunk in stream) {
      if (out.length + chunk.length > maxBytes) {
        throw const FormatException('Account API response exceeds size limit');
      }
      out.addAll(chunk);
    }
    return out;
  }
}
