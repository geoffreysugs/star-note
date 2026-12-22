import 'dart:convert' show jsonDecode;

import '../ai/claude_client.dart';
import '../ai/claude_models.dart';
import '../ai/prompt_builder.dart';
import '../plan/tonight_plan.dart';
import 'nlp_models.dart';

/// Fallback natural-language query parser backed by the user's configured
/// [ClaudeClient].
///
/// Invoked only when [ObservingQueryRuleParser] cannot cleanly parse the input
/// and the user has configured an API key. Sends only the reference calendar
/// date and the user's query text (no saved site names or coordinates).
class AiObservingQueryParser {
  const AiObservingQueryParser();

  /// Parses [rawQuery] using [client] relative to [referenceDate].
  ///
  /// Returns `null` if the model response is malformed or yields no actionable
  /// fields. Throws [ClaudeException] on network/auth/rate-limit failures so
  /// the caller can report a typed status.
  Future<ParsedObservingQuery?> parse({
    required ClaudeClient client,
    required String rawQuery,
    required LocalDate referenceDate,
    required AiPromptLanguage language,
    ParsedObservingQuery? ruleBaseline,
  }) async {
    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final int weekday = DateTime.utc(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    ).weekday;
    const List<String> weekdayNames = <String>[
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    final AiPromptContext context = AiPromptContext(
      topic: SolarPromptGuard.isSolarRelated(trimmed)
          ? AiTopic.solar
          : AiTopic.general,
      language: language,
      sections: <AiPromptSection>[
        AiPromptSection(
          title: 'Reference calendar date',
          lines: <String>[
            'reference_date: ${referenceDate.iso}',
            'reference_weekday: ${weekdayNames[weekday - 1]}',
          ],
        ),
      ],
    );

    final String instruction =
        'Extract observing intent from the user query below using only '
        'reference_date from [ENGINE_DATA]. Do not invent ephemeris, '
        'coordinates, or astronomical events. Reply with a single JSON object '
        'only (no prose) with these keys:\n'
        '- "date": "YYYY-MM-DD" or null\n'
        '- "time_of_day": "night" | "daytime" | "unspecified"\n'
        '- "module": "night_sky" | "solar" | "spectrum" | null\n'
        '- "place_name": string or null\n'
        '- "category": "planet" | "galaxy" | "nebula" | "cluster" | "star" | "double_star" | "variable_star" | null\n'
        '- "target_hint": string or null\n\n'
        'User query: $trimmed';

    final ClaudeRequest request = AiPromptBuilder.buildRequest(
      context: context,
      messages: <ClaudeMessage>[ClaudeMessage.user(instruction)],
      model: ClaudeModels.fastModel,
      maxTokens: 256,
    );

    final ClaudeResponse response = await client.sendMessage(request);
    return parseResponseJson(
      response.text,
      rawQuery: trimmed,
      referenceDate: referenceDate,
      ruleBaseline: ruleBaseline,
    );
  }

  /// Parses and validates a JSON object returned by Claude into a
  /// [ParsedObservingQuery]. Exposed for deterministic unit testing.
  static ParsedObservingQuery? parseResponseJson(
    String rawText, {
    required String rawQuery,
    required LocalDate referenceDate,
    ParsedObservingQuery? ruleBaseline,
  }) {
    final Map<String, Object?>? map = _decodeJsonObject(rawText);
    if (map == null) {
      return null;
    }

    final LocalDate? aiDate = _parseDate(map['date'], referenceDate);
    final TimeOfDayIntent aiTod = _parseTimeOfDay(map['time_of_day']);
    final ObservingModuleIntent? aiModule = _parseModule(map['module']);
    final String? aiPlace = _parseCleanString(map['place_name'], maxLen: 60);
    final TargetCategory? aiCategory = _parseCategory(map['category']);
    final String? aiTarget = _parseCleanString(map['target_hint'], maxLen: 40);

    final LocalDate? date = aiDate ?? ruleBaseline?.date;
    final TimeOfDayIntent timeOfDay = aiTod != TimeOfDayIntent.unspecified
        ? aiTod
        : (ruleBaseline?.timeOfDay ?? TimeOfDayIntent.unspecified);
    final TargetCategory? category = aiCategory ?? ruleBaseline?.category;
    final String? placeName = aiPlace ?? ruleBaseline?.placeName;
    final String? targetHint = aiTarget ?? ruleBaseline?.targetHint;

    ObservingModuleIntent? module = aiModule ?? ruleBaseline?.module;
    if (module == null) {
      if (timeOfDay == TimeOfDayIntent.daytime) {
        module = ObservingModuleIntent.solar;
      } else if (category != null ||
          targetHint != null ||
          timeOfDay == TimeOfDayIntent.night) {
        module = ObservingModuleIntent.nightSky;
      }
    }

    final ParsedObservingQuery merged = ParsedObservingQuery(
      rawQuery: rawQuery,
      date: date,
      timeOfDay: timeOfDay,
      module: module,
      placeName: placeName,
      category: category,
      targetHint: targetHint,
      source: ParseSource.ai,
      confidence: ParseConfidence.high,
    );
    return merged.isEmpty ? null : merged;
  }

  static Map<String, Object?>? _decodeJsonObject(String raw) {
    String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final RegExp fence = RegExp(
      r'```(?:json)?\s*([\s\S]*?)```',
      caseSensitive: false,
    );
    final RegExpMatch? fenceMatch = fence.firstMatch(trimmed);
    if (fenceMatch != null) {
      trimmed = fenceMatch.group(1)!.trim();
    }
    final int start = trimmed.indexOf('{');
    final int end = trimmed.lastIndexOf('}');
    if (start < 0 || end <= start) {
      return null;
    }
    final String slice = trimmed.substring(start, end + 1);
    try {
      final Object? decoded = jsonDecode(slice);
      if (decoded is Map<String, dynamic>) {
        return Map<String, Object?>.from(decoded);
      }
    } on Object {
      return null;
    }
    return null;
  }

  static LocalDate? _parseDate(Object? value, LocalDate ref) {
    if (value is! String) {
      return null;
    }
    final RegExpMatch? m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$')
        .firstMatch(value.trim());
    if (m == null) {
      return null;
    }
    final int year = int.parse(m.group(1)!);
    final int month = int.parse(m.group(2)!);
    final int day = int.parse(m.group(3)!);
    if ((year - ref.year).abs() > 10 || month < 1 || month > 12 || day < 1) {
      return null;
    }
    final DateTime dt = DateTime.utc(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) {
      return null;
    }
    return LocalDate(year, month, day);
  }

  static TimeOfDayIntent _parseTimeOfDay(Object? value) {
    if (value is! String) {
      return TimeOfDayIntent.unspecified;
    }
    return switch (value.trim().toLowerCase()) {
      'night' => TimeOfDayIntent.night,
      'daytime' || 'day' => TimeOfDayIntent.daytime,
      _ => TimeOfDayIntent.unspecified,
    };
  }

  static ObservingModuleIntent? _parseModule(Object? value) {
    if (value is! String) {
      return null;
    }
    return switch (value.trim().toLowerCase()) {
      'night_sky' || 'nightsky' || 'tonight' => ObservingModuleIntent.nightSky,
      'solar' || 'sun' => ObservingModuleIntent.solar,
      'spectrum' || 'spectroscopy' => ObservingModuleIntent.spectrum,
      _ => null,
    };
  }

  static TargetCategory? _parseCategory(Object? value) {
    if (value is! String) {
      return null;
    }
    return switch (value.trim().toLowerCase()) {
      'planet' || 'planets' => TargetCategory.planet,
      'minor_body' ||
      'minorbody' ||
      'comet' ||
      'comets' ||
      'asteroid' ||
      'asteroids' => TargetCategory.minorBody,
      'galaxy' || 'galaxies' => TargetCategory.galaxy,
      'nebula' || 'nebulae' => TargetCategory.nebula,
      'cluster' || 'clusters' => TargetCategory.cluster,
      'star' || 'stars' => TargetCategory.star,
      'double_star' || 'double_stars' => TargetCategory.doubleStar,
      'variable_star' || 'variable_stars' => TargetCategory.variableStar,
      _ => null,
    };
  }

  static String? _parseCleanString(Object? value, {required int maxLen}) {
    if (value is! String) {
      return null;
    }
    final String cleaned = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty || cleaned.length > maxLen) {
      return null;
    }
    return cleaned;
  }
}
