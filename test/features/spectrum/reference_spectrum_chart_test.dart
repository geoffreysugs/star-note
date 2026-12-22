import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/spectrum/spectral_lines.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/spectrum/reference_spectrum_chart.dart';
import 'package:star_note/ui/theme/palette.dart';

Future<void> _assertPureRedBoundary(
  WidgetTester tester,
  Key boundaryKey,
) async {
  final RenderRepaintBoundary boundary = tester.renderObject(
    find.byKey(boundaryKey),
  );
  final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
    final ui.Image image = await boundary.toImage();
    final ByteData? data = await image.toByteData();
    image.dispose();
    return data;
  });
  expect(bytes, isNotNull);

  final Uint8List rgba = bytes!.buffer.asUint8List();
  int nonRedCount = 0;
  int redLitCount = 0;
  for (int i = 0; i < rgba.length; i += 4) {
    final int r = rgba[i];
    final int g = rgba[i + 1];
    final int b = rgba[i + 2];
    if (g != 0 || b != 0) {
      nonRedCount++;
    }
    if (r > 0) {
      redLitCount++;
    }
  }
  expect(
    nonRedCount,
    0,
    reason: 'Red-light mode must never emit green or blue pixels',
  );
  expect(redLitCount, greaterThan(0));
}

void main() {
  testWidgets('absorption markers are dashed, emission markers solid', (
    WidgetTester tester,
  ) async {
    Future<List<double>> markerLengths(SpectralReferenceProfile profile) async {
      await tester.pumpWidget(
        StarNoteApp(
          home: Scaffold(
            body: ReferenceSpectrumChart(
              profile: profile,
              compact: true,
              showLegend: false,
              highResolution: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Finder canvas = find
          .descendant(
            of: find.byType(ReferenceSpectrumChart),
            matching: find.byType(CustomPaint),
          )
          .first;
      final TestRecordingCanvas recording = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(canvas)
          .painter!
          .paint(recording, tester.getSize(canvas));
      // Vertical lines inside the plot are the line markers in compact mode.
      return <double>[
        for (final RecordedInvocation call in recording.invocations)
          if (call.invocation.memberName == #drawLine)
            if (call.invocation.positionalArguments
                case [final Offset from, final Offset to, ...]
                when from.dx == to.dx)
              to.dy - from.dy,
      ];
    }

    final List<double> absorption = await markerLengths(
      SpectralLines.referenceProfile(
        category: SpectralTargetCategory.obafgkmTour,
        spectralClass: SpectralClass.a,
      ),
    );
    expect(absorption, isNotEmpty);
    expect(absorption, everyElement(lessThanOrEqualTo(4)));

    final List<double> emission = await markerLengths(
      SpectralLines.referenceProfile(
        category: SpectralTargetCategory.planetaryNebula,
      ),
    );
    expect(emission, isNotEmpty);
    expect(emission, everyElement(greaterThan(4)));
  });

  group('SpectrumCurveSampler', () {
    test('Planck continuum slopes blue for O stars and red for M stars', () {
      final SampledSpectrumCurve oCurve = SpectrumCurveSampler.sample(
        SpectralLines.referenceProfile(
          category: SpectralTargetCategory.obafgkmTour,
          spectralClass: SpectralClass.o,
        ),
      );
      final SampledSpectrumCurve mCurve = SpectrumCurveSampler.sample(
        SpectralLines.referenceProfile(
          category: SpectralTargetCategory.obafgkmTour,
          spectralClass: SpectralClass.m,
        ),
      );

      expect(oCurve.fluxAt(400), greaterThan(oCurve.fluxAt(680)));
      expect(mCurve.fluxAt(680), greaterThan(mCurve.fluxAt(420)));
    });

    test('A-type star has clear Balmer absorption troughs at Hβ and Hα', () {
      final SampledSpectrumCurve aCurve = SpectrumCurveSampler.sample(
        SpectralLines.referenceProfile(
          category: SpectralTargetCategory.obafgkmTour,
          spectralClass: SpectralClass.a,
        ),
      );

      expect(aCurve.fluxAt(486.1), lessThan(aCurve.fluxAt(470.0) * 0.65));
      expect(aCurve.fluxAt(656.3), lessThan(aCurve.fluxAt(640.0) * 0.65));
    });

    test(
      'Planetary nebula shows [O III] 500.7 nm peak over near-zero continuum',
      () {
        final SampledSpectrumCurve pnCurve = SpectrumCurveSampler.sample(
          SpectralLines.referenceProfile(
            category: SpectralTargetCategory.planetaryNebula,
          ),
        );

        expect(pnCurve.fluxAt(550.0), lessThan(0.08));
        expect(pnCurve.fluxAt(500.7), greaterThan(0.8));
      },
    );

    test(
      'P Cygni profile has blue-shifted dip and red-shifted emission peak',
      () {
        final SampledSpectrumCurve pCyg = SpectrumCurveSampler.sample(
          SpectralLines.referenceProfile(
            category: SpectralTargetCategory.beStar,
            customLines: SpectralLines.pCygniLines,
          ),
          highResolution: true,
        );

        final double continuum = pCyg.fluxAt(630.0);
        expect(pCyg.fluxAt(654.0), lessThan(continuum * 0.75));
        expect(pCyg.fluxAt(658.0), greaterThan(continuum * 1.25));
      },
    );

    test('Carbon star shows C₂ Swan molecular band depression', () {
      final SampledSpectrumCurve carbon = SpectrumCurveSampler.sample(
        SpectralLines.referenceProfile(
          category: SpectralTargetCategory.carbonStar,
        ),
      );

      expect(carbon.fluxAt(514.0), lessThan(carbon.fluxAt(530.0) * 0.65));
    });
  });

  group('ReferenceSpectrumChart widget', () {
    testWidgets('renders in night, day, and compact modes without overflow', (
      WidgetTester tester,
    ) async {
      final SpectralReferenceProfile profile = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.carbonStar,
      );

      for (final Appearance appearance in <Appearance>[
        Appearance.night,
        Appearance.day,
      ]) {
        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(const Locale('en')),
            displayController: DisplayController(
              null,
              DisplaySettings(appearance: appearance),
            ),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    ReferenceSpectrumChart(profile: profile),
                    const SizedBox(height: 12),
                    ReferenceSpectrumChart(
                      profile: profile,
                      compact: true,
                      showLegend: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('red-light mode emits strictly zero green and blue pixels', (
      WidgetTester tester,
    ) async {
      const Key boundaryKey = ValueKey<String>('chart-red-boundary');
      final SpectralReferenceProfile starProfile =
          SpectralLines.referenceProfile(
            category: SpectralTargetCategory.beStar,
            customLines: SpectralLines.pCygniLines,
          );
      final SpectralReferenceProfile nebulaProfile =
          SpectralLines.referenceProfile(
            category: SpectralTargetCategory.planetaryNebula,
          );

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('zh', 'TW')),
          displayController: DisplayController(
            null,
            const DisplaySettings(appearance: Appearance.red),
          ),
          home: RepaintBoundary(
            key: boundaryKey,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    ReferenceSpectrumChart(
                      profile: starProfile,
                      highResolution: true,
                    ),
                    const SizedBox(height: 12),
                    ReferenceSpectrumChart(
                      profile: nebulaProfile,
                      compact: true,
                      showLegend: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _assertPureRedBoundary(tester, boundaryKey);
    });
  });
}
