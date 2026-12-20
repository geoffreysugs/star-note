import 'dart:convert' show jsonEncode;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/core/plan/recommendations.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

class _FakeTransport implements ClaudeHttpTransport {
  _FakeTransport(this._handler);

  final Future<ClaudeHttpResponse> Function(String body) _handler;
  final List<String> capturedBodies = <String>[];

  @override
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) {
    capturedBodies.add(body);
    return _handler(body);
  }

  @override
  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  }) => throw UnimplementedError();
}

TonightPlan _samplePlan() {
  final DateTime start = DateTime.utc(2026, 12, 20, 10);
  final DateTime end = DateTime.utc(2026, 12, 20, 22);
  final DateTime best = DateTime.utc(2026, 12, 20, 14);
  final PlannedTarget target = PlannedTarget(
    candidate: const CatalogCandidate(
      id: 'NGC1976',
      designation: 'M42',
      englishName: 'Orion Nebula',
      chineseName: '獵戶座大星雲',
      category: TargetCategory.nebula,
      messierNumber: 42,
    ),
    raHours: 5.58,
    decDeg: -5.39,
    magnitude: 4.0,
    bestScore: 91,
    bestTime: best,
    bestPosition: const Horizontal(60, 180),
    bestLimitingFactor: LimitingFactor.none,
    peakAltitudeDeg: 60,
    peakTime: best,
    visibleSpans: <TimeSpan>[TimeSpan(start, end)],
    track: TargetTrack(
      id: 'NGC1976',
      positions: const <Horizontal>[Horizontal(60, 180), Horizontal(60, 180)],
      scores: const <double>[91, 91],
    ),
  );
  return TonightPlan(
    site: ObservingSite(
      id: 'site-1',
      name: 'Secret Rooftop Name',
      latitudeDeg: 25.03345,
      longitudeDeg: 121.56543,
      elevationM: 120,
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
      phaseAngleDeg: 25,
      illuminatedFraction: 0.09,
      isWaxing: true,
      maxAltitudeDeg: -10,
      isUpDuringDark: false,
    ),
    suitabilityScore: 88,
    suitability: NightSuitability.excellent,
    schedule: const NightSchedule(
      entries: <ScheduledObservation>[],
      unscheduled: <String>[],
      value: 0,
    ),
    targets: <PlannedTarget>[target],
    topRecommendations: <PlannedTarget>[target],
    visibleCount: 1,
  );
}

