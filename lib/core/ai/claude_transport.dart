import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:io';

/// Low-level HTTP response returned by [ClaudeHttpTransport.post].
class ClaudeHttpResponse {
  const ClaudeHttpResponse({
    required this.statusCode,
    required this.headers,
    required this.body,
  });

  final int statusCode;

  /// Lowercased HTTP header names mapped to their single joined value.
  final Map<String, String> headers;
  final String body;
}

/// Low-level streaming HTTP response returned by [ClaudeHttpTransport.postStream].
class ClaudeHttpStreamResponse {
  const ClaudeHttpStreamResponse({
    required this.statusCode,
    required this.headers,
    required this.byteStream,
    this.onClose,
  });

  final int statusCode;

  /// Lowercased HTTP header names mapped to their single joined value.
  final Map<String, String> headers;

  /// Raw UTF-8 byte stream of the response body (SSE or error JSON).
  final Stream<List<int>> byteStream;

  /// Optional cleanup callback invoked when the caller finishes or cancels.
  final Future<void> Function()? onClose;
}

/// Injectable HTTP transport for [ClaudeClient] so tests never hit the network.
abstract interface class ClaudeHttpTransport {
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  });

  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  });
}

/// Production `dart:io` [HttpClient] transport for Anthropic's Messages API.
///
/// Security guarantees:
/// - Strictly requires `https://` with a non-empty host and no embedded userInfo.
/// - Disables HTTP redirects (`followRedirects = false`) so the `x-api-key`
///   header can never be forwarded to a third-party host.
/// - Applies explicit connection and request timeouts.
/// - Caps non-streaming response bodies at `maxResponseBytes`.
class DartIoClaudeTransport implements ClaudeHttpTransport {
  const DartIoClaudeTransport();

  /// Validates that [uri] is a safe HTTPS endpoint without embedded credentials.
  static void assertSecureHttpsUri(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const HttpException(
        'Claude API endpoint must be a clean https URL',
      );
    }
  }

  @override
  Future<ClaudeHttpResponse> post({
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
      return ClaudeHttpResponse(
        statusCode: response.statusCode,
        headers: responseHeaders,
        body: utf8.decode(bytes, allowMalformed: true),
      );
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  }) async {
    assertSecureHttpsUri(uri);
    final HttpClient client = HttpClient()..connectionTimeout = connectTimeout;
    try {
      final HttpClientRequest request = await client
          .postUrl(uri)
          .timeout(requestTimeout);
      request.followRedirects = false;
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
      bool closed = false;
      Future<void> closeClient() async {
        if (closed) {
          return;
        }
        closed = true;
        client.close(force: true);
      }

      return ClaudeHttpStreamResponse(
        statusCode: response.statusCode,
        headers: responseHeaders,
        byteStream: response,
        onClose: closeClient,
      );
    } on Object {
      client.close(force: true);
      rethrow;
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
        throw const FormatException('Claude API response exceeds size limit');
      }
      out.addAll(chunk);
    }
    return out;
  }
}
