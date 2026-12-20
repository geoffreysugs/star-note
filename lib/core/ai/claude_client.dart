import 'dart:async';
import 'dart:convert' show LineSplitter, jsonDecode, jsonEncode, utf8;
import 'dart:io';

import '../secure/secure_storage.dart';
import '../update/app_version.dart';
import 'claude_models.dart';
import 'claude_transport.dart';

/// Client for Anthropic's Claude Messages API using a user-supplied API key
/// stored exclusively in [SecureStorage].
///
/// Security & reliability guarantees:
/// - The API key is read on demand from [SecureStorage] and is never written
///   to plaintext files, logs, or exception messages.
/// - All production traffic uses `dart:io` [HttpClient] over HTTPS with
///   redirects disabled and explicit connect/request/stream timeouts.
/// - Responses are size-capped and errors are mapped to typed
///   [ClaudeException] values.
class ClaudeClient {
  ClaudeClient({
    required this._secureStorage,
    ClaudeHttpTransport? transport,
    Uri? endpoint,
    String? userAgent,
    this.connectTimeout = defaultConnectTimeout,
    this.requestTimeout = defaultRequestTimeout,
    this.streamIdleTimeout = defaultStreamIdleTimeout,
    this.maxResponseBytes = defaultMaxResponseBytes,
  }) : _transport = transport ?? const DartIoClaudeTransport(),
       endpoint = endpoint ?? defaultEndpoint,
       userAgent = userAgent ?? defaultUserAgent;

  /// Default Anthropic Messages API endpoint.
  static final Uri defaultEndpoint = Uri.parse(
    'https://api.anthropic.com/v1/messages',
  );

  /// Required `anthropic-version` header value.
  static const String anthropicVersion = '2023-06-01';

  static const Duration defaultConnectTimeout = Duration(seconds: 15);
  static const Duration defaultRequestTimeout = Duration(seconds: 60);
  static const Duration defaultStreamIdleTimeout = Duration(seconds: 45);

  /// Safety cap on total response payload bytes (2 MiB).
  static const int defaultMaxResponseBytes = 2 * 1024 * 1024;

  static String get defaultUserAgent =>
      'StarNote/${AppVersion.current.displayString} (io.starnote)';

  final SecureStorage _secureStorage;
  final ClaudeHttpTransport _transport;
  final Uri endpoint;
  final String userAgent;
  final Duration connectTimeout;
  final Duration requestTimeout;
  final Duration streamIdleTimeout;
  final int maxResponseBytes;

  /// Whether the underlying [SecureStorage] backend is supported on this device.
  bool get isSecureStorageSupported => _secureStorage.isSupported;

