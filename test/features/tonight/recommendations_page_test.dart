import 'dart:convert' show jsonEncode;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/ai/ai_controller.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/tonight/recommendations_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeTransport implements ClaudeHttpTransport {
  @override
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) async => ClaudeHttpResponse(
    statusCode: 200,
    headers: const <String, String>{},
    body: jsonEncode(<String, Object?>{
      'id': 'msg_1',
      'model': ClaudeModels.fastModel,
      'content': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'text',
          'text': '{"NGC1976":"22:00 附近仰角 60°，先看它。"}',
        },
      ],
      'usage': <String, Object?>{'input_tokens': 40, 'output_tokens': 16},
    }),
  );

  @override
  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  }) => throw UnimplementedError();
}

PlannedTarget _target({
  required String id,
  required String designation,
  required String zh,
  required String en,
  required TargetCategory category,
  required double score,
  int? messier,
}) {
  final DateTime best = DateTime.utc(2026, 12, 20, 14);
  return PlannedTarget(
    candidate: CatalogCandidate(
      id: id,
      designation: designation,
      chineseName: zh,
      englishName: en,
      category: category,
      messierNumber: messier,
    ),
    raHours: 5.5,
    decDeg: -5.4,
    magnitude: 4.0,
    bestScore: score,
    bestTime: best,
    bestPosition: const Horizontal(60, 180),
    bestLimitingFactor: LimitingFactor.none,
    peakAltitudeDeg: 60,
    peakTime: best,
    visibleSpans: <TimeSpan>[
      TimeSpan(
        best.subtract(const Duration(hours: 2)),
        best.add(const Duration(hours: 2)),
      ),
    ],
    track: TargetTrack(
      id: id,
      positions: const <Horizontal>[Horizontal(60, 180), Horizontal(60, 180)],
      scores: <double>[score, score],
    ),
  );
}

TonightPlan _buildPlan() {
  final DateTime start = DateTime.utc(2026, 12, 20, 10);
  final DateTime end = DateTime.utc(2026, 12, 20, 22);
  final List<PlannedTarget> targets = <PlannedTarget>[
    _target(
      id: 'NGC1976',
      designation: 'M42',
      zh: '獵戶座大星雲',
      en: 'Orion Nebula',
      category: TargetCategory.nebula,
      score: 90,
      messier: 42,
    ),
    _target(
      id: 'NGC0224',
      designation: 'M31',
      zh: '仙女座星系',
      en: 'Andromeda Galaxy',
      category: TargetCategory.galaxy,
      score: 82,
      messier: 31,
    ),
  ];
  return TonightPlan(
    site: ObservingSite(
      id: 'site-1',
      name: 'Taipei',
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 20,
      timeZoneId: 'Asia/Taipei',
    ),
    eveningDate: const LocalDate(2026, 12, 20),
    night: NightWindow(
      start: start,
      end: end,
      solarMidnight: DateTime.utc(2026, 12, 20, 16),
      sunAltitudeAtMidnightDeg: -45,
      darkness: Darkness.astronomical,
      sunset: start,
      sunrise: end,
    ),
    viewport: TimeSpan(start, end),
    grid: NightGrid(start: start, step: const Duration(hours: 1), count: 2),
    darkSky: SkyBrightness.fromBortle(4),
    skyGlowCovered: true,
    instrument: const Instrument.nakedEye(),
    moon: const MoonNightSummary(
      phaseAngleDeg: 20,
      illuminatedFraction: 0.08,
      isWaxing: true,
      maxAltitudeDeg: -10,
      isUpDuringDark: false,
    ),
    suitabilityScore: 86,
    suitability: NightSuitability.excellent,
    schedule: const NightSchedule(
      entries: <ScheduledObservation>[],
      unscheduled: <String>[],
      value: 0,
    ),
    targets: targets,
    topRecommendations: targets,
    visibleCount: targets.length,
  );
}

JournalEntry _observedM42() => JournalEntry(
  id: 'j1',
  observedAtUtc: DateTime.utc(2026, 12, 1, 14),
  target: JournalTarget(
    id: 'NGC1976',
    designation: 'M42',
    category: TargetCategory.nebula,
    messierNumber: 42,
  ),
  site: JournalSiteSnapshot(
    siteId: 'site-1',
    name: 'Taipei',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
    timeZoneId: 'Asia/Taipei',
  ),
  equipment: JournalEquipmentSnapshot(name: '80mm APO'),
  moon: JournalMoonSnapshot(
    phaseAngleDeg: 20,
    illuminatedFraction: 0.08,
    isWaxing: true,
  ),
);

