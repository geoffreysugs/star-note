import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/place_search.dart' show HttpReply;
import 'package:star_note/core/update/app_version.dart';
import 'package:star_note/core/update/external_link.dart';
import 'package:star_note/core/update/update_checker.dart';
import 'package:star_note/core/update/update_settings.dart';
import 'package:star_note/core/update/update_store.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/settings/update_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

Future<void> _assertPureRedPixels(
  WidgetTester tester,
  GlobalKey boundaryKey, {
  required String label,
}) async {
  final RenderRepaintBoundary boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ByteData? data = await tester.runAsync<ByteData?>(() async {
    final ui.Image image = await boundary.toImage();
    try {
      return await image.toByteData();
    } finally {
      image.dispose();
    }
  });
  expect(data, isNotNull);
  final Uint8List bytes = data!.buffer.asUint8List();
  int nonRed = 0;
  for (int i = 0; i < bytes.length; i += 4) {
    final int g = bytes[i + 1];
    final int b = bytes[i + 2];
    final int a = bytes[i + 3];
    if (a > 0 && (g != 0 || b != 0)) {
      nonRed++;
    }
  }
  expect(nonRed, 0, reason: '$label emitted $nonRed non-red pixels');
}

void main() {
  const String testUrl = 'https://starnote.example/releases/latest.json';

  group('UpdateController error handling', () {
    test(
      'resets isChecking and returns offlineOrError on unexpected exception',
      () async {
        final UpdateController controller = UpdateController(
          store: MemoryUpdateStore(const UpdateSettings(checkUrl: testUrl)),
          checker: UpdateChecker(
            get: (Uri _, Map<String, String> _) =>
                Future<HttpReply>.error(StateError('boom')),
            currentVersion: AppVersion.parse('1.0.0+1'),
          ),
        );
        addTearDown(controller.dispose);
        await controller.load();

        final UpdateCheckResult res = await controller.checkNow();
        expect(controller.isChecking, isFalse);
        expect(res.status, UpdateCheckStatus.offlineOrError);
        expect(res.errorDetail, 'unexpected');
        expect(controller.result.status, UpdateCheckStatus.offlineOrError);
      },
    );

    test('checkOnStartup degrades silently on unexpected exception', () async {
      final UpdateController controller = UpdateController(
        store: MemoryUpdateStore(const UpdateSettings(checkUrl: testUrl)),
        checker: UpdateChecker(
          get: (Uri _, Map<String, String> _) =>
              Future<HttpReply>.error(StateError('boom')),
          currentVersion: AppVersion.parse('1.0.0+1'),
        ),
      );
      addTearDown(controller.dispose);
      await controller.load();

      final UpdateCheckResult res = await controller.checkOnStartup();
      expect(controller.isChecking, isFalse);
      expect(res.status, UpdateCheckStatus.idle);
    });
  });

  group('UpdateBanner and details dialog', () {
    testWidgets('stays hidden when unconfigured or offline on startup', (
      WidgetTester tester,
    ) async {
      final UpdateController unconfigured = UpdateController(
        store: MemoryUpdateStore(),
      );
      addTearDown(unconfigured.dispose);
      await unconfigured.checkOnStartup();

      await tester.pumpWidget(StarNoteApp(updateController: unconfigured));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('update-available-banner')),
        findsNothing,
      );

      final UpdateController offline = UpdateController(
        store: MemoryUpdateStore(const UpdateSettings(checkUrl: testUrl)),
        checker: UpdateChecker(
          get: (Uri _, Map<String, String> _) =>
              Future<HttpReply>.error(const SocketException('offline')),
          currentVersion: AppVersion.parse('1.0.0+1'),
        ),
      );
      addTearDown(offline.dispose);
      await offline.load();
      await offline.checkOnStartup();

      await tester.pumpWidget(StarNoteApp(updateController: offline));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('update-available-banner')),
        findsNothing,
      );
      expect(offline.result.status, UpdateCheckStatus.idle);
    });

    testWidgets(
      'shows banner when update available, opens details, and dismisses',
      (WidgetTester tester) async {
        final List<Uri> openedUrls = <Uri>[];
        final UpdateController controller = UpdateController(
          store: MemoryUpdateStore(const UpdateSettings(checkUrl: testUrl)),
          checker: UpdateChecker(
            get: (Uri _, Map<String, String> _) async => (
              status: 200,
              body: jsonEncode(<String, Object>{
                'version': '1.2.0',
                'downloadUrl': 'https://starnote.example/releases/v1.2.0',
                'notes': <String, String>{
                  'zh_TW': '新增天氣預報與 PDF 匯出。',
                  'en': 'Added weather forecast and PDF export.',
                },
              }),
            ),
            currentVersion: AppVersion.parse('1.0.0+1'),
          ),
          linkOpener: ExternalLinkOpener(
            customLauncher: (Uri uri) async {
              openedUrls.add(uri);
              return true;
            },
          ),
        );
        final LocaleController locale = LocaleController(
          const Locale('zh', 'TW'),
        );
        addTearDown(() {
          controller.dispose();
          locale.dispose();
        });

        await controller.load();
        await controller.checkOnStartup();

        await tester.pumpWidget(
          StarNoteApp(localeController: locale, updateController: controller),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('update-available-banner')),
          findsOneWidget,
        );
        expect(find.textContaining('1.2.0'), findsOneWidget);

        // Open details dialog.
        await tester.tap(
          find.byKey(const ValueKey<String>('update-banner-details')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('update-details-dialog')),
          findsOneWidget,
        );
        expect(find.text('新增天氣預報與 PDF 匯出。'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('update-dialog-url')),
          findsOneWidget,
        );

        // Tap open download page.
        await tester.tap(
          find.byKey(const ValueKey<String>('update-dialog-open')),
        );
        await tester.pumpAndSettle();
        expect(openedUrls, <Uri>[
          Uri.parse('https://starnote.example/releases/v1.2.0'),
        ]);

        // Close dialog and dismiss banner.
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('update-banner-dismiss')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('update-available-banner')),
          findsNothing,
        );
        expect(controller.settings.dismissedVersion, '1.2.0');
      },
    );
  });

  group('DisplayPage AboutUpdateSection', () {
    testWidgets('configures HTTPS URL, rejects HTTP, and runs manual check', (
      WidgetTester tester,
    ) async {
      bool shouldFail = false;
      final MemoryUpdateStore store = MemoryUpdateStore();
      final UpdateController controller = UpdateController(
        store: store,
        checker: UpdateChecker(
          get: (Uri _, Map<String, String> _) async {
            if (shouldFail) {
              throw const SocketException('offline');
            }
            return (
              status: 200,
              body: jsonEncode(<String, Object>{
                'version': '1.0.0',
                'downloadUrl': 'https://starnote.example/v1.0.0',
              }),
            );
          },
          currentVersion: AppVersion.parse('1.0.0+1'),
        ),
      );
      final LocaleController locale = LocaleController(const Locale('en'));
      addTearDown(() {
        controller.dispose();
        locale.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: locale,
          updateController: controller,
          home: const DisplayPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to About & updates section.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('update-url-edit')),
        200,
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('update-current-version')),
        findsOneWidget,
      );
      expect(find.text('1.0.0+1'), findsOneWidget);
      expect(find.text('Not configured'), findsOneWidget);

      // Open URL dialog and try insecure HTTP URL.
      await tester.tap(find.byKey(const ValueKey<String>('update-url-edit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('update-url-input')),
        'http://insecure.example/latest.json',
      );
      await tester.tap(find.byKey(const ValueKey<String>('update-url-save')));
      await tester.pumpAndSettle();
      // Dialog stays open with validation error.
      expect(
        find.byKey(const ValueKey<String>('update-url-dialog')),
        findsOneWidget,
      );

      // Enter valid HTTPS URL and save.
      await tester.enterText(
        find.byKey(const ValueKey<String>('update-url-input')),
        testUrl,
      );
      await tester.tap(find.byKey(const ValueKey<String>('update-url-save')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('update-url-dialog')),
        findsNothing,
      );
      expect(find.text(testUrl), findsOneWidget);

      // Manual check -> up to date.
      await tester.tap(find.byKey(const ValueKey<String>('update-check-now')));
      await tester.pumpAndSettle();
      expect(find.text('You are on the latest version.'), findsOneWidget);

      // Manual check when offline -> calm offline message.
      shouldFail = true;
      await tester.tap(find.byKey(const ValueKey<String>('update-check-now')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not reach the update server'),
        findsOneWidget,
      );

      // Toggle auto-check switch.
      await tester.tap(
        find.byKey(const ValueKey<String>('update-auto-check-switch')),
      );
      await tester.pumpAndSettle();
      expect(controller.settings.autoCheckEnabled, isFalse);
    });

    testWidgets(
      'renders cleanly at 360dp and 1440px with pure red-light pixels',
      (WidgetTester tester) async {
        final UpdateController controller = UpdateController(
          store: MemoryUpdateStore(const UpdateSettings(checkUrl: testUrl)),
          checker: UpdateChecker(
            get: (Uri _, Map<String, String> _) async => (
              status: 200,
              body: jsonEncode(<String, Object>{
                'version': '1.3.0',
                'downloadUrl': 'https://starnote.example/releases/v1.3.0',
                'notes': 'Update notes.',
              }),
            ),
            currentVersion: AppVersion.parse('1.0.0+1'),
          ),
        );
        final AppearanceController appearance = AppearanceController(
          Appearance.red,
        );
        final LocaleController locale = LocaleController(
          const Locale('zh', 'TW'),
        );
        addTearDown(() {
          controller.dispose();
          appearance.dispose();
          locale.dispose();
        });

        await controller.load();
        await controller.checkOnStartup();

        for (final Size size in <Size>[
          const Size(360, 780),
          const Size(1440, 900),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final GlobalKey key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: StarNoteApp(
                appearanceController: appearance,
                localeController: locale,
                updateController: controller,
                home: const DisplayPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey<String>('update-url-edit')),
            200,
          );
          await tester.pumpAndSettle();

          await _assertPureRedPixels(
            tester,
            key,
            label: 'DisplayPage+Update ${size.width.toInt()}px',
          );
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );
  });
}
