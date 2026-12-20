import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/ai/ai.dart';
import '../../core/content/tutorial_library.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/solar/solar_safety.dart';

/// One user or assistant turn in [AiGuideSession].
class AiGuideTurn {
  const AiGuideTurn({
    required this.role,
    required this.text,
    this.isStreaming = false,
    this.isIncomplete = false,
    this.isSolarTopic = false,
    this.verification = AiVerificationReport.empty,
    this.citedTutorialIds = const <String>[],
  });

  final ClaudeRole role;
  final String text;
  final bool isStreaming;
  final bool isIncomplete;
  final bool isSolarTopic;
  final AiVerificationReport verification;
  final List<String> citedTutorialIds;

  AiGuideTurn copyWith({
    String? text,
    bool? isStreaming,
    bool? isIncomplete,
    bool? isSolarTopic,
    AiVerificationReport? verification,
    List<String>? citedTutorialIds,
  }) => AiGuideTurn(
    role: role,
    text: text ?? this.text,
    isStreaming: isStreaming ?? this.isStreaming,
    isIncomplete: isIncomplete ?? this.isIncomplete,
    isSolarTopic: isSolarTopic ?? this.isSolarTopic,
    verification: verification ?? this.verification,
    citedTutorialIds: citedTutorialIds ?? this.citedTutorialIds,
  );
}

/// Typed error state for an [AiGuideSession] request.
class AiGuideError {
  const AiGuideError({required this.kind, this.retryAfter});

  final ClaudeErrorKind kind;
  final Duration? retryAfter;
}

/// Manages a single Tonight / Target AI guide and Q&A conversation.
///
/// Grounds every request in [TonightPlan] (and optional focused [PlannedTarget])
/// via [TonightAiContextBuilder], enforces [SolarPromptGuard], cross-checks
/// numeric claims via [AiResponseVerifier], and extracts validated tutorial
/// citations via [AiTutorialCitationParser].
class AiGuideSession extends ChangeNotifier {
  AiGuideSession({
    required this.client,
    this.model = ClaudeModels.defaultModel,
  });

  final ClaudeClient client;
  final String model;

  final List<AiGuideTurn> _turns = <AiGuideTurn>[];
  StreamSubscription<ClaudeStreamEvent>? _subscription;
  bool _sending = false;
  AiGuideError? _error;
  String? _lastUserPrompt;
  TonightAiContextBundle? _activeBundle;
  TutorialLibrary? _activeTutorials;
  bool _activeSolarTopic = false;
  AiPromptLanguage _activeLanguage = AiPromptLanguage.zhTw;
  bool _disposed = false;

  /// Immutable snapshot of conversation turns.
  List<AiGuideTurn> get turns => List<AiGuideTurn>.unmodifiable(_turns);

  /// Whether a Claude streaming response is currently in flight.
  bool get isSending => _sending;

  /// Most recent non-sensitive error, cleared on the next request or [clear].
  AiGuideError? get error => _error;

  /// Whether the last failed user prompt can be retried.
  bool get canRetry => !_sending && _error != null && _lastUserPrompt != null;

  /// Sends [promptText] using grounded engine context from [plan].
  Future<void> send({
    required String promptText,
    required TonightPlan plan,
    required AiPromptLanguage language,
    bool isBeginnerMode = true,
    PlannedTarget? focusedTarget,
    EquipmentProfile? equipmentProfile,
    SolarSafetyAssessment? solarSafety,
    TutorialLibrary? tutorials,
  }) async {
    final String trimmed = promptText.trim();
    if (trimmed.isEmpty || _sending || _disposed) {
      return;
    }

    _error = null;
    _lastUserPrompt = trimmed;
    _activeLanguage = language;
    _activeTutorials = tutorials;

    final TonightAiContextBundle bundle = TonightAiContextBuilder.build(
      plan: plan,
      language: language,
      isBeginnerMode: isBeginnerMode,
      focusedTarget: focusedTarget,
      equipmentProfile: equipmentProfile,
      solarSafety: solarSafety,
      tutorials: tutorials,
    );
    _activeBundle = bundle;

    // Build prior conversation history (skip incomplete assistant turns and
    // their preceding user turns so cut-off replies are never sent back to
    // the API) before appending the new user turn.
    final List<ClaudeMessage> history = <ClaudeMessage>[];
    for (int i = 0; i < _turns.length; i++) {
      final AiGuideTurn t = _turns[i];
      if (t.text.trim().isEmpty || t.isIncomplete) {
        continue;
      }
      if (t.role == ClaudeRole.user &&
          i + 1 < _turns.length &&
          _turns[i + 1].role == ClaudeRole.assistant &&
          _turns[i + 1].isIncomplete) {
        continue;
      }
      history.add(ClaudeMessage(role: t.role, text: t.text));
    }
    history.add(ClaudeMessage.user(trimmed));

    final bool solarTopic = SolarPromptGuard.requiresSolarSafety(
      bundle.context,
      history,
    );
    _activeSolarTopic = solarTopic;

    final ClaudeRequest request = AiPromptBuilder.buildRequest(
      context: bundle.context,
      messages: history,
      model: model,
      maxTokens: 1200,
    );

    _turns.add(AiGuideTurn(role: ClaudeRole.user, text: trimmed));
    _turns.add(
      AiGuideTurn(
        role: ClaudeRole.assistant,
        text: '',
        isStreaming: true,
        isSolarTopic: solarTopic,
      ),
    );
    _sending = true;
    _notify();

    final StringBuffer buffer = StringBuffer();
    final Completer<void> done = Completer<void>();

    try {
      final Stream<ClaudeStreamEvent> stream = client.streamMessage(request);
      _subscription = stream.listen(
        (ClaudeStreamEvent event) {
          if (_disposed || !_sending) {
            return;
          }
          if (event is ClaudeTextDeltaEvent) {
            buffer.write(event.text);
            _updatePendingAssistant(buffer.toString(), isStreaming: true);
          } else if (event is ClaudeMessageDoneEvent) {
            final String finalText = event.fullText.isNotEmpty
                ? event.fullText
                : buffer.toString();
            _finalizeAssistant(finalText);
          }
        },
        onError: (Object err, StackTrace _) {
          if (_disposed) {
            if (!done.isCompleted) {
              done.complete();
            }
            return;
          }
          _handleStreamError(err, buffer.toString());
          if (!done.isCompleted) {
            done.complete();
          }
        },
        onDone: () {
          if (!_disposed && _sending) {
            _finalizeAssistant(buffer.toString());
          }
          if (!done.isCompleted) {
            done.complete();
          }
        },
        cancelOnError: true,
      );
      await done.future;
    } on Object catch (err) {
      if (!_disposed) {
        _handleStreamError(err, buffer.toString());
      }
    }
  }

