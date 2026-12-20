import 'dart:async';
import 'dart:convert' show jsonDecode, jsonEncode, utf8;
import 'dart:io' show File, SocketException;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/ai/ai_controller.dart';
import 'package:star_note/features/ai/ai_guide_page.dart';
import 'package:star_note/features/ai/ai_guide_session.dart';
import 'package:star_note/features/ai/ai_settings_page.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tutorials/tutorial_detail_page.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeTonightDataSource implements TonightDataSource {
  _FakeTonightDataSource(this.candidates);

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

class _SseTransport implements ClaudeHttpTransport {
  _SseTransport(this.streamHandler);

  final Future<ClaudeHttpStreamResponse> Function(String requestBody)
  streamHandler;

  final List<String> capturedBodies = <String>[];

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
  }) {
    capturedBodies.add(body);
    return streamHandler(body);
  }
}

ClaudeHttpStreamResponse _sseResponse(String text) {
  final String sse =
      'event: message_start\n'
      'data: ${jsonEncode(<String, Object?>{
        'type': 'message_start',
        'message': <String, Object?>{'id': 'msg_1', 'model': ClaudeModels.defaultModel},
      })}\n\n'
      'event: content_block_delta\n'
      'data: ${jsonEncode(<String, Object?>{
        'type': 'content_block_delta',
        'delta': <String, Object?>{'type': 'text_delta', 'text': text},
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

Future<String> _readAssetFile(String path) =>
    Future<String>.value(File(path).readAsStringSync());

List<CatalogCandidate> _candidates() => <CatalogCandidate>[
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

TonightPlan _buildPlan() {
  final ObservingSite site = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );
  return TonightPlanner.build(
    site: site,
    eveningDate: const LocalDate(2026, 12, 14),
    darkSky: SkyBrightness.fromBortle(3),
    instrument: Instrument.telescope(apertureMm: 200),
    candidates: _candidates(),
  );
}

Future<AiController> _buildAiController({
  required bool withKey,
  ClaudeHttpTransport? transport,
}) async {
  final MemorySecureStorage storage = MemorySecureStorage();
  if (withKey) {
    await storage.write(
      SecureStorageKeys.claudeApiKey,
      'sk-ant-api03-valid-test-key-1234567890',
    );
  }
  final AiController ai = AiController(
    secureStorage: storage,
    transport: transport,
  );
  await ai.load();
  return ai;
}

