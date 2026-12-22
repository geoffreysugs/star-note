import 'dart:convert' show jsonDecode;

import '../geo/time_zone_rules.dart';
import '../plan/recommendations.dart';
import '../plan/tonight_plan.dart';
import 'ai_response_verifier.dart';
import 'claude_client.dart';
import 'claude_models.dart';
import 'prompt_builder.dart';
import 'tonight_ai_context.dart';

/// Generates concise, grounded AI rationales for rule-based
/// [TargetRecommendation] items using the user's configured [ClaudeClient].
///
/// The site name is intentionally omitted and coordinates are rounded to
/// 0.01° to protect location privacy. All astronomical figures come strictly
/// from `[ENGINE_DATA]`.
class RecommendationAiService {
  const RecommendationAiService();

  /// Requests one short calm rationale sentence per recommended target.
  ///
  /// Returns a map from `target.candidate.id` to the generated sentence.
  /// Entries with unknown IDs or empty text are discarded; malformed JSON
  /// returns an empty map so the caller can keep showing rule-based reasons.
  Future<Map<String, String>> generateRationales({
    required ClaudeClient client,
    required TonightPlan plan,
    required List<TargetRecommendation> recommendations,
    required AiPromptLanguage language,
    bool isBeginnerMode = true,
  }) async {
    if (recommendations.isEmpty) {
      return const <String, String>{};
    }

    final Set<String> allowedIds = <String>{
      for (final TargetRecommendation r in recommendations)
        r.target.candidate.id,
    };

    final AiPromptContext context = buildContext(
      plan: plan,
      recommendations: recommendations,
      language: language,
      isBeginnerMode: isBeginnerMode,
    );

    final String instruction = language == AiPromptLanguage.zhTw
        ? '請只根據 [ENGINE_DATA] 裡的天文數據與規則理由，為每個推薦目標寫一句'
              '平實具體的觀測推薦理由（繁體中文，語氣像有經驗的觀測同好筆記，'
              '不要用驚嘆號或 emoji，不要自行編造數據）。'
              '請只回覆一個 JSON 物件，鍵是目標 id，值是對應的一句理由。'
        : 'Based strictly on the astronomical figures and rule reasons inside '
              '[ENGINE_DATA], write one short, calm, practical observing '
              'rationale per target (no exclamation marks, no emojis, no '
              'invented numbers). Reply with a single JSON object only, '
              'mapping each target id to its one-sentence rationale.';

    final List<ClaudeMessage> messages = <ClaudeMessage>[
      ClaudeMessage.user(instruction),
    ];

    final ClaudeRequest request = AiPromptBuilder.buildRequest(
      context: context,
      messages: messages,
      model: ClaudeModels.fastModel,
      maxTokens: 768,
    );

    final ClaudeResponse response = await client.sendMessage(request);

    final Map<String, String> parsed = parseRationalesJson(
      response.text,
      allowedIds: allowedIds,
    );
    if (parsed.isEmpty) {
      return parsed;
    }

    final EngineFactsIndex facts = buildFacts(
      plan: plan,
      recommendations: recommendations,
    );
    final Map<String, String> verified = <String, String>{};
    for (final MapEntry<String, String> entry in parsed.entries) {
      final AiVerificationReport report = AiResponseVerifier.verify(
        entry.value,
        facts,
      );
      if (!report.hasDiscrepancies) {
        verified[entry.key] = entry.value;
      }
    }
    return Map<String, String>.unmodifiable(verified);
  }

  /// Builds the deterministic [EngineFactsIndex] corresponding to [plan] and
  /// [recommendations], used to cross-check numeric claims in AI rationales.
  static EngineFactsIndex buildFacts({
    required TonightPlan plan,
    required List<TargetRecommendation> recommendations,
  }) {
    final String tz = TimeZoneRules.isKnown(plan.site.timeZoneId)
        ? plan.site.timeZoneId
        : 'Etc/UTC';

    final List<EngineClockFact> times = <EngineClockFact>[];
    final Set<int> seenMinutes = <int>{};
    final List<double> altitudes = <double>[];
    final List<double> magnitudes = <double>[];
    final List<double> scores = <double>[plan.suitabilityScore.toDouble()];
    final List<double> percentages = <double>[
      (plan.moon.illuminatedFraction * 100).roundToDouble(),
    ];

    if (plan.darkSky.mpsas.isFinite) {
      magnitudes.add(plan.darkSky.mpsas);
    }

    for (final TargetRecommendation rec in recommendations) {
      final PlannedTarget t = rec.target;
      if (t.peakAltitudeDeg.isFinite) {
        altitudes.add(t.peakAltitudeDeg);
      }
      if (t.magnitude.isFinite) {
        magnitudes.add(t.magnitude);
      }
      if (t.bestScore.isFinite) {
        scores.add(t.bestScore);
      }
      final DateTime utc = t.bestTime.toUtc();
      final DateTime local = utc.add(TimeZoneRules.offsetAt(tz, utc));
      final int minutes = local.hour * 60 + local.minute;
      if (seenMinutes.add(minutes)) {
        times.add(
          EngineClockFact(
            minutesOfDay: minutes,
            label:
                '${local.hour.toString().padLeft(2, '0')}:'
                '${local.minute.toString().padLeft(2, '0')}',
          ),
        );
      }
    }

    return EngineFactsIndex(
      times: List<EngineClockFact>.unmodifiable(times),
      altitudesDeg: List<double>.unmodifiable(altitudes),
      magnitudes: List<double>.unmodifiable(magnitudes),
      scores: List<double>.unmodifiable(scores),
      percentages: List<double>.unmodifiable(percentages),
      bortle: plan.darkSky.bortle,
    );
  }

