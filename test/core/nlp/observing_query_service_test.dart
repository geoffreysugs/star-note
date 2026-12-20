import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/place_search.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/nlp/nlp.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';

class _FakeTransport implements ClaudeHttpTransport {
  _FakeTransport(this.handler);

  final Future<ClaudeHttpResponse> Function(String body) handler;
  int calls = 0;
  String? lastBody;

  @override
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) async {
    calls++;
    lastBody = body;
    return handler(body);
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

String _claudeMessageJson(String text) => jsonEncode(<String, Object?>{
  'id': 'msg_test',
  'type': 'message',
  'role': 'assistant',
  'model': ClaudeModels.fastModel,
  'content': <Map<String, Object?>>[
    <String, Object?>{'type': 'text', 'text': text},
  ],
  'stop_reason': 'end_turn',
  'usage': <String, Object?>{'input_tokens': 50, 'output_tokens': 30},
});

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  const LocalDate refDate = LocalDate(2026, 12, 16); // Wednesday

  final ObservingSite taipei = ObservingSite(
    id: 'site-taipei',
    name: '台北',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
    timeZoneId: 'Asia/Taipei',
  );

  group('AiObservingQueryParser.parseResponseJson', () {
    test('parses clean and fenced JSON responses', () {
      final ParsedObservingQuery? parsed =
          AiObservingQueryParser.parseResponseJson(
            '```json\n{"date":"2026-12-20","time_of_day":"night",'
            '"module":"night_sky","place_name":"Hehuanshan",'
            '"category":"nebula","target_hint":"M42"}\n```',
            rawQuery: 'complex query',
            referenceDate: refDate,
          );
      expect(parsed, isNotNull);
      expect(parsed!.date, const LocalDate(2026, 12, 20));
      expect(parsed.timeOfDay, TimeOfDayIntent.night);
      expect(parsed.module, ObservingModuleIntent.nightSky);
      expect(parsed.placeName, 'Hehuanshan');
      expect(parsed.category, TargetCategory.nebula);
      expect(parsed.targetHint, 'M42');
      expect(parsed.source, ParseSource.ai);
      expect(parsed.needsAiFallback, isFalse);
    });

    test('rejects invalid calendar dates and out-of-range years', () {
      final ParsedObservingQuery? badDate =
          AiObservingQueryParser.parseResponseJson(
            '{"date":"2026-02-30","category":"galaxy"}',
            rawQuery: 'q',
            referenceDate: refDate,
          );
      expect(badDate, isNotNull);
      expect(badDate!.date, isNull);
      expect(badDate.category, TargetCategory.galaxy);

      final ParsedObservingQuery? farDate =
          AiObservingQueryParser.parseResponseJson(
            '{"date":"2099-01-01","category":"star"}',
            rawQuery: 'q',
            referenceDate: refDate,
          );
      expect(farDate, isNotNull);
      expect(farDate!.date, isNull);
      expect(farDate.category, TargetCategory.star);
    });

    test('returns null on malformed or empty JSON', () {
      expect(
        AiObservingQueryParser.parseResponseJson(
          'not json at all',
          rawQuery: 'q',
          referenceDate: refDate,
        ),
        isNull,
      );
      expect(
        AiObservingQueryParser.parseResponseJson(
          '{"date":null,"module":null,"category":null}',
          rawQuery: 'q',
          referenceDate: refDate,
        ),
        isNull,
      );
    });
  });

  group('ObservingQueryService', () {
    const ObservingQueryService service = ObservingQueryService();

    test('resolves rule-parsed query without calling AI or Nominatim when saved site matches', () async {
      final _FakeTransport transport = _FakeTransport(
        (_) async => const ClaudeHttpResponse(
          statusCode: 200,
          headers: <String, String>{},
          body: '{}',
        ),
      );
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(
        SecureStorageKeys.claudeApiKey,
        'sk-ant-test-key-1234567890',
      );
      final ClaudeClient aiClient = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );
      int nominatimCalls = 0;
      final NominatimPlaceSearch places = NominatimPlaceSearch(
        get: (Uri uri, Map<String, String> headers) async {
          nominatimCalls++;
          return (status: 200, body: '[]');
        },
        wait: (_) async {},
      );

      final ResolvedObservingQuery res = await service.resolve(
        rawQuery: '這週末在台北拍星雲',
        referenceDate: refDate,
        siteBook: SiteBook(
          sites: <ObservingSite>[taipei],
          selectedId: taipei.id,
        ),
        languageTag: 'zh-TW',
        aiLanguage: AiPromptLanguage.zhTw,
        newSiteId: () => 'new-1',
        placeSearch: places,
        aiClient: aiClient,
        hasAiKey: true,
      );

      expect(res.status, QueryResolutionStatus.resolved);
      expect(res.parsed.source, ParseSource.rules);
      expect(res.parsed.date, const LocalDate(2026, 12, 19));
      expect(res.parsed.category, TargetCategory.nebula);
      expect(res.resolvedSite?.id, taipei.id);
      expect(res.placeSource, PlaceResolutionSource.savedSite);
      expect(transport.calls, 0);
      expect(nominatimCalls, 0);
    });

    test(
      'looks up unknown place via Nominatim and resolves time zone',
      () async {
        final NominatimPlaceSearch places = NominatimPlaceSearch(
          get: (Uri uri, Map<String, String> headers) async {
            expect(uri.queryParameters['q'], '合歡山');
            return (
              status: 200,
              body: jsonEncode(<Map<String, Object?>>[
                <String, Object?>{
                  'display_name': '合歡山, 仁愛鄉, 南投縣, 台灣',
                  'lat': '24.1425',
                  'lon': '121.2756',
                  'class': 'natural',
                  'type': 'peak',
                },
              ]),
            );
          },
          wait: (_) async {},
        );

        final ResolvedObservingQuery res = await service.resolve(
          rawQuery: '下週六在合歡山拍星雲',
          referenceDate: refDate,
          siteBook: SiteBook(
            sites: <ObservingSite>[taipei],
            selectedId: taipei.id,
          ),
          languageTag: 'zh-TW',
          aiLanguage: AiPromptLanguage.zhTw,
          newSiteId: () => 'site-hehuan',
          placeSearch: places,
        );

        expect(res.status, QueryResolutionStatus.resolved);
        expect(res.parsed.date, const LocalDate(2026, 12, 26));
        expect(res.parsed.category, TargetCategory.nebula);
        expect(res.placeSource, PlaceResolutionSource.nominatim);
        expect(res.resolvedSite, isNotNull);
        expect(res.resolvedSite!.id, 'site-hehuan');
        expect(res.resolvedSite!.name, '合歡山');
        expect(res.resolvedSite!.latitudeDeg, closeTo(24.1425, 1e-4));
        expect(res.resolvedSite!.longitudeDeg, closeTo(121.2756, 1e-4));
      },
    );

    test('reports placeNotFound and placeSearchFailed gracefully', () async {
      final NominatimPlaceSearch emptyPlaces = NominatimPlaceSearch(
        get: (_, _) async => (status: 200, body: '[]'),
        wait: (_) async {},
      );
      final ResolvedObservingQuery notFound = await service.resolve(
        rawQuery: '今晚在無名秘境拍星雲',
        referenceDate: refDate,
        siteBook: SiteBook(),
        languageTag: 'zh-TW',
        aiLanguage: AiPromptLanguage.zhTw,
        newSiteId: () => 'id-1',
        placeSearch: emptyPlaces,
      );
      expect(notFound.status, QueryResolutionStatus.placeNotFound);
      expect(notFound.unresolvedPlaceName, '無名秘境');
      expect(notFound.parsed.date, refDate);
      expect(notFound.parsed.category, TargetCategory.nebula);

      final NominatimPlaceSearch failingPlaces = NominatimPlaceSearch(
        get: (_, _) async => (status: 429, body: 'Too Many Requests'),
        wait: (_) async {},
      );
      final ResolvedObservingQuery failed = await service.resolve(
        rawQuery: 'tonight at UnknownPeak',
        referenceDate: refDate,
        siteBook: SiteBook(),
        languageTag: 'en',
        aiLanguage: AiPromptLanguage.en,
        newSiteId: () => 'id-2',
        placeSearch: failingPlaces,
      );
      expect(failed.status, QueryResolutionStatus.placeSearchFailed);
      expect(failed.unresolvedPlaceName, 'UnknownPeak');
    });

    test('falls back to Claude AI when rules cannot parse and omits saved site data from prompt', () async {
      final _FakeTransport transport = _FakeTransport(
        (_) async => ClaudeHttpResponse(
          statusCode: 200,
          headers: const <String, String>{},
          body: _claudeMessageJson(
            '{"date":"2026-12-24","time_of_day":"night",'
            '"module":"night_sky","place_name":null,"category":"cluster"}',
          ),
        ),
      );
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(
        SecureStorageKeys.claudeApiKey,
        'sk-ant-test-key-1234567890',
      );
      final ClaudeClient aiClient = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );

      final ResolvedObservingQuery res = await service.resolve(
        rawQuery: 'Christmas Eve open clusters',
        referenceDate: refDate,
        siteBook: SiteBook(
          sites: <ObservingSite>[
            ObservingSite(
              id: 'secret',
              name: 'SecretBackyard',
              latitudeDeg: 25.12345,
              longitudeDeg: 121.65432,
              elevationM: 100,
              timeZoneId: 'Asia/Taipei',
            ),
          ],
          selectedId: 'secret',
        ),
        languageTag: 'en',
        aiLanguage: AiPromptLanguage.en,
        newSiteId: () => 'id-3',
        aiClient: aiClient,
        hasAiKey: true,
      );

      expect(transport.calls, 1);
      // Privacy check: saved site name and coordinates must never be sent.
      expect(transport.lastBody, isNot(contains('SecretBackyard')));
      expect(transport.lastBody, isNot(contains('25.12345')));
      expect(res.status, QueryResolutionStatus.resolved);
      expect(res.parsed.source, ParseSource.ai);
      expect(res.parsed.date, const LocalDate(2026, 12, 24));
      expect(res.parsed.category, TargetCategory.cluster);
    });

    test(
      'returns unrecognized without AI key and aiFailed when AI call errors',
      () async {
        final ResolvedObservingQuery noKey = await service.resolve(
          rawQuery: 'Christmas Eve stargazing',
          referenceDate: refDate,
          siteBook: SiteBook(),
          languageTag: 'en',
          aiLanguage: AiPromptLanguage.en,
          newSiteId: () => 'id-4',
        );
        expect(noKey.status, QueryResolutionStatus.unrecognized);

        final _FakeTransport failingTransport = _FakeTransport(
          (_) async => const ClaudeHttpResponse(
            statusCode: 503,
            headers: <String, String>{},
            body: '{}',
          ),
        );
        final MemorySecureStorage storage = MemorySecureStorage();
        await storage.write(
          SecureStorageKeys.claudeApiKey,
          'sk-ant-test-key-1234567890',
        );
        final ClaudeClient aiClient = ClaudeClient(
          secureStorage: storage,
          transport: failingTransport,
        );

        final ResolvedObservingQuery aiErr = await service.resolve(
          rawQuery: 'Christmas Eve stargazing',
          referenceDate: refDate,
          siteBook: SiteBook(),
          languageTag: 'en',
          aiLanguage: AiPromptLanguage.en,
          newSiteId: () => 'id-5',
          aiClient: aiClient,
          hasAiKey: true,
        );
        expect(aiErr.status, QueryResolutionStatus.aiFailed);
      },
    );
  });
}
