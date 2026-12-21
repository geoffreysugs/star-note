import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/minor_bodies/minor_bodies.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/events/minor_bodies_page.dart';
import 'package:star_note/features/events/minor_body_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

final ObservingSite _taipei = ObservingSite(
  id: 'taipei',
  name: 'Taipei',
  latitudeDeg: 25.0330,
  longitudeDeg: 121.5654,
  elevationM: 10,
  timeZoneId: 'Asia/Taipei',
);

const CometElements _comet12P = CometElements(
  id: 'comet:12P',
  designation: '12P',
  name: '12P/Pons-Brooks',
  perihelionJdTt: 2460421.6380,
  perihelionDistanceAu: 0.780791,
  eccentricity: 0.954516,
  argOfPerihelionDeg: 198.9866,
  ascendingNodeDeg: 255.8548,
  inclinationDeg: 74.1912,
  absMagnitude: 5.0,
  slopeParameter: 4.0,
);

const CometElements _nearSunComet = CometElements(
  id: 'comet:C/2026 X1',
  designation: 'C/2026 X1',
  name: 'C/2026 X1 (NearSun)',
  perihelionJdTt: 2461210.5,
  perihelionDistanceAu: 0.35,
  eccentricity: 1.0,
  argOfPerihelionDeg: 120.0,
  ascendingNodeDeg: 45.0,
  inclinationDeg: 35.0,
  absMagnitude: 4.5,
  slopeParameter: 4.0,
);

const AsteroidElements _ceres = AsteroidElements(
  id: 'asteroid:1',
  designation: '(1) Ceres',
  name: 'Ceres',
  epochJdTt: 2461191.5,
  meanAnomalyDeg: 142.35,
  argOfPerihelionDeg: 73.59769,
  ascendingNodeDeg: 80.30553,
  inclinationDeg: 10.59407,
  eccentricity: 0.0758228,
  semiMajorAxisAu: 2.7675059,
  absMagnitudeH: 3.34,
  slopeG: 0.12,
);

List<MinorBodyNightSummary> _sampleSummaries() => <MinorBodyNightSummary>[
  MinorBodyNightSummary(
    entry: const MinorBodyEntry.comet(_comet12P),
    ephemeris: MinorBodyEphemeris(
      timeUtc: DateTime.utc(2026, 6, 15, 16),
      j2000: const Equatorial(18.5, 22.4),
      horizontal: const Horizontal(170, 65),
      heliocentricAu: 1.25,
      geocentricAu: 0.85,
      phaseAngleDeg: 42.3,
      elongationDeg: 112.0,
      magnitude: 7.4,
    ),
    peakAltitudeDeg: 65.0,
    peakAzimuthDeg: 170.0,
    bestTimeUtc: DateTime.utc(2026, 6, 15, 16, 30),
    visibleHours: 5.5,
    aboveHorizon: true,
  ),
  MinorBodyNightSummary(
    entry: const MinorBodyEntry.asteroid(_ceres),
    ephemeris: MinorBodyEphemeris(
      timeUtc: DateTime.utc(2026, 6, 15, 16),
      j2000: const Equatorial(16.2, -18.5),
      horizontal: const Horizontal(190, 44),
      heliocentricAu: 2.65,
      geocentricAu: 1.72,
      phaseAngleDeg: 10.4,
      elongationDeg: 152.0,
      magnitude: 7.8,
    ),
    peakAltitudeDeg: 44.0,
    peakAzimuthDeg: 190.0,
    bestTimeUtc: DateTime.utc(2026, 6, 15, 15),
    visibleHours: 6.0,
    aboveHorizon: true,
  ),
  MinorBodyNightSummary(
    entry: const MinorBodyEntry.comet(_nearSunComet),
    ephemeris: MinorBodyEphemeris(
      timeUtc: DateTime.utc(2026, 6, 15, 16),
      j2000: const Equatorial(5.9, 20.0),
      horizontal: const Horizontal(290, 12),
      heliocentricAu: 0.42,
      geocentricAu: 1.15,
      phaseAngleDeg: 60.0,
      elongationDeg: 12.0,
      magnitude: 4.8,
    ),
    peakAltitudeDeg: 12.0,
    peakAzimuthDeg: 290.0,
    bestTimeUtc: DateTime.utc(2026, 6, 15, 11, 30),
    visibleHours: 0.5,
    aboveHorizon: true,
  ),
];

