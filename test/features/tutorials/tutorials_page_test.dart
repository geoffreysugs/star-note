import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/update/external_link.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tutorials/target_how_to_image_panel.dart';
import 'package:star_note/features/tutorials/tutorial_detail_page.dart';
import 'package:star_note/features/tutorials/tutorials_controller.dart';
import 'package:star_note/features/tutorials/tutorials_page.dart';
import 'package:star_note/ui/theme/palette.dart';

Future<String> _diskReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

Future<Uint8List> _colorfulTestPng() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 8, 8),
    Paint()..color = const Color(0xFF00FFFF),
  );
  canvas.drawRect(
    const Rect.fromLTWH(8, 0, 8, 8),
    Paint()..color = const Color(0xFFFFFF00),
  );
  canvas.drawRect(
    const Rect.fromLTWH(0, 8, 8, 8),
    Paint()..color = const Color(0xFF00FF00),
  );
  canvas.drawRect(
    const Rect.fromLTWH(8, 8, 8, 8),
    Paint()..color = const Color(0xFF3366FF),
  );
  final ui.Image image = await recorder.endRecording().toImage(16, 16);
  final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

Widget _wrapApp({
  required Widget home,
  Locale locale = const Locale('zh', 'TW'),
  Appearance appearance = Appearance.night,
  TextSizeMode textSize = TextSizeMode.standard,
  GlobalKey? boundaryKey,
}) {
  final LocaleController localeController = LocaleController(locale);
  final DisplayController displayController = DisplayController(
    null,
    DisplaySettings(appearance: appearance, textSize: textSize),
  );
  final Widget wrappedHome = boundaryKey == null
      ? home
      : RepaintBoundary(key: boundaryKey, child: home);
  return StarNoteApp(
    localeController: localeController,
    displayController: displayController,
    home: wrappedHome,
  );
}

