import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/data/sky_glow_atlas.dart';
import 'package:star_note/core/data/sky_glow_tiles.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/location/map_layer_controller.dart';
import 'package:star_note/features/location/map_picker_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/sky_glow_layer.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

final TimeZoneGrid _grid = TimeZoneGrid.parse(
  File('assets/geo/timezones.bin').readAsBytesSync(),
);

final SkyGlowAtlas _atlas = SkyGlowAtlas.fromBytes(
  File('assets/data/skyglow.bin').readAsBytesSync(),
);

class _InlineSource implements SkyGlowTileSource {
  final List<String> requests = <String>[];

  @override
  Future<Uint8List> render(
    int zoom,
    int x,
    int y,
    SkyGlowPalette palette,
  ) async {
    requests.add('$zoom/$x/$y');
    return renderSkyGlowTile(_atlas, zoom: zoom, x: x, y: y, palette: palette);
  }

  @override
  SkyGlowSample sample(double latitudeDeg, double longitudeDeg) =>
      _atlas.sample(latitudeDeg, longitudeDeg);
}

class _NoTiles extends TileProvider {
  @override
  ImageProvider<Object> getImage(TileCoordinates c, TileLayer o) =>
      MemoryImage(TileProvider.transparentImage);
}

const ValueKey<String> _toggle = ValueKey<String>('mapSkyGlowToggle');
const ValueKey<String> _legend = ValueKey<String>('skyGlowLegend');
const ValueKey<String> _layer = ValueKey<String>('skyGlowLayer');

void main() {
  late SiteController sites;
  late _InlineSource source;
  final GlobalKey boundary = GlobalKey();

  setUp(() async {
    sites = SiteController(MemorySiteStore(), newId: () => 'new');
    await sites.load();
    source = _InlineSource();
  });

  tearDown(() => sites.dispose());

  MapLayerController layers(PreferenceStore prefs) {
    final MapLayerController c = MapLayerController(
      preferences: prefs,
      openSkyGlow: () async => source,
    );
    addTearDown(c.dispose);
    return c;
  }

  /// Lets image decoding, which runs outside the fake clock, finish.
  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> open(
    WidgetTester tester,
    MapLayerController controller, {
    Appearance appearance = Appearance.night,
    TextSizeMode textSize = TextSizeMode.standard,
    Locale? locale,
  }) async {
    final DisplaySettings settings = DisplaySettings(
      appearance: appearance,
      textSize: textSize,
    );
    final DisplayController display = DisplayController(
      MemoryDisplayStore(settings),
      settings,
    );
    addTearDown(display.dispose);
    final LocaleController? lc = locale == null
        ? null
        : LocaleController(locale);
    if (lc != null) addTearDown(lc.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: StarNoteApp(
          siteController: sites,
          displayController: display,
          localeController: lc,
          timeZones: TimeZoneGridSource.ready(_grid),
          mapTileProviderBuilder: _NoTiles.new,
          mapLayerController: controller,
          home: const MapPickerPage(
            initialLatitudeDeg: 24.137,
            initialLongitudeDeg: 121.275,
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('off by default; the choice is remembered', (
    WidgetTester tester,
  ) async {
    final MemoryPreferenceStore prefs = MemoryPreferenceStore();
    await open(tester, layers(prefs));
    expect(find.byKey(_legend), findsNothing);
    expect(find.byKey(_layer), findsNothing);
    expect(source.requests, isEmpty);

    await tester.tap(find.byKey(_toggle));
    await settle(tester);
    expect(find.byKey(_layer), findsOneWidget);
    expect(find.byKey(_legend), findsOneWidget);
    // The class at the chosen point is also given in words.
    expect(
      find.text('Bortle ${_atlas.sample(24.137, 121.275).brightness.bortle}'),
      findsOneWidget,
    );
    expect(find.text('No data'), findsOneWidget);
    expect(find.text('8–9'), findsOneWidget);
    expect(find.textContaining('Falchi'), findsOneWidget);
    expect(source.requests, isNotEmpty);
    // Only what is on screen, at no deeper than the native zoom.
    expect(source.requests.length, lessThan(40));
    expect(source.requests.every((String r) => r.startsWith('8/')), isTrue);
    expect(await prefs.getBool(MapLayerController.skyGlowKey), isTrue);
    expect(tester.takeException(), isNull);

    // A new controller over the same store, as after a restart.
    await tester.pumpWidget(const SizedBox.shrink());
    await open(tester, layers(prefs));
    expect(find.byKey(_layer), findsOneWidget);

    await tester.tap(find.byKey(_toggle));
    await settle(tester);
    expect(find.byKey(_legend), findsNothing);
    expect(await prefs.getBool(MapLayerController.skyGlowKey), isFalse);
  });

  testWidgets('a grid that cannot be read is reported, the map still works', (
    WidgetTester tester,
  ) async {
    final MapLayerController controller = MapLayerController(
      openSkyGlow: () async => throw const SkyGlowFormatException('broken'),
    );
    addTearDown(controller.dispose);
    await open(tester, controller);
    await tester.tap(find.byKey(_toggle));
    await settle(tester);
    expect(
      find.text('The light pollution data could not be loaded.'),
      findsOneWidget,
    );
    expect(find.byKey(_layer), findsNothing);
  });

  testWidgets('red-light mode shows no green or blue with the layer on', (
    WidgetTester tester,
  ) async {
    final MemoryPreferenceStore prefs = MemoryPreferenceStore(<String, String>{
      MapLayerController.skyGlowKey: 'true',
    });
    await open(tester, layers(prefs), appearance: Appearance.red);
    expect(find.byKey(_layer), findsOneWidget);
    final RenderRepaintBoundary render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ByteData rgba = (await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await render.toImage();
      final ByteData? data = await image.toByteData();
      image.dispose();
      return data;
    }))!;
    int lit = 0;
    for (int i = 0; i < rgba.lengthInBytes; i += 4) {
      if (rgba.getUint8(i + 1) != 0 || rgba.getUint8(i + 2) != 0) {
        fail('green or blue at pixel ${i ~/ 4}');
      }
      if (rgba.getUint8(i) > 0) lit++;
    }
    expect(lit, greaterThan(0));
  });

  for (final Locale locale in const <Locale>[
    Locale('en'),
    Locale('zh', 'TW'),
  ]) {
    testWidgets('fits 360dp at 145% text ($locale)', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final MemoryPreferenceStore prefs = MemoryPreferenceStore(
        <String, String>{MapLayerController.skyGlowKey: 'true'},
      );
      await open(
        tester,
        layers(prefs),
        textSize: TextSizeMode.extraLarge,
        locale: locale,
      );
      expect(find.byKey(_legend), findsOneWidget);
      expect(tester.takeException(), isNull);
      // The legend leaves the buttons reachable.
      expect(
        tester
            .getRect(find.byKey(_legend))
            .overlaps(tester.getRect(find.byKey(_toggle))),
        isFalse,
      );
    });
  }
}
