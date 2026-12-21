import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/events.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/place_search.dart' show HttpReply;
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/features/events/events_page.dart';
import 'package:star_note/features/events/satellite_controller.dart';
import 'package:star_note/features/events/satellite_passes_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

final ObservingSite _taipei = ObservingSite(
  id: 'taipei',
  name: 'Taipei',
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  elevationM: 20,
  timeZoneId: 'Asia/Taipei',
);

String _fixChecksum(String line) {
  final String body = line.substring(0, 68);
  int sum = 0;
  for (int i = 0; i < 68; i++) {
    final int code = body.codeUnitAt(i);
    if (code >= 48 && code <= 57) {
      sum += code - 48;
    } else if (code == 45) {
      sum += 1;
    }
  }
  return '$body${sum % 10}';
}

final Tle _issTle = TleParser.parse(
  _fixChecksum(
    '1 25544U 98067A   26165.50000000  .00016717  00000+0  29980-3 0  9990',
  ),
  _fixChecksum(
    '2 25544  51.6416 247.4627 0006703 130.5360 325.0288 15.50120000456780',
  ),
  name: 'ISS (ZARYA)',
);

final Tle _hstTle = TleParser.parse(
  _fixChecksum(
    '1 20580U 90037B   26165.50000000  .00001820  00000+0  85200-4 0  9990',
  ),
  _fixChecksum(
    '2 20580  28.4690  45.1200 0002850 210.4500 149.6100 15.13450000789010',
  ),
  name: 'HST',
);

List<SatellitePass> _samplePasses({double tleAgeDays = 1.2}) {
  final DateTime rise1 = DateTime.utc(2026, 6, 15, 11, 40);
  final DateTime max1 = DateTime.utc(2026, 6, 15, 11, 43);
  final DateTime set1 = DateTime.utc(2026, 6, 15, 11, 46);
  final List<SatellitePassSample> samples1 = <SatellitePassSample>[
    SatellitePassSample(
      timeUtc: rise1,
      azimuthDeg: 225,
      elevationDeg: 10,
      rangeKm: 1350,
      sunlit: true,
    ),
    SatellitePassSample(
      timeUtc: max1,
      azimuthDeg: 315,
      elevationDeg: 68,
      rangeKm: 450,
      sunlit: true,
    ),
    SatellitePassSample(
      timeUtc: set1,
      azimuthDeg: 45,
      elevationDeg: 10,
      rangeKm: 1340,
      sunlit: false,
    ),
  ];

  final DateTime rise2 = DateTime.utc(2026, 6, 15, 12, 10);
  final DateTime max2 = DateTime.utc(2026, 6, 15, 12, 13);
  final DateTime set2 = DateTime.utc(2026, 6, 15, 12, 16);
  return <SatellitePass>[
    SatellitePass(
      noradId: 25544,
      name: 'ISS (ZARYA)',
      isStation: true,
      riseTimeUtc: rise1,
      riseAzimuthDeg: 225,
      maxTimeUtc: max1,
      maxAzimuthDeg: 315,
      maxElevationDeg: 68.4,
      maxRangeKm: 450,
      setTimeUtc: set1,
      setAzimuthDeg: 45,
      isVisible: true,
      visibleStartUtc: rise1,
      visibleEndUtc: max1.add(const Duration(minutes: 2)),
      peakMagnitude: -3.4,
      sunElevationAtPeakDeg: -14.2,
      tleAgeDays: tleAgeDays,
      samples: samples1,
    ),
    SatellitePass(
      noradId: 20580,
      name: 'HST',
      isStation: false,
      riseTimeUtc: rise2,
      riseAzimuthDeg: 260,
      maxTimeUtc: max2,
      maxAzimuthDeg: 180,
      maxElevationDeg: 32.0,
      maxRangeKm: 820,
      setTimeUtc: set2,
      setAzimuthDeg: 105,
      isVisible: true,
      visibleStartUtc: rise2,
      visibleEndUtc: set2,
      peakMagnitude: 2.6,
      sunElevationAtPeakDeg: -18.0,
      tleAgeDays: tleAgeDays,
      samples: <SatellitePassSample>[
        SatellitePassSample(
          timeUtc: rise2,
          azimuthDeg: 260,
          elevationDeg: 10,
          rangeKm: 1500,
          sunlit: true,
        ),
        SatellitePassSample(
          timeUtc: max2,
          azimuthDeg: 180,
          elevationDeg: 32,
          rangeKm: 820,
          sunlit: true,
        ),
        SatellitePassSample(
          timeUtc: set2,
          azimuthDeg: 105,
          elevationDeg: 10,
          rangeKm: 1500,
          sunlit: true,
        ),
      ],
    ),
  ];
}

