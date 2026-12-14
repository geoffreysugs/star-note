import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/solar/solar_altitude_chart.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/solar/solar_format.dart';
import 'package:star_note/features/solar/solar_page.dart';
import 'package:star_note/features/solar/solar_safety_gate_view.dart';
import 'package:star_note/l10n/generated/app_localizations_en.dart';
import 'package:star_note/l10n/generated/app_localizations_zh.dart';
import 'package:star_note/ui/theme/palette.dart';

/// Builds a valid 4×4 RGB PNG containing bright cyan, yellow, magenta, and
/// green pixels so red-light pixel tests prove [RedLightFilter] strips every
/// non-red channel from real reference imagery.
Future<Uint8List> _colorfulTestPng() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 8, 8),
    Paint()..color = const Color(0xFF00FFFF),
  );
  canvas.drawRect(
    const Rect.fromLTWH(8, 0, 8, 8),
    Paint()..color = const Color(0xFFFFFF00),
  );
  canvas.drawRect(
    const Rect.fromLTWH(0, 8, 8, 8),
    Paint()..color = const Color(0xFF00FF00),
  );
  canvas.drawRect(
    const Rect.fromLTWH(8, 8, 8, 8),
    Paint()..color = const Color(0xFF3366FF),
  );
  final ui.Image image = await recorder.endRecording().toImage(16, 16);
  final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

final ObservingSite _taipeiSite = ObservingSite(
  id: 'taipei',
  name: '台北陽明山',
  latitudeDeg: 25.166,
  longitudeDeg: 121.565,
  elevationM: 750,
  timeZoneId: 'Asia/Taipei',
);

final ObservingSite _tromsoSite = ObservingSite(
  id: 'tromso',
  name: 'Tromsø',
  latitudeDeg: 69.649,
  longitudeDeg: 18.955,
  elevationM: 50,
  timeZoneId: 'Europe/Berlin',
);

EquipmentProfile _profileWithFilters(
  String id,
  String name,
  Set<ObservingFilter> filters,
) => EquipmentProfile(
  id: id,
  name: name,
  opticsKind: OpticsKind.telescope,
  apertureMm: 102,
  focalLengthMm: 714,
  filters: filters,
);

final String _sampleRegionsJson = jsonEncode(<Map<String, Object?>>[
  <String, Object?>{
    'observed_date': '2026-06-21',
    'region': 3912,
    'location': 'N14E22',
    'area': 420,
    'number_spots': 18,
    'spot_class': 'Dki',
    'mag_class': 'Beta-Gamma',
    'c_flare_probability': 65,
    'm_flare_probability': 20,
    'x_flare_probability': 5,
  },
]);

final String _sampleFlaresJson = jsonEncode(<Map<String, Object?>>[
  <String, Object?>{
    'max_class': 'M1.4',
    'begin_time': '2026-06-21T02:10:00Z',
    'max_time': '2026-06-21T02:22:00Z',
    'end_time': '2026-06-21T02:35:00Z',
  },
]);

Future<String> _diskContentReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

SolarActivityService _liveActivityService(DateTime now) => SolarActivityService(
  clock: () => now,
  get: (Uri uri, Map<String, String> _) async {
    if (uri.path.contains('solar_regions')) {
      return (status: 200, body: _sampleRegionsJson);
    }
    return (status: 200, body: _sampleFlaresJson);
  },
);

SolarActivityService _offlineActivityService({
  required DateTime now,
  SolarActivitySnapshot? cached,
}) => SolarActivityService(
  clock: () => now,
  cacheStore: MemorySolarActivityCacheStore(cached),
  get: (Uri _, Map<String, String> _) async =>
      throw const SocketException('offline'),
);

SolarImageryService _liveImageryService(DateTime now, Uint8List pngBytes) =>
    SolarImageryService(
      clock: () => now,
      getBytes: (Uri _, Map<String, String> _) async =>
          (status: 200, bytes: pngBytes),
    );

SolarImageryService _offlineImageryService({
  required DateTime now,
  CachedSolarImage? cachedImage,
  String cachedId = 'sdo_hmi_continuum',
}) {
  final MemorySolarImageCacheStore store = MemorySolarImageCacheStore();
  if (cachedImage != null) {
    unawaited(store.save(cachedId, cachedImage));
  }
  return SolarImageryService(
    clock: () => now,
    cacheStore: store,
    getBytes: (Uri _, Map<String, String> _) async =>
        throw const SocketException('offline'),
  );
}

