// Runs on a real device or emulator (T0.17):
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/device_test.dart -d <windows | emulator-5554>
//
// Checks that the native engine on this platform reproduces the golden
// digest, measures the night-batch speed on this hardware, and captures
// screenshots. The driver writes screenshots to docs/screenshots/p0/ and the
// numbers to build/device_report_<platform>.json.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/features/debug/ephemeris_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';

import 'engine_digest.dart';
import 'engine_digest_golden.dart';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final Map<String, Object?> report = <String, Object?>{
    'platform': Platform.operatingSystem,
    // Includes the target, e.g. "on "android_x64"".
    'runtime': Platform.version,
  };
  final Map<String, String> screenshots = <String, String>{};

  tearDownAll(() {
    report['screenshots'] = screenshots;
    binding.reportData = report;
  });

  test('engine digest matches the golden', () {
    final List<DigestEntry> digest = computeEngineDigest();
    final List<String> problems = compareEngineDigest(
      digest,
      engineDigestGolden,
    );
    report['digestEntries'] = digest.length;
    report['digestWorst'] = worstDigestDifference(digest, engineDigestGolden);
    report['digestProblems'] = problems.take(20).toList();
    expect(problems, isEmpty);
  });

  test('3000 objects × 72 samples within 1 s', () {
    final math.Random rnd = math.Random(42);
    const int n = 3000;
    final Float64List ra = Float64List.fromList(
      List<double>.generate(n, (_) => rnd.nextDouble() * 24),
    );
    final Float64List dec = Float64List.fromList(
      List<double>.generate(
        n,
        (_) => math.asin(rnd.nextDouble() * 2 - 1) * 180 / math.pi,
      ),
    );
    const Observer o = Observer(latitudeDeg: 24.14, longitudeDeg: 121.27);
    final DateTime start = DateTime.utc(2026, 12, 21, 9);
    AstroEngine.fixedHorizon(ra, dec, start, o);

    final Stopwatch sw = Stopwatch()..start();
    for (int i = 0; i < 72; i++) {
      AstroEngine.fixedHorizon(
        ra,
        dec,
        start.add(Duration(minutes: 10 * i)),
        o,
      );
    }
    sw.stop();
    report['nightBatchMs'] = sw.elapsedMilliseconds;
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });

  group('screenshots', () {
    final GlobalKey boundary = GlobalKey();

    Future<void> shoot(WidgetTester tester, String name) async {
      await tester.pumpAndSettle();
      final RenderRepaintBoundary rb =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final double ratio = tester.view.devicePixelRatio;
      final ByteData? png = await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await rb.toImage(pixelRatio: ratio);
        try {
          return await image.toByteData(format: ui.ImageByteFormat.png);
        } finally {
          image.dispose();
        }
      });
      screenshots[name] = base64Encode(png!.buffer.asUint8List());
    }

    Future<void> pump(WidgetTester tester, Locale locale, Widget? home) async {
      final LocaleController controller = LocaleController(locale);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: StarNoteApp(localeController: controller, home: home),
        ),
      );
    }

    testWidgets('home', (WidgetTester tester) async {
      await pump(tester, const Locale('zh', 'TW'), null);
      await shoot(tester, 'home-night');
    });

    testWidgets('ephemeris, Taipei and Tromsø', (WidgetTester tester) async {
      await pump(
        tester,
        const Locale('zh', 'TW'),
        EphemerisPage(
          initialTime: DateTime.utc(2026, 12, 11, 13),
          initialUtcOffset: const Duration(hours: 8),
        ),
      );
      await shoot(tester, 'ephemeris-taipei');
      await tester.tap(find.text('特羅姆瑟'));
      await shoot(tester, 'ephemeris-tromso');
    });

    testWidgets('ephemeris in English', (WidgetTester tester) async {
      await pump(
        tester,
        const Locale('en'),
        EphemerisPage(
          initialTime: DateTime.utc(2026, 12, 11, 13),
          initialUtcOffset: const Duration(hours: 8),
        ),
      );
      await shoot(tester, 'ephemeris-taipei-en');
    });
  });
}