void main() {
  final ObservingSite site = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );
  final DateTime fixedNow = DateTime.utc(2026, 12, 14, 13);

  group('AI entry point visibility', () {
    testWidgets(
      'hides TonightPage and TargetDetailPage AI buttons without key and shows them with key',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final SiteController sites = SiteController(
          MemorySiteStore(
            SiteBook(sites: <ObservingSite>[site], selectedId: site.id),
          ),
        );
        await sites.load();
        final EquipmentController equipment = EquipmentController(
          MemoryEquipmentStore(EquipmentBook()),
        );
        await equipment.load();
        final TonightController tonight = TonightController(
          dataSource: _FakeTonightDataSource(_candidates()),
          clock: () => fixedNow,
          useIsolate: false,
        );
        final AiController ai = await _buildAiController(withKey: false);

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(const Locale('en')),
            siteController: sites,
            equipmentController: equipment,
            aiController: ai,
            contentReader: _readAssetFile,
            home: TonightPage(
              controller: tonight,
              now: fixedNow,
              liveNow: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Without API key: entry button is hidden.
        expect(
          find.byKey(const ValueKey<String>('tonight-ai-guide-button')),
          findsNothing,
        );

        // Save API key -> entry button appears automatically.
        await ai.saveApiKey('sk-ant-api03-valid-test-key-1234567890');
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('tonight-ai-guide-button')),
          findsOneWidget,
        );

        // Verify TargetDetailPage also hides/shows its AI entry button.
        final TonightPlan plan = _buildPlan();
        final PlannedTarget m42 = plan.targets.firstWhere(
          (PlannedTarget t) => t.candidate.designation == 'M42',
        );

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(const Locale('en')),
            siteController: sites,
            equipmentController: equipment,
            aiController: ai,
            contentReader: _readAssetFile,
            home: TargetDetailPage(
              target: m42,
              plan: plan,
              now: fixedNow,
              liveNow: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('target-detail-ai-guide-button')),
          findsOneWidget,
        );

        await ai.deleteApiKey();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('target-detail-ai-guide-button')),
          findsNothing,
        );
      },
    );
  });

  group('AiGuidePage', () {
    testWidgets(
      'without API key explains how to enable and opens AiSettingsPage',
      (WidgetTester tester) async {
        final AiController ai = await _buildAiController(withKey: false);
        final TonightPlan plan = _buildPlan();

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(const Locale('zh', 'TW')),
            aiController: ai,
            contentReader: _readAssetFile,
            home: AiGuidePage(plan: plan, contentReader: _readAssetFile),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('ai-guide-disabled-panel')),
          findsOneWidget,
        );
        expect(find.textContaining('Claude API'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('ai-guide-open-settings-button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AiSettingsPage), findsOneWidget);
      },
    );

    testWidgets(
      'generates tonight guide, verifies matching numbers, and opens cited tutorial',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final TonightPlan plan = _buildPlan();
        final _SseTransport transport = _SseTransport(
          (_) async => _sseResponse(
            'Tonight under Bortle 3 skies, start with M42 (mag 4.0). '
            'For imaging steps see [Photograph M42 Tonight](tutorial:m42-tonight).',
          ),
        );
        final AiController ai = await _buildAiController(
          withKey: true,
          transport: transport,
        );

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(const Locale('en')),
            aiController: ai,
            contentReader: _readAssetFile,
            home: AiGuidePage(plan: plan, contentReader: _readAssetFile),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('ai-guide-generate-button')),
        );
        await tester.pumpAndSettle();

        expect(transport.capturedBodies, hasLength(1));
        expect(
          find.byKey(const ValueKey<String>('ai-guide-verified-note')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('ai-guide-discrepancy-banner')),
          findsNothing,
        );

        final Finder tutorialBtn = find.byKey(
          const ValueKey<String>('ai-guide-tutorial-m42-tonight'),
        );
        expect(tutorialBtn, findsOneWidget);

        await tester.ensureVisible(tutorialBtn);
        await tester.tap(tutorialBtn);
        await tester.pumpAndSettle();

        expect(find.byType(TutorialDetailPage), findsOneWidget);
      },
    );

    testWidgets(
      'flags numeric discrepancies and appends solar safety reminder on solar Q&A',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final TonightPlan plan = _buildPlan();
        final _SseTransport transport = _SseTransport(
          (_) async => _sseResponse(
            'M42 peaks at 89° under Bortle 9 skies. Wait until daytime for sunspots.',
          ),
        );
        final AiController ai = await _buildAiController(
          withKey: true,
          transport: transport,
        );

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(const Locale('zh', 'TW')),
            aiController: ai,
            contentReader: _readAssetFile,
            home: AiGuidePage(plan: plan, contentReader: _readAssetFile),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('ai-guide-input')),
          '明天白天可以看太陽黑子嗎？',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('ai-guide-send-button')),
        );
        await tester.pumpAndSettle();

        // Numeric discrepancy banner shown for mismatched altitude & Bortle.
        expect(
          find.byKey(const ValueKey<String>('ai-guide-discrepancy-banner')),
          findsOneWidget,
        );
        expect(find.textContaining('89°'), findsWidgets);
        expect(find.textContaining('Bortle 9'), findsWidgets);

        // Mandatory solar safety reminder appended deterministically.
        expect(find.textContaining('ISO 12312-2'), findsOneWidget);
      },
    );

    testWidgets('shows error banner on offline failure and supports retry', (
      WidgetTester tester,
    ) async {
      final TonightPlan plan = _buildPlan();
      int attempts = 0;
      final _SseTransport transport = _SseTransport((_) async {
        attempts++;
        if (attempts == 1) {
          throw const SocketException('Network unreachable');
        }
        return _sseResponse('Bortle 3 sky looks steady.');
      });
      final AiController ai = await _buildAiController(
        withKey: true,
        transport: transport,
      );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          aiController: ai,
          contentReader: _readAssetFile,
          home: AiGuidePage(plan: plan, contentReader: _readAssetFile),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('ai-guide-generate-button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('ai-guide-error-banner')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('ai-guide-retry-button')),
      );
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(
        find.byKey(const ValueKey<String>('ai-guide-error-banner')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('ai-guide-verified-note')),
        findsOneWidget,
      );
    });

    testWidgets(
      'marks partial reply incomplete on stream protocolError, replaces it on retry, and omits it from history',
      (WidgetTester tester) async {
        final TonightPlan plan = _buildPlan();
        int attempts = 0;
        final _SseTransport transport = _SseTransport((_) async {
          attempts++;
          if (attempts == 1) {
            // Emit one delta then end without message_stop -> ClaudeClient
            // throws ClaudeException(ClaudeErrorKind.protocolError).
            final String truncatedSse =
                'event: message_start\n'
                'data: ${jsonEncode(<String, Object?>{
                  'type': 'message_start',
                  'message': <String, Object?>{'id': 'msg_cut', 'model': ClaudeModels.defaultModel},
                })}\n\n'
                'event: content_block_delta\n'
                'data: ${jsonEncode(<String, Object?>{
                  'type': 'content_block_delta',
                  'delta': <String, Object?>{'type': 'text_delta', 'text': 'Partial truncated reply...'},
                })}\n\n';
            return ClaudeHttpStreamResponse(
              statusCode: 200,
              headers: const <String, String>{
                'content-type': 'text/event-stream',
              },
              byteStream: Stream<List<int>>.value(utf8.encode(truncatedSse)),
              onClose: () async {},
            );
          }
          return _sseResponse('Bortle 3 sky is steady tonight.');
        });

        final AiController ai = await _buildAiController(
          withKey: true,
          transport: transport,
        );
        final AiGuideSession session = AiGuideSession(client: ai.client);
        addTearDown(session.dispose);

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(const Locale('en')),
            aiController: ai,
            contentReader: _readAssetFile,
            home: AiGuidePage(
              plan: plan,
              contentReader: _readAssetFile,
              session: session,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('ai-guide-generate-button')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pumpAndSettle();

        expect(session.turns, hasLength(2));
        expect(session.turns.last.isIncomplete, isTrue);
        expect(
          find.byKey(const ValueKey<String>('ai-guide-incomplete-note')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('ai-guide-error-banner')),
          findsOneWidget,
        );

        // Retrying removes the incomplete exchange and sends a clean request.
        await tester.tap(
          find.byKey(const ValueKey<String>('ai-guide-retry-button')),
        );
        await tester.pumpAndSettle();

        expect(attempts, 2);
        expect(session.turns, hasLength(2));
        expect(session.turns.last.isIncomplete, isFalse);
        expect(
          find.byKey(const ValueKey<String>('ai-guide-incomplete-note')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('ai-guide-error-banner')),
          findsNothing,
        );

        final Map<String, Object?> secondBody =
            jsonDecode(transport.capturedBodies[1]) as Map<String, Object?>;
        final List<Object?> messages = secondBody['messages']! as List<Object?>;
        expect(messages, hasLength(1));
        expect(
          transport.capturedBodies[1],
          isNot(contains('Partial truncated reply...')),
        );
      },
    );

    test('AiGuideSession omits incomplete turns and their preceding user turn when sending a new follow-up', () async {
      final TonightPlan plan = _buildPlan();
      int attempts = 0;
      final _SseTransport transport = _SseTransport((_) async {
        attempts++;
        if (attempts == 1) {
          final String truncatedSse =
              'event: content_block_delta\n'
              'data: ${jsonEncode(<String, Object?>{
                'type': 'content_block_delta',
                'delta': <String, Object?>{'type': 'text_delta', 'text': 'Half-finished answer'},
              })}\n\n';
          return ClaudeHttpStreamResponse(
            statusCode: 200,
            headers: const <String, String>{
              'content-type': 'text/event-stream',
            },
            byteStream: Stream<List<int>>.value(utf8.encode(truncatedSse)),
            onClose: () async {},
          );
        }
        return _sseResponse('Fresh answer under Bortle 3.');
      });
      final AiController ai = await _buildAiController(
        withKey: true,
        transport: transport,
      );
      final AiGuideSession session = AiGuideSession(client: ai.client);
      addTearDown(session.dispose);

      await session.send(
        promptText: 'First question that cuts off',
        plan: plan,
        language: AiPromptLanguage.en,
      );
      expect(session.turns.last.isIncomplete, isTrue);

      await session.send(
        promptText: 'Second independent question',
        plan: plan,
        language: AiPromptLanguage.en,
      );

      final Map<String, Object?> secondBody =
          jsonDecode(transport.capturedBodies[1]) as Map<String, Object?>;
      final List<Object?> messages = secondBody['messages']! as List<Object?>;
      expect(messages, hasLength(1));
      expect(
        transport.capturedBodies[1],
        isNot(contains('Half-finished answer')),
      );
      expect(
        transport.capturedBodies[1],
        isNot(contains('First question that cuts off')),
      );
    });

    testWidgets(
      '360dp phone at 145% text scale (zh_TW & en) and 1440px desktop have no overflow',
      (WidgetTester tester) async {
        final TonightPlan plan = _buildPlan();
        final _SseTransport transport = _SseTransport(
          (_) async => _sseResponse(
            '今晚 Bortle 9 天空，可參考 [今晚拍 M42](tutorial:m42-tonight)。',
          ),
        );
        final AiController ai = await _buildAiController(
          withKey: true,
          transport: transport,
        );

        for (final ({Size size, Locale locale, TextSizeMode textSize}) cfg
            in <({Size size, Locale locale, TextSizeMode textSize})>[
              (
                size: const Size(360, 800),
                locale: const Locale('zh', 'TW'),
                textSize: TextSizeMode.extraLarge,
              ),
              (
                size: const Size(360, 800),
                locale: const Locale('en'),
                textSize: TextSizeMode.extraLarge,
              ),
              (
                size: const Size(1440, 900),
                locale: const Locale('zh', 'TW'),
                textSize: TextSizeMode.standard,
              ),
            ]) {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;

          final DisplayController display = DisplayController(
            null,
            DisplaySettings(textSize: cfg.textSize),
          );

          await tester.pumpWidget(
            StarNoteApp(
              localeController: LocaleController(cfg.locale),
              displayController: display,
              aiController: ai,
              contentReader: _readAssetFile,
              home: AiGuidePage(
                key: ValueKey<String>('guide-${cfg.size}-${cfg.locale}'),
                plan: plan,
                contentReader: _readAssetFile,
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(const ValueKey<String>('ai-guide-generate-button')),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets('red-light mode renders zero green/blue pixels', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final TonightPlan plan = _buildPlan();
      final _SseTransport transport = _SseTransport(
        (_) async => _sseResponse(
          'M42 peaks at 89° under Bortle 9. See [M42](tutorial:m42-tonight).',
        ),
      );
      final AiController ai = await _buildAiController(
        withKey: true,
        transport: transport,
      );
      final DisplayController display = DisplayController(
        null,
        const DisplaySettings(appearance: Appearance.red),
      );

      final GlobalKey boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: StarNoteApp(
            localeController: LocaleController(const Locale('en')),
            displayController: display,
            aiController: ai,
            contentReader: _readAssetFile,
            home: AiGuidePage(plan: plan, contentReader: _readAssetFile),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('ai-guide-generate-button')),
      );
      await tester.pumpAndSettle();

      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await boundary.toImage();
        try {
          return await image.toByteData();
        } finally {
          image.dispose();
        }
      });
      expect(bytes, isNotNull);

      int nonRedPixels = 0;
      final Uint8List data = bytes!.buffer.asUint8List();
      for (int i = 0; i < data.length; i += 4) {
        if (data[i + 1] != 0 || data[i + 2] != 0) {
          nonRedPixels++;
        }
      }
      expect(nonRedPixels, 0);
    });
  });
}