  /// Builds the privacy-safe `[ENGINE_DATA]` prompt context for
  /// [recommendations].
  static AiPromptContext buildContext({
    required TonightPlan plan,
    required List<TargetRecommendation> recommendations,
    required AiPromptLanguage language,
    bool isBeginnerMode = true,
  }) {
    final double latRounded = (plan.site.latitudeDeg * 100).round() / 100.0;
    final double lonRounded = (plan.site.longitudeDeg * 100).round() / 100.0;
    final int moonPct = (plan.moon.illuminatedFraction * 100).round();

    final List<String> overviewLines = <String>[
      'Date: ${plan.eveningDate.iso}',
      'Location (rounded): ${latRounded.toStringAsFixed(2)}°, ${lonRounded.toStringAsFixed(2)}° (TZ ${plan.site.timeZoneId})',
      'Night suitability: ${plan.suitability.name} (${plan.suitabilityScore}/100)',
      'Dark sky SQM: ${plan.darkSky.mpsas.toStringAsFixed(2)} mag/arcsec² (Bortle ${plan.darkSky.bortle})',
      'Moon illumination: $moonPct% (up during dark: ${plan.moon.isUpDuringDark ? 'yes' : 'no'})',
      'Instrument: ${plan.instrument.apertureMm.round()} mm',
    ];

    final List<String> targetLines = <String>[];
    for (final TargetRecommendation rec in recommendations) {
      final PlannedTarget t = rec.target;
      final CatalogCandidate c = t.candidate;
      final String name = language == AiPromptLanguage.zhTw
          ? (c.chineseName ?? c.englishName ?? c.designation)
          : (c.englishName ?? c.chineseName ?? c.designation);
      final String localBest = _formatLocalClock(
        t.bestTime,
        plan.site.timeZoneId,
      );
      final String reasonNames = rec.reasons
          .map((RecommendationReasonKind r) => r.name)
          .join(', ');
      targetLines.add(
        '- id=${c.id} | ${c.designation} ($name) | category=${c.category.name} '
        '| mag=${t.magnitude.toStringAsFixed(1)}'
        '${t.magnitudeEstimated ? ' (estimated)' : ''} '
        '| score=${t.bestScore.round()}/100 '
        '| peakAlt=${t.peakAltitudeDeg.round()}° '
        '| bestTime=$localBest '
        '| observed=${rec.observationCount} '
        '| reasons=[$reasonNames]',
      );
    }

    return AiPromptContext(
      topic: AiTopic.nightSky,
      language: language,
      isBeginnerMode: isBeginnerMode,
      sections: <AiPromptSection>[
        AiPromptSection(title: 'NIGHT_OVERVIEW', lines: overviewLines),
        AiPromptSection(title: 'RECOMMENDED_TARGETS', lines: targetLines),
      ],
    );
  }

  /// Parses a JSON object (optionally wrapped in markdown code fences) into
  /// a filtered `targetId -> rationale` map.
  static Map<String, String> parseRationalesJson(
    String rawText, {
    required Set<String> allowedIds,
  }) {
    final String cleaned = _stripCodeFence(rawText.trim());
    if (cleaned.isEmpty) {
      return const <String, String>{};
    }

    Object? decoded;
    try {
      decoded = jsonDecode(cleaned);
    } on FormatException {
      // Try extracting the outermost JSON object if prose surrounded it.
      final int start = cleaned.indexOf('{');
      final int end = cleaned.lastIndexOf('}');
      if (start < 0 || end <= start) {
        return const <String, String>{};
      }
      try {
        decoded = jsonDecode(cleaned.substring(start, end + 1));
      } on FormatException {
        return const <String, String>{};
      }
    }

    if (decoded is! Map<Object?, Object?>) {
      return const <String, String>{};
    }

    final Map<String, String> out = <String, String>{};
    for (final MapEntry<Object?, Object?> entry in decoded.entries) {
      final Object? k = entry.key;
      final Object? v = entry.value;
      if (k is! String || v is! String) {
        continue;
      }
      if (!allowedIds.contains(k)) {
        continue;
      }
      final String text = v.trim();
      if (text.isNotEmpty) {
        out[k] = text;
      }
    }
    return Map<String, String>.unmodifiable(out);
  }

  static String _stripCodeFence(String text) {
    if (!text.startsWith('```')) {
      return text;
    }
    final int firstNewline = text.indexOf('\n');
    if (firstNewline < 0) {
      return text;
    }
    final String withoutOpen = text.substring(firstNewline + 1);
    final int closeIndex = withoutOpen.lastIndexOf('```');
    if (closeIndex < 0) {
      return withoutOpen.trim();
    }
    return withoutOpen.substring(0, closeIndex).trim();
  }

  static String _formatLocalClock(DateTime utc, String timeZoneId) {
    final Duration offset = TimeZoneRules.offsetAt(timeZoneId, utc.toUtc());
    final DateTime local = utc.toUtc().add(offset);
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