SatelliteController _makeController({
  DateTime? fetchedAtUtc,
  DateTime? nowUtc,
  List<SatellitePass>? passes,
  bool offline = false,
}) {
  final DateTime clockNow = nowUtc ?? DateTime.utc(2026, 6, 15, 10);
  final TleCatalog? cached = fetchedAtUtc == null
      ? null
      : TleCatalog(
          fetchedAtUtc: fetchedAtUtc,
          satellites: <Tle>[_issTle, _hstTle],
        );

  Future<HttpReply> fakeGet(Uri uri, Map<String, String> headers) {
    if (offline) {
      return Future<HttpReply>.error(const SocketException('offline'));
    }
    return Future<HttpReply>.value((
      status: 200,
      body:
          'ISS (ZARYA)\n${_issTle.line1}\n${_issTle.line2}\n'
          'HST\n${_hstTle.line1}\n${_hstTle.line2}\n',
    ));
  }

  return SatelliteController(
    service: CelesTrakService(
      get: fakeGet,
      cacheStore: MemoryTleCacheStore(cached),
      clock: () => clockNow,
    ),
    passCompute: ({
      required List<Tle> catalog,
      required Observer observer,
      required DateTime fromUtc,
      required Duration horizon,
      required bool visibleOnly,
      HorizonProfile? horizonProfile,
    }) async => passes ?? _samplePasses(),
  );
}

Future<SiteController> _loadedSites() async {
  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_taipei], selectedId: _taipei.id),
    ),
  );
  await sites.load();
  return sites;
}

