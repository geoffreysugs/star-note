import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/features/location/map_picker_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/site_editor_page.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

final TimeZoneGrid _grid = TimeZoneGrid.parse(
  File('assets/geo/timezones.bin').readAsBytesSync(),
);

/// Minimal valid 1x1 transparent PNG so widget tests never hit the network.
final Uint8List _transparentPng = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _MemoryTileProvider extends TileProvider {
  _MemoryTileProvider();

  int requests = 0;

  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) {
    requests++;
    return MemoryImage(_transparentPng);
  }
}

class _FailingTileProvider extends TileProvider {
  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) => MemoryImage(Uint8List.fromList(const <int>[0, 1, 2, 3]));
}

void main() {
  late MemorySiteStore store;
  late SiteController sites;

  setUp(() async {
    store = MemorySiteStore();
    sites = SiteController(store, newId: () => 'new');
    await sites.load();
  });

  tearDown(() => sites.dispose());

  Future<void> openApp(
    WidgetTester tester, {
    Widget? home,
    Locale? locale,
    Appearance appearance = Appearance.night,
    TileProvider Function()? tileProviderBuilder,
  }) async {
    final LocaleController? lc = locale == null
        ? null
        : LocaleController(locale);
    final AppearanceController ac = AppearanceController()..select(appearance);
    if (lc != null) {
      addTearDown(lc.dispose);
    }
    addTearDown(ac.dispose);
    await tester.pumpWidget(
      StarNoteApp(
        siteController: sites,
        timeZones: TimeZoneGridSource.ready(_grid),
        localeController: lc,
        appearanceController: ac,
        mapTileProviderBuilder: tileProviderBuilder ?? _MemoryTileProvider.new,
        home: home ?? const SiteEditorPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(SiteField f) => find.byKey(ValueKey<SiteField>(f));
  String textOf(WidgetTester tester, Finder f) =>
      tester.widget<TextField>(f).controller!.text;

  testWidgets('tapping the map picks coordinates and fills the editor', (
    WidgetTester tester,
  ) async {
    final List<_MemoryTileProvider> providers = <_MemoryTileProvider>[];
    await openApp(
      tester,
      tileProviderBuilder: () {
        final _MemoryTileProvider p = _MemoryTileProvider();
        providers.add(p);
        return p;
      },
    );

    await tester.tap(find.byKey(const ValueKey<String>('pickOnMap')));
    await tester.pumpAndSettle();

    expect(find.text('Pick on map'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('osmTileAttribution')),
      findsOneWidget,
    );
    expect(find.textContaining('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('mapPickPrompt')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('mapReticle')), findsNothing);
    expect(providers.single.requests, greaterThan(0));

    // Confirm is disabled until a point is tapped.
    final Finder confirm = find.byKey(const ValueKey<String>('mapConfirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    // Tap the center of the map; wait past Flutter's double-tap window so
    // FlutterMap resolves the gesture as a single tap.
    await tester.tap(find.byKey(const ValueKey<String>('osmMap')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('mapReticle')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('mapPickedCoords')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('mapPickedZone')), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);

    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(find.text('New location'), findsOneWidget);
    expect(textOf(tester, field(SiteField.latitude)), isNotEmpty);
    expect(textOf(tester, field(SiteField.longitude)), isNotEmpty);
    expect(textOf(tester, field(SiteField.elevation)), '');
    expect(find.textContaining('enter the elevation yourself'), findsOneWidget);
  });

  testWidgets('existing coordinates seed the map reticle and zoom controls', (
    WidgetTester tester,
  ) async {
    await openApp(
      tester,
      home: SiteEditorPage(
        site: ObservingSite(
          id: 'tpe',
          name: 'Taipei',
          latitudeDeg: 25.033,
          longitudeDeg: 121.565,
          elevationM: 10,
          timeZoneId: 'Asia/Taipei',
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey<String>('pickOnMap')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('mapReticle')), findsOneWidget);
    expect(find.text('25.0330° N  121.5650° E'), findsOneWidget);
    expect(find.text('Asia/Taipei'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('mapZoomIn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('mapZoomOut')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('mapRecenter')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('mapConfirm')));
    await tester.pumpAndSettle();
    expect(textOf(tester, field(SiteField.latitude)), '25.033');
    expect(textOf(tester, field(SiteField.longitude)), '121.565');
  });

  testWidgets('night and red-light modes filter tiles; day does not', (
    WidgetTester tester,
  ) async {
    final AppearanceController ac = AppearanceController()
      ..select(Appearance.red);
    addTearDown(ac.dispose);
    await tester.pumpWidget(
      StarNoteApp(
        siteController: sites,
        timeZones: TimeZoneGridSource.ready(_grid),
        appearanceController: ac,
        mapTileProviderBuilder: _MemoryTileProvider.new,
        home: const MapPickerPage(
          initialLatitudeDeg: 24.137,
          initialLongitudeDeg: 121.275,
        ),
      ),
    );
    await tester.pumpAndSettle();

    TileLayer layer() => tester.widget<TileLayer>(find.byType(TileLayer));
    expect(layer().panBuffer, 0);
    expect(layer().tileBuilder, isNotNull);
    expect(
      tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .options
          .backgroundColor,
      Palette.red.background,
    );

    ac.select(Appearance.night);
    await tester.pump();
    expect(layer().tileBuilder, isNotNull);
    expect(
      tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .options
          .backgroundColor,
      Palette.night.background,
    );

    ac.select(Appearance.day);
    await tester.pump();
    expect(layer().tileBuilder, isNull);
    expect(
      tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .options
          .backgroundColor,
      Palette.day.background,
    );
  });

  testWidgets('tile load errors show a notice without blocking selection', (
    WidgetTester tester,
  ) async {
    await openApp(
      tester,
      tileProviderBuilder: _FailingTileProvider.new,
      home: const MapPickerPage(),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const ValueKey<String>('mapTileError')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('osmMap')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('mapPickedCoords')),
      findsOneWidget,
    );
  });

  testWidgets('Traditional Chinese localization displays correctly', (
    WidgetTester tester,
  ) async {
    await openApp(tester, locale: const Locale('zh', 'TW'));
    await tester.tap(find.text('在地圖上點選'));
    await tester.pumpAndSettle();
    expect(find.text('在地圖上點選'), findsOneWidget);
    expect(find.text('點擊地圖選擇觀測地點。'), findsOneWidget);
    expect(find.textContaining('© OpenStreetMap 貢獻者'), findsOneWidget);
  });

  testWidgets(
    'narrow phone (360dp) and wide desktop (1440px) do not overflow',
    (WidgetTester tester) async {
      addTearDown(tester.view.reset);

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      await openApp(
        tester,
        home: const MapPickerPage(
          initialLatitudeDeg: 24.137,
          initialLongitudeDeg: 121.275,
        ),
      );
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