void main() {
  group('RecommendationAiService.parseRationalesJson', () {
    test('parses plain JSON and filters unknown keys', () {
      final Map<String, String> parsed =
          RecommendationAiService.parseRationalesJson(
            '{"NGC1976":"Peaks at 60 degrees around 22:00.","UNKNOWN":"Ignore me","EMPTY":"   "}',
            allowedIds: <String>{'NGC1976'},
          );

      expect(parsed, <String, String>{
        'NGC1976': 'Peaks at 60 degrees around 22:00.',
      });
    });

    test('parses markdown fenced JSON and surrounding prose', () {
      final Map<String, String> fenced =
          RecommendationAiService.parseRationalesJson(
            '```json\n{"NGC1976":"Good contrast tonight."}\n```',
            allowedIds: <String>{'NGC1976'},
          );
      expect(fenced['NGC1976'], 'Good contrast tonight.');

      final Map<String, String> wrapped =
          RecommendationAiService.parseRationalesJson(
            'Here you go: {"NGC1976":"Still unobserved."} done.',
            allowedIds: <String>{'NGC1976'},
          );
      expect(wrapped['NGC1976'], 'Still unobserved.');
    });

    test('returns empty map for invalid JSON', () {
      expect(
        RecommendationAiService.parseRationalesJson(
          'not json at all',
          allowedIds: <String>{'NGC1976'},
        ),
        isEmpty,
      );
    });
  });

  group('RecommendationAiService.generateRationales', () {
    test(
      'omits site name, rounds coordinates, and returns parsed rationales',
      () async {
        final MemorySecureStorage storage = MemorySecureStorage();
        await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-test-key');

        final _FakeTransport transport = _FakeTransport(
          (String body) async => ClaudeHttpResponse(
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{
              'id': 'msg_1',
              'model': ClaudeModels.fastModel,
              'content': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'text',
                  'text':
                      '{"NGC1976":"M42 peaks at 60° around 22:00 local time."}',
                },
              ],
              'usage': <String, Object?>{
                'input_tokens': 50,
                'output_tokens': 20,
              },
            }),
          ),
        );

        final ClaudeClient client = ClaudeClient(
          secureStorage: storage,
          transport: transport,
        );
        final TonightPlan plan = _samplePlan();
        final List<TargetRecommendation> recs = TargetRecommender.recommend(
          plan: plan,
          journalEntries: const <JournalEntry>[],
        );

        const RecommendationAiService service = RecommendationAiService();
        final Map<String, String> result = await service.generateRationales(
          client: client,
          plan: plan,
          recommendations: recs,
          language: AiPromptLanguage.en,
        );

        expect(result, <String, String>{
          'NGC1976': 'M42 peaks at 60° around 22:00 local time.',
        });
        final String sentBody = transport.capturedBodies.single;
        expect(sentBody, contains('[ENGINE_DATA]'));
        expect(sentBody, contains('25.03°'));
        expect(sentBody, isNot(contains('Secret Rooftop Name')));
        expect(sentBody, isNot(contains('25.03345')));
      },
    );

    test('discards rationales whose numbers contradict engine facts', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-test-key');

      final DateTime start = DateTime.utc(2026, 12, 20, 10);
      final DateTime end = DateTime.utc(2026, 12, 20, 22);
      final DateTime best = DateTime.utc(2026, 12, 20, 14);
      final TonightPlan basePlan = _samplePlan();
      final PlannedTarget secondTarget = PlannedTarget(
        candidate: const CatalogCandidate(
          id: 'NGC0224',
          designation: 'M31',
          englishName: 'Andromeda Galaxy',
          chineseName: '仙女座星系',
          category: TargetCategory.galaxy,
          messierNumber: 31,
        ),
        raHours: 0.71,
        decDeg: 41.27,
        magnitude: 3.4,
        bestScore: 84,
        bestTime: best,
        bestPosition: const Horizontal(52, 300),
        bestLimitingFactor: LimitingFactor.none,
        peakAltitudeDeg: 52,
        peakTime: best,
        visibleSpans: <TimeSpan>[TimeSpan(start, end)],
        track: TargetTrack(
          id: 'NGC0224',
          positions: const <Horizontal>[
            Horizontal(52, 300),
            Horizontal(52, 300),
          ],
          scores: const <double>[84, 84],
        ),
      );
      final TonightPlan twoTargetPlan = TonightPlan(
        site: basePlan.site,
        eveningDate: basePlan.eveningDate,
        night: basePlan.night,
        viewport: basePlan.viewport,
        grid: basePlan.grid,
        darkSky: basePlan.darkSky,
        skyGlowCovered: basePlan.skyGlowCovered,
        instrument: basePlan.instrument,
        moon: basePlan.moon,
        suitabilityScore: basePlan.suitabilityScore,
        suitability: basePlan.suitability,
        schedule: basePlan.schedule,
        targets: <PlannedTarget>[basePlan.targets.single, secondTarget],
        topRecommendations: <PlannedTarget>[
          basePlan.targets.single,
          secondTarget,
        ],
        visibleCount: 2,
      );

      final _FakeTransport transport = _FakeTransport(
        (String body) async => ClaudeHttpResponse(
          statusCode: 200,
          headers: const <String, String>{},
          body: jsonEncode(<String, Object?>{
            'id': 'msg_2',
            'model': ClaudeModels.fastModel,
            'content': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'text',
                'text': jsonEncode(<String, String>{
                  'NGC1976': 'M42 在 22:00 附近升到仰角 60°，條件穩定。',
                  'NGC0224': 'M31 今晚升到仰角 89°，值得優先看。',
                }),
              },
            ],
            'usage': <String, Object?>{'input_tokens': 60, 'output_tokens': 30},
          }),
        ),
      );

      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );
      final List<TargetRecommendation> recs = TargetRecommender.recommend(
        plan: twoTargetPlan,
        journalEntries: const <JournalEntry>[],
      );

      const RecommendationAiService service = RecommendationAiService();
      final Map<String, String> result = await service.generateRationales(
        client: client,
        plan: twoTargetPlan,
        recommendations: recs,
        language: AiPromptLanguage.zhTw,
      );

      expect(result, <String, String>{
        'NGC1976': 'M42 在 22:00 附近升到仰角 60°，條件穩定。',
      });
      expect(result.containsKey('NGC0224'), isFalse);
    });

    test('surfaces ClaudeException when API key is missing', () async {
      final ClaudeClient client = ClaudeClient(
        secureStorage: MemorySecureStorage(),
        transport: _FakeTransport(
          (_) async => throw StateError('should not be called'),
        ),
      );
      final TonightPlan plan = _samplePlan();
      final List<TargetRecommendation> recs = TargetRecommender.recommend(
        plan: plan,
        journalEntries: const <JournalEntry>[],
      );

      const RecommendationAiService service = RecommendationAiService();
      await expectLater(
        () => service.generateRationales(
          client: client,
          plan: plan,
          recommendations: recs,
          language: AiPromptLanguage.zhTw,
        ),
        throwsA(isA<ClaudeException>()),
      );
    });
  });
}