void main() {
  testWidgets(
    'lists passes, filters by station/bright, and expands sky-track detail',
    (WidgetTester tester) async {
      final SiteController sites = await _loadedSites();
      final SatelliteController satCtrl = _makeController(
        fetchedAtUtc: DateTime.utc(2026, 6, 15, 9),
      );
      addTearDown(() {
        sites.dispose();
        satCtrl.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          satelliteController: satCtrl,
          home: SatellitePassesPage(now: DateTime.utc(2026, 6, 15, 10)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ISS (ZARYA)'), findsOneWidget);
      expect(find.text('HST'), findsOneWidget);
      expect(find.text('-3.4 mag'), findsOneWidget);

      // Filter to Stations only -> HST hidden, ISS remains.
      await tester.tap(
        find.byKey(const ValueKey<String>('sat-filter-stations')),
      );
      await tester.pumpAndSettle();
      expect(find.text('ISS (ZARYA)'), findsOneWidget);
      expect(find.text('HST'), findsNothing);

      // Filter to Bright <= 2m -> ISS (-3.4) visible, HST (2.6) hidden.
      await tester.tap(find.byKey(const ValueKey<String>('sat-filter-bright')));
      await tester.pumpAndSettle();
      expect(find.text('ISS (ZARYA)'), findsOneWidget);
      expect(find.text('HST'), findsNothing);

      // Expand ISS row -> shows rise/max/set, slant range, and polar track legend.
      await tester.tap(find.text('ISS (ZARYA)'));
      await tester.pumpAndSettle();
      expect(find.text('Rise'), findsOneWidget);
      expect(find.text('Highest'), findsOneWidget);
      expect(find.text('Set'), findsOneWidget);
      expect(find.textContaining('450 km'), findsOneWidget);
      expect(find.textContaining('Solid: visible'), findsOneWidget);
      expect(find.textContaining('blocked by horizon'), findsOneWidget);
    },
  );

  testWidgets('shows offline empty state when uncached and offline', (
    WidgetTester tester,
  ) async {
    final SiteController sites = await _loadedSites();
    final SatelliteController satCtrl = _makeController(offline: true);
    addTearDown(() {
      sites.dispose();
      satCtrl.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        siteController: sites,
        satelliteController: satCtrl,
        home: SatellitePassesPage(now: DateTime.utc(2026, 6, 15, 10)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Orbital elements not downloaded'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('satellites-retry')),
      findsOneWidget,
    );
  });

  testWidgets(
    'shows stale TLE warning when orbital elements exceed 7 days old',
    (WidgetTester tester) async {
      final SiteController sites = await _loadedSites();
      // TLE epoch is 2026-06-14 12:00 UTC; set now to 2026-06-25 -> > 10 days old.
      final DateTime lateNow = DateTime.utc(2026, 6, 25, 12);
      final SatelliteController satCtrl = _makeController(
        fetchedAtUtc: DateTime.utc(2026, 6, 15),
        nowUtc: lateNow,
        offline: true,
        passes: _samplePasses(tleAgeDays: 11.0),
      );
      addTearDown(() {
        sites.dispose();
        satCtrl.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          siteController: sites,
          satelliteController: satCtrl,
          home: SatellitePassesPage(now: lateNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('days old'), findsOneWidget);
      expect(find.text('Offline cache'), findsOneWidget);
    },
  );

  testWidgets('EventsPage entry card navigates to SatellitePassesPage', (
    WidgetTester tester,
  ) async {
    final SiteController sites = await _loadedSites();
    final SatelliteController satCtrl = _makeController(
      fetchedAtUtc: DateTime.utc(2026, 6, 15, 9),
    );
    addTearDown(() {
      sites.dispose();
      satCtrl.dispose();
    });

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        siteController: sites,
        satelliteController: satCtrl,
        home: EventsPage(
          now: DateTime.utc(2026, 6, 15, 10),
          loader: (Observer obs, DateTime from, Duration h, _) async =>
              CelestialEventsBundle(
                observer: obs,
                fromUtc: from,
                toUtc: from.add(h),
                meteorShowers: const <MeteorShowerEvent>[],
                lunarConjunctions: const <ConjunctionEvent>[],
                planetaryConjunctions: const <ConjunctionEvent>[],
                oppositions: const <OppositionEvent>[],
                maxElongations: const <MaxElongationEvent>[],
                lunarOccultations: const <LunarOccultationEvent>[],
                lunarEclipses: const <LunarEclipseEvent>[],
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder btn = find.byKey(
      const ValueKey<String>('events-open-satellites'),
    );
    expect(btn, findsOneWidget);
    await tester.tap(btn);
    await tester.pumpAndSettle();

    expect(find.byType(SatellitePassesPage), findsOneWidget);
    expect(find.text('ISS (ZARYA)'), findsOneWidget);
  });

  testWidgets(
    '360dp phone at 145% text scale and 1440px desktop have zero overflow',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[
        Locale('zh', 'TW'),
        Locale('en'),
      ]) {
        for (final Size size in const <Size>[Size(360, 800), Size(1440, 900)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final SiteController sites = await _loadedSites();
          final SatelliteController satCtrl = _makeController(
            fetchedAtUtc: DateTime.utc(2026, 6, 15, 9),
          );
          final DisplayController display = DisplayController(
            MemoryDisplayStore(),
            const DisplaySettings(textSize: TextSizeMode.extraLarge),
          );

          await tester.pumpWidget(
            StarNoteApp(
              key: UniqueKey(),
              localeController: LocaleController(locale),
              displayController: display,
              siteController: sites,
              satelliteController: satCtrl,
              home: SatellitePassesPage(now: DateTime.utc(2026, 6, 15, 10)),
            ),
          );
          await tester.pumpAndSettle();

          // Expand first row so polar chart + ledger are also checked.
          await tester.tap(find.text('ISS (ZARYA)'));
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow at $size ($locale)',
          );

          await tester.pumpWidget(const SizedBox.shrink());
          sites.dispose();
          satCtrl.dispose();
          display.dispose();
        }
      }
    },
  );

  testWidgets('red-light mode emits zero non-zero green or blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final SiteController sites = await _loadedSites();
    final SatelliteController satCtrl = _makeController(
      fetchedAtUtc: DateTime.utc(2026, 6, 15, 9),
    );
    final DisplayController display = DisplayController(
      MemoryDisplayStore(),
      const DisplaySettings(appearance: Appearance.red),
    );
    addTearDown(() {
      sites.dispose();
      satCtrl.dispose();
      display.dispose();
    });

    final GlobalKey boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          displayController: display,
          siteController: sites,
          satelliteController: satCtrl,
          home: SatellitePassesPage(now: DateTime.utc(2026, 6, 15, 10)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Expand ISS row so polar sky-track CustomPainter is rendered too.
    await tester.tap(find.text('ISS (ZARYA)'));
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ByteData? data = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await boundary.toImage();
      try {
        return await image.toByteData();
      } finally {
        image.dispose();
      }
    });
    expect(data, isNotNull);

    int badPixels = 0;
    for (int i = 0; i < data!.lengthInBytes; i += 4) {
      final int g = data.getUint8(i + 1);
      final int b = data.getUint8(i + 2);
      if (g != 0 || b != 0) {
        badPixels += 1;
      }
    }
    expect(badPixels, 0, reason: 'Red-light mode must have zero G/B pixels');
  });

  testWidgets(
    'Traditional Chinese detail view uses localized compass directions, not Latin abbreviations',
    (WidgetTester tester) async {
      final SiteController sites = await _loadedSites();
      final SatelliteController satCtrl = _makeController(
        fetchedAtUtc: DateTime.utc(2026, 6, 15, 9),
      );
      addTearDown(() {
        sites.dispose();
        satCtrl.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('zh', 'TW')),
          siteController: sites,
          satelliteController: satCtrl,
          home: SatellitePassesPage(now: DateTime.utc(2026, 6, 15, 10)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('ISS (ZARYA)'));
      await tester.pumpAndSettle();

      // ISS sample azimuths are 225° (西南方), 315° (西北方, shown in both row & detail), 45° (東北方).
      expect(find.textContaining('西南方'), findsOneWidget);
      expect(find.textContaining('西北方'), findsNWidgets(2));
      expect(find.textContaining('東北方'), findsOneWidget);
      expect(find.textContaining('225° SW'), findsNothing);
      expect(find.textContaining('315° NW'), findsNothing);
      expect(find.textContaining('45° NE'), findsNothing);
      expect(find.textContaining('NNE'), findsNothing);
      expect(find.textContaining('遮蔽'), findsOneWidget);
    },
  );

  group('SatelliteController lifecycle & error resilience', () {
    test(
      'auto-refreshes TLEs after cacheTtl expires during long-running session',
      () async {
        int httpCalls = 0;
        DateTime now = DateTime.utc(2026, 6, 15, 10);

        Future<HttpReply> fakeGet(Uri uri, Map<String, String> headers) async {
          httpCalls += 1;
          return (
            status: 200,
            body: 'ISS (ZARYA)\n${_issTle.line1}\n${_issTle.line2}\n',
          );
        }

        final SatelliteController ctrl = SatelliteController(
          service: CelesTrakService(
            get: fakeGet,
            cacheStore: MemoryTleCacheStore(),
            clock: () => now,
          ),
          passCompute: ({
            required List<Tle> catalog,
            required Observer observer,
            required DateTime fromUtc,
            required Duration horizon,
            required bool visibleOnly,
            HorizonProfile? horizonProfile,
          }) async => _samplePasses(),
        );
        addTearDown(ctrl.dispose);

        await ctrl.ensureLoaded(
          site: _taipei,
          nowUtc: now,
          horizonDays: 3,
          visibleOnly: true,
        );
        expect(httpCalls, 2);
        expect(ctrl.value.catalog!.fetchedAtUtc, now);

        // 1 hour later (within 6h TTL): no network call.
        now = now.add(const Duration(hours: 1));
        await ctrl.ensureLoaded(
          site: _taipei,
          nowUtc: now,
          horizonDays: 3,
          visibleOnly: true,
        );
        expect(httpCalls, 2);

        // 7 hours after initial fetch (> 6h TTL): automatically refreshes.
        now = now.add(const Duration(hours: 6));
        await ctrl.ensureLoaded(
          site: _taipei,
          nowUtc: now,
          horizonDays: 3,
          visibleOnly: true,
        );
        expect(httpCalls, 4);
        expect(ctrl.value.catalog!.fetchedAtUtc, now);
      },
    );

    test('recomputes immediately when site coordinates change within same time bucket', () async {
      int computeCalls = 0;
      final DateTime now = DateTime.utc(2026, 6, 15, 10);
      final SatelliteController ctrl = SatelliteController(
        service: CelesTrakService(
          cacheStore: MemoryTleCacheStore(
            TleCatalog(fetchedAtUtc: now, satellites: <Tle>[_issTle]),
          ),
          clock: () => now,
        ),
        passCompute:
            ({
              required List<Tle> catalog,
              required Observer observer,
              required DateTime fromUtc,
              required Duration horizon,
              required bool visibleOnly,
              HorizonProfile? horizonProfile,
            }) async {
              computeCalls += 1;
              return _samplePasses();
            },
      );
      addTearDown(ctrl.dispose);

      await ctrl.ensureLoaded(
        site: _taipei,
        nowUtc: now,
        horizonDays: 3,
        visibleOnly: true,
      );
      expect(computeCalls, 1);

      // Same site id and timestamp, different coordinates -> must recompute.
      final ObservingSite moved = ObservingSite(
        id: _taipei.id,
        name: _taipei.name,
        latitudeDeg: 24.1477,
        longitudeDeg: 120.6736,
        elevationM: 100,
        timeZoneId: _taipei.timeZoneId,
      );
      await ctrl.ensureLoaded(
        site: moved,
        nowUtc: now,
        horizonDays: 3,
        visibleOnly: true,
      );
      expect(computeCalls, 2);
    });

    test('recovers computingPasses flag and preserves previous passes when isolate throws', () async {
      bool shouldThrow = false;
      final DateTime now = DateTime.utc(2026, 6, 15, 10);
      final SatelliteController ctrl = SatelliteController(
        service: CelesTrakService(
          cacheStore: MemoryTleCacheStore(
            TleCatalog(fetchedAtUtc: now, satellites: <Tle>[_issTle]),
          ),
          clock: () => now,
        ),
        passCompute:
            ({
              required List<Tle> catalog,
              required Observer observer,
              required DateTime fromUtc,
              required Duration horizon,
              required bool visibleOnly,
              HorizonProfile? horizonProfile,
            }) async {
              if (shouldThrow) {
                throw StateError('simulated isolate failure');
              }
              return _samplePasses();
            },
      );
      addTearDown(ctrl.dispose);

      await ctrl.ensureLoaded(
        site: _taipei,
        nowUtc: now,
        horizonDays: 3,
        visibleOnly: true,
      );
      expect(ctrl.value.passes.length, 2);
      expect(ctrl.value.computingPasses, isFalse);

      shouldThrow = true;
      await ctrl.ensureLoaded(
        site: _taipei,
        nowUtc: now,
        horizonDays: 7,
        visibleOnly: true,
      );
      expect(ctrl.value.computingPasses, isFalse);
      expect(ctrl.value.passes.length, 2);
    });
  });
}
