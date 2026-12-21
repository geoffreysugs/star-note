import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/imaging/imaging.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/imaging/fov_canvas.dart';
import 'package:star_note/features/imaging/fov_simulator_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

class _MemEquipmentStore implements EquipmentStore {
  _MemEquipmentStore(this.book);
  EquipmentBook book;

  @override
  Future<EquipmentBook> load() async => book;

  @override
  Future<void> save(EquipmentBook next) async {
    book = next;
  }

  @override
  Future<String?> setAsideUnreadable() async => null;
}

EquipmentProfile _imagingScope() => EquipmentProfile(
  id: 'scope-1',
  name: 'RedCat 51',
  opticsKind: OpticsKind.telescope,
  apertureMm: 80,
  focalLengthMm: 400,
  eyepieceFocalLengthsMm: const <double>[25, 10],
  camera: CameraSpec(
    sensorWidthMm: 23.5,
    sensorHeightMm: 15.7,
    pixelSizeUm: 3.76,
  ),
);

List<FovStar> _sampleStars() => const <FovStar>[
  FovStar(id: 1, raDeg: 83.82, decDeg: -5.39, mag: 2.8),
  FovStar(id: 2, raDeg: 84.10, decDeg: -5.10, mag: 4.5),
  FovStar(id: 3, raDeg: 83.30, decDeg: -5.70, mag: 5.2),
  FovStar(id: 4, raDeg: 84.50, decDeg: -4.90, mag: 3.6),
];

Widget _wrap({
  required Widget child,
  required EquipmentController equipment,
  required Appearance appearance,
  Locale locale = const Locale('zh', 'TW'),
  double textScale = 1.0,
}) => EquipmentScope(
  equipment: equipment,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    theme: AppTheme.build(appearance),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (BuildContext context, Widget? home) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: home!,
    ),
    home: child,
  ),
);

