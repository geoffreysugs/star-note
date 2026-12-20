import '../equipment/equipment_profile.dart';
import '../solar/solar_safety.dart';
import 'claude_models.dart';

/// High-level observing domain for a Star Note AI prompt.
enum AiTopic { nightSky, solar, spectrum, general }

/// Target response language for Star Note AI prompts.
enum AiPromptLanguage { zhTw, en }

/// A labelled group of pre-computed astronomical or environmental facts
/// produced by Star Note's deterministic calculation engine.
class AiPromptSection {
  const AiPromptSection({required this.title, required this.lines});

  final String title;
  final List<String> lines;
}

/// Engine-computed context passed into [AiPromptBuilder].
///
/// Every numerical position, time, magnitude, score, or weather figure in this
/// object must come from Star Note's deterministic calculation engine.
class AiPromptContext {
  const AiPromptContext({
    required this.topic,
    required this.language,
    this.isBeginnerMode = true,
    this.sections = const <AiPromptSection>[],
    this.solarSafety,
  });

  final AiTopic topic;
  final AiPromptLanguage language;
  final bool isBeginnerMode;

  /// Pre-computed data sections serialized into `[ENGINE_DATA]`.
  final List<AiPromptSection> sections;

  /// Optional solar safety gate evaluation from [SolarSafetyGate].
  ///
  /// When [topic] is [AiTopic.solar] (or the user asks about the Sun), this
  /// determines whether telescope solar viewing suggestions are allowed.
  final SolarSafetyAssessment? solarSafety;
}

/// Deterministic solar-topic detector and safety reminder guard.
///
/// Ensures that any solar-related AI prompt or reply obeys Star Note's solar
/// safety rules even if the user enters a solar question outside the Solar tab
/// or the language model omits a warning.
abstract final class SolarPromptGuard {
  static final RegExp _solarKeywordEn = RegExp(
    r'\b(sun|solar|sunspot|sunspots|photosphere|chromosphere|prominence|'
    r'prominences|corona|solar\s+eclipse|annular\s+eclipse|total\s+eclipse|'
    r'partial\s+eclipse|solar\s+flare|solar\s+filter|ca-k|calcium-k|'
    r'baader\s+film|herschel\s+wedge|transit\s+of\s+mercury|'
    r'transit\s+of\s+venus)\b',
    caseSensitive: false,
  );

  static final RegExp _solarKeywordZh = RegExp(
    r'(太陽|日食|日全食|日環食|日偏食|太陽黑子|黑子|日珥|色球|光球|日冕|'
    r'耀斑|太陽濾鏡|太陽膜|巴德膜|鈣K|水星凌日|金星凌日)',
    caseSensitive: false,
  );

  static final RegExp _alreadyHasReminderEn = RegExp(
    r'(solar\s+filter|never\s+look\s+at\s+the\s+sun|eye\s+damage)',
    caseSensitive: false,
  );

  static final RegExp _alreadyHasReminderZh = RegExp(
    r'(太陽濾鏡|不可直視太陽|安全濾鏡|失明|視力受損)',
  );

  /// Standard mandatory safety reminder appended when a solar response lacks one.
  static const String reminderZhTw =
      '安全提醒：任何時候都不可在未加裝合格物鏡端太陽濾鏡（白光太陽膜、專用太陽 Hα 或 Ca-K 濾鏡）'
      '的情況下，用肉眼、雙筒或望遠鏡直視太陽；切勿使用目鏡端太陽濾鏡或夜間深空 Hα 濾鏡，並務必蓋上尋星鏡。';

  /// Standard English mandatory safety reminder appended when a solar response
  /// lacks one.
  static const String reminderEn =
      'Safety reminder: Never look at or point binoculars or a telescope at the '
      'Sun without a certified objective-side solar filter (white-light solar '
      'film, dedicated solar H-alpha, or Ca-K). Never use eyepiece-mounted '
      'solar filters or nighttime deep-sky H-alpha filters, and always cap or '
      'remove the finder scope.';

