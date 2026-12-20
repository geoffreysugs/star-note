// Captures real-font P4 v1.2 UI screenshots at 1440×900 (Windows desktop) and
// 360×800 (phone width) for the T4.11 DESIGN.md aesthetic audit:
//
//   flutter drive --driver=test_driver/p4_screenshots.dart \
//     --target=integration_test/p4_screenshots_test.dart -d windows

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/sensors/sensors.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/ai/ai_controller.dart';
import 'package:star_note/features/ai/ai_guide_page.dart';
import 'package:star_note/features/ai/ai_settings_page.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/location/horizon_editor_page.dart';
import 'package:star_note/features/location/horizon_scanner_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/pointer/sky_pointer_page.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/recommendations_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/ui/theme/palette.dart';

class _SampleDataSource implements TonightDataSource {
  const _SampleDataSource(this.candidates);

  final List<CatalogCandidate> candidates;

  @override
  Future<List<CatalogCandidate>> loadCandidates() async => candidates;

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

class _FakeSseTransport implements ClaudeHttpTransport {
  const _FakeSseTransport(this.replyText);

  final String replyText;

  @override
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) => throw UnimplementedError();

  @override
  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  }) async {
    final String sse =
        'event: message_start\n'
        'data: ${jsonEncode(<String, Object?>{
          'type': 'message_start',
          'message': <String, Object?>{'id': 'msg_p4_audit', 'model': ClaudeModels.defaultModel},
        })}\n\n'
        'event: content_block_delta\n'
        'data: ${jsonEncode(<String, Object?>{
          'type': 'content_block_delta',
          'delta': <String, Object?>{'type': 'text_delta', 'text': replyText},
        })}\n\n'
        'event: message_stop\n'
        'data: {"type":"message_stop"}\n\n';
    return ClaudeHttpStreamResponse(
      statusCode: 200,
      headers: const <String, String>{'content-type': 'text/event-stream'},
      byteStream: Stream<List<int>>.value(utf8.encode(sse)),
      onClose: () async {},
    );
  }
}

List<CatalogCandidate> _sampleCandidates() => <CatalogCandidate>[
  CatalogCandidate.fromBody(Body.jupiter),
  CatalogCandidate.fromBody(Body.saturn),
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
  const CatalogCandidate(
    id: 'NGC0224',
    designation: 'M31',
    secondaryDesignation: 'NGC 224',
    englishName: 'Andromeda Galaxy',
    chineseName: '仙女座大星系',
    category: TargetCategory.galaxy,
    dsoType: 'G',
    constellation: 'And',
    raHours: 0.712,
    decDeg: 41.269,
    photometry: TargetPhotometry(
      magnitude: 3.4,
      majorArcmin: 178,
      minorArcmin: 63,
    ),
    messierNumber: 31,
  ),
  const CatalogCandidate(
    id: 'M45',
    designation: 'M45',
    englishName: 'Pleiades',
    chineseName: '昴宿星團',
    category: TargetCategory.cluster,
    dsoType: 'OCl',
    constellation: 'Tau',
    raHours: 3.79,
    decDeg: 24.117,
    photometry: TargetPhotometry(
      magnitude: 1.6,
      majorArcmin: 110,
      minorArcmin: 110,
    ),
    messierNumber: 45,
  ),
];

