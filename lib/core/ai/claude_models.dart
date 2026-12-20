/// Default Anthropic Claude model identifiers supported by Star Note.
abstract final class ClaudeModels {
  /// Default balanced model for observing guides and Q&A.
  static const String defaultModel = 'claude-sonnet-5-5';

  /// Lightweight model used for minimal key/connection checks and fast tasks.
  static const String fastModel = 'claude-haiku-5-5';
}

/// Role of a single turn in a Claude Messages API conversation.
enum ClaudeRole {
  user('user'),
  assistant('assistant');

  const ClaudeRole(this.wireValue);

  final String wireValue;
}

/// A single text message in a Claude Messages API request.
class ClaudeMessage {
  const ClaudeMessage({required this.role, required this.text});

  const ClaudeMessage.user(this.text) : role = ClaudeRole.user;

  const ClaudeMessage.assistant(this.text) : role = ClaudeRole.assistant;

  final ClaudeRole role;
  final String text;

  Map<String, Object?> toJson() => <String, Object?>{
    'role': role.wireValue,
    'content': text,
  };
}

/// Token usage reported by the Claude Messages API.
class ClaudeUsage {
  const ClaudeUsage({this.inputTokens = 0, this.outputTokens = 0});

  final int inputTokens;
  final int outputTokens;

  int get totalTokens => inputTokens + outputTokens;

  ClaudeUsage merge(ClaudeUsage other) => ClaudeUsage(
    inputTokens: other.inputTokens > 0 ? other.inputTokens : inputTokens,
    outputTokens: other.outputTokens > 0 ? other.outputTokens : outputTokens,
  );
}

/// Parameters for a Claude Messages API call (`POST /v1/messages`).
class ClaudeRequest {
  ClaudeRequest({
    required List<ClaudeMessage> messages,
    this.model = ClaudeModels.defaultModel,
    this.system,
    this.maxTokens = 1024,
    this.temperature,
  }) : messages = List<ClaudeMessage>.unmodifiable(messages) {
    if (this.messages.isEmpty) {
      throw ArgumentError.value(messages, 'messages', 'must not be empty');
    }
    if (maxTokens <= 0) {
      throw ArgumentError.value(maxTokens, 'maxTokens', 'must be positive');
    }
    if (temperature != null && (temperature! < 0.0 || temperature! > 1.0)) {
      throw ArgumentError.value(
        temperature,
        'temperature',
        'must be between 0.0 and 1.0',
      );
    }
  }

  final String model;
  final String? system;
  final List<ClaudeMessage> messages;
  final int maxTokens;
  final double? temperature;

  Map<String, Object?> toJson({required bool stream}) => <String, Object?>{
    'model': model,
    'max_tokens': maxTokens,
    if (system != null && system!.trim().isNotEmpty) 'system': system,
    'messages': <Map<String, Object?>>[
      for (final ClaudeMessage m in messages) m.toJson(),
    ],
    if (temperature != null) 'temperature': temperature,
    if (stream) 'stream': true,
  };
}

/// Complete non-streaming response from the Claude Messages API.
class ClaudeResponse {
  const ClaudeResponse({
    required this.id,
    required this.model,
    required this.text,
    this.stopReason,
    this.usage = const ClaudeUsage(),
  });

  final String id;
  final String model;
  final String text;
  final String? stopReason;
  final ClaudeUsage usage;
}

/// Typed events emitted by [ClaudeClient.streamMessage].
sealed class ClaudeStreamEvent {
  const ClaudeStreamEvent();
}

/// Initial metadata emitted when the server starts a streamed message.
class ClaudeMessageStartEvent extends ClaudeStreamEvent {
  const ClaudeMessageStartEvent({
    required this.id,
    required this.model,
    this.usage = const ClaudeUsage(),
  });

  final String id;
  final String model;
  final ClaudeUsage usage;
}

/// Incremental text fragment produced by the model.
class ClaudeTextDeltaEvent extends ClaudeStreamEvent {
  const ClaudeTextDeltaEvent(this.text);

  final String text;
}

/// Metadata update near the end of a streamed message (stop reason / usage).
class ClaudeMessageDeltaEvent extends ClaudeStreamEvent {
  const ClaudeMessageDeltaEvent({
    this.stopReason,
    this.usage = const ClaudeUsage(),
  });

  final String? stopReason;
  final ClaudeUsage usage;
}

/// Final event signaling that the stream completed normally.
class ClaudeMessageDoneEvent extends ClaudeStreamEvent {
  const ClaudeMessageDoneEvent({
    required this.id,
    required this.model,
    required this.fullText,
    this.stopReason,
    this.usage = const ClaudeUsage(),
  });

  final String id;
  final String model;
  final String fullText;
  final String? stopReason;
  final ClaudeUsage usage;
}

/// Typed failure classification for Claude API calls.
enum ClaudeErrorKind {
  /// No API key is saved in secure storage (or key is blank).
  missingApiKey,

  /// API key failed format validation or was rejected by Anthropic (HTTP 401/403).
  invalidApiKey,

  /// Account credit balance or billing quota is exhausted.
  quotaExceeded,

  /// Transient rate limit reached (HTTP 429); see [ClaudeException.retryAfter].
  rateLimited,

  /// Anthropic service is temporarily overloaded (HTTP 529 / 503).
  overloaded,

  /// Device appears offline, DNS failed, or TLS handshake failed.
  offline,

  /// Connection, request, or stream idle timeout elapsed.
  timeout,

  /// Configured Claude model is no longer available (HTTP 404 / `not_found_error`).
  modelUnavailable,

  /// Client request rejected as malformed or unsupported (HTTP 400/413/422).
  invalidRequest,

  /// Unexpected Anthropic server failure (HTTP 5xx).
  serverError,

  /// Caller cancelled the in-flight request or stream.
  cancelled,

  /// Response was malformed, truncated, or exceeded the safety byte limit.
  protocolError,
}

/// Exception thrown by [ClaudeClient] when an API call cannot complete.
///
/// Security invariant: [message], [apiErrorType], and [toString] must NEVER
/// contain the user's API key.
class ClaudeException implements Exception {
  const ClaudeException(
    this.kind,
    this.message, {
    this.statusCode,
    this.apiErrorType,
    this.retryAfter,
  });

  final ClaudeErrorKind kind;
  final String message;

  /// HTTP status code if a response was received.
  final int? statusCode;

  /// Non-sensitive Anthropic error type (e.g. `authentication_error`).
  final String? apiErrorType;

  /// Optional server-suggested retry delay from `Retry-After`.
  final Duration? retryAfter;

  @override
  String toString() {
    final StringBuffer buf = StringBuffer('ClaudeException(')..write(kind.name);
    if (statusCode != null) {
      buf.write(', http=$statusCode');
    }
    if (apiErrorType != null) {
      buf.write(', type=$apiErrorType');
    }
    if (retryAfter != null) {
      buf.write(', retryAfter=${retryAfter!.inSeconds}s');
    }
    buf
      ..write(': ')
      ..write(message)
      ..write(')');
    return buf.toString();
  }
}

/// Outcome of testing the user's Claude API key from the settings screen.
class ClaudeConnectionTestResult {
  const ClaudeConnectionTestResult.ok({required this.model})
    : errorKind = null,
      statusCode = 200,
      retryAfter = null;

  const ClaudeConnectionTestResult.failure({
    required ClaudeErrorKind this.errorKind,
    this.statusCode,
    this.retryAfter,
  }) : model = null;

  final String? model;
  final ClaudeErrorKind? errorKind;
  final int? statusCode;
  final Duration? retryAfter;

  bool get isOk => errorKind == null;
}