void main() {
  testWidgets('TutorialsPage lists all 15 guides and filters cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrapApp(home: const TutorialsPage(contentReader: _diskReader)),
    );
    await tester.pumpAndSettle();

    expect(find.text('15 篇教學'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('tutorial-shortcut-m42-tonight')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>('tutorial-shortcut-troubleshooting-index'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('tutorial-row-sharpcap-basics')),
      findsOneWidget,
    );

    // Search narrows results.
    await tester.enterText(
      find.byKey(const ValueKey<String>('tutorials-search-field')),
      'PHD2',
    );
    await tester.pumpAndSettle();
    expect(find.text('1 篇教學'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('tutorial-row-phd2-basics')),
      findsOneWidget,
    );

    // Clear restores all 15.
    await tester.tap(
      find.byKey(const ValueKey<String>('tutorials-clear-filters')),
    );
    await tester.pumpAndSettle();
    expect(find.text('15 篇教學'), findsOneWidget);

    // Software popup filter + reset to "All software".
    await tester.tap(
      find.byKey(const ValueKey<String>('tutorials-software-filter')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ASTAP').last);
    await tester.pumpAndSettle();
    expect(find.text('1 篇教學'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('tutorials-software-filter')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('全部軟體').last);
    await tester.pumpAndSettle();
    expect(find.text('15 篇教學'), findsOneWidget);
  });

  testWidgets(
    'TutorialDetailPage shows software version, solar warning, and opens official link',
    (WidgetTester tester) async {
      final List<Uri> openedUrls = <Uri>[];
      final ExternalLinkOpener opener = ExternalLinkOpener(
        customLauncher: (Uri uri) async {
          openedUrls.add(uri);
          return true;
        },
      );
      final TutorialsController controller = TutorialsController(
        contentReader: _diskReader,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapApp(
          home: TutorialDetailPage(
            tutorialId: 'sharpcap-basics',
            controller: controller,
            linkOpener: opener,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SharpCap 4.1'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('tutorial-solar-warning-banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tutorial-official-links')),
        findsOneWidget,
      );

      // Scroll to official link and tap it.
      await tester.ensureVisible(find.text('SharpCap 官方下載頁'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SharpCap 官方下載頁'));
      await tester.pumpAndSettle();
      expect(openedUrls, <Uri>[
        Uri.parse('https://www.sharpcap.co.uk/sharpcap/downloads'),
      ]);

      // Tap solar safety button to navigate to solar-safety guide.
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('tutorial-open-solar-safety')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tutorial-open-solar-safety')),
      );
      await tester.pumpAndSettle();
      expect(find.text('太陽觀測安全指南'), findsWidgets);
    },
  );

  testWidgets('Failed link message offers a copy action and then goes away', (
    WidgetTester tester,
  ) async {
    final TutorialsController controller = TutorialsController(
      contentReader: _diskReader,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrapApp(
        home: TutorialDetailPage(
          tutorialId: 'sharpcap-basics',
          controller: controller,
          linkOpener: ExternalLinkOpener(
            customLauncher: (Uri uri) async => false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('SharpCap 官方下載頁'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SharpCap 官方下載頁'));
    await tester.pumpAndSettle();
    expect(find.text('複製網址'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('複製網址'), findsNothing);
  });

  testWidgets(
    'Workflow view renders numbered steps, interactive checklist, and toggles to full article',
    (WidgetTester tester) async {
      final TutorialsController controller = TutorialsController(
        contentReader: _diskReader,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapApp(
          home: TutorialDetailPage(
            tutorialId: 'm42-tonight',
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('tutorial-workflow-view')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('workflow-step-1')),
        findsOneWidget,
      );
      final Finder checklist = find.byKey(
        const ValueKey<String>('tutorial-workflow-checklist'),
      );
      expect(checklist, findsOneWidget);
      expect(
        find.descendant(
          of: checklist,
          matching: find.textContaining('出門前和每一步完成時對照一次'),
        ),
        findsOneWidget,
      );
      expect(find.text('已勾選 0 / 7'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('workflow-check-0')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('workflow-check-0')));
      await tester.pumpAndSettle();
      expect(find.text('已勾選 1 / 7'), findsOneWidget);

      // Toggle to full article view.
      await tester.tap(
        find.byKey(const ValueKey<String>('tutorial-view-mode-toggle')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tutorial-workflow-view')),
        findsNothing,
      );
    },
  );

  testWidgets('Troubleshooting view filters symptoms live by keyword', (
    WidgetTester tester,
  ) async {
    final TutorialsController controller = TutorialsController(
      contentReader: _diskReader,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapApp(
        locale: const Locale('en'),
        home: TutorialDetailPage(
          tutorialId: 'troubleshooting-index',
          controller: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('tutorial-troubleshooting-view')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('troubleshoot-search-field')),
      'backlash',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('declination backlash'), findsWidgets);

    await tester.enterText(
      find.byKey(const ValueKey<String>('troubleshoot-search-field')),
      'zzz-no-such-symptom',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No matching symptoms'), findsOneWidget);
  });

  testWidgets(
    'TargetHowToImagePanel opens matched workflow from target detail',
    (WidgetTester tester) async {
      const CatalogCandidate m42 = CatalogCandidate(
        id: 'dso:M42',
        designation: 'M42',
        englishName: 'Orion Nebula',
        chineseName: '獵戶座大星雲',
        category: TargetCategory.nebula,
        dsoType: 'HII',
        messierNumber: 42,
      );

      await tester.pumpWidget(
        _wrapApp(
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: TargetHowToImagePanel(
                candidate: m42,
                contentReader: _diskReader,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('怎麼拍這個'), findsOneWidget);
      expect(find.text('查看：今晚拍 M42'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('target-detail-open-workflow')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('tutorial-workflow-view')),
        findsOneWidget,
      );
      expect(find.text('今晚拍 M42'), findsWidgets);
    },
  );

  testWidgets(
    'TargetHowToImagePanel shows named primary and supporting tutorials for planetary targets and opens lucky-imaging-stacking',
    (WidgetTester tester) async {
      const CatalogCandidate jupiter = CatalogCandidate(
        id: 'planet:jupiter',
        designation: 'Jupiter',
        englishName: 'Jupiter',
        chineseName: '木星',
        category: TargetCategory.planet,
      );

      await tester.pumpWidget(
        _wrapApp(
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: TargetHowToImagePanel(
                candidate: jupiter,
                contentReader: _diskReader,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('查看：SharpCap 入門'), findsOneWidget);
      final Finder stackingButton = find.text('行星與月面疊圖：AutoStakkert! 與銳化');
      expect(stackingButton, findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>(
            'target-detail-supporting-lucky-imaging-stacking',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'target-detail-supporting-troubleshooting-index',
          ),
        ),
        findsOneWidget,
      );

      await tester.tap(stackingButton);
      await tester.pumpAndSettle();

      expect(find.text('行星與月面疊圖：AutoStakkert! 與銳化'), findsWidgets);
      expect(find.text('AutoStakkert! 4.0.11'), findsOneWidget);
    },
  );

  testWidgets(
    'TargetHowToImagePanel clarifies M42 worked example for other deep-sky targets and fits 360dp @ 145%',
    (WidgetTester tester) async {
      const CatalogCandidate m31 = CatalogCandidate(
        id: 'dso:M31',
        designation: 'M31',
        englishName: 'Andromeda Galaxy',
        chineseName: '仙女座大星系',
        category: TargetCategory.galaxy,
        dsoType: 'G',
        messierNumber: 31,
      );

      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapApp(
          textSize: TextSizeMode.extraLarge,
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: TargetHowToImagePanel(
                candidate: m31,
                contentReader: _diskReader,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('以 M42 為完整範例'), findsOneWidget);
      expect(find.text('查看：今晚拍 M42'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('target-detail-supporting-nina-basics'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('target-detail-supporting-siril-deep-sky'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Responsive layout: 360dp @ 145% text scale and 1440px desktop have zero overflow',
    (WidgetTester tester) async {
      final List<Size> sizes = <Size>[
        const Size(360, 740),
        const Size(1440, 900),
      ];
      for (final Size size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey<Size>(size),
            child: _wrapApp(
              textSize: size.width <= 400
                  ? TextSizeMode.extraLarge
                  : TextSizeMode.standard,
              home: const TutorialsPage(contentReader: _diskReader),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'TutorialsPage @$size');

        final Finder sharpCapRow = find.byKey(
          const ValueKey<String>('tutorial-row-sharpcap-basics'),
        );
        await tester.ensureVisible(sharpCapRow);
        await tester.pumpAndSettle();
        await tester.tap(sharpCapRow);
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'TutorialDetailPage @$size',
        );
      }
    },
  );

  testWidgets(
    'Red-light mode emits strictly zero green and blue pixels across TutorialsPage and reader imagery',
    (WidgetTester tester) async {
      final Uint8List? pngBytes = await tester.runAsync<Uint8List>(
        _colorfulTestPng,
      );
      expect(pngBytes, isNotNull);
      final GlobalKey boundaryKey = GlobalKey();
      tester.view.physicalSize = const Size(420, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<String> readerWithImage(String path) async {
        final String base = await _diskReader(path);
        if (path.endsWith('sharpcap-basics/zh_TW.md')) {
          return '$base\n\n![Color test](images/test.png)\n\n<!-- screenshot: Test placeholder -->';
        }
        return base;
      }

      final TutorialsController controller = TutorialsController(
        contentReader: readerWithImage,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapApp(
          appearance: Appearance.red,
          boundaryKey: boundaryKey,
          home: TutorialDetailPage(
            tutorialId: 'sharpcap-basics',
            controller: controller,
            imageBuilder: (BuildContext _, String _, String alt) =>
                Image.memory(pngBytes!, width: 120, height: 120),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll down so the color test image is visible on screen too.
      final Finder scrollable = find.byType(SingleChildScrollView).first;
      await tester.drag(scrollable, const Offset(0, -2400));
      await tester.pumpAndSettle();

      final ByteData? rgba = await tester.runAsync<ByteData?>(() async {
        final RenderRepaintBoundary boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final ui.Image image = await boundary.toImage();
        final ByteData? data = await image.toByteData();
        image.dispose();
        return data;
      });
      expect(rgba, isNotNull);

      final Uint8List pixels = rgba!.buffer.asUint8List();
      int nonRedPixels = 0;
      for (int i = 0; i < pixels.length; i += 4) {
        final int g = pixels[i + 1];
        final int b = pixels[i + 2];
        if (g > 0 || b > 0) {
          nonRedPixels++;
        }
      }
      expect(
        nonRedPixels,
        0,
        reason: 'Red-light mode must emit zero green/blue pixels',
      );
    },
  );
}
