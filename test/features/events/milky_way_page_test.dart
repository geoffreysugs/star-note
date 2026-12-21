import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/events/milky_way_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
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

Future<void> _pumpPage(
  WidgetTester tester, {
  required Locale locale,
  required Appearance appearance,
  required Size size,
  double textScale = 1.0,
  GlobalKey? boundaryKey,
  SkyBrightness? skyBrightness,
  bool omitSkyBrightness = false,
  Future<SkyBrightness?> Function(ObservingSite site)? skyBrightnessLoader,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_taipei], selectedId: _taipei.id),
    ),
  );
  await sites.load();

  final AppearanceController appearances = AppearanceController(appearance);
  final LocaleController locales = LocaleController(locale);
  addTearDown(() {
    sites.dispose();
    appearances.dispose();
    locales.dispose();
  });

  Widget child = MilkyWayPage(
    now: DateTime.utc(2026, 7, 14, 12),
    initialDate: const LocalDate(2026, 7, 14),
    skyBrightness: omitSkyBrightness
        ? null
        : (skyBrightness ?? SkyBrightness.fromBortle(3)),
    skyBrightnessLoader: skyBrightnessLoader,
  );
  if (boundaryKey != null) {
    child = RepaintBoundary(key: boundaryKey, child: child);
  }

  await tester.pumpWidget(
    StarNoteApp(
      appearanceController: appearances,
      localeController: locales,
      siteController: sites,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders cleanly at 360dp 145% text scale in zh-TW', (
    WidgetTester tester,
  ) async {
    await _pumpPage(
      tester,
      locale: const Locale('zh', 'TW'),
      appearance: Appearance.night,
      size: const Size(360, 800),
      textScale: 1.45,
    );

    expect(find.text('銀河指南'), findsOneWidget);
    expect(find.text('2026-07-14'), findsOneWidget);
    expect(find.textContaining('東南方'), findsAtLeastNWidgets(1));
    expect(find.textContaining('(SE)'), findsNothing);
    expect(find.textContaining('（SE）'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loads Bortle class via skyBrightnessLoader and shows warning', (
    WidgetTester tester,
  ) async {
    await _pumpPage(
      tester,
      locale: const Locale('zh', 'TW'),
      appearance: Appearance.night,
      size: const Size(390, 844),
      omitSkyBrightness: true,
      skyBrightnessLoader: (ObservingSite _) async =>
          SkyBrightness.fromBortle(8),
    );

    expect(find.textContaining('Bortle 8'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falls back cleanly when skyBrightnessLoader fails', (
    WidgetTester tester,
  ) async {
    await _pumpPage(
      tester,
      locale: const Locale('en'),
      appearance: Appearance.night,
      size: const Size(390, 844),
      omitSkyBrightness: true,
      skyBrightnessLoader: (ObservingSite _) async =>
          throw StateError('atlas unavailable'),
    );

    expect(find.text('Milky Way Guide'), findsOneWidget);
    expect(find.textContaining('Bortle'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders cleanly at 1440px in en and steps dates', (
    WidgetTester tester,
  ) async {
    await _pumpPage(
      tester,
      locale: const Locale('en'),
      appearance: Appearance.day,
      size: const Size(1440, 900),
    );

    expect(find.text('Milky Way Guide'), findsOneWidget);
    expect(find.text('2026-07-14'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('milky-way-next-night')),
    );
    await tester.pumpAndSettle();
    expect(find.text('2026-07-15'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('milky-way-prev-night')),
    );
    await tester.pumpAndSettle();
    expect(find.text('2026-07-14'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('red-light mode has strictly zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    final GlobalKey boundaryKey = GlobalKey();
    await _pumpPage(
      tester,
      locale: const Locale('en'),
      appearance: Appearance.red,
      size: const Size(390, 844),
      boundaryKey: boundaryKey,
    );

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ByteData? data = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await boundary.toImage();
      return image.toByteData();
    });
    expect(data, isNotNull);
    final Uint8List bytes = data!.buffer.asUint8List();
    int violations = 0;
    for (int i = 0; i < bytes.length; i += 4) {
      final int g = bytes[i + 1];
      final int b = bytes[i + 2];
      if (g != 0 || b != 0) {
        violations++;
      }
    }
    expect(violations, 0);
  });
}
