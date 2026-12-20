import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/sensors/sensors.dart';
import 'package:star_note/features/location/horizon_editor_page.dart';
import 'package:star_note/features/location/horizon_scanner_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeOrientationSensor implements OrientationSensor {
  @override
  bool get isSupported => true;

  double? lastLatitudeDeg;
  double? lastLongitudeDeg;
  double? lastElevationM;

  final StreamController<OrientationReading> _controller =
      StreamController<OrientationReading>.broadcast();

  @override
  Stream<OrientationReading> readings({
    double? latitudeDeg,
    double? longitudeDeg,
    double elevationM = 0.0,
  }) {
    lastLatitudeDeg = latitudeDeg;
    lastLongitudeDeg = longitudeDeg;
    lastElevationM = elevationM;
    return _controller.stream;
  }

  void emit(OrientationReading reading) {
    _controller.add(reading);
  }

  Future<void> dispose() => _controller.close();
}

Widget _wrap({
  required Widget child,
  Appearance appearance = Appearance.night,
  Locale locale = const Locale('en'),
  double textScale = 1.0,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.build(appearance),
    builder: (BuildContext context, Widget? body) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: body!,
    ),
    home: child,
  );
}

void main() {
  testWidgets('live sensor sweep records skyline and pops HorizonProfile', (
    WidgetTester tester,
  ) async {
    final _FakeOrientationSensor sensor = _FakeOrientationSensor();
    addTearDown(sensor.dispose);
    HorizonProfile? result;

    await tester.pumpWidget(
      _wrap(
        child: Builder(
          builder: (BuildContext context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<HorizonProfile>(
                  MaterialPageRoute<HorizonProfile>(
                    builder: (_) => HorizonScannerPage(
                      siteName: 'Hehuanshan',
                      latitudeDeg: 24.142,
                      longitudeDeg: 121.275,
                      elevationM: 3275,
                      sensor: sensor,
                    ),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Coordinates forwarded for local magnetic declination.
    expect(sensor.lastLatitudeDeg, closeTo(24.142, 1e-6));
    expect(sensor.lastLongitudeDeg, closeTo(121.275, 1e-6));
    expect(sensor.lastElevationM, closeTo(3275, 1e-6));

    // Apply disabled before any sample is recorded.
    final FilledButton applyBefore = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('horizonScanApply')),
    );
    expect(applyBefore.onPressed, isNull);

    // Emit initial reading with declination.
    sensor.emit(
      OrientationReading.fromAim(
        azimuthDeg: 0,
        altitudeDeg: 20,
        declinationDeg: -4.5,
        timestampMs: 1000,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('horizon-scan-declination')),
      findsOneWidget,
    );

    // Start recording and sweep from 0° to 30°.
    final Finder toggle = find.byKey(
      const ValueKey<String>('horizonScanToggle'),
    );
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    for (int az = 5; az <= 30; az += 5) {
      sensor.emit(
        OrientationReading.fromAim(
          azimuthDeg: az.toDouble(),
          altitudeDeg: 25,
          declinationDeg: -4.5,
          timestampMs: 1000 + az * 20,
        ),
      );
    }
    await tester.pumpAndSettle();

    // Pause and apply.
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('horizonScanApply')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.hasObstructions, isTrue);
    expect(result!.altitudeAt(0), greaterThanOrEqualTo(15.0));
  });

  testWidgets(
    'unreliable compass shows warning, disables point record, and skips scan',
    (WidgetTester tester) async {
      final _FakeOrientationSensor sensor = _FakeOrientationSensor();
      addTearDown(sensor.dispose);

      await tester.pumpWidget(_wrap(child: HorizonScannerPage(sensor: sensor)));

      sensor.emit(
        OrientationReading.fromAim(
          azimuthDeg: 45,
          altitudeDeg: 30,
          accuracy: OrientationAccuracy.unreliable,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('horizon-scan-unreliable')),
        findsOneWidget,
      );

      // Single-point record button must be disabled while compass is unreliable.
      final TextButton recordPointButton = tester.widget<TextButton>(
        find.byKey(const ValueKey<String>('horizonScanRecordPoint')),
      );
      expect(recordPointButton.onPressed, isNull);

      // Start scan while unreliable -> coverage stays 0.
      await tester.tap(find.byKey(const ValueKey<String>('horizonScanToggle')));
      await tester.pumpAndSettle();

      expect(find.text('0 / 72 sectors · 0%'), findsOneWidget);
      final FilledButton applyButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('horizonScanApply')),
      );
      expect(applyButton.onPressed, isNull);
    },
  );

  testWidgets(
    'missing site coordinates shows magnetic-north warning only when absent',
    (WidgetTester tester) async {
      final _FakeOrientationSensor sensor = _FakeOrientationSensor();
      addTearDown(sensor.dispose);

      await tester.pumpWidget(_wrap(child: HorizonScannerPage(sensor: sensor)));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('horizon-scan-no-declination')),
        findsOneWidget,
      );

      // With coordinates provided, the missing-declination warning disappears.
      await tester.pumpWidget(
        _wrap(
          child: HorizonScannerPage(
            latitudeDeg: 25.033,
            longitudeDeg: 121.565,
            sensor: sensor,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('horizon-scan-no-declination')),
        findsNothing,
      );
    },
  );

  testWidgets('unsupported sensor allows manual point recording and apply', (
    WidgetTester tester,
  ) async {
    HorizonProfile? result;
    await tester.pumpWidget(
      _wrap(
        child: Builder(
          builder: (BuildContext context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<HorizonProfile>(
                  MaterialPageRoute<HorizonProfile>(
                    builder: (_) => const HorizonScannerPage(
                      sensor: UnsupportedOrientationSensor(),
                    ),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('horizon-scan-unsupported')),
      findsOneWidget,
    );

    final Finder recordBtn = find.byKey(
      const ValueKey<String>('horizonScanRecordPoint'),
    );
    await tester.ensureVisible(recordBtn);
    await tester.tap(recordBtn);
    await tester.pumpAndSettle();

    expect(find.text('1 / 72 sectors · 1%'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('horizonScanApply')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.altitudeAt(0), 15.0);
  });

  testWidgets('HorizonEditorPage launches scanner and supports undo', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        child: const HorizonEditorPage(
          siteName: 'Backyard',
          sensor: UnsupportedOrientationSensor(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder openScanner = find.byKey(
      const ValueKey<String>('horizonOpenScanner'),
    );
    await tester.ensureVisible(openScanner);
    await tester.tap(openScanner);
    await tester.pumpAndSettle();

    final Finder recordBtn = find.byKey(
      const ValueKey<String>('horizonScanRecordPoint'),
    );
    await tester.ensureVisible(recordBtn);
    await tester.tap(recordBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('horizonScanApply')));
    await tester.pumpAndSettle();

    // Editor now shows non-zero north sector from manual 15° default.
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('horizonSectorAlt_0')),
          )
          .data,
      '15°',
    );

    // Undo reverts back to 0°.
    await tester.tap(find.byKey(const ValueKey<String>('horizonUndo')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('horizonSectorAlt_0')),
          )
          .data,
      '0°',
    );
  });

  testWidgets('zero overflow at 360dp and 1440px with 145% text scale', (
    WidgetTester tester,
  ) async {
    for (final Size size in const <Size>[Size(360, 800), Size(1440, 900)]) {
      for (final Locale locale in const <Locale>[
        Locale('zh', 'TW'),
        Locale('en'),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _wrap(
            locale: locale,
            textScale: 1.45,
            child: const HorizonScannerPage(
              siteName: 'Observing Site',
              sensor: UnsupportedOrientationSensor(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('red light mode renders zero green or blue pixels', (
    WidgetTester tester,
  ) async {
    final _FakeOrientationSensor sensor = _FakeOrientationSensor();
    addTearDown(sensor.dispose);
    final GlobalKey boundaryKey = GlobalKey();

    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: _wrap(
          appearance: Appearance.red,
          child: HorizonScannerPage(siteName: 'Dark Site', sensor: sensor),
        ),
      ),
    );
    sensor.emit(
      OrientationReading.fromAim(
        azimuthDeg: 120,
        altitudeDeg: 22,
        declinationDeg: -4.5,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('horizonScanToggle')));
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final (ui.Image image, ByteData? data) =
        await tester.runAsync<(ui.Image, ByteData?)>(() async {
          final ui.Image img = await boundary.toImage();
          final ByteData? bytes = await img.toByteData();
          return (img, bytes);
        }) ??
        (throw StateError('Failed to capture image'));
    expect(data, isNotNull);
    final Uint8List bytes = data!.buffer.asUint8List();
    int impure = 0;
    for (int i = 0; i < bytes.length; i += 4) {
      if (bytes[i + 1] != 0 || bytes[i + 2] != 0) {
        impure++;
      }
    }
    image.dispose();
    expect(impure, 0, reason: 'Red-light mode must emit zero G/B pixels');
  });

  testWidgets('keeps screen awake on Android and releases on dispose', (
    WidgetTester tester,
  ) async {
    final _FakeOrientationSensor sensor = _FakeOrientationSensor();
    addTearDown(sensor.dispose);
    ScreenKeepAwake.resetForTesting();
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ScreenKeepAwake.channel, (
          MethodCall call,
        ) async {
          calls.add(call);
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ScreenKeepAwake.channel, null);
      ScreenKeepAwake.resetForTesting();
    });

    await tester.pumpWidget(
      _wrap(
        child: HorizonScannerPage(siteName: 'Dark Site', sensor: sensor),
      ),
    );
    await tester.pump();
    expect(calls, hasLength(1));
    expect(calls.first.method, 'keepScreenOn');
    expect(calls.first.arguments, <String, Object>{'enabled': true});

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(calls, hasLength(2));
    expect(calls.last.method, 'keepScreenOn');
    expect(calls.last.arguments, <String, Object>{'enabled': false});
  });
}
