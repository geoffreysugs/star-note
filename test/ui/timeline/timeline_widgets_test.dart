import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';
import 'package:star_note/ui/timeline/timeline.dart';

NightWindow _taipeiNight() => NightWindow.compute(
  const Observer(latitudeDeg: 25.033, longitudeDeg: 121.565, elevationM: 10),
  DateTime.utc(2026, 12, 13, 4), // 12:00 UTC+8
);

void main() {
  testWidgets(
    'NightTimeline and AltitudeSparkline integrate with NightScheduler and '
    'switch Semantics between zh_TW and en',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final LocaleController locale = LocaleController(
        const Locale('zh', 'TW'),
      );
      addTearDown(locale.dispose);
      try {
        final NightWindow night = _taipeiNight();
        final NightGrid grid = NightGrid(
          start: DateTime.utc(2026, 12, 13, 10), // 18:00 UTC+8
          step: const Duration(hours: 1),
          count: 9, // 18:00 .. 02:00
        );
        final TargetTrack m42Track = TargetTrack(
          id: 'M42',
          scores: const <double>[15, 30, 55, 78, 88, 82, 65, 45, 20],
          positions: const <Horizontal>[
            Horizontal(95, -5),
            Horizontal(105, 12),
            Horizontal(118, 28),
            Horizontal(138, 45),
            Horizontal(175, 60),
            Horizontal(215, 56),
            Horizontal(242, 41),
            Horizontal(256, 24),
            Horizontal(268, 7),
          ],
          dwell: const Duration(minutes: 30),
        );
        final NightSchedule schedule = NightScheduler.plan(
          grid: grid,
          tracks: <TargetTrack>[m42Track],
        );
        expect(schedule.entries, hasLength(1));

        int taps = 0;
        final TimelineTrack rowM42 = TimelineTrack.fromTargetTrack(
          grid: grid,
          track: m42Track,
          scheduled: schedule.entries.single,
          code: 'M42',
          label: '獵戶座大星雲',
          emphasized: true,
          onTap: () => taps++,
        );
        const TimelineTrack rowUnseen = TimelineTrack(
          id: 'M31',
          code: 'M31',
          label: '仙女座星系',
        );

        final TimeSpan sparkSpan = TimeSpan(grid.start, grid.end);

        await tester.pumpWidget(
          StarNoteApp(
            localeController: locale,
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  NightTimeline(
                    night: night,
                    timeZoneId: 'Asia/Taipei',
                    now: DateTime.utc(2026, 12, 13, 14, 30),
                    tracks: <TimelineTrack>[rowM42, rowUnseen],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      AltitudeSparkline.fromPositions(
                        key: const ValueKey<String>('spark-m42'),
                        positions: m42Track.positions,
                        span: sparkSpan,
                        highlightSpan: TimeSpan(
                          schedule.entries.single.start,
                          schedule.entries.single.end,
                        ),
                        now: DateTime.utc(2026, 12, 13, 14, 30),
                        thresholdDeg: 30,
                        timeZoneId: 'Asia/Taipei',
                      ),
                      const SizedBox(width: 12),
                      const AltitudeSparkline(
                        key: ValueKey<String>('spark-below'),
                        altitudesDeg: <double>[-40, -25, -18, -32],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Chinese accessibility labels.
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('timeline-track-M42')),
              )
              .label,
          contains('可見'),
        );
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('timeline-track-M42')),
              )
              .label,
          contains('排定'),
        );
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('timeline-track-M31')),
              )
              .label,
          contains('此時段內不可見'),
        );
        expect(
          tester
              .getSemantics(find.byKey(const ValueKey<String>('spark-m42')))
              .label,
          '高度曲線，22:00 最高 +60.0°',
        );
        expect(
          tester
              .getSemantics(find.byKey(const ValueKey<String>('spark-below')))
              .label,
          '整晚在地平線下',
        );

        // Tap interaction.
        await tester.tap(
          find.byKey(const ValueKey<String>('timeline-track-M42')),
        );
        await tester.pump();
        expect(taps, 1);

        // Switch to English and re-check semantics.
        await locale.select(const Locale('en'));
        await tester.pumpAndSettle();
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('timeline-track-M42')),
              )
              .label,
          contains('scheduled'),
        );
        expect(
          tester
              .getSemantics(find.byKey(const ValueKey<String>('spark-m42')))
              .label,
          'Altitude curve, highest +60.0° at 22:00',
        );
        expect(
          tester
              .getSemantics(find.byKey(const ValueKey<String>('spark-below')))
              .label,
          'Below the horizon all night',
        );
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'renders without overflow at 360dp (including 1.6x text scale) and 1440px',
    (WidgetTester tester) async {
      final NightWindow night = _taipeiNight();
      final List<TimelineTrack> tracks = <TimelineTrack>[
        TimelineTrack(
          id: 'long-zh',
          code: 'NGC 1976',
          label: '獵戶座大星雲（梅西耶四十二號明亮彌漫發射星雲）',
          visibleSpans: <TimeSpan>[
            TimeSpan(
              DateTime.utc(2026, 12, 13, 11, 20),
              DateTime.utc(2026, 12, 13, 20, 10),
            ),
          ],
          highlightSpans: <TimeSpan>[
            TimeSpan(
              DateTime.utc(2026, 12, 13, 14, 15),
              DateTime.utc(2026, 12, 13, 14, 45),
            ),
          ],
          peakTime: DateTime.utc(2026, 12, 13, 15, 40),
          emphasized: true,
        ),
        TimelineTrack(
          id: 'long-en',
          code: 'Caldwell 14',
          label: 'Double Cluster in Perseus (h & Chi Persei)',
          visibleSpans: <TimeSpan>[
            TimeSpan(
              DateTime.utc(2026, 12, 13, 10),
              DateTime.utc(2026, 12, 13, 19),
            ),
          ],
        ),
      ];

      Widget buildTestApp({double textScale = 1.0}) => StarNoteApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                // Header-only summary strip.
                NightTimeline(
                  night: night,
                  utcOffset: const Duration(hours: 8),
                  now: DateTime.utc(2026, 12, 13, 15),
                ),
                const SizedBox(height: 16),
                // Full multi-row timeline.
                NightTimeline(
                  night: night,
                  utcOffset: const Duration(hours: 8),
                  now: DateTime.utc(2026, 12, 13, 15),
                  tracks: tracks,
                ),
                const SizedBox(height: 16),
                const Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'M42 獵戶座大星雲',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8),
                    AltitudeSparkline(
                      altitudesDeg: <double>[-15, 12, 42, 68, 51, 18, -10],
                      thresholdDeg: 30,
                      emphasized: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      // 360dp narrow mobile viewport.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 360dp with 1.6x and 2.0x large-font accessibility scaling.
      await tester.pumpWidget(buildTestApp(textScale: 1.6));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildTestApp(textScale: 2.0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 1440px Windows desktop viewport in paper (day) appearance.
      final AppearanceController dayMode = AppearanceController(Appearance.day);
      addTearDown(dayMode.dispose);
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpWidget(
        StarNoteApp(
          appearanceController: dayMode,
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                NightTimeline(
                  night: night,
                  utcOffset: const Duration(hours: 8),
                  now: DateTime.utc(2026, 12, 13, 15),
                  tracks: tracks,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TimelineTrack factories handle NaN samples, altitude thresholds, and '
    'unknown timeZoneId fallback gracefully',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      try {
        final NightGrid grid = NightGrid(
          start: DateTime.utc(2026, 12, 13, 12),
          step: const Duration(hours: 1),
          count: 5,
        );
        final TargetTrack nanTrack = TargetTrack(
          id: 'NaN-test',
          scores: const <double>[50, 60, 70, 70, double.nan],
          positions: const <Horizontal>[
            Horizontal(100, double.nan),
            Horizontal(120, 30),
            Horizontal(150, 55),
            Horizontal(190, 55),
            Horizontal(220, 20),
          ],
        );
        final TimelineTrack fromTarget = TimelineTrack.fromTargetTrack(
          grid: grid,
          track: nanTrack,
        );
        // Plateau across index 2 (14:00) and index 3 (15:00) centres at 14:30.
        expect(fromTarget.peakTime, DateTime.utc(2026, 12, 13, 14, 30));

        final TimelineTrack fromAlts = TimelineTrack.fromAltitudes(
          id: 'Alt-test',
          code: 'M45',
          start: DateTime.utc(2026, 12, 13, 12),
          step: const Duration(hours: 1),
          altitudesDeg: const <double>[0, 20, 50, 20, 0],
        );
        expect(fromAlts.visibleSpans, <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 12, 13, 13),
            DateTime.utc(2026, 12, 13, 15),
          ),
        ]);
        expect(fromAlts.peakTime, DateTime.utc(2026, 12, 13, 14));

        await tester.pumpWidget(
          StarNoteApp(
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  NightTimeline(
                    night: _taipeiNight(),
                    timeZoneId: 'Invalid/Zone',
                    utcOffset: const Duration(hours: 8),
                    tracks: <TimelineTrack>[fromAlts],
                  ),
                  AltitudeSparkline(
                    key: const ValueKey<String>('spark-fallback'),
                    altitudesDeg: const <double>[10, 50, 10],
                    span: TimeSpan(
                      DateTime.utc(2026, 12, 13, 12),
                      DateTime.utc(2026, 12, 13, 16),
                    ),
                    timeZoneId: 'Invalid/Zone',
                    utcOffset: const Duration(hours: 8),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('spark-fallback')),
              )
              .label,
          contains('22:00'),
        );
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('liveNow timer advances cleanly and cancels on dispose', (
    WidgetTester tester,
  ) async {
    final NightWindow night = _taipeiNight();
    await tester.pumpWidget(
      StarNoteApp(
        home: Scaffold(body: NightTimeline(night: night, liveNow: true)),
      ),
    );
    await tester.pump(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));

    // Unmounting cancels the periodic timer cleanly (flutter_test fails if any
    // pending timer leaks).
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'red-light mode renders zero green and zero blue pixels across the '
    'entire NightTimeline and AltitudeSparkline canvas',
    (WidgetTester tester) async {
      final AppearanceController appearance = AppearanceController(
        Appearance.red,
      );
      addTearDown(appearance.dispose);

      final GlobalKey boundaryKey = GlobalKey();
      final NightWindow night = _taipeiNight();
      final TimeSpan fullNight = TimeSpan(night.start, night.end);

      await tester.pumpWidget(
        StarNoteApp(
          appearanceController: appearance,
          home: Scaffold(
            body: RepaintBoundary(
              key: boundaryKey,
              child: ColoredBox(
                color: Palette.red.background,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      NightTimeline(
                        night: night,
                        viewport: fullNight,
                        utcOffset: const Duration(hours: 8),
                        now: DateTime.utc(2026, 12, 13, 15),
                        tracks: <TimelineTrack>[
                          TimelineTrack(
                            id: 'M42',
                            code: 'M42',
                            label: 'Orion',
                            visibleSpans: <TimeSpan>[
                              TimeSpan(
                                DateTime.utc(2026, 12, 13, 11),
                                DateTime.utc(2026, 12, 13, 21),
                              ),
                            ],
                            highlightSpans: <TimeSpan>[
                              TimeSpan(
                                DateTime.utc(2026, 12, 13, 14),
                                DateTime.utc(2026, 12, 13, 16),
                              ),
                            ],
                            peakTime: DateTime.utc(2026, 12, 13, 15, 30),
                            emphasized: true,
                          ),
                          TimelineTrack(
                            id: 'M45',
                            code: 'M45',
                            label: 'Pleiades',
                            visibleSpans: <TimeSpan>[
                              TimeSpan(
                                DateTime.utc(2026, 12, 13, 10),
                                DateTime.utc(2026, 12, 13, 19),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AltitudeSparkline(
                        altitudesDeg: const <double>[
                          -20,
                          15,
                          48,
                          76,
                          62,
                          25,
                          -10,
                        ],
                        span: fullNight,
                        highlightSpan: TimeSpan(
                          DateTime.utc(2026, 12, 13, 13),
                          DateTime.utc(2026, 12, 13, 18),
                        ),
                        now: DateTime.utc(2026, 12, 13, 15),
                        thresholdDeg: 30,
                        width: 180,
                        height: 44,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      late final ByteData? rgba;
      late final int pixelCount;
      await tester.runAsync(() async {
        final RenderRepaintBoundary boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final ui.Image image = await boundary.toImage();
        pixelCount = image.width * image.height;
        rgba = await image.toByteData();
        image.dispose();
      });

      expect(rgba, isNotNull);
      final Uint8List bytes = rgba!.buffer.asUint8List();
      expect(bytes.length, pixelCount * 4);

      int maxRed = 0;
      int nonZeroGreenPixels = 0;
      int nonZeroBluePixels = 0;
      for (int i = 0; i < bytes.length; i += 4) {
        final int r = bytes[i];
        final int g = bytes[i + 1];
        final int b = bytes[i + 2];
        if (r > maxRed) {
          maxRed = r;
        }
        if (g != 0) {
          nonZeroGreenPixels++;
        }
        if (b != 0) {
          nonZeroBluePixels++;
        }
      }

      // Confirm content actually rendered in bright red, and zero non-red light
      // exists anywhere in the rasterized output.
      expect(maxRed, greaterThan(200));
      expect(nonZeroGreenPixels, 0);
      expect(nonZeroBluePixels, 0);
    },
  );
}
