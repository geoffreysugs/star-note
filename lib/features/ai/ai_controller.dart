import 'package:material_ui/material_ui.dart';

import '../../core/ai/ai.dart';
import '../../core/secure/secure.dart';

/// Typed feedback emitted by [AiController] for the AI settings screen.
enum AiFeedbackKind {
  saved,
  deleted,
  testOk,
  missingKey,
  invalidKey,
  quotaExceeded,
  rateLimited,
  overloaded,
  offline,
  timeout,
  modelUnavailable,
  serverError,
  storageUnavailable,
  storageError,
}

/// Non-sensitive status message shown in [AiSettingsPage].
class AiSettingsFeedback {
  const AiSettingsFeedback({
    required this.kind,
    required this.isError,
    this.model,
    this.retryAfter,
  });

  final AiFeedbackKind kind;
  final bool isError;
  final String? model;
  final Duration? retryAfter;
}

/// Manages the user's Claude API key lifecycle and exposes [ClaudeClient] to
/// AI features.
class AiController extends ChangeNotifier {
  AiController({
    SecureStorage? secureStorage,
    ClaudeHttpTransport? transport,
    ClaudeClient? client,
  }) : client =
           client ??
           ClaudeClient(
             secureStorage: secureStorage ?? MemorySecureStorage(),
             transport: transport,
           );

  final ClaudeClient client;

  bool _hasApiKey = false;
  bool _loaded = false;
  bool _busy = false;
  bool _testing = false;
  AiSettingsFeedback? _feedback;

  /// Whether a Claude API key is currently stored in OS secure storage.
  bool get hasApiKey => _hasApiKey;

  /// Whether [load] has completed at least once.
  bool get isLoaded => _loaded;

  /// Whether a save, delete, or connection test is currently running.
  bool get isBusy => _busy;

  /// Whether a live connection test is currently in flight.
  bool get isTesting => _testing;

  /// Whether the underlying platform provides supported OS secure storage.
  bool get isSecureStorageSupported => client.isSecureStorageSupported;

  /// Most recent non-sensitive feedback for the settings UI.
  AiSettingsFeedback? get feedback => _feedback;

  /// Set once the user has seen what a note tidy-up sends and agreed, so the
  /// explanation appears before the first send only (until the app closes).
  bool tidyDisclosureAccepted = false;

  /// Asks Claude to tidy an observing note with the user's own key.
  ///
  /// Throws [ClaudeException]; a reply cut off by the length limit counts as
  /// a failure so that nothing of the note can be lost by accepting it.
  Future<String> tidyNote(JournalTidyInput input) async {
    final ClaudeResponse response = await client.sendMessage(
      JournalTidy.buildRequest(input),
    );
    final String text = response.text.trim();
    if (text.isEmpty || response.stopReason == 'max_tokens') {
      throw const ClaudeException(
        ClaudeErrorKind.protocolError,
        'The tidied note was empty or cut off.',
      );
    }
    return text;
  }