Future<Widget> _wrap({
  required Widget child,
  AiController? ai,
  Appearance appearance = Appearance.night,
  Locale locale = const Locale('zh', 'TW'),
  double textScale = 1.0,
}) async {
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(),
  );
  await equipment.load();
  Widget body = MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: child,
  );
  body = EquipmentScope(equipment: equipment, child: body);
  if (ai != null) {
    body = AiScope(controller: ai, child: body);
  }
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.build(appearance),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: body,
  );
}

void main() {
  testWidgets('works without API key and hides AI button', (
    WidgetTester tester,
  ) async {
    final AiController ai = AiController(secureStorage: MemorySecureStorage());
    await ai.load();

    await tester.pumpWidget(
      await _wrap(
        ai: ai,
        child: RecommendationsPage(
          plan: _buildPlan(),
          journalEntriesOverride: <JournalEntry>[_observedM42()],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('recommendations-ai-button')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('recommendation-row-NGC0224')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('recommendation-row-NGC1976')),
      findsOneWidget,
    );

    // Toggle "Exclude already observed" to hide M42.
    await tester.tap(
      find.byKey(
        const ValueKey<String>('recommendations-exclude-observed-switch'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('recommendation-row-NGC1976')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('recommendation-row-NGC0224')),
      findsOneWidget,
    );
  });

  testWidgets('shows none-visible message when no target clears threshold', (
    WidgetTester tester,
  ) async {
    final TonightPlan basePlan = _buildPlan();
    final PlannedTarget invisible = _target(
      id: 'NGC9999',
      designation: 'NGC 9999',
      zh: '暗淡星系',
      en: 'Faint Galaxy',
      category: TargetCategory.galaxy,
      score: TonightPlanner.visibleThreshold - 5,
    );
    final TonightPlan noneVisiblePlan = TonightPlan(
      site: basePlan.site,
      eveningDate: basePlan.eveningDate,
      night: basePlan.night,
      viewport: basePlan.viewport,
      grid: basePlan.grid,
      darkSky: basePlan.darkSky,
      skyGlowCovered: basePlan.skyGlowCovered,
      instrument: basePlan.instrument,
      moon: basePlan.moon,
      suitabilityScore: 15,
      suitability: NightSuitability.poor,
      schedule: basePlan.schedule,
      targets: <PlannedTarget>[invisible],
      topRecommendations: const <PlannedTarget>[],
      visibleCount: 0,
    );

    await tester.pumpWidget(
      await _wrap(
        child: RecommendationsPage(
          plan: noneVisiblePlan,
          journalEntriesOverride: const <JournalEntry>[],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('今晚沒有條件夠好的目標，可以換一晚或調整器材後再看。'), findsOneWidget);
  });

  testWidgets('generates AI rationales when API key is configured', (
    WidgetTester tester,
  ) async {
    final MemorySecureStorage storage = MemorySecureStorage();
    await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-test-key');
    final AiController ai = AiController(
      secureStorage: storage,
      transport: _FakeTransport(),
    );
    await ai.load();

    await tester.pumpWidget(
      await _wrap(
        ai: ai,
        child: RecommendationsPage(
          plan: _buildPlan(),
          journalEntriesOverride: const <JournalEntry>[],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder aiButton = find.byKey(
      const ValueKey<String>('recommendations-ai-button'),
    );
    expect(aiButton, findsOneWidget);

    await tester.tap(aiButton);
    await tester.pumpAndSettle();

    expect(find.text('22:00 附近仰角 60°，先看它。'), findsOneWidget);
  });

  testWidgets('no overflow at 360dp and 145% text scale (zh-TW & en)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final Locale locale in const <Locale>[
      Locale('zh', 'TW'),
      Locale('en'),
    ]) {
      await tester.pumpWidget(
        await _wrap(
          locale: locale,
          textScale: 1.45,
          child: RecommendationsPage(
            plan: _buildPlan(),
            journalEntriesOverride: <JournalEntry>[_observedM42()],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('red-light mode contains zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    final GlobalKey boundaryKey = GlobalKey();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: await _wrap(
          appearance: Appearance.red,
          child: RecommendationsPage(
            plan: _buildPlan(),
            journalEntriesOverride: <JournalEntry>[_observedM42()],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ByteData? data = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await boundary.toImage();
      final ByteData? bytes = await image.toByteData();
      image.dispose();
      return bytes;
    });
    final Uint8List pixels = data!.buffer.asUint8List();

    int nonRed = 0;
    for (int i = 0; i < pixels.length; i += 4) {
      if (pixels[i + 1] != 0 || pixels[i + 2] != 0) {
        nonRed++;
      }
    }
    expect(
      nonRed,
      0,
      reason: 'Red-light mode must have zero green/blue pixels',
    );
  });
}