void main() {
  testWidgets('switches between camera and eyepiece modes and rotates', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final EquipmentController eq = EquipmentController(
      _MemEquipmentStore(
        EquipmentBook(profiles: <EquipmentProfile>[_imagingScope()]),
      ),
    );
    await eq.load();

    await tester.pumpWidget(
      _wrap(
        equipment: eq,
        appearance: Appearance.night,
        locale: const Locale('en'),
        child: FovSimulatorPage(
          targetLabel: 'M42',
          centerRaDeg: 83.82,
          centerDecDeg: -5.39,
          targetShape: const FovTargetShape(majorArcmin: 85, minorArcmin: 60),
          starsLoader: () async => _sampleStars(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('fov-simulator-canvas')),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('fov-rotate-90')),
    );
    expect(find.text('0°'), findsWidgets);

    // Rotate +90°
    await tester.tap(find.byKey(const ValueKey<String>('fov-rotate-90')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('fov-rotation-readout')),
          )
          .data,
      '90°',
    );

    // Switch to eyepiece mode
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('fov-mode-eyepiece')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('fov-mode-eyepiece')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('25 mm'));
    expect(find.text('25 mm'), findsOneWidget);
    expect(find.text('10 mm'), findsOneWidget);

    // Reset rotation
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('fov-rotate-reset')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('fov-rotate-reset')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('fov-rotation-readout')),
          )
          .data,
      '0°',
    );
  });

  testWidgets(
    'dragging left from 0° wraps cleanly without Slider assert or 360° readout',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final EquipmentController eq = EquipmentController(
        _MemEquipmentStore(
          EquipmentBook(profiles: <EquipmentProfile>[_imagingScope()]),
        ),
      );
      await eq.load();

      await tester.pumpWidget(
        _wrap(
          equipment: eq,
          appearance: Appearance.night,
          child: FovSimulatorPage(
            targetLabel: 'M42',
            centerRaDeg: 83.82,
            centerDecDeg: -5.39,
            // Unequal axes with null PA exercises circle fallback too.
            targetShape: const FovTargetShape(majorArcmin: 85, minorArcmin: 60),
            starsLoader: () async => _sampleStars(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify localized cardinal labels in zh_TW.
      final FovCanvas canvasWidget = tester.widget<FovCanvas>(
        find.byType(FovCanvas),
      );
      expect(canvasWidget.northLabel, '北');
      expect(canvasWidget.eastLabel, '東');

      final Finder canvasFinder = find.byKey(
        const ValueKey<String>('fov-simulator-canvas'),
      );

      // Small touch drag from 0° to the left.
      await tester.drag(canvasFinder, const Offset(-1, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Mouse drag by -0.6 px -> delta = -0.3° -> wrapped angle = 359.7°
      // (previously crashed Slider(max: 359) and formatted as "360°").
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(canvasFinder),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(-0.6, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final Slider slider = tester.widget<Slider>(
        find.byKey(const ValueKey<String>('fov-rotation-slider')),
      );
      expect(slider.max, 360);
      expect(slider.value, greaterThan(359));
      expect(slider.value, lessThan(360));

      final String? readout = tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('fov-rotation-readout')),
          )
          .data;
      expect(readout, isNot('360°'));
      final int parsedDeg = int.parse(readout!.replaceAll('°', ''));
      expect(parsedDeg, inInclusiveRange(0, 359));
      expect(parsedDeg, 0);
    },
  );

  for (final ({Size size, Locale locale, double scale}) cfg
      in <({Size size, Locale locale, double scale})>[
        (
          size: const Size(360, 800),
          locale: const Locale('zh', 'TW'),
          scale: 1.45,
        ),
        (size: const Size(360, 800), locale: const Locale('en'), scale: 1.45),
        (
          size: const Size(1440, 900),
          locale: const Locale('zh', 'TW'),
          scale: 1.0,
        ),
        (size: const Size(1440, 900), locale: const Locale('en'), scale: 1.0),
      ]) {
    testWidgets(
      'no overflow at ${cfg.size.width.toInt()}x${cfg.size.height.toInt()} ${cfg.locale} ${cfg.scale}x',
      (WidgetTester tester) async {
        tester.view.physicalSize = cfg.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final EquipmentController eq = EquipmentController(
          _MemEquipmentStore(EquipmentBook()),
        );
        await eq.load();

        await tester.pumpWidget(
          _wrap(
            equipment: eq,
            appearance: Appearance.night,
            locale: cfg.locale,
            textScale: cfg.scale,
            child: FovSimulatorPage(
              targetLabel: 'M31 Andromeda Galaxy',
              centerRaDeg: 10.68,
              centerDecDeg: 41.27,
              targetShape: const FovTargetShape(
                majorArcmin: 178,
                minorArcmin: 63,
                positionAngleDeg: 35,
              ),
              starsLoader: () async => _sampleStars(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('red-light mode renders zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final EquipmentController eq = EquipmentController(
      _MemEquipmentStore(
        EquipmentBook(profiles: <EquipmentProfile>[_imagingScope()]),
      ),
    );
    await eq.load();

    final GlobalKey boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: _wrap(
          equipment: eq,
          appearance: Appearance.red,
          child: FovSimulatorPage(
            targetLabel: 'M42',
            centerRaDeg: 83.82,
            centerDecDeg: -5.39,
            targetShape: const FovTargetShape(majorArcmin: 85, minorArcmin: 60),
            starsLoader: () async => _sampleStars(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ui.Image image = (await tester.runAsync(boundary.toImage))!;
    final bytes = (await tester.runAsync(image.toByteData))!;
    for (int i = 0; i < bytes.lengthInBytes; i += 4) {
      final int g = bytes.getUint8(i + 1);
      final int b = bytes.getUint8(i + 2);
      final int a = bytes.getUint8(i + 3);
      if (a > 0) {
        expect(g, 0, reason: 'non-zero green pixel at byte $i');
        expect(b, 0, reason: 'non-zero blue pixel at byte $i');
      }
    }
    image.dispose();
  });
}
