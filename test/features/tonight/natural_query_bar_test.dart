import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/place_search.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/ai/ai_controller.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/spectrum/spectrum_controller.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeTonightDataSource implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async => <CatalogCandidate>[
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

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

class _FakeClaudeTransport implements ClaudeHttpTransport {
  _FakeClaudeTransport(this.replyText);

  final String replyText;
  int calls = 0;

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
    return ClaudeHttpResponse(
      statusCode: 200,
      headers: const <String, String>{},
      body: jsonEncode(<String, Object?>{
        'id': 'msg_nlp',
        'type': 'message',
        'role': 'assistant',
        'model': ClaudeModels.fastModel,
        'content': <Map<String, Object?>>[
          <String, Object?>{'type': 'text', 'text': replyText},
        ],
        'stop_reason': 'end_turn',
      }),
    );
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

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  // 2026-12-16 12:00 UTC = 2026-12-16 20:00 Asia/Taipei (Wednesday).
  final DateTime pinnedNow = DateTime.utc(2026, 12, 16, 12);

  final ObservingSite taipei = ObservingSite(
    id: 'site-taipei',
    name: '台北',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
    timeZoneId: 'Asia/Taipei',
  );

  Future<
    ({
      SiteController sites,
      TonightController tonight,
      SolarController solar,
      SpectrumController spectrum,
    })
  >
  pumpHome(
    WidgetTester tester, {
    Locale locale = const Locale.fromSubtags(
      languageCode: 'zh',
      countryCode: 'TW',
    ),
    Size surfaceSize = const Size(1440, 900),
    DisplaySettings displaySettings = const DisplaySettings(),
    NominatimPlaceSearch? placeSearch,
    AiController? aiController,
    DateTime? nowUtc,
    Key? boundaryKey,
  }) async {
    final DateTime effectiveNow = nowUtc ?? pinnedNow;
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[taipei], selectedId: taipei.id),
      ),
    );
    await sites.load();

    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(
        EquipmentBook(
          profiles: <EquipmentProfile>[
            EquipmentProfile(
              id: 'eq-1',
              name: '80mm',
              opticsKind: OpticsKind.telescope,
              apertureMm: 80,
            ),
          ],
          selectedId: 'eq-1',
        ),
      ),
    );
    await equipment.load();

    final TonightController tonight = TonightController(
      dataSource: _FakeTonightDataSource(),
      clock: () => effectiveNow,
      useIsolate: false,
    );
    final SolarController solar = SolarController(clock: () => effectiveNow);
    final SpectrumController spectrum = SpectrumController(
      clock: () => effectiveNow,
      useIsolate: false,
    );
    final DisplayController display = DisplayController(null, displaySettings);
    final LocaleController localeCtrl = LocaleController(locale);

    Widget app = StarNoteApp(
      localeController: localeCtrl,
      displayController: display,
      siteController: sites,
      equipmentController: equipment,
      tonightController: tonight,
      solarController: solar,
      spectrumController: spectrum,
      aiController: aiController,
      timeZones: TimeZoneGridSource(
        () => Future<TimeZoneGrid>.error(UnsupportedError('test-nautical')),
      ),
      placeSearch:
          placeSearch ??
          NominatimPlaceSearch(
            get: (_, _) async => (status: 200, body: '[]'),
            wait: (_) async {},
          ),
      home: AppShell(
        tonightController: tonight,
        now: effectiveNow,
        liveNow: false,
      ),
    );
    if (boundaryKey != null) {
      app = RepaintBoundary(key: boundaryKey, child: app);
    }

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    return (sites: sites, tonight: tonight, solar: solar, spectrum: spectrum);
  }

  testWidgets(
    'requires explicit confirmation before saving Nominatim place and shows privacy note',
    (WidgetTester tester) async {
      final NominatimPlaceSearch places = NominatimPlaceSearch(
        get: (Uri uri, Map<String, String> _) async {
          return (
            status: 200,
            body: jsonEncode(<Map<String, Object?>>[
              <String, Object?>{
                'display_name': '合歡山, 仁愛鄉, 南投縣',
                'lat': '24.1425',
                'lon': '121.2756',
              },
            ]),
          );
        },
        wait: (_) async {},
      );

      final ctx = await pumpHome(tester, placeSearch: places);

      // Privacy notice is visible below the input bar before submission.
      expect(
        find.byKey(const ValueKey<String>('nlp-query-privacy-note')),
        findsOneWidget,
      );
      expect(find.textContaining('OpenStreetMap'), findsOneWidget);
      expect(ctx.sites.value.sites.length, 1);

      await tester.enterText(
        find.byKey(const ValueKey<String>('nlp-query-input')),
        '下週六在合歡山拍星雲',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('nlp-query-submit')));
      await tester.pumpAndSettle();

      // Date and category apply immediately, but SiteBook is untouched until
      // the user confirms the Nominatim result.
      expect(ctx.tonight.value.eveningDate, const LocalDate(2026, 12, 26));
      expect(ctx.tonight.value.category, TargetCategory.nebula);
      expect(ctx.sites.value.sites.length, 1);
      expect(ctx.sites.value.selected?.name, '台北');
      expect(
        find.byKey(const ValueKey<String>('nlp-query-feedback')),
        findsOneWidget,
      );
      final Finder confirmBtn = find.byKey(
        const ValueKey<String>('nlp-query-confirm-site'),
      );
      expect(confirmBtn, findsOneWidget);
      // Required OSM attribution is displayed on the confirmation button.
      expect(find.textContaining('© OpenStreetMap'), findsOneWidget);

      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(ctx.sites.value.sites.length, 2);
      expect(ctx.sites.value.selected?.name, '合歡山');
      expect(confirmBtn, findsNothing);
    },
  );

  testWidgets('uses local calendar date at 02:00 local time for "今天白天看太陽"', (
    WidgetTester tester,
  ) async {
    // 2026-12-16 18:00 UTC = 2026-12-17 02:00 Asia/Taipei.
    final DateTime afterMidnightUtc = DateTime.utc(2026, 12, 16, 18);
    final ctx = await pumpHome(tester, nowUtc: afterMidnightUtc);

    await tester.enterText(
      find.byKey(const ValueKey<String>('nlp-query-input')),
      '今天白天看太陽',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('nlp-query-submit')));
    await tester.pumpAndSettle();

    expect(ctx.solar.value.localDate, DateTime.utc(2026, 12, 17));
  });

  testWidgets(
    'routes daytime solar query to Solar section with SolarSafetyGate intact',
    (WidgetTester tester) async {
      final ctx = await pumpHome(tester);

      await tester.enterText(
        find.byKey(const ValueKey<String>('nlp-query-input')),
        '明天白天看太陽',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('nlp-query-submit')));
      await tester.pumpAndSettle();

      expect(ctx.solar.value.localDate, DateTime.utc(2026, 12, 17));
      // Unacknowledged safety gate must still be enforced on SolarPage.
      expect(ctx.solar.value.safetyAcknowledged, isFalse);
      expect(
        find.byKey(const ValueKey<String>('solar-safety-checkbox')),
        findsOneWidget,
      );
    },
  );

  testWidgets('falls back to AI when configured and tags AI result', (
    WidgetTester tester,
  ) async {
    final MemorySecureStorage storage = MemorySecureStorage();
    await storage.write(
      SecureStorageKeys.claudeApiKey,
      'sk-ant-test-key-1234567890',
    );
    final _FakeClaudeTransport transport = _FakeClaudeTransport(
      '{"date":"2026-12-24","time_of_day":"night","module":"night_sky","category":"galaxy"}',
    );
    final AiController ai = AiController(
      secureStorage: storage,
      transport: transport,
    );
    await ai.load();

    final ctx = await pumpHome(
      tester,
      locale: const Locale('en'),
      aiController: ai,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('nlp-query-input')),
      'Christmas Eve galaxies',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('nlp-query-submit')));
    await tester.pumpAndSettle();

    expect(transport.calls, 1);
    expect(ctx.tonight.value.eveningDate, const LocalDate(2026, 12, 24));
    expect(ctx.tonight.value.category, TargetCategory.galaxy);
    expect(
      find.byKey(const ValueKey<String>('nlp-query-ai-tag')),
      findsOneWidget,
    );
  });

  testWidgets('shows unrecognized notice cleanly without AI key', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester, locale: const Locale('en'));

    await tester.enterText(
      find.byKey(const ValueKey<String>('nlp-query-input')),
      'when is the next meteor shower',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('nlp-query-submit')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nlp-query-feedback')),
      findsOneWidget,
    );
    expect(find.textContaining('Could not parse'), findsOneWidget);
  });

  testWidgets(
    'renders without overflow at 360dp / 145% text scale (zh-TW and en)',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[
        Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'),
        Locale('en'),
      ]) {
        await pumpHome(
          tester,
          locale: locale,
          surfaceSize: const Size(360, 800),
          displaySettings: const DisplaySettings(
            textSize: TextSizeMode.extraLarge,
          ),
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('nlp-query-input')),
          locale.languageCode == 'zh' ? '今晚拍星雲' : 'nebulae tonight',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('nlp-query-submit')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('nlp-query-feedback')),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('emits zero green/blue pixels in red-light mode', (
    WidgetTester tester,
  ) async {
    final GlobalKey boundaryKey = GlobalKey();
    await pumpHome(
      tester,
      surfaceSize: const Size(360, 800),
      displaySettings: const DisplaySettings(appearance: Appearance.red),
      boundaryKey: boundaryKey,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('nlp-query-input')),
      '今晚拍星雲',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('nlp-query-submit')));
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ByteData? rgba = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await boundary.toImage();
      try {
        return await image.toByteData();
      } finally {
        image.dispose();
      }
    });
    expect(rgba, isNotNull);
    final Uint8List bytes = rgba!.buffer.asUint8List();
    int nonRedPixels = 0;
    for (int i = 0; i < bytes.length; i += 4) {
      if (bytes[i + 1] != 0 || bytes[i + 2] != 0) {
        nonRedPixels++;
      }
    }
    expect(nonRedPixels, 0);
  });
}
