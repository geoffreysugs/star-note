import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sensors/sensors.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/pointer/sky_pointer_page.dart';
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

({TonightPlan plan, PlannedTarget target, DateTime now}) _fixture({
  double targetAzDeg = 180,
  double targetAltDeg = 45,
}) {
  final DateTime start = DateTime.utc(2026, 12, 20, 12);
  final NightGrid grid = NightGrid(
    start: start,
    step: const Duration(minutes: 10),
    count: 3,
  );
  final Horizontal pos = Horizontal(targetAzDeg, targetAltDeg);
  final PlannedTarget target = PlannedTarget(
    candidate: const CatalogCandidate(
      id: 'NGC1976',
      designation: 'M42',
      englishName: 'Orion Nebula',
      chineseName: '獵戶座大星雲',
      category: TargetCategory.nebula,
      dsoType: 'HII',
      constellation: 'Ori',
      raHours: 5.588,
      decDeg: -5.391,
      photometry: TargetPhotometry(magnitude: 4.0),
      messierNumber: 42,
    ),
    raHours: 5.588,
    decDeg: -5.391,
    magnitude: 4.0,
    bestScore: 86,
    bestTime: start.add(const Duration(minutes: 10)),
    bestPosition: pos,
    bestLimitingFactor: LimitingFactor.none,
    peakAltitudeDeg: targetAltDeg,
    visibleSpans: const [],
    track: TargetTrack(
      id: 'NGC1976',
      positions: <Horizontal>[pos, pos, pos],
      scores: const <double>[84, 86, 82],
    ),
  );
  final NightWindow night = NightWindow(
    start: start,
    end: grid.end,
    solarMidnight: start.add(const Duration(minutes: 10)),
    sunAltitudeAtMidnightDeg: -65,
    darkness: Darkness.astronomical,
    sunset: start,
    sunrise: grid.end,
  );
  final TonightPlan plan = TonightPlan(
    site: ObservingSite(
      id: 's1',
      name: 'Hehuanshan',
      latitudeDeg: 24.142,
      longitudeDeg: 121.275,
      elevationM: 3275,
      timeZoneId: 'Asia/Taipei',
    ),
    eveningDate: const LocalDate(2026, 12, 20),
    night: night,
    viewport: TimeSpan(start, grid.end),
    grid: grid,
    darkSky: SkyBrightness.fromBortle(3),
    skyGlowCovered: true,
    instrument: const Instrument.nakedEye(),
    moon: const MoonNightSummary(
      phaseAngleDeg: 140,
      illuminatedFraction: 0.1,
      isWaxing: true,
      maxAltitudeDeg: -30,
      isUpDuringDark: false,
    ),
    suitabilityScore: 88,
    suitability: NightSuitability.excellent,
    schedule: const NightSchedule(
      entries: <ScheduledObservation>[],
      unscheduled: <String>[],
      value: 0,
    ),
    targets: <PlannedTarget>[target],
    topRecommendations: <PlannedTarget>[target],
    visibleCount: 1,
  );
  return (
    plan: plan,
    target: target,
    now: start.add(const Duration(minutes: 10)),
  );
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
  testWidgets('updates guidance and lock-on state from live sensor stream', (
    WidgetTester tester,
  ) async {
    final f = _fixture(targetAzDeg: 180, targetAltDeg: 45);
    final _FakeOrientationSensor sensor = _FakeOrientationSensor();
    addTearDown(sensor.dispose);

    await tester.pumpWidget(
      _wrap(
        child: SkyPointerPage(
          target: f.target,
          plan: f.plan,
          sensor: sensor,
          now: f.now,
          liveClock: false,
        ),
      ),
    );

    // Verify site coordinates were passed to the sensor for declination.
    expect(sensor.lastLatitudeDeg, closeTo(f.plan.site.latitudeDeg, 1e-6));
    expect(sensor.lastLongitudeDeg, closeTo(f.plan.site.longitudeDeg, 1e-6));
    expect(sensor.lastElevationM, closeTo(f.plan.site.elevationM, 1e-6));

    // Emit initial reading pointing away from target with low accuracy and
    // applied magnetic declination.
    sensor.emit(
      OrientationReading.fromAim(
        azimuthDeg: 150,
        altitudeDeg: 30,
        accuracy: OrientationAccuracy.low,
        source: OrientationSensorSource.rotationVector,
        declinationDeg: -4.5,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('sky-pointer-calibration')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sky-pointer-declination')),
      findsOneWidget,
    );
    expect(find.textContaining('−4.5° (applied)'), findsOneWidget);
    expect(find.textContaining('Turn right'), findsOneWidget);
    expect(find.textContaining('Raise'), findsOneWidget);

    // Emit locked-on readings until smoothed vector enters 5° tolerance.
    for (int i = 0; i < 20; i++) {
      sensor.emit(
        OrientationReading.fromAim(
          azimuthDeg: 180,
          altitudeDeg: 45,
          declinationDeg: -4.5,
        ),
      );
    }
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('sky-pointer-calibration')),
      findsNothing,
    );
    expect(find.text('On target'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('sky-pointer-declination')),
      findsOneWidget,
    );
  });

  testWidgets('shows behind-observer and below-horizon warnings', (
    WidgetTester tester,
  ) async {
    final f = _fixture(targetAzDeg: 180, targetAltDeg: -15);
    final _FakeOrientationSensor sensor = _FakeOrientationSensor();
    addTearDown(sensor.dispose);

    await tester.pumpWidget(
      _wrap(
        child: SkyPointerPage(
          target: f.target,
          plan: f.plan,
          sensor: sensor,
          now: f.now,
          liveClock: false,
        ),
      ),
    );
    sensor.emit(OrientationReading.fromAim(azimuthDeg: 0, altitudeDeg: 30));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('sky-pointer-below-horizon')),
      findsOneWidget,
    );
    expect(find.textContaining('behind you'), findsOneWidget);
  });

  testWidgets('unsupported sensor falls back to manual preview sliders', (
    WidgetTester tester,
  ) async {
    final f = _fixture(targetAzDeg: 180, targetAltDeg: 45);
    await tester.pumpWidget(
      _wrap(
        child: SkyPointerPage(
          target: f.target,
          plan: f.plan,
          sensor: const UnsupportedOrientationSensor(),
          now: f.now,
          liveClock: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('sky-pointer-unsupported')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sky-pointer-manual-az')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sky-pointer-manual-alt')),
      findsOneWidget,
    );
  });

  testWidgets('zero overflow at 360dp and 1440px with 145% text scale', (
    WidgetTester tester,
  ) async {
    final f = _fixture(targetAzDeg: 215, targetAltDeg: 42);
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
            child: SkyPointerPage(
              target: f.target,
              plan: f.plan,
              sensor: const UnsupportedOrientationSensor(),
              now: f.now,
              liveClock: false,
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
    final f = _fixture(targetAzDeg: 180, targetAltDeg: 45);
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
          child: SkyPointerPage(
            target: f.target,
            plan: f.plan,
            sensor: sensor,
            now: f.now,
            liveClock: false,
          ),
        ),
      ),
    );
    sensor.emit(
      OrientationReading.fromAim(
        azimuthDeg: 155,
        altitudeDeg: 32,
        declinationDeg: -4.5,
      ),
    );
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
    final f = _fixture();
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
        child: SkyPointerPage(
          target: f.target,
          plan: f.plan,
          sensor: sensor,
          now: f.now,
          liveClock: false,
        ),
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

  testWidgets('does not invoke keepScreenOn channel on Windows', (
    WidgetTester tester,
  ) async {
    final f = _fixture();
    final _FakeOrientationSensor sensor = _FakeOrientationSensor();
    addTearDown(sensor.dispose);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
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
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ScreenKeepAwake.channel, null);
      ScreenKeepAwake.resetForTesting();
    });

    await tester.pumpWidget(
      _wrap(
        child: SkyPointerPage(
          target: f.target,
          plan: f.plan,
          sensor: sensor,
          now: f.now,
          liveClock: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(calls, isEmpty);
  });
}