  /// Returns `true` if [text] mentions solar observing, eclipses, or solar
  /// features in Traditional Chinese or English.
  static bool isSolarRelated(String text) {
    if (text.trim().isEmpty) {
      return false;
    }
    return _solarKeywordZh.hasMatch(text) || _solarKeywordEn.hasMatch(text);
  }

  /// Returns `true` if either [context.topic] is [AiTopic.solar] or any user
  /// message mentions solar topics.
  static bool requiresSolarSafety(
    AiPromptContext context,
    Iterable<ClaudeMessage> messages,
  ) {
    if (context.topic == AiTopic.solar) {
      return true;
    }
    for (final ClaudeMessage message in messages) {
      if (isSolarRelated(message.text)) {
        return true;
      }
    }
    return false;
  }

  /// Ensures [responseText] includes a solar safety reminder when
  /// [isSolarTopic] is `true`.
  static String ensureSafetyReminder(
    String responseText, {
    required AiPromptLanguage language,
    required bool isSolarTopic,
  }) {
    if (!isSolarTopic) {
      return responseText;
    }
    final String trimmed = responseText.trim();
    final bool hasReminder = language == AiPromptLanguage.zhTw
        ? _alreadyHasReminderZh.hasMatch(trimmed)
        : _alreadyHasReminderEn.hasMatch(trimmed);
    if (hasReminder) {
      return trimmed;
    }
    final String reminder = language == AiPromptLanguage.zhTw
        ? reminderZhTw
        : reminderEn;
    if (trimmed.isEmpty) {
      return reminder;
    }
    return '$trimmed\n\n$reminder';
  }
}