Future<SiteController> _loadedSites() async {
  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_taipei], selectedId: 'taipei'),
    ),
  );
  await sites.load();
  return sites;
}

MinorBodyController _makeController({
  DateTime? fetchedAtUtc,
  DateTime? nowUtc,
  bool offline = false,
  List<MinorBodyNightSummary>? summaries,
  PreferenceStore? preferences,
}) {
  final DateTime now = nowUtc ?? DateTime.utc(2026, 6, 15, 10);
  final MpcCatalog? cached = fetchedAtUtc == null
      ? null
      : MpcCatalog(
          fetchedAtUtc: fetchedAtUtc,
          comets: const <CometElements>[_comet12P, _nearSunComet],
          asteroids: const <AsteroidElements>[_ceres],
        );
  final MpcService service = MpcService(
    cacheStore: MemoryMpcCacheStore(cached),
    clock: () => now,
    httpGet: (_, _) async {
      if (offline) {
        throw const SocketException('offline');
      }
      return (status: 200, body: '');
    },
  );
  return MinorBodyController(
    service: service,
    preferences: preferences ?? MemoryPreferenceStore(),
    nightCompute:
        ({
          required List<MinorBodyEntry> entries,
          required ObservingSite site,
          required LocalDate eveningDate,
          required double maxMagnitude,
        }) async => (summaries ?? _sampleSummaries())
            .where((MinorBodyNightSummary s) => s.magnitude <= maxMagnitude)
            .toList(),
  );
}

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  testWidgets(
    'lists comets & asteroids, filters, expands details, warns near Sun, and pins to Tonight list',
    (WidgetTester tester) async {
      final SiteController sites = await _loadedSites();
      final MemoryPreferenceStore prefs = MemoryPreferenceStore();
      final MinorBodyController ctrl = _makeController(
        fetchedAtUtc: DateTime.utc(2026, 6, 15, 8),
        preferences: prefs,
      );
      addTearDown(() {
        sites.dispose();
        ctrl.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          minorBodyController: ctrl,
          home: MinorBodiesPage(now: DateTime.utc(2026, 6, 15, 10)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('12P/Pons-Brooks'), findsOneWidget);
      expect(find.text('Ceres'), findsOneWidget);
      expect(find.text('C/2026 X1 (NearSun)'), findsOneWidget);
      expect(find.textContaining('Within 12° of the Sun'), findsOneWidget);

      // Filter to Asteroids only -> Ceres remains, 12P hidden.
      await tester.tap(find.text('Asteroids'));
      await tester.pumpAndSettle();
      expect(find.text('Ceres'), findsOneWidget);
      expect(find.text('12P/Pons-Brooks'), findsNothing);

      // Pin Ceres to Tonight list and verify persistence.
      await tester.tap(find.text('Add to list'));
      await tester.pumpAndSettle();
      expect(find.text('In list'), findsOneWidget);
      expect(ctrl.value.pinnedBodies.map((MinorBodyEntry e) => e.id), <String>[
        'asteroid:1',
      ]);

      // Verify TonightPlanner.build integrates pinned minor bodies cleanly.
      final TonightPlan plan = TonightPlanner.build(
        site: _taipei,
        eveningDate: const LocalDate(2026, 6, 15),
        instrument: Instrument.telescope(apertureMm: 200),
        darkSky: SkyBrightness.fromBortle(4),
        candidates: const <CatalogCandidate>[],
        minorBodies: ctrl.value.pinnedBodies,
      );
      expect(
        plan.targets.any(
          (PlannedTarget t) =>
              t.candidate.id == 'asteroid:1' &&
              t.candidate.dsoType == 'Asteroid',
        ),
        isTrue,
      );

      // Expand Ceres row to verify J2000 RA/Dec & distances.
      await tester.tap(find.text('Ceres'));
      await tester.pumpAndSettle();
      expect(find.text('J2000 RA / Dec'), findsOneWidget);
      expect(find.text('2.65 AU'), findsOneWidget);
      expect(find.text('1.72 AU'), findsOneWidget);
    },
  );

  testWidgets('shows offline empty state when uncached and offline', (
    WidgetTester tester,
  ) async {
    final SiteController sites = await _loadedSites();
    final MinorBodyController ctrl = _makeController(offline: true);
    addTearDown(() {
      sites.dispose();
      ctrl.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        siteController: sites,
        minorBodyController: ctrl,
        home: MinorBodiesPage(now: DateTime.utc(2026, 6, 15, 10)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No orbital elements cached'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows stale warning when MPC elements are older than 30 days', (
    WidgetTester tester,
  ) async {
    final SiteController sites = await _loadedSites();
    final DateTime now = DateTime.utc(2026, 8, 1, 10);
    final MinorBodyController ctrl = _makeController(
      fetchedAtUtc: DateTime.utc(2026, 6, 15, 8),
      nowUtc: now,
      offline: true,
    );
    addTearDown(() {
      sites.dispose();
      ctrl.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        siteController: sites,
        minorBodyController: ctrl,
        home: MinorBodiesPage(now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('47 days old'), findsOneWidget);
  });

  testWidgets(
    '360dp mobile at 145% text scale and 1440px desktop render without overflow (zh-TW & en)',
    (WidgetTester tester) async {
      final SiteController sites = await _loadedSites();
      final MinorBodyController ctrl = _makeController(
        fetchedAtUtc: DateTime.utc(2026, 6, 15, 8),
      );
      addTearDown(() {
        sites.dispose();
        ctrl.dispose();
      });

      for (final Locale locale in const <Locale>[
        Locale('zh', 'TW'),
        Locale('en'),
      ]) {
        for (final ({Size size, TextSizeMode textSize}) cfg
            in const <({Size size, TextSizeMode textSize})>[
              (size: Size(360, 800), textSize: TextSizeMode.extraLarge),
              (size: Size(1440, 900), textSize: TextSizeMode.standard),
            ]) {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final DisplayController display = DisplayController(
            null,
            DisplaySettings(textSize: cfg.textSize),
          );
          addTearDown(display.dispose);

          await tester.pumpWidget(
            StarNoteApp(
              localeController: LocaleController(locale),
              displayController: display,
              siteController: sites,
              minorBodyController: ctrl,
              home: MinorBodiesPage(now: DateTime.utc(2026, 6, 15, 10)),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('red-light mode renders zero green and zero blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final SiteController sites = await _loadedSites();
    final MinorBodyController ctrl = _makeController(
      fetchedAtUtc: DateTime.utc(2026, 6, 15, 8),
    );
    final DisplayController display = DisplayController(
      null,
      const DisplaySettings(appearance: Appearance.red),
    );
    final GlobalKey boundaryKey = GlobalKey();
    addTearDown(() {
      sites.dispose();
      ctrl.dispose();
      display.dispose();
    });

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          displayController: display,
          siteController: sites,
          minorBodyController: ctrl,
          home: MinorBodiesPage(now: DateTime.utc(2026, 6, 15, 10)),
        ),
      ),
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

    final Uint8List data = bytes!.buffer.asUint8List();
    int nonRedPixels = 0;
    for (int i = 0; i < data.length; i += 4) {
      final int g = data[i + 1];
      final int b = data[i + 2];
      if (g != 0 || b != 0) {
        nonRedPixels += 1;
      }
    }
    expect(nonRedPixels, 0);
  });
}
