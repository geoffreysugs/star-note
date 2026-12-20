import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/solar/solar_safety.dart';

void main() {
  group('AiPromptBuilder grounding rules', () {
    test('embeds engine data and forbids fabricating positions or times', () {
      const AiPromptContext context = AiPromptContext(
        topic: AiTopic.nightSky,
        language: AiPromptLanguage.zhTw,
        sections: <AiPromptSection>[
          AiPromptSection(
            title: 'Tonight',
            lines: <String>[
              'Date: 2026-12-21',
              'Astronomical dark: 18:45–05:10',
              'M42 transit: 22:40 at 59° altitude',
            ],
          ),
        ],
      );

      final ClaudeRequest request = AiPromptBuilder.buildRequest(
        context: context,
        messages: const <ClaudeMessage>[ClaudeMessage.user('今晚先看哪一個？')],
      );

      expect(request.system, isNotNull);
      expect(request.system, contains('[ENGINE_DATA]'));
      expect(request.system, contains('M42 transit: 22:40 at 59° altitude'));
      expect(request.system, contains('NEVER calculate, estimate'));
      expect(request.system, contains('Traditional Chinese'));
      expect(
        request.system,
        isNot(contains('MANDATORY SOLAR OBSERVING SAFETY RULES')),
      );
    });

    test('switches language and experience level instructions cleanly', () {
      const AiPromptContext context = AiPromptContext(
        topic: AiTopic.spectrum,
        language: AiPromptLanguage.en,
        isBeginnerMode: false,
      );
      final String system = AiPromptBuilder.buildSystemPrompt(context: context);
      expect(system, contains('clear, natural English'));
      expect(system, contains('experienced observer'));
      expect(system, contains('(No engine-computed data attached'));
    });
  });

  group('Solar safety prompt guardrails', () {
    test('solar topic automatically attaches safety rules and gate status', () {
      final SolarSafetyAssessment blocked = SolarSafetyAssessment(
        safetyAcknowledged: false,
        certifiedSolarFilters: const <ObservingFilter>{},
        hasUnsafeNightHAlphaOnly: true,
        blockReason: SolarGateBlockReason.safetyNotAcknowledged,
        recommendedTargets: const <SolarObservationTarget>[],
      );

      final String system = AiPromptBuilder.buildSystemPrompt(
        context: AiPromptContext(
          topic: AiTopic.solar,
          language: AiPromptLanguage.zhTw,
          solarSafety: blocked,
        ),
      );

      expect(system, contains('MANDATORY SOLAR OBSERVING SAFETY RULES'));
      expect(system, contains('GATE STATUS: BLOCKED'));
      expect(system, contains('nighttime deep-sky H-alpha'));
      expect(system, contains('eyepiece-mounted solar filters'));
    });

    test('solar topic with certified Ca-K filter notes imaging-only limit', () {
      final SolarSafetyAssessment allowed = SolarSafetyAssessment(
        safetyAcknowledged: true,
        certifiedSolarFilters: const <ObservingFilter>{
          ObservingFilter.solarCaK,
        },
        hasUnsafeNightHAlphaOnly: false,
        blockReason: null,
        recommendedTargets: const <SolarObservationTarget>[
          SolarObservationTarget(
            feature: SolarFeatureKind.chromosphericNetwork,
            requiredFilter: ObservingFilter.solarCaK,
            imagingOnly: true,
          ),
        ],
      );

      final String system = AiPromptBuilder.buildSystemPrompt(
        context: AiPromptContext(
          topic: AiTopic.solar,
          language: AiPromptLanguage.en,
          solarSafety: allowed,
        ),
      );

      expect(system, contains('GATE STATUS: ALLOWED'));
      expect(
        system,
        contains('Calcium-K (393.4 nm) is for camera imaging only'),
      );
    });

    test(
      'solar keywords in user question trigger safety rules on general topic',
      () {
        const AiPromptContext generalZh = AiPromptContext(
          topic: AiTopic.general,
          language: AiPromptLanguage.zhTw,
        );
        final String zhSystem = AiPromptBuilder.buildSystemPrompt(
          context: generalZh,
          messages: const <ClaudeMessage>[ClaudeMessage.user('明天早上有太陽黑子可以看嗎？')],
        );
        expect(zhSystem, contains('MANDATORY SOLAR OBSERVING SAFETY RULES'));

        const AiPromptContext generalEn = AiPromptContext(
          topic: AiTopic.general,
          language: AiPromptLanguage.en,
        );
        final String enSystem = AiPromptBuilder.buildSystemPrompt(
          context: generalEn,
          messages: const <ClaudeMessage>[
            ClaudeMessage.user('How should I view the partial solar eclipse?'),
          ],
        );
        expect(enSystem, contains('MANDATORY SOLAR OBSERVING SAFETY RULES'));
      },
    );

    test('isSolarRelated detects H-alpha, Hα, eclipse, and zh solar terms', () {
      expect(
        SolarPromptGuard.isSolarRelated('Can I use my H-alpha filter today?'),
        isTrue,
      );
      expect(
        SolarPromptGuard.isSolarRelated('Can I use my Hα filter today?'),
        isTrue,
      );
      expect(
        SolarPromptGuard.isSolarRelated('What time is the eclipse?'),
        isTrue,
      );
      expect(SolarPromptGuard.isSolarRelated('今天日面活動多嗎'), isTrue);
      expect(SolarPromptGuard.isSolarRelated('白光濾鏡可以拿來目視嗎'), isTrue);
      expect(SolarPromptGuard.isSolarRelated('日食眼鏡要去哪裡買'), isTrue);
      expect(SolarPromptGuard.isSolarRelated('今晚適合拍 M42 嗎？'), isFalse);
    });

    test(
      'ensureSafetyReminder always appends fixed reminder and is idempotent',
      () {
        final String appendedZh = SolarPromptGuard.ensureSafetyReminder(
          '今天太陽在 12:00 達到最高仰角。',
          language: AiPromptLanguage.zhTw,
          isSolarTopic: true,
        );
        expect(appendedZh, contains('安全提醒'));
        expect(appendedZh, contains('ISO 12312-2'));
        expect(appendedZh, contains('日食眼鏡'));
        expect(appendedZh, contains('物鏡前端'));

        // Even when the model mentions solar filters, the fixed reminder is
        // still appended deterministically.
        final String alreadyMentionedZh = SolarPromptGuard.ensureSafetyReminder(
          '觀測太陽請務必加裝合格太陽濾鏡。',
          language: AiPromptLanguage.zhTw,
          isSolarTopic: true,
        );
        expect(alreadyMentionedZh, endsWith(SolarPromptGuard.reminderZhTw));

        // Dangerous negation mentioning "太陽濾鏡" cannot bypass the reminder.
        final String dangerousZh = SolarPromptGuard.ensureSafetyReminder(
          '這次觀測不需要太陽濾鏡。',
          language: AiPromptLanguage.zhTw,
          isSolarTopic: true,
        );
        expect(dangerousZh, endsWith(SolarPromptGuard.reminderZhTw));

        // Calling twice on the same text does not duplicate the reminder.
        final String calledTwiceZh = SolarPromptGuard.ensureSafetyReminder(
          dangerousZh,
          language: AiPromptLanguage.zhTw,
          isSolarTopic: true,
        );
        expect(calledTwiceZh, equals(dangerousZh));

        final String appendedEn = SolarPromptGuard.ensureSafetyReminder(
          'Remove the solar filter first to check focus.',
          language: AiPromptLanguage.en,
          isSolarTopic: true,
        );
        expect(appendedEn, contains('Safety reminder:'));
        expect(appendedEn, contains('ISO 12312-2'));
        expect(appendedEn, endsWith(SolarPromptGuard.reminderEn));

        final String calledTwiceEn = SolarPromptGuard.ensureSafetyReminder(
          appendedEn,
          language: AiPromptLanguage.en,
          isSolarTopic: true,
        );
        expect(calledTwiceEn, equals(appendedEn));

        final String nonSolar = SolarPromptGuard.ensureSafetyReminder(
          'M42 transits at 22:40.',
          language: AiPromptLanguage.en,
          isSolarTopic: false,
        );
        expect(nonSolar, 'M42 transits at 22:40.');
      },
    );
  });
}
