import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/content/tutorial_library.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_safety.dart';

TonightPlan _buildSamplePlan() {
  final ObservingSite site = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142678,
    longitudeDeg: 121.275432,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );
  final List<CatalogCandidate> candidates = <CatalogCandidate>[
    CatalogCandidate.fromBody(Body.jupiter),
    const CatalogCandidate(
      id: 'NGC1976',
      designation: 'M42',
      secondaryDesignation: 'NGC 1976',
      englishName: 'Orion Nebula',
      chineseName: '獵戶座大星雲',
      category: TargetCategory.nebula,
      dsoType: 'HII',
      constellation: 'Ori',
      raHours: 5.588,
      decDeg: -5.391,
      photometry: TargetPhotometry(
        magnitude: 4.0,
        majorArcmin: 85,
        minorArcmin: 60,
      ),
      messierNumber: 42,
    ),
  ];

  return TonightPlanner.build(
    site: site,
    eveningDate: const LocalDate(2026, 12, 14),
    darkSky: SkyBrightness.fromBortle(3),
    instrument: Instrument.telescope(apertureMm: 200),
    candidates: candidates,
  );
}

Future<String> _readAssetFile(String path) => File(path).readAsString();

void main() {
  group('TonightAiContextBuilder', () {
    test(
      'grounds site, night, moon, equipment, targets, and offline tutorials',
      () async {
        final TonightPlan plan = _buildSamplePlan();
        final TutorialLibrary tutorials = await TutorialLibrary.load(
          _readAssetFile,
        );
        final EquipmentProfile dob = EquipmentProfile(
          id: 'dob200',
          name: '8" Dobsonian',
          opticsKind: OpticsKind.telescope,
          apertureMm: 200,
          focalLengthMm: 1200,
          filters: const <ObservingFilter>{ObservingFilter.uhc},
        );

        final TonightAiContextBundle bundle = TonightAiContextBuilder.build(
          plan: plan,
          language: AiPromptLanguage.zhTw,
          equipmentProfile: dob,
          tutorials: tutorials,
        );

        final String systemPrompt = AiPromptBuilder.buildSystemPrompt(
          context: bundle.context,
        );

        // Privacy: coordinates rounded to 0.01° and site name omitted.
        expect(
          systemPrompt,
          contains('Site: (24.14, 121.28, elevation 3275 m, TZ Asia/Taipei)'),
        );
        expect(systemPrompt, isNot(contains('24.142678')));
        expect(systemPrompt, isNot(contains('Hehuanshan')));
        expect(systemPrompt, contains('2026-12-14'));
        expect(systemPrompt, contains('Bortle 3'));
        expect(systemPrompt, contains('8" Dobsonian'));
        expect(systemPrompt, contains('M42'));
        expect(systemPrompt, contains('[Title](tutorial:<id>)'));
        expect(systemPrompt, contains('m42-tonight:'));

        // Facts index populated from the exact same plan.
        expect(bundle.facts.times, isNotEmpty);
        expect(bundle.facts.altitudesDeg, isNotEmpty);
        expect(bundle.facts.magnitudes, isNotEmpty);
        expect(bundle.facts.scores, contains(plan.suitabilityScore.toDouble()));
        expect(bundle.facts.bortle, 3);
      },
    );

    test('includes focused target hourly progression when provided', () {
      final TonightPlan plan = _buildSamplePlan();
      final PlannedTarget m42 = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.designation == 'M42',
      );

      final TonightAiContextBundle bundle = TonightAiContextBuilder.build(
        plan: plan,
        language: AiPromptLanguage.en,
        isBeginnerMode: false,
        focusedTarget: m42,
      );

      final String systemPrompt = AiPromptBuilder.buildSystemPrompt(
        context: bundle.context,
      );

      expect(systemPrompt, contains('## Focused Target'));
      expect(systemPrompt, contains('M42 Orion Nebula'));
      expect(systemPrompt, contains('Altitude progression:'));
      expect(systemPrompt, contains('Audience: experienced observer'));
    });

    test('propagates solar safety gate state when user asks about the Sun', () {
      final TonightPlan plan = _buildSamplePlan();
      final EquipmentProfile nightHAlpha = EquipmentProfile(
        id: 'ha',
        name: '80mm ED + Night H-alpha',
        opticsKind: OpticsKind.telescope,
        apertureMm: 80,
        focalLengthMm: 480,
        filters: const <ObservingFilter>{ObservingFilter.hAlpha},
      );
      final SolarSafetyAssessment blocked = SolarSafetyGate.evaluate(
        safetyAcknowledged: true,
        profile: nightHAlpha,
      );

      final TonightAiContextBundle bundle = TonightAiContextBuilder.build(
        plan: plan,
        language: AiPromptLanguage.zhTw,
        equipmentProfile: nightHAlpha,
        solarSafety: blocked,
      );

      final ClaudeRequest req = AiPromptBuilder.buildRequest(
        context: bundle.context,
        messages: const <ClaudeMessage>[
          ClaudeMessage.user('明天白天可以用這支望遠鏡看太陽黑子嗎？'),
        ],
      );

      expect(req.system, contains('GATE STATUS: BLOCKED'));
      expect(req.system, contains('CRITICAL WARNING'));
    });

    test('never leaks user-defined site name into system prompt', () {
      final ObservingSite privateSite = ObservingSite(
        id: 'home',
        name: 'Home 12 Secret Rd',
        latitudeDeg: 25.033964,
        longitudeDeg: 121.564468,
        elevationM: 25,
        timeZoneId: 'Asia/Taipei',
      );
      final TonightPlan plan = TonightPlanner.build(
        site: privateSite,
        eveningDate: const LocalDate(2026, 12, 14),
        darkSky: SkyBrightness.fromBortle(7),
        instrument: Instrument.telescope(apertureMm: 100),
        candidates: <CatalogCandidate>[CatalogCandidate.fromBody(Body.jupiter)],
      );

      final TonightAiContextBundle bundle = TonightAiContextBuilder.build(
        plan: plan,
        language: AiPromptLanguage.zhTw,
      );
      final String systemPrompt = AiPromptBuilder.buildSystemPrompt(
        context: bundle.context,
      );

      expect(systemPrompt, isNot(contains('Home 12 Secret Rd')));
      expect(systemPrompt, contains('25.03, 121.56'));
    });
  });
}