HorizonProfile _sampleHorizon() {
  final List<double> alts = List<double>.generate(HorizonProfile.binCount, (
    int i,
  ) {
    final double az = i * 5.0;
    if (az >= 50 && az <= 130) {
      return 14.0 + 12.0 * (1.0 - ((az - 90).abs() / 40.0));
    }
    if (az >= 220 && az <= 280) {
      return 8.0 + 10.0 * (1.0 - ((az - 250).abs() / 30.0));
    }
    if (az >= 330 || az <= 20) {
      return 10.0;
    }
    return 4.0;
  });
  return HorizonProfile(alts);
}

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final Map<String, String> screenshots = <String, String>{};

  tearDownAll(() {
    binding.reportData = <String, Object?>{'screenshots': screenshots};
  });

  final DateTime fixedNow = DateTime.utc(2026, 12, 14, 13);
  final ObservingSite hehuanshan = ObservingSite(
    id: 'hehuan',
    name: '合歡山昆陽',
    latitudeDeg: 24.122,
    longitudeDeg: 121.273,
    elevationM: 3070,
    timeZoneId: 'Asia/Taipei',
    horizon: _sampleHorizon(),
  );

  final GlobalKey boundary = GlobalKey();

  Future<void> capture(
    WidgetTester tester,
    String name, {
    bool verifyPureRed = false,
  }) async {
    await tester.pumpAndSettle();
    final RenderRepaintBoundary rb =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ByteData? png = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await rb.toImage();
      try {
        if (verifyPureRed) {
          final ByteData? rgba = await image.toByteData();
          final Uint8List bytes = rgba!.buffer.asUint8List();
          for (int i = 0; i < bytes.length; i += 4) {
            expect(bytes[i + 1], 0, reason: '$name pixel ${i ~/ 4} has green');
            expect(bytes[i + 2], 0, reason: '$name pixel ${i ~/ 4} has blue');
          }
        }
        return await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
    });
    screenshots[name] = base64Encode(png!.buffer.asUint8List());
  }

  Future<void> pumpFrame(
    WidgetTester tester, {
    required Size size,
    required Widget home,
    required SiteController sites,
    required EquipmentController equipment,
    required JournalController journal,
    AiController? ai,
    Appearance appearance = Appearance.night,
    Locale locale = const Locale('zh', 'TW'),
  }) async {
    final AppearanceController appearanceCtrl = AppearanceController(
      appearance,
    );
    final LocaleController localeCtrl = LocaleController(locale);
    addTearDown(() {
      appearanceCtrl.dispose();
      localeCtrl.dispose();
    });

    await tester.pumpWidget(
      OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: size.width,
        maxWidth: size.width,
        minHeight: size.height,
        maxHeight: size.height,
        child: RepaintBoundary(
          key: boundary,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: StarNoteApp(
              key: UniqueKey(),
              appearanceController: appearanceCtrl,
              localeController: localeCtrl,
              siteController: sites,
              equipmentController: equipment,
              journalController: journal,
              aiController: ai,
              home: home,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
  }

  testWidgets('capture P4 v1.2 screens', (WidgetTester tester) async {
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[hehuanshan], selectedId: hehuanshan.id),
      ),
    );
    await sites.load();

    final EquipmentProfile dob = EquipmentPresets.dobsonian150.toProfile(
      profileId: 'dob-150',
      name: '150 mm 杜布森反射鏡',
    );
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(
        EquipmentBook(profiles: <EquipmentProfile>[dob], selectedId: dob.id),
      ),
    );
    await equipment.load();

    final JournalController journal = JournalController(
      store: MemoryJournalStore(<JournalEntry>[
        JournalEntry(
          id: 'j-m31',
          observedAtUtc: DateTime.utc(2026, 12, 10, 13),
          target: JournalTarget(
            id: 'NGC0224',
            designation: 'M31',
            secondaryDesignation: 'NGC 224',
            englishName: 'Andromeda Galaxy',
            chineseName: '仙女座大星系',
            category: TargetCategory.galaxy,
            dsoType: 'G',
            messierNumber: 31,
          ),
          site: JournalSiteSnapshot(
            siteId: hehuanshan.id,
            name: hehuanshan.name,
            latitudeDeg: hehuanshan.latitudeDeg,
            longitudeDeg: hehuanshan.longitudeDeg,
            elevationM: hehuanshan.elevationM,
            timeZoneId: hehuanshan.timeZoneId,
          ),
          equipment: JournalEquipmentSnapshot(
            equipmentId: dob.id,
            name: dob.name,
            apertureMm: dob.apertureMm,
          ),
          moon: JournalMoonSnapshot(
            phaseAngleDeg: 18,
            illuminatedFraction: 0.05,
            isWaxing: true,
          ),
          seeingRating: 4,
          transparencyRating: 5,
          skyMpsas: 21.4,
          notes: '核心明亮，低倍下可見伴星系。',
        ),
      ]),
      clock: () => fixedNow,
    );
    await journal.load();

    final _SampleDataSource dataSource = _SampleDataSource(_sampleCandidates());
    final TonightPlan plan = TonightPlanner.build(
      site: hehuanshan,
      eveningDate: const LocalDate(2026, 12, 14),
      instrument: dob.toInstrument(),
      darkSky: SkyBrightness.fromBortle(3),
      candidates: _sampleCandidates(),
    );

    final TonightController tonight = TonightController(
      dataSource: dataSource,
      clock: () => fixedNow,
      useIsolate: false,
    );

    final MemorySecureStorage configuredKeyStorage = MemorySecureStorage();
    await configuredKeyStorage.write(
      SecureStorageKeys.claudeApiKey,
      'sk-ant-test',
    );
    final AiController configuredAi = AiController(
      secureStorage: configuredKeyStorage,
      transport: const _FakeSseTransport(
        '今晚合歡山昆陽在 Bortle 3 暗空下透明度佳，建議依序觀察：\n\n'
        '1. M31 仙女座大星系（3.4 等）：入夜即處高仰角，150 mm 反射鏡低倍即可辨識核心與伴星系。\n'
        '2. M42 獵戶座大星雲（4.0 等）：後半夜仰角可達 12°，適合作為主要深空目標；'
        '拍攝流程可參考 [今晚拍 M42](tutorial:m42-tonight)。\n'
        '3. M45 昴宿星團（1.6 等）：寬視野目標，適合在切換深空前暖身。',
      ),
    );
    await configuredAi.load();

    final PlannedTarget aboveHorizonTarget = plan.targets.firstWhere(
      (PlannedTarget t) =>
          TargetPositionInterpolator.at(
            target: t,
            plan: plan,
            utcTime: fixedNow,
          ).position.altitudeDeg >
          10.0,
      orElse: () => plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.designation == 'M31',
      ),
    );
    final PlannedTarget belowHorizonTarget = plan.targets.firstWhere(
      (PlannedTarget t) =>
          TargetPositionInterpolator.at(
            target: t,
            plan: plan,
            utcTime: fixedNow,
          ).position.altitudeDeg <
          0.0,
    );

    addTearDown(() {
      sites.dispose();
      equipment.dispose();
      journal.dispose();
      tonight.dispose();
      configuredAi.dispose();
    });

    // 1. TonightPage with NaturalQueryBar (1440×900, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: TonightPage(controller: tonight, now: fixedNow, liveNow: false),
    );
    await capture(tester, 'tonight-nlp-night-1440');

    // 2. AiSettingsPage (1440×900, Night, zh-TW — unconfigured).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: const AiSettingsPage(),
    );
    await capture(tester, 'ai-settings-night-1440');

    // 3. AiSettingsPage (1440×900, Night, zh-TW — configured with dummy key).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      ai: configuredAi,
      home: const AiSettingsPage(),
    );
    await capture(tester, 'ai-settings-configured-night-1440');

    // 4. AiSettingsPage (1440×900, Red-light, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: const AiSettingsPage(),
    );
    await capture(tester, 'ai-settings-red-1440', verifyPureRed: true);

    // 5. AiGuidePage (1440×900, Night, zh-TW — disabled key guidance state).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: AiGuidePage(plan: plan),
    );
    await capture(tester, 'ai-guide-night-1440');

    // 6. AiGuidePage (360×800, Night, zh-TW — disabled key guidance state).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: AiGuidePage(plan: plan),
    );
    await capture(tester, 'ai-guide-night-360');

    // 7. AiGuidePage (1440×900, Red-light, zh-TW — disabled key guidance state).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: AiGuidePage(plan: plan),
    );
    await capture(tester, 'ai-guide-red-1440', verifyPureRed: true);

    // 8. AiGuidePage (1440×900, Night, zh-TW — configured + streamed answer
    //    with tutorial link and verifier discrepancy banner).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      ai: configuredAi,
      home: AiGuidePage(plan: plan),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('ai-guide-generate-button')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('ai-guide-assistant-turn')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('ai-guide-discrepancy-banner')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('ai-guide-tutorial-m42-tonight')),
      findsOneWidget,
    );
    await capture(tester, 'ai-guide-answer-night-1440');

    // 9. AiGuidePage (360×800, Night, zh-TW — configured + streamed answer).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      ai: configuredAi,
      home: AiGuidePage(plan: plan),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('ai-guide-generate-button')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('ai-guide-assistant-turn')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('ai-guide-discrepancy-banner')),
      findsOneWidget,
    );
    await capture(tester, 'ai-guide-answer-night-360');

    // 10. AiGuidePage (1440×900, Red-light, zh-TW — configured + answer).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      ai: configuredAi,
      home: AiGuidePage(plan: plan),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('ai-guide-generate-button')),
    );
    await tester.pumpAndSettle();
    await capture(tester, 'ai-guide-answer-red-1440', verifyPureRed: true);

    // 7. RecommendationsPage (1440×900, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: RecommendationsPage(plan: plan),
    );
    await capture(tester, 'recommendations-night-1440');

    // 8. RecommendationsPage (360×800, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: RecommendationsPage(plan: plan),
    );
    await capture(tester, 'recommendations-night-360');

    // 9. RecommendationsPage (1440×900, Red-light, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: RecommendationsPage(plan: plan),
    );
    await capture(tester, 'recommendations-red-1440', verifyPureRed: true);

    // 10. HorizonEditorPage (1440×900, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: HorizonEditorPage(
        initialProfile: _sampleHorizon(),
        siteName: hehuanshan.name,
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        elevationM: hehuanshan.elevationM,
        sensor: const UnsupportedOrientationSensor(),
      ),
    );
    await capture(tester, 'horizon-editor-night-1440');

    // 11. HorizonEditorPage (1440×900, Day, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.day,
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: HorizonEditorPage(
        initialProfile: _sampleHorizon(),
        siteName: hehuanshan.name,
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        elevationM: hehuanshan.elevationM,
        sensor: const UnsupportedOrientationSensor(),
      ),
    );
    await capture(tester, 'horizon-editor-day-1440');

    // 12. HorizonEditorPage (1440×900, Red-light, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: HorizonEditorPage(
        initialProfile: _sampleHorizon(),
        siteName: hehuanshan.name,
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        elevationM: hehuanshan.elevationM,
        sensor: const UnsupportedOrientationSensor(),
      ),
    );
    await capture(tester, 'horizon-editor-red-1440', verifyPureRed: true);

    // 17. SkyPointerPage (1440×900, Night, zh-TW — target above horizon).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: SkyPointerPage(
        target: aboveHorizonTarget,
        plan: plan,
        sensor: const UnsupportedOrientationSensor(),
        now: fixedNow,
        liveClock: false,
      ),
    );
    await capture(tester, 'sky-pointer-night-1440');

    // 18. SkyPointerPage (360×800, Night, zh-TW — target above horizon).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: SkyPointerPage(
        target: aboveHorizonTarget,
        plan: plan,
        sensor: const UnsupportedOrientationSensor(),
        now: fixedNow,
        liveClock: false,
      ),
    );
    await capture(tester, 'sky-pointer-night-360');

    // 19. SkyPointerPage (360×800, Night, zh-TW — below-horizon warning state).
    await pumpFrame(
      tester,
      size: const Size(360, 800),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: SkyPointerPage(
        target: belowHorizonTarget,
        plan: plan,
        sensor: const UnsupportedOrientationSensor(),
        now: fixedNow,
        liveClock: false,
      ),
    );
    await capture(tester, 'sky-pointer-below-horizon-night-360');

    // 20. SkyPointerPage (1440×900, Red-light, zh-TW — target above horizon).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: SkyPointerPage(
        target: aboveHorizonTarget,
        plan: plan,
        sensor: const UnsupportedOrientationSensor(),
        now: fixedNow,
        liveClock: false,
      ),
    );
    await capture(tester, 'sky-pointer-red-1440', verifyPureRed: true);

    // 16. HorizonScannerPage (1440×900, Night, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: HorizonScannerPage(
        initialProfile: _sampleHorizon(),
        siteName: hehuanshan.name,
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        elevationM: hehuanshan.elevationM,
        sensor: const UnsupportedOrientationSensor(),
      ),
    );
    await capture(tester, 'horizon-scanner-night-1440');

    // 17. HorizonScannerPage (1440×900, Night, en).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      locale: const Locale('en'),
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: HorizonScannerPage(
        initialProfile: _sampleHorizon(),
        siteName: hehuanshan.name,
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        elevationM: hehuanshan.elevationM,
        sensor: const UnsupportedOrientationSensor(),
      ),
    );
    await capture(tester, 'horizon-scanner-en-1440');

    // 18. HorizonScannerPage (1440×900, Red-light, zh-TW).
    await pumpFrame(
      tester,
      size: const Size(1440, 900),
      appearance: Appearance.red,
      sites: sites,
      equipment: equipment,
      journal: journal,
      home: HorizonScannerPage(
        initialProfile: _sampleHorizon(),
        siteName: hehuanshan.name,
        latitudeDeg: hehuanshan.latitudeDeg,
        longitudeDeg: hehuanshan.longitudeDeg,
        elevationM: hehuanshan.elevationM,
        sensor: const UnsupportedOrientationSensor(),
      ),
    );
    await capture(tester, 'horizon-scanner-red-1440', verifyPureRed: true);
  });
}