Future<void> _pumpSolarApp(
  WidgetTester tester, {
  required SolarController solarController,
  ObservingSite? site,
  EquipmentProfile? profile,
  Appearance appearance = Appearance.night,
  Locale locale = const Locale('en'),
  DateTime? now,
  Size surfaceSize = const Size(900, 1000),
  Key? boundaryKey,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final SiteBook siteBook = site == null
      ? SiteBook()
      : SiteBook(sites: <ObservingSite>[site], selectedId: site.id);
  final SiteController sites = SiteController(MemorySiteStore(siteBook));
  await sites.load();

  final EquipmentBook eqBook = profile == null
      ? EquipmentBook()
      : EquipmentBook(
          profiles: <EquipmentProfile>[profile],
          selectedId: profile.id,
        );
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(eqBook),
  );
  await equipment.load();

  final DisplayController display = DisplayController(
    null,
    DisplaySettings(appearance: appearance),
  );
  final LocaleController localeCtrl = LocaleController(locale);

  Widget page = SolarPage(now: now);
  if (boundaryKey != null) {
    page = RepaintBoundary(key: boundaryKey, child: page);
  }

  await tester.pumpWidget(
    StarNoteApp(
      localeController: localeCtrl,
      displayController: display,
      siteController: sites,
      equipmentController: equipment,
      solarController: solarController,
      contentReader: _diskContentReader,
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final DateTime summerNoonUtc = DateTime.utc(2026, 6, 21, 4);

  testWidgets(
    'mandatory first-entry safety notice blocks solar view until confirmed and opens solar-safety guide',
    (WidgetTester tester) async {
      final MemorySolarSafetyStore safetyStore = MemorySolarSafetyStore();
      final SolarController solar = SolarController(
        safetyStore: safetyStore,
        activityService: _offlineActivityService(now: summerNoonUtc),
        imageryService: _offlineImageryService(now: summerNoonUtc),
        clock: () => summerNoonUtc,
      );

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        profile: _profileWithFilters('wl', '102mm + ND5', <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
        }),
        now: summerNoonUtc,
      );

      // Notice is shown; telescope targets are NOT visible yet.
      expect(find.byType(SolarSafetyNoticeView), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('solar-targets-panel')),
        findsNothing,
      );
      expect(find.byType(SolarAltitudeChart), findsNothing);

      // Confirm button is disabled until checkbox is ticked.
      final FilledButton confirmBefore = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('solar-safety-confirm')),
      );
      expect(confirmBefore.onPressed, isNull);

      // Open the offline solar-safety guide from the notice.
      await tester.tap(
        find.byKey(const ValueKey<String>('solar-safety-open-guide')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SolarSafetyGuidePage), findsOneWidget);
      expect(find.textContaining('ND 5.0'), findsWidgets);

      // Go back to the safety notice.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SolarSafetyNoticeView), findsOneWidget);

      // Check the acknowledgement box and confirm.
      final Finder checkbox = find.byKey(
        const ValueKey<String>('solar-safety-checkbox'),
      );
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final Finder confirmBtn = find.byKey(
        const ValueKey<String>('solar-safety-confirm'),
      );
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(safetyStore.record.isCurrentAcknowledged, isTrue);
      expect(safetyStore.saves, 1);
      expect(find.byType(SolarSafetyNoticeView), findsNothing);
      expect(find.byType(SolarAltitudeChart), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('solar-targets-panel')),
        findsOneWidget,
      );
      expect(find.text('Sunspots'), findsOneWidget);
    },
  );

  testWidgets(
    'blocks telescope recommendations and warns explicitly when only nighttime H-alpha filter is configured',
    (WidgetTester tester) async {
      final SolarController solar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _offlineActivityService(now: summerNoonUtc),
        imageryService: _offlineImageryService(now: summerNoonUtc),
        clock: () => summerNoonUtc,
      );

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        profile: _profileWithFilters(
          'night_ha',
          'Deep-sky H-alpha rig',
          <ObservingFilter>{ObservingFilter.hAlpha},
        ),
        now: summerNoonUtc,
      );

      expect(
        find.byKey(const ValueKey<String>('solar-filter-blocked-banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('solar-night-halpha-warning')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('solar-targets-panel')),
        findsNothing,
      );
      expect(find.text('Prominences'), findsNothing);
      expect(find.text('Sunspots'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('solar-open-equipment')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('solar-blocked-open-guide')),
        findsOneWidget,
      );
    },
  );

  testWidgets('Ca-K filter targets are clearly marked as camera imaging only', (
    WidgetTester tester,
  ) async {
    final SolarController solar = SolarController(
      initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
      activityService: _offlineActivityService(now: summerNoonUtc),
      imageryService: _offlineImageryService(now: summerNoonUtc),
      clock: () => summerNoonUtc,
    );

    await _pumpSolarApp(
      tester,
      solarController: solar,
      site: _taipeiSite,
      profile: _profileWithFilters('cak', 'Ca-K imaging rig', <ObservingFilter>{
        ObservingFilter.solarCaK,
      }),
      now: summerNoonUtc,
    );

    expect(
      find.byKey(const ValueKey<String>('solar-cak-imaging-note')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>('solar-imaging-only-chromosphericNetwork'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('solar-imaging-only-calciumPlages')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>('solar-imaging-only-activeRegionBrightening'),
      ),
      findsOneWidget,
    );
    expect(find.text('Camera imaging only'), findsNWidgets(3));
  });

  testWidgets(
    'displays live NOAA SWPC activity, SDO/GONG imagery, and channel switching',
    (WidgetTester tester) async {
      final Uint8List pngBytes = (await tester.runAsync(_colorfulTestPng))!;
      final SolarController liveSolar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _liveActivityService(summerNoonUtc),
        imageryService: _liveImageryService(summerNoonUtc, pngBytes),
        clock: () => summerNoonUtc,
      );

      await _pumpSolarApp(
        tester,
        solarController: liveSolar,
        site: _taipeiSite,
        profile: _profileWithFilters('ha', 'Solar H-alpha', <ObservingFilter>{
          ObservingFilter.solarHAlpha,
        }),
        now: summerNoonUtc,
      );

      // NOAA SWPC data rendered: R = 10*1 + 18 = 28, AR 3912, M1.4 flare.
      expect(find.text('28'), findsOneWidget);
      expect(find.text('AR 3912'), findsOneWidget);
      expect(find.text('M1.4'), findsOneWidget);

      // Because profile has solarHAlpha, GONG H-alpha is prioritized first.
      expect(
        find.byKey(const ValueKey<String>('solar-reference-image-gong_halpha')),
        findsOneWidget,
      );

      // Switch imagery channel to SDO HMI White-light.
      final Finder wlChip = find.byKey(
        const ValueKey<String>('solar-img-channel-sdo_hmi_continuum'),
      );
      await tester.ensureVisible(wlChip);
      await tester.tap(wlChip);
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey<String>('solar-reference-image-sdo_hmi_continuum'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'shows stale-cache timestamps when offline with cached activity and imagery',
    (WidgetTester tester) async {
      final Uint8List pngBytes = (await tester.runAsync(_colorfulTestPng))!;
      final DateTime oldStamp = DateTime.utc(2026, 6, 20, 10, 15);
      final SolarActivitySnapshot staleSnap = SolarActivitySnapshot(
        regionsFetchedAtUtc: oldStamp,
        flareFetchedAtUtc: oldStamp,
        sunspotNumber: 44,
        totalSpotCount: 24,
        activeRegions: const <SolarActiveRegion>[],
      );
      final SolarController staleSolar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _offlineActivityService(
          now: summerNoonUtc,
          cached: staleSnap,
        ),
        imageryService: _offlineImageryService(
          now: summerNoonUtc,
          cachedImage: CachedSolarImage(
            bytes: pngBytes,
            fetchedAtUtc: oldStamp,
          ),
        ),
        clock: () => summerNoonUtc,
      );

      await _pumpSolarApp(
        tester,
        solarController: staleSolar,
        site: _taipeiSite,
        profile: _profileWithFilters('wl', 'White-light', <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
        }),
        now: summerNoonUtc,
      );

      expect(find.text('44'), findsOneWidget);
      expect(find.textContaining('Offline · cached'), findsNWidgets(2));
    },
  );

  testWidgets('handles polar night cleanly and supports date stepping', (
    WidgetTester tester,
  ) async {
    final DateTime winterUtc = DateTime.utc(2026, 12, 21, 11);
    final SolarController solar = SolarController(
      initialSafetyRecord: SolarSafetyRecord.confirm(winterUtc),
      activityService: _offlineActivityService(now: winterUtc),
      imageryService: _offlineImageryService(now: winterUtc),
      clock: () => winterUtc,
    );

    await _pumpSolarApp(
      tester,
      solarController: solar,
      site: _tromsoSite,
      profile: _profileWithFilters('wl', 'White-light', <ObservingFilter>{
        ObservingFilter.solarWhiteLight,
      }),
      now: winterUtc,
    );

    expect(find.text('Polar night'), findsOneWidget);
    expect(find.text('2026-12-21'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('solar-date-next')));
    await tester.pumpAndSettle();
    expect(find.text('2026-12-22'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets(
    'red-light mode emits strictly zero green and blue pixels on SolarPage (including colorful reference image) and fits 360dp width without overflow',
    (WidgetTester tester) async {
      final Uint8List pngBytes = (await tester.runAsync(_colorfulTestPng))!;
      final SolarController solar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _liveActivityService(summerNoonUtc),
        imageryService: _liveImageryService(summerNoonUtc, pngBytes),
        clock: () => summerNoonUtc,
      );
      final GlobalKey boundaryKey = GlobalKey();

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        profile: _profileWithFilters('all', 'Full solar kit', <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
          ObservingFilter.solarCaK,
        }),
        appearance: Appearance.red,
        locale: const Locale('zh', 'TW'),
        now: summerNoonUtc,
        surfaceSize: const Size(360, 1200),
        boundaryKey: boundaryKey,
      );

      // Ensure no layout overflow occurred on 360dp phone width.
      expect(tester.takeException(), isNull);

      // Scroll down to bring the colorful reference image into the viewport
      // and verify pixel-by-pixel red-light purity.
      final Finder imgFinder = find.byKey(
        const ValueKey<String>('solar-reference-image-sdo_hmi_continuum'),
      );
      await tester.ensureVisible(imgFinder);
      await tester.pumpAndSettle();

      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ByteData? rgba = await tester.runAsync<ByteData?>(() async {
        final ui.Image captured = await boundary.toImage();
        final ByteData? data = await captured.toByteData();
        captured.dispose();
        return data;
      });
      expect(rgba, isNotNull);

      final Uint8List bytes = rgba!.buffer.asUint8List();
      int nonRedPixels = 0;
      for (int i = 0; i < bytes.length; i += 4) {
        final int g = bytes[i + 1];
        final int b = bytes[i + 2];
        if (g != 0 || b != 0) {
          nonRedPixels++;
        }
      }
      expect(
        nonRedPixels,
        0,
        reason: 'Red-light mode must emit zero green/blue pixels everywhere',
      );
    },
  );

  testWidgets(
    'mandatory safety notice in red-light mode emits zero non-red pixels at 360dp width',
    (WidgetTester tester) async {
      final SolarController solar = SolarController(
        safetyStore: MemorySolarSafetyStore(),
        activityService: _offlineActivityService(now: summerNoonUtc),
        imageryService: _offlineImageryService(now: summerNoonUtc),
        clock: () => summerNoonUtc,
      );
      final GlobalKey boundaryKey = GlobalKey();

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        appearance: Appearance.red,
        locale: const Locale('zh', 'TW'),
        now: summerNoonUtc,
        surfaceSize: const Size(360, 900),
        boundaryKey: boundaryKey,
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(SolarSafetyNoticeView), findsOneWidget);

      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ByteData? rgba = await tester.runAsync<ByteData?>(() async {
        final ui.Image captured = await boundary.toImage();
        final ByteData? data = await captured.toByteData();
        captured.dispose();
        return data;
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
    },
  );

  testWidgets(
    'desktop 1440px width renders solar events and daytime window cleanly without overflow',
    (WidgetTester tester) async {
      final SolarController solar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _offlineActivityService(now: summerNoonUtc),
        imageryService: _offlineImageryService(now: summerNoonUtc),
        clock: () => summerNoonUtc,
      );

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        profile: _profileWithFilters('wl', 'White-light', <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
        }),
        appearance: Appearance.day,
        now: summerNoonUtc,
        surfaceSize: const Size(1440, 1000),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Upcoming solar events'), findsOneWidget);
      expect(find.text('Planetary transits'), findsOneWidget);
      expect(find.textContaining('Transit of Mercury'), findsOneWidget);
      expect(find.textContaining('totality'), findsOneWidget);
    },
  );

  testWidgets(
    'zh_TW locale renders localized Chinese durations without English units and includes total eclipse filter guidance',
    (WidgetTester tester) async {
      final SolarController solar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _offlineActivityService(now: summerNoonUtc),
        imageryService: _offlineImageryService(now: summerNoonUtc),
        clock: () => summerNoonUtc,
      );

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        profile: _profileWithFilters('wl', '白光太陽鏡', <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
        }),
        locale: const Locale('zh', 'TW'),
        now: summerNoonUtc,
        surfaceSize: const Size(1440, 1000),
      );

      expect(tester.takeException(), isNull);
      expect(find.textContaining('小時'), findsWidgets);
      expect(find.textContaining('h '), findsNothing);
      expect(find.textContaining('全食階段'), findsOneWidget);
    },
  );

  testWidgets(
    'passes controller clock to SolarAltitudeChart on today when SolarPage.now is omitted, and clears it on other dates',
    (WidgetTester tester) async {
      final SolarController solar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _offlineActivityService(now: summerNoonUtc),
        imageryService: _offlineImageryService(now: summerNoonUtc),
        clock: () => summerNoonUtc,
      );

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        profile: _profileWithFilters('wl', 'White-light', <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
        }),
        // Intentionally omit `now` (same as production `const SolarPage()`).
      );

      expect(solar.isToday, isTrue);
      final SolarAltitudeChart todayChart = tester.widget<SolarAltitudeChart>(
        find.byType(SolarAltitudeChart),
      );
      expect(todayChart.now, summerNoonUtc);
      expect(todayChart.now!.isBefore(todayChart.window.start), isFalse);
      expect(todayChart.now!.isAfter(todayChart.window.end), isFalse);

      // Step to tomorrow: the "now" indicator must disappear.
      await tester.tap(find.byKey(const ValueKey<String>('solar-date-next')));
      await tester.pumpAndSettle();

      expect(solar.isToday, isFalse);
      final SolarAltitudeChart tomorrowChart = tester
          .widget<SolarAltitudeChart>(find.byType(SolarAltitudeChart));
      expect(tomorrowChart.now, isNull);
    },
  );

  testWidgets(
    'live now indicator on SolarAltitudeChart advances every 30s on today and disposes timer cleanly',
    (WidgetTester tester) async {
      DateTime clockNow = summerNoonUtc;
      final SolarController solar = SolarController(
        initialSafetyRecord: SolarSafetyRecord.confirm(summerNoonUtc),
        activityService: _offlineActivityService(now: summerNoonUtc),
        imageryService: _offlineImageryService(now: summerNoonUtc),
        clock: () => clockNow,
      );

      await _pumpSolarApp(
        tester,
        solarController: solar,
        site: _taipeiSite,
        profile: _profileWithFilters('wl', 'White-light', <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
        }),
      );

      final SolarAltitudeChart initialChart = tester.widget<SolarAltitudeChart>(
        find.byType(SolarAltitudeChart),
      );
      expect(initialChart.now, summerNoonUtc);

      // Advance the injected clock by 10 minutes and tick the 30s live timer.
      clockNow = summerNoonUtc.add(const Duration(minutes: 10));
      await tester.pump(const Duration(seconds: 30));

      final SolarAltitudeChart tickedChart = tester.widget<SolarAltitudeChart>(
        find.byType(SolarAltitudeChart),
      );
      expect(tickedChart.now, clockNow);

      // Stepping to tomorrow stops the live indicator and keeps it null.
      await tester.tap(find.byKey(const ValueKey<String>('solar-date-next')));
      await tester.pumpAndSettle();
      clockNow = clockNow.add(const Duration(minutes: 10));
      await tester.pump(const Duration(seconds: 30));
      expect(
        tester.widget<SolarAltitudeChart>(find.byType(SolarAltitudeChart)).now,
        isNull,
      );

      // Stepping back to today resumes live ticking.
      await tester.tap(find.byKey(const ValueKey<String>('solar-date-prev')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SolarAltitudeChart>(find.byType(SolarAltitudeChart)).now,
        clockNow,
      );
      clockNow = clockNow.add(const Duration(minutes: 5));
      await tester.pump(const Duration(seconds: 30));
      expect(
        tester.widget<SolarAltitudeChart>(find.byType(SolarAltitudeChart)).now,
        clockNow,
      );

      // Disposing the page cancels the periodic timer with no pending timers.
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('SolarFormat.duration localizes zero, minutes, whole hours, and hours+minutes', () {
    final AppLocalizationsEn en = AppLocalizationsEn();
    final AppLocalizationsZhTw zh = AppLocalizationsZhTw();

    expect(SolarFormat.duration(Duration.zero, en), '0m');
    expect(SolarFormat.duration(const Duration(minutes: -5), en), '0m');
    expect(SolarFormat.duration(const Duration(minutes: 45), en), '45m');
    expect(SolarFormat.duration(const Duration(hours: 2), en), '2h');
    expect(
      SolarFormat.duration(const Duration(hours: 5, minutes: 20), en),
      '5h 20m',
    );

    expect(SolarFormat.duration(Duration.zero, zh), '0 分');
    expect(SolarFormat.duration(const Duration(minutes: 45), zh), '45 分');
    expect(SolarFormat.duration(const Duration(hours: 2), zh), '2 小時');
    expect(
      SolarFormat.duration(const Duration(hours: 5, minutes: 20), zh),
      '5 小時 20 分',
    );
  });
}
