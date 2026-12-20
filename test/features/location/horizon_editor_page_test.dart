import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/features/location/horizon_editor_page.dart';
import 'package:star_note/features/location/locations_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

final TimeZoneGrid _grid = TimeZoneGrid.parse(
  File('assets/geo/timezones.bin').readAsBytesSync(),
);

void main() {
  Future<void> pumpHorizonEditor(
    WidgetTester tester, {
    HorizonProfile? initialProfile,
    String? siteName,
    Locale locale = const Locale('en'),
    DisplaySettings settings = const DisplaySettings(),
    Key? repaintKey,
    ValueChanged<HorizonProfile?>? onResult,
  }) async {
    final LocaleController lc = LocaleController(locale);
    final DisplayController display = DisplayController(
      MemoryDisplayStore(),
      settings,
    );
    addTearDown(lc.dispose);
    addTearDown(display.dispose);

    await tester.pumpWidget(
      StarNoteApp(
        localeController: lc,
        displayController: display,
        home: Builder(
          builder: (BuildContext context) {
            final Widget page = HorizonEditorPage(
              initialProfile: initialProfile,
              siteName: siteName,
            );
            if (onResult == null) {
              return repaintKey == null
                  ? page
                  : RepaintBoundary(key: repaintKey, child: page);
            }
            return Scaffold(
              body: Center(
                child: FilledButton(
                  key: const ValueKey<String>('openEditor'),
                  onPressed: () async {
                    final HorizonProfile? res = await Navigator.of(context)
                        .push<HorizonProfile>(
                          MaterialPageRoute<HorizonProfile>(
                            builder: (BuildContext _) => HorizonEditorPage(
                              initialProfile: initialProfile,
                              siteName: siteName,
                            ),
                          ),
                        );
                    onResult(res);
                  },
                  child: const Text('Open'),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('drawing, presets, undo, clear, and sector adjustments work', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    HorizonProfile? result;
    await pumpHorizonEditor(
      tester,
      siteName: 'Balcony',
      onResult: (HorizonProfile? p) => result = p,
    );

    await tester.tap(find.byKey(const ValueKey<String>('openEditor')));
    await tester.pumpAndSettle();

    expect(find.text('Balcony'), findsOneWidget);
    expect(find.textContaining('Max 0°'), findsOneWidget);

    // Drag horizontally across the middle of the canvas (~45° altitude).
    final Finder canvasFinder = find.byKey(
      const ValueKey<String>('horizonCanvas'),
    );
    final Rect box = tester.getRect(canvasFinder);
    final Offset start = Offset(box.left + 80, box.top + box.height * 0.45);
    final Offset end = Offset(box.right - 80, box.top + box.height * 0.45);
    await tester.dragFrom(start, end - start);
    await tester.pumpAndSettle();

    expect(find.textContaining('Max 0°'), findsNothing);

    // Undo restores the clear horizon.
    await tester.tap(find.byKey(const ValueKey<String>('horizonUndo')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Max 0°'), findsOneWidget);

    // Preset Uniform 15° updates summary and sector readouts.
    await tester.tap(find.byKey(const ValueKey<String>('horizonFlat15')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Max 15°'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('horizonSectorAlt_0')),
          )
          .data,
      '15°',
    );

    // Increment north sector (+5° -> 20°).
    await tester.tap(find.byKey(const ValueKey<String>('horizonSectorInc_0')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('horizonSectorAlt_0')),
          )
          .data,
      '20°',
    );

    // Apply pops with the edited profile.
    await tester.tap(find.byKey(const ValueKey<String>('horizonApply')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.compassSectorAltitude(0), 20);
    expect(result!.compassSectorAltitude(4), 15);
  });

  testWidgets(
    'vertical touch drag on scrollable 360x640 screen draws without scrolling and undoes in one step',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHorizonEditor(tester, siteName: 'Balcony');

      final ScrollableState scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      expect(scrollable.position.pixels, 0.0);
      expect(find.textContaining('Max 0°'), findsOneWidget);

      final Finder canvasFinder = find.byKey(
        const ValueKey<String>('horizonCanvas'),
      );
      final Rect box = tester.getRect(canvasFinder);
      final Offset start = Offset(
        box.left + box.width * 0.5,
        box.top + box.height * 0.75,
      );

      // Vertical upward touch drag (timedDragFrom uses PointerDeviceKind.touch
      // by default) must draw on the canvas, not scroll the ListView.
      await tester.timedDragFrom(
        start,
        const Offset(0, -90),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();

      expect(scrollable.position.pixels, 0.0);
      expect(find.textContaining('Max 0°'), findsNothing);

      // A single tap on Undo restores the original clear horizon.
      await tester.tap(find.byKey(const ValueKey<String>('horizonUndo')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Max 0°'), findsOneWidget);

      // A slow touch drag (>100 ms before moving) also records only one undo step.
      final TestGesture slowDrag = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 200));
      await slowDrag.moveBy(const Offset(36, -60));
      await tester.pump();
      await slowDrag.up();
      await tester.pumpAndSettle();

      expect(scrollable.position.pixels, 0.0);
      expect(find.textContaining('Max 0°'), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('horizonUndo')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Max 0°'), findsOneWidget);
    },
  );

  testWidgets(
    'SiteEditorPage saves horizon to SiteController and shows preview',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ObservingSite initial = ObservingSite(
        id: 'home',
        name: 'Home Roof',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 25,
        timeZoneId: 'Asia/Taipei',
      );
      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(sites: <ObservingSite>[initial], selectedId: 'home'),
        ),
      );
      await sites.load();
      addTearDown(sites.dispose);

      final LocaleController lc = LocaleController(const Locale('en'));
      final DisplayController display = DisplayController(MemoryDisplayStore());
      addTearDown(lc.dispose);
      addTearDown(display.dispose);

      await tester.pumpWidget(
        StarNoteApp(
          siteController: sites,
          timeZones: TimeZoneGridSource.ready(_grid),
          localeController: lc,
          displayController: display,
          home: const LocationsPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Open SiteEditorPage via Edit button.
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Clear horizon (0°)'), findsOneWidget);

      // Open HorizonEditorPage, choose Uniform 30°, Apply.
      final Finder editorScrollable = find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('editHorizon')),
        200,
        scrollable: editorScrollable,
      );
      await tester.tap(find.byKey(const ValueKey<String>('editHorizon')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('horizonFlat30')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('horizonApply')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('siteHorizonPreview')),
        findsOneWidget,
      );
      expect(find.textContaining('Max 30°'), findsOneWidget);

      // Save site and verify LocationsPage shows the horizon tag.
      await tester.scrollUntilVisible(
        find.text('Save'),
        200,
        scrollable: editorScrollable,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(sites.value.selected?.horizon?.maxObstructionDeg, 30);
      expect(find.text('Horizon ≤30°'), findsOneWidget);
    },
  );

  testWidgets(
    'red-light mode has zero green/blue pixels and zero overflow at 360dp and 1440px in en and zh_TW',
    (WidgetTester tester) async {
      final HorizonProfile sample = HorizonProfile.clear()
          .withCompassSector(0, 20)
          .withCompassSector(2, 35)
          .withCompassSector(5, 50);

      for (final Locale locale in const <Locale>[
        Locale('en'),
        Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'),
      ]) {
        for (final Size size in const <Size>[Size(360, 800), Size(1440, 900)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final GlobalKey repaintKey = GlobalKey();
          await pumpHorizonEditor(
            tester,
            initialProfile: sample,
            siteName: 'Taipei Roof',
            locale: locale,
            settings: const DisplaySettings(
              appearance: Appearance.red,
              textSize: TextSizeMode.extraLarge,
            ),
            repaintKey: repaintKey,
          );

          expect(tester.takeException(), isNull);

          if (locale.languageCode == 'en' && size.width == 360) {
            final Uint8List? rgba = await tester.runAsync<Uint8List?>(() async {
              final RenderRepaintBoundary boundary =
                  repaintKey.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final ui.Image image = await boundary.toImage();
              final ByteData? bytes = await image.toByteData();
              image.dispose();
              return bytes?.buffer.asUint8List();
            });
            expect(rgba, isNotNull);
            int nonRedPixels = 0;
            for (int i = 0; i < rgba!.length; i += 4) {
              if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
                nonRedPixels++;
              }
            }
            expect(
              nonRedPixels,
              0,
              reason: 'Red-light mode must not emit any non-zero green or blue pixels',
            );
          }
        }
      }
    },
  );
}