  /// Reads whether a key is already present in OS secure storage. Never throws.
  Future<void> load() async {
    try {
      _hasApiKey = await client.hasApiKey();
    } on Object {
      _hasApiKey = false;
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  /// Clears the currently displayed feedback banner.
  void clearFeedback() {
    if (_feedback == null) {
      return;
    }
    _feedback = null;
    notifyListeners();
  }

  /// Validates and saves [rawApiKey] to OS secure storage.
  ///
  /// Returns `true` when the key was saved.
  Future<bool> saveApiKey(String rawApiKey) async {
    if (_busy) {
      return false;
    }
    if (!isSecureStorageSupported) {
      _feedback = const AiSettingsFeedback(
        kind: AiFeedbackKind.storageUnavailable,
        isError: true,
      );
      notifyListeners();
      return false;
    }
    _busy = true;
    _feedback = null;
    notifyListeners();
    try {
      await client.saveApiKey(rawApiKey);
      _hasApiKey = true;
      _feedback = const AiSettingsFeedback(
        kind: AiFeedbackKind.saved,
        isError: false,
      );
      return true;
    } on ClaudeException catch (e) {
      _feedback = _feedbackForClaudeError(e.kind, retryAfter: e.retryAfter);
      return false;
    } on SecureStorageException catch (e) {
      _feedback = AiSettingsFeedback(
        kind: e.error == SecureStorageError.unsupported
            ? AiFeedbackKind.storageUnavailable
            : AiFeedbackKind.storageError,
        isError: true,
      );
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Removes any saved Claude API key from OS secure storage.
  Future<bool> deleteApiKey() async {
    if (_busy) {
      return false;
    }
    _busy = true;
    _feedback = null;
    notifyListeners();
    try {
      await client.deleteApiKey();
      _hasApiKey = false;
      _feedback = const AiSettingsFeedback(
        kind: AiFeedbackKind.deleted,
        isError: false,
      );
      return true;
    } on SecureStorageException {
      _feedback = const AiSettingsFeedback(
        kind: AiFeedbackKind.storageError,
        isError: true,
      );
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Tests the entered [draftApiKey] (if non-empty) or the stored key against
  /// Anthropic's Messages API without modifying secure storage.
  Future<ClaudeConnectionTestResult> testConnection({
    String? draftApiKey,
  }) async {
    if (_busy) {
      return const ClaudeConnectionTestResult.failure(
        errorKind: ClaudeErrorKind.cancelled,
      );
    }
    final String? trimmedDraft = draftApiKey?.trim();
    final String? override = (trimmedDraft != null && trimmedDraft.isNotEmpty)
        ? trimmedDraft
        : null;

    if (override == null && !_hasApiKey) {
      _feedback = const AiSettingsFeedback(
        kind: AiFeedbackKind.missingKey,
        isError: true,
      );
      notifyListeners();
      return const ClaudeConnectionTestResult.failure(
        errorKind: ClaudeErrorKind.missingApiKey,
      );
    }

    _busy = true;
    _testing = true;
    _feedback = null;
    notifyListeners();
    try {
      final ClaudeConnectionTestResult result = await client.testConnection(
        apiKeyOverride: override,
      );
      if (result.isOk) {
        _feedback = AiSettingsFeedback(
          kind: AiFeedbackKind.testOk,
          isError: false,
          model: result.model ?? ClaudeModels.fastModel,
        );
      } else {
        if (override == null &&
            result.errorKind == ClaudeErrorKind.missingApiKey) {
          try {
            _hasApiKey = await client.hasApiKey();
          } on Object {
            _hasApiKey = false;
          }
        }
        _feedback = _feedbackForClaudeError(
          result.errorKind ?? ClaudeErrorKind.serverError,
          retryAfter: result.retryAfter,
        );
      }
      return result;
    } finally {
      _busy = false;
      _testing = false;
      notifyListeners();
    }
  }

  static AiSettingsFeedback _feedbackForClaudeError(
    ClaudeErrorKind kind, {
    Duration? retryAfter,
  }) => switch (kind) {
    ClaudeErrorKind.missingApiKey => const AiSettingsFeedback(
      kind: AiFeedbackKind.missingKey,
      isError: true,
    ),
    ClaudeErrorKind.invalidApiKey => const AiSettingsFeedback(
      kind: AiFeedbackKind.invalidKey,
      isError: true,
    ),
    ClaudeErrorKind.quotaExceeded => const AiSettingsFeedback(
      kind: AiFeedbackKind.quotaExceeded,
      isError: true,
    ),
    ClaudeErrorKind.rateLimited => AiSettingsFeedback(
      kind: AiFeedbackKind.rateLimited,
      isError: true,
      retryAfter: retryAfter,
    ),
    ClaudeErrorKind.overloaded => const AiSettingsFeedback(
      kind: AiFeedbackKind.overloaded,
      isError: true,
    ),
    ClaudeErrorKind.offline => const AiSettingsFeedback(
      kind: AiFeedbackKind.offline,
      isError: true,
    ),
    ClaudeErrorKind.timeout => const AiSettingsFeedback(
      kind: AiFeedbackKind.timeout,
      isError: true,
    ),
    ClaudeErrorKind.modelUnavailable => const AiSettingsFeedback(
      kind: AiFeedbackKind.modelUnavailable,
      isError: true,
    ),
    ClaudeErrorKind.invalidRequest ||
    ClaudeErrorKind.serverError ||
    ClaudeErrorKind.cancelled ||
    ClaudeErrorKind.protocolError => const AiSettingsFeedback(
      kind: AiFeedbackKind.serverError,
      isError: true,
    ),
  };
}

/// Provides [AiController] to descendant widgets.
class AiScope extends InheritedNotifier<AiController> {
  const AiScope({
    required AiController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AiController of(BuildContext context) {
    final AiScope? scope = context
        .dependOnInheritedWidgetOfExactType<AiScope>();
    assert(scope != null, 'No AiScope found in context.');
    return scope!.notifier!;
  }

  static AiController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AiScope>()?.notifier;
}