  /// Stops an in-flight streaming response and finalizes any partial text.
  Future<void> stop() async {
    if (!_sending) {
      return;
    }
    final StreamSubscription<ClaudeStreamEvent>? sub = _subscription;
    _subscription = null;
    await sub?.cancel();
    if (_disposed) {
      return;
    }
    final String partial =
        _turns.isNotEmpty && _turns.last.role == ClaudeRole.assistant
        ? _turns.last.text
        : '';
    if (partial.trim().isEmpty) {
      if (_turns.isNotEmpty && _turns.last.role == ClaudeRole.assistant) {
        _turns.removeLast();
      }
      _sending = false;
      _notify();
    } else {
      _finalizeAssistant(partial, isIncomplete: true);
    }
  }

  /// Retries the most recent failed user prompt using the supplied context.
  Future<void> retryLast({
    required TonightPlan plan,
    required AiPromptLanguage language,
    bool isBeginnerMode = true,
    PlannedTarget? focusedTarget,
    EquipmentProfile? equipmentProfile,
    SolarSafetyAssessment? solarSafety,
    TutorialLibrary? tutorials,
  }) async {
    final String? prompt = _lastUserPrompt;
    if (prompt == null || _sending || _disposed) {
      return;
    }
    // Remove a trailing incomplete assistant reply and its preceding user turn
    // so retrying replaces the failed exchange instead of duplicating it.
    if (_turns.isNotEmpty &&
        _turns.last.role == ClaudeRole.assistant &&
        _turns.last.isIncomplete) {
      _turns.removeLast();
    }
    if (_turns.isNotEmpty && _turns.last.role == ClaudeRole.user) {
      _turns.removeLast();
    }
    await send(
      promptText: prompt,
      plan: plan,
      language: language,
      isBeginnerMode: isBeginnerMode,
      focusedTarget: focusedTarget,
      equipmentProfile: equipmentProfile,
      solarSafety: solarSafety,
      tutorials: tutorials,
    );
  }

  /// Clears the conversation and any error state.
  Future<void> clear() async {
    await stop();
    if (_disposed) {
      return;
    }
    _turns.clear();
    _error = null;
    _lastUserPrompt = null;
    _notify();
  }

  void _updatePendingAssistant(String text, {required bool isStreaming}) {
    if (_turns.isEmpty || _turns.last.role != ClaudeRole.assistant) {
      return;
    }
    _turns[_turns.length - 1] = _turns.last.copyWith(
      text: text,
      isStreaming: isStreaming,
    );
    _notify();
  }

  void _finalizeAssistant(String rawText, {bool isIncomplete = false}) {
    _subscription = null;
    _sending = false;
    if (_turns.isEmpty || _turns.last.role != ClaudeRole.assistant) {
      _notify();
      return;
    }
    final String guarded = SolarPromptGuard.ensureSafetyReminder(
      rawText,
      language: _activeLanguage,
      isSolarTopic: _activeSolarTopic,
    );
    final EngineFactsIndex facts =
        _activeBundle?.facts ?? const EngineFactsIndex();
    final AiVerificationReport report = AiResponseVerifier.verify(
      guarded,
      facts,
    );
    final List<String> citedIds =
        AiTutorialCitationParser.referencedTutorialIds(
          guarded,
          tutorialIndex: _activeTutorials?.index,
        );
    _turns[_turns.length - 1] = _turns.last.copyWith(
      text: guarded,
      isStreaming: false,
      isIncomplete: isIncomplete,
      isSolarTopic: _activeSolarTopic,
      verification: report,
      citedTutorialIds: citedIds,
    );
    _notify();
  }

  void _handleStreamError(Object err, String partialText) {
    _subscription = null;
    _sending = false;
    final AiGuideError guideError = err is ClaudeException
        ? AiGuideError(kind: err.kind, retryAfter: err.retryAfter)
        : const AiGuideError(kind: ClaudeErrorKind.serverError);
    _error = guideError;
    if (_turns.isNotEmpty && _turns.last.role == ClaudeRole.assistant) {
      if (partialText.trim().isEmpty) {
        _turns.removeLast();
      } else {
        _finalizeAssistant(partialText, isIncomplete: true);
        return;
      }
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    _subscription = null;
    super.dispose();
  }
}