/// Builds grounded [ClaudeRequest] payloads from engine-computed data.
///
/// Design invariants:
/// - Only engine-computed figures are placed inside `[ENGINE_DATA]`.
/// - The system prompt strictly forbids fabricating coordinates, rise/set/
///   transit times, altitudes, azimuths, magnitudes, or event times.
/// - Solar topics automatically include mandatory solar filter safety rules
///   and respect [SolarSafetyAssessment] from `SolarSafetyGate`.
abstract final class AiPromptBuilder {
  /// Builds the system prompt containing grounding rules, tone rules,
  /// optional solar safety rules, and the serialized `[ENGINE_DATA]` block.
  static String buildSystemPrompt({
    required AiPromptContext context,
    Iterable<ClaudeMessage> messages = const <ClaudeMessage>[],
  }) {
    final bool solarRequired = SolarPromptGuard.requiresSolarSafety(
      context,
      messages,
    );
    final StringBuffer buf = StringBuffer();

    buf.writeln(
      'You are Star Note\'s observing assistant, writing like an experienced '
      'observatory companion.',
    );
    buf.writeln();
    buf.writeln('STRICT DATA GROUNDING RULES:');
    buf.writeln(
      '- Every astronomical position, coordinate (RA/Dec/Alt/Az), rise/transit/'
      'set time, twilight time, eclipse/transit time, magnitude, angular size, '
      'sky brightness, weather figure, and observability score MUST come '
      'exclusively from the [ENGINE_DATA] block below.',
    );
    buf.writeln(
      '- NEVER calculate, estimate, recall from memory, or invent any '
      'sky position, observing time, coordinate, or ephemeris number that is '
      'not explicitly present in [ENGINE_DATA].',
    );
    buf.writeln(
      '- If the user asks for a time, altitude, position, or measurement that '
      'is absent from [ENGINE_DATA], state plainly that it is not included in '
      'the current engine data.',
    );
    buf.writeln();
    buf.writeln('STYLE AND LANGUAGE:');
    if (context.language == AiPromptLanguage.zhTw) {
      buf.writeln('- Respond in natural Traditional Chinese (繁體中文).');
    } else {
      buf.writeln('- Respond in clear, natural English.');
    }
    if (context.isBeginnerMode) {
      buf.writeln(
        '- Audience: beginner observer. Explain terms plainly without '
        'condescension.',
      );
    } else {
      buf.writeln(
        '- Audience: experienced observer. Be concise and technical.',
      );
    }
    buf.writeln(
      '- Tone: calm, concrete observing notebook prose. Do not use emojis or '
      'exclamation marks.',
    );

    if (solarRequired) {
      buf.writeln();
      buf.writeln('MANDATORY SOLAR OBSERVING SAFETY RULES:');
      buf.writeln(
        '- Always include a clear solar safety reminder in your reply.',
      );
      buf.writeln(
        '- Never advise looking at or pointing binoculars or a telescope at '
        'the Sun without a certified objective-side solar filter (white-light '
        'solar film, dedicated solar H-alpha, or Ca-K).',
      );
      buf.writeln(
        '- Explicitly warn against eyepiece-mounted solar filters (heat '
        'shatter risk) and against confusing nighttime deep-sky H-alpha '
        'filters with dedicated solar H-alpha filters.',
      );
      buf.writeln(
        '- Remind the observer to cap or remove the finder scope and inspect '
        'filters for pinholes or tears before every session.',
      );

      final SolarSafetyAssessment? safety = context.solarSafety;
      if (safety == null || !safety.allowsTelescopeRecommendations) {
        buf.writeln(
          '- GATE STATUS: BLOCKED. Do NOT provide telescope or binocular solar '
          'viewing instructions or target recommendations. Direct the user to '
          'read the Solar Safety Guide and configure a certified solar filter '
          'in Equipment first.',
        );
        if (safety?.hasUnsafeNightHAlphaOnly ?? false) {
          buf.writeln(
            '- CRITICAL WARNING: The user\'s current equipment lists a '
            'nighttime deep-sky H-alpha filter, which is NOT safe for the Sun.',
          );
        }
      } else {
        final String filterNames = safety.certifiedSolarFilters
            .map(_solarFilterLabel)
            .join(', ');
        buf.writeln(
          '- GATE STATUS: ALLOWED with certified solar filters: $filterNames.',
        );
        if (safety.certifiedSolarFilters.contains(ObservingFilter.solarCaK)) {
          buf.writeln(
            '- Note that Calcium-K (393.4 nm) is for camera imaging only, not '
            'visual observing.',
          );
        }
      }
    }

    buf.writeln();
    buf.writeln('[ENGINE_DATA]');
    if (context.sections.isEmpty) {
      buf.writeln('(No engine-computed data attached to this request.)');
    } else {
      for (final AiPromptSection section in context.sections) {
        buf.writeln('## ${section.title}');
        for (final String line in section.lines) {
          final String trimmed = line.trim();
          if (trimmed.isNotEmpty) {
            buf.writeln('- $trimmed');
          }
        }
      }
    }
    buf.write('[/ENGINE_DATA]');

    return buf.toString();
  }

  /// Assembles a grounded [ClaudeRequest] from [context] and conversation
  /// [messages].
  static ClaudeRequest buildRequest({
    required AiPromptContext context,
    required List<ClaudeMessage> messages,
    String model = ClaudeModels.defaultModel,
    int maxTokens = 1024,
    double? temperature,
  }) {
    final String system = buildSystemPrompt(
      context: context,
      messages: messages,
    );
    return ClaudeRequest(
      model: model,
      system: system,
      messages: messages,
      maxTokens: maxTokens,
      temperature: temperature,
    );
  }

  static String _solarFilterLabel(ObservingFilter filter) => switch (filter) {
    ObservingFilter.solarWhiteLight => 'White-light solar filter',
    ObservingFilter.solarHAlpha => 'Dedicated solar H-alpha filter',
    ObservingFilter.solarCaK => 'Calcium-K (Ca-K) solar imaging filter',
    _ => filter.name,
  };
}