  /// Validates a user-entered API key before saving or sending.
  ///
  /// Returns the trimmed key on success, or throws [ClaudeException] with
  /// [ClaudeErrorKind.invalidApiKey] (never echoing the key value).
  static String normalizeAndValidateApiKey(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const ClaudeException(
        ClaudeErrorKind.missingApiKey,
        'API key is empty.',
      );
    }
    final List<int> bytes = utf8.encode(trimmed);
    if (bytes.length > SecureStorageLimits.maxValueUtf8Bytes) {
      throw const ClaudeException(
        ClaudeErrorKind.invalidApiKey,
        'API key exceeds maximum allowed length.',
      );
    }
    // HTTP header values must contain only printable non-whitespace ASCII.
    for (final int unit in trimmed.codeUnits) {
      if (unit < 0x21 || unit > 0x7E) {
        throw const ClaudeException(
          ClaudeErrorKind.invalidApiKey,
          'API key contains whitespace or disallowed characters.',
        );
      }
    }
    return trimmed;
  }

  /// Returns `true` if a Claude API key is currently stored in secure storage.
  Future<bool> hasApiKey() async {
    if (!_secureStorage.isSupported) {
      return false;
    }
    return _secureStorage.containsKey(SecureStorageKeys.claudeApiKey);
  }

  /// Validates and saves [apiKey] in [SecureStorage].
  ///
  /// Throws [ClaudeException] if [apiKey] is empty or malformed, or
  /// [SecureStorageException] if secure storage is unavailable or fails.
  Future<void> saveApiKey(String apiKey) async {
    final String normalized = normalizeAndValidateApiKey(apiKey);
    await _secureStorage.write(SecureStorageKeys.claudeApiKey, normalized);
  }

  /// Deletes any stored Claude API key from [SecureStorage].
  Future<void> deleteApiKey() async {
    if (!_secureStorage.isSupported) {
      return;
    }
    await _secureStorage.delete(SecureStorageKeys.claudeApiKey);
  }

  /// Sends a non-streaming Messages API request and returns the full response.
  ///
  /// Throws [ClaudeException] on missing/invalid key, network failure, timeout,
  /// rate limit, quota exhaustion, or malformed response.
  Future<ClaudeResponse> sendMessage(
    ClaudeRequest request, {
    String? apiKeyOverride,
  }) async {
    final String apiKey = await _resolveApiKey(apiKeyOverride);
    final Map<String, String> headers = _buildHeaders(
      apiKey: apiKey,
      accept: 'application/json',
    );
    final String payload = jsonEncode(request.toJson(stream: false));

    final ClaudeHttpResponse httpResponse;
    try {
      httpResponse = await _transport.post(
        uri: endpoint,
        headers: headers,
        body: payload,
        connectTimeout: connectTimeout,
        requestTimeout: requestTimeout,
        maxResponseBytes: maxResponseBytes,
      );
    } on Object catch (error) {
      throw _classifyTransportError(error, apiKey: apiKey);
    }

    if (httpResponse.statusCode != HttpStatus.ok) {
      throw _classifyHttpError(
        statusCode: httpResponse.statusCode,
        headers: httpResponse.headers,
        body: httpResponse.body,
        apiKey: apiKey,
      );
    }

    return _parseMessageResponse(httpResponse.body, apiKey: apiKey);
  }

  /// Sends a streaming Messages API request (`"stream": true`) and emits typed
  /// [ClaudeStreamEvent] items as SSE chunks arrive.
  ///
  /// Throws [ClaudeException] through the stream on error. Cancelling the
  /// returned stream closes the underlying HTTP connection promptly.
  Stream<ClaudeStreamEvent> streamMessage(
    ClaudeRequest request, {
    String? apiKeyOverride,
  }) async* {
    final String apiKey = await _resolveApiKey(apiKeyOverride);
    final Map<String, String> headers = _buildHeaders(
      apiKey: apiKey,
      accept: 'text/event-stream',
    );
    final String payload = jsonEncode(request.toJson(stream: true));

    final ClaudeHttpStreamResponse streamResponse;
    try {
      streamResponse = await _transport.postStream(
        uri: endpoint,
        headers: headers,
        body: payload,
        connectTimeout: connectTimeout,
        requestTimeout: requestTimeout,
      );
    } on Object catch (error) {
      throw _classifyTransportError(error, apiKey: apiKey);
    }

    try {
      if (streamResponse.statusCode != HttpStatus.ok) {
        final String errorBody = await _readStreamToString(
          streamResponse.byteStream,
          maxBytes: 64 * 1024,
          timeout: streamIdleTimeout,
        );
        throw _classifyHttpError(
          statusCode: streamResponse.statusCode,
          headers: streamResponse.headers,
          body: errorBody,
          apiKey: apiKey,
        );
      }

      String messageId = '';
      String model = request.model;
      String? stopReason;
      ClaudeUsage usage = const ClaudeUsage();
      final StringBuffer fullText = StringBuffer();
      bool emittedDone = false;

      int totalBytes = 0;
      final Stream<List<int>> boundedBytes = streamResponse.byteStream
          .timeout(streamIdleTimeout)
          .map((List<int> chunk) {
            totalBytes += chunk.length;
            if (totalBytes > maxResponseBytes) {
              throw const FormatException(
                'Claude streaming response exceeds size limit',
              );
            }
            return chunk;
          });

      final Stream<String> lines = boundedBytes
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      String? currentEvent;
      final List<String> dataLines = <String>[];

      ClaudeStreamEvent? dispatchEvent(String? eventName, String rawData) {
        final String trimmed = rawData.trim();
        if (trimmed.isEmpty || trimmed == '[DONE]') {
          return null;
        }
        final Object? decoded;
        try {
          decoded = jsonDecode(trimmed);
        } on FormatException {
          throw const ClaudeException(
            ClaudeErrorKind.protocolError,
            'Malformed JSON in Claude SSE event.',
          );
        }
        if (decoded is! Map<String, Object?>) {
          throw const ClaudeException(
            ClaudeErrorKind.protocolError,
            'Unexpected JSON shape in Claude SSE event.',
          );
        }
        final String type =
            (decoded['type'] as String?) ?? eventName ?? 'unknown';

        switch (type) {
          case 'ping':
          case 'content_block_start':
          case 'content_block_stop':
            return null;
          case 'message_start':
            final Object? msgObj = decoded['message'];
            if (msgObj is Map<String, Object?>) {
              messageId = (msgObj['id'] as String?) ?? messageId;
              model = (msgObj['model'] as String?) ?? model;
              usage = usage.merge(_parseUsage(msgObj['usage']));
            }
            return ClaudeMessageStartEvent(
              id: messageId,
              model: model,
              usage: usage,
            );
          case 'content_block_delta':
            final Object? deltaObj = decoded['delta'];
            if (deltaObj is Map<String, Object?> &&
                deltaObj['type'] == 'text_delta') {
              final String? deltaText = deltaObj['text'] as String?;
              if (deltaText != null && deltaText.isNotEmpty) {
                fullText.write(deltaText);
                return ClaudeTextDeltaEvent(deltaText);
              }
            }
            return null;
          case 'message_delta':
            final Object? deltaObj = decoded['delta'];
            if (deltaObj is Map<String, Object?>) {
              stopReason = (deltaObj['stop_reason'] as String?) ?? stopReason;
            }
            usage = usage.merge(_parseUsage(decoded['usage']));
            return ClaudeMessageDeltaEvent(
              stopReason: stopReason,
              usage: usage,
            );
          case 'message_stop':
            emittedDone = true;
            return ClaudeMessageDoneEvent(
              id: messageId,
              model: model,
              fullText: fullText.toString(),
              stopReason: stopReason,
              usage: usage,
            );
          case 'error':
            throw _classifyInlineStreamError(decoded, apiKey: apiKey);
          default:
            return null;
        }
      }

      try {
        await for (final String line in lines) {
          if (line.isEmpty) {
            if (dataLines.isNotEmpty) {
              final String joined = dataLines.join('\n');
              final String? eventName = currentEvent;
              currentEvent = null;
              dataLines.clear();
              final ClaudeStreamEvent? event = dispatchEvent(eventName, joined);
              if (event != null) {
                yield event;
              }
            } else {
              currentEvent = null;
            }
            continue;
          }
          if (line.startsWith(':')) {
            // SSE comment / keep-alive.
            continue;
          }
          if (line.startsWith('event:')) {
            currentEvent = line.substring(6).trim();
          } else if (line.startsWith('data:')) {
            String value = line.substring(5);
            if (value.startsWith(' ')) {
              value = value.substring(1);
            }
            dataLines.add(value);
          }
        }
        // Flush any trailing event if the server closed without a final blank line.
        if (dataLines.isNotEmpty) {
          final String joined = dataLines.join('\n');
          final ClaudeStreamEvent? event = dispatchEvent(currentEvent, joined);
          if (event != null) {
            yield event;
          }
        }
      } on ClaudeException {
        rethrow;
      } on Object catch (error) {
        throw _classifyTransportError(error, apiKey: apiKey);
      }

      if (!emittedDone) {
        throw const ClaudeException(
          ClaudeErrorKind.protocolError,
          'Claude stream ended before message_stop.',
        );
      }
    } finally {
      await streamResponse.onClose?.call();
    }
  }

  /// Verifies that the stored (or supplied) API key can reach Anthropic's
  /// Messages API using a minimal 1-token request.
  ///
  /// Never throws; returns a typed [ClaudeConnectionTestResult].
  Future<ClaudeConnectionTestResult> testConnection({
    String? apiKeyOverride,
    String model = ClaudeModels.fastModel,
  }) async {
    try {
      final ClaudeResponse response = await sendMessage(
        ClaudeRequest(
          model: model,
          maxTokens: 1,
          messages: const <ClaudeMessage>[ClaudeMessage.user('OK')],
        ),
        apiKeyOverride: apiKeyOverride,
      );
      return ClaudeConnectionTestResult.ok(model: response.model);
    } on ClaudeException catch (e) {
      return ClaudeConnectionTestResult.failure(
        errorKind: e.kind,
        statusCode: e.statusCode,
        retryAfter: e.retryAfter,
      );
    } on SecureStorageException {
      return const ClaudeConnectionTestResult.failure(
        errorKind: ClaudeErrorKind.missingApiKey,
      );
    } on Object {
      return const ClaudeConnectionTestResult.failure(
        errorKind: ClaudeErrorKind.protocolError,
      );
    }
  }

  Future<String> _resolveApiKey(String? override) async {
    if (override != null) {
      return normalizeAndValidateApiKey(override);
    }
    if (!_secureStorage.isSupported) {
      throw const ClaudeException(
        ClaudeErrorKind.missingApiKey,
        'Secure storage is not available on this platform.',
      );
    }
    final String? stored;
    try {
      stored = await _secureStorage.read(SecureStorageKeys.claudeApiKey);
    } on SecureStorageException {
      throw const ClaudeException(
        ClaudeErrorKind.missingApiKey,
        'Saved Claude API key could not be read.',
      );
    }
    if (stored == null || stored.trim().isEmpty) {
      throw const ClaudeException(
        ClaudeErrorKind.missingApiKey,
        'No Claude API key is saved.',
      );
    }
    return normalizeAndValidateApiKey(stored);
  }

  Map<String, String> _buildHeaders({
    required String apiKey,
    required String accept,
  }) => <String, String>{
    'x-api-key': apiKey,
    'anthropic-version': anthropicVersion,
    'content-type': 'application/json',
    'accept': accept,
    'user-agent': userAgent,
  };

  static Future<String> _readStreamToString(
    Stream<List<int>> stream, {
    required int maxBytes,
    required Duration timeout,
  }) async {
    final List<int> bytes = <int>[];
    await for (final List<int> chunk in stream.timeout(timeout)) {
      if (bytes.length + chunk.length > maxBytes) {
        final int remaining = maxBytes - bytes.length;
        if (remaining > 0) {
          bytes.addAll(chunk.sublist(0, remaining));
        }
        break;
      }
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  static ClaudeResponse _parseMessageResponse(
    String body, {
    required String apiKey,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const ClaudeException(
        ClaudeErrorKind.protocolError,
        'Claude API returned malformed JSON.',
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw const ClaudeException(
        ClaudeErrorKind.protocolError,
        'Claude API returned unexpected JSON root.',
      );
    }
    final String id = (decoded['id'] as String?) ?? '';
    final String model = (decoded['model'] as String?) ?? '';
    final String? stopReason = decoded['stop_reason'] as String?;
    final ClaudeUsage usage = _parseUsage(decoded['usage']);

    final StringBuffer text = StringBuffer();
    final Object? content = decoded['content'];
    if (content is List<Object?>) {
      for (final Object? item in content) {
        if (item is Map<String, Object?> && item['type'] == 'text') {
          final String? part = item['text'] as String?;
          if (part != null) {
            text.write(part);
          }
        }
      }
    } else {
      throw ClaudeException(
        ClaudeErrorKind.protocolError,
        _scrubSecret('Claude API response missing content array.', apiKey),
      );
    }

    return ClaudeResponse(
      id: id,
      model: model,
      text: text.toString(),
      stopReason: stopReason,
      usage: usage,
    );
  }

  static ClaudeUsage _parseUsage(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return const ClaudeUsage();
    }
    final int input = (raw['input_tokens'] as num?)?.toInt() ?? 0;
    final int output = (raw['output_tokens'] as num?)?.toInt() ?? 0;
    return ClaudeUsage(inputTokens: input, outputTokens: output);
  }

  static ClaudeException _classifyTransportError(
    Object error, {
    required String apiKey,
  }) {
    if (error is ClaudeException) {
      return error;
    }
    if (error is TimeoutException) {
      return const ClaudeException(
        ClaudeErrorKind.timeout,
        'Claude API request timed out.',
      );
    }
    if (error is SocketException || error is TlsException) {
      return const ClaudeException(
        ClaudeErrorKind.offline,
        'Unable to reach Claude API over the network.',
      );
    }
    if (error is HttpException) {
      return ClaudeException(
        ClaudeErrorKind.protocolError,
        _scrubSecret('HTTP protocol error: ${error.message}', apiKey),
      );
    }
    if (error is FormatException) {
      return ClaudeException(
        ClaudeErrorKind.protocolError,
        _scrubSecret('Response format error: ${error.message}', apiKey),
      );
    }
    return const ClaudeException(
      ClaudeErrorKind.protocolError,
      'Unexpected client error communicating with Claude API.',
    );
  }

  static ClaudeException _classifyHttpError({
    required int statusCode,
    required Map<String, String> headers,
    required String body,
    required String apiKey,
  }) {
    String? apiErrorType;
    String? apiErrorMessage;
    try {
      final Object? decoded = jsonDecode(body);
      if (decoded is Map<String, Object?>) {
        final Object? err = decoded['error'];
        if (err is Map<String, Object?>) {
          apiErrorType = err['type'] as String?;
          apiErrorMessage = err['message'] as String?;
        }
      }
    } on FormatException {
      // Non-JSON error body (e.g. proxy HTML); classify by HTTP status.
    }

    final Duration? retryAfter = _parseRetryAfter(headers['retry-after']);
    final String safeMessage = _scrubSecret(
      apiErrorMessage ?? 'HTTP $statusCode from Claude API.',
      apiKey,
    );

    return _mapErrorStatus(
      statusCode: statusCode,
      apiErrorType: apiErrorType,
      apiErrorMessage: safeMessage,
      retryAfter: retryAfter,
    );
  }

  static ClaudeException _classifyInlineStreamError(
    Map<String, Object?> payload, {
    required String apiKey,
  }) {
    final Object? err = payload['error'];
    String? apiErrorType;
    String? apiErrorMessage;
    if (err is Map<String, Object?>) {
      apiErrorType = err['type'] as String?;
      apiErrorMessage = err['message'] as String?;
    }
    final String safeMessage = _scrubSecret(
      apiErrorMessage ?? 'Claude API stream error.',
      apiKey,
    );
    return _mapErrorStatus(
      statusCode: null,
      apiErrorType: apiErrorType,
      apiErrorMessage: safeMessage,
      retryAfter: null,
    );
  }

  static ClaudeException _mapErrorStatus({
    required int? statusCode,
    required String? apiErrorType,
    required String apiErrorMessage,
    required Duration? retryAfter,
  }) {
    final String lowerType = (apiErrorType ?? '').toLowerCase();
    final String lowerMsg = apiErrorMessage.toLowerCase();

    final bool looksLikeBillingOrQuota =
        statusCode == HttpStatus.paymentRequired ||
        lowerType.contains('billing') ||
        lowerType.contains('quota') ||
        lowerMsg.contains('credit balance') ||
        lowerMsg.contains('billing') ||
        lowerMsg.contains('insufficient credits') ||
        lowerMsg.contains('quota exceeded');

    if (looksLikeBillingOrQuota) {
      return ClaudeException(
        ClaudeErrorKind.quotaExceeded,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
        retryAfter: retryAfter,
      );
    }

    if (statusCode == HttpStatus.unauthorized ||
        statusCode == HttpStatus.forbidden ||
        lowerType == 'authentication_error' ||
        lowerType == 'permission_error') {
      return ClaudeException(
        ClaudeErrorKind.invalidApiKey,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
      );
    }

    if (statusCode == HttpStatus.tooManyRequests ||
        lowerType == 'rate_limit_error') {
      return ClaudeException(
        ClaudeErrorKind.rateLimited,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
        retryAfter: retryAfter,
      );
    }

    if (statusCode == 529 ||
        statusCode == HttpStatus.serviceUnavailable ||
        lowerType == 'overloaded_error') {
      return ClaudeException(
        ClaudeErrorKind.overloaded,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
        retryAfter: retryAfter,
      );
    }

    if (statusCode != null && statusCode >= 300 && statusCode < 400) {
      return ClaudeException(
        ClaudeErrorKind.protocolError,
        'Unexpected HTTP redirect rejected for security.',
        statusCode: statusCode,
        apiErrorType: apiErrorType,
      );
    }

    if (statusCode == HttpStatus.notFound || lowerType == 'not_found_error') {
      return ClaudeException(
        ClaudeErrorKind.modelUnavailable,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
      );
    }

    if (statusCode != null && statusCode >= 400 && statusCode < 500) {
      return ClaudeException(
        ClaudeErrorKind.invalidRequest,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return ClaudeException(
        ClaudeErrorKind.serverError,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
        retryAfter: retryAfter,
      );
    }

    if (lowerType == 'invalid_request_error') {
      return ClaudeException(
        ClaudeErrorKind.invalidRequest,
        apiErrorMessage,
        statusCode: statusCode,
        apiErrorType: apiErrorType,
      );
    }

    return ClaudeException(
      ClaudeErrorKind.serverError,
      apiErrorMessage,
      statusCode: statusCode,
      apiErrorType: apiErrorType,
      retryAfter: retryAfter,
    );
  }

  static Duration? _parseRetryAfter(String? raw) {
    final String? trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    final int? seconds = int.tryParse(trimmed);
    if (seconds != null && seconds >= 0) {
      return Duration(seconds: seconds);
    }
    try {
      final DateTime target = HttpDate.parse(trimmed);
      final Duration diff = target.difference(DateTime.now().toUtc());
      return diff.isNegative ? Duration.zero : diff;
    } on HttpException {
      return null;
    }
  }

  static String _scrubSecret(String text, String apiKey) {
    if (apiKey.isEmpty) {
      return text;
    }
    return text.replaceAll(apiKey, '[REDACTED]');
  }
}
