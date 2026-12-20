import 'dart:convert' show jsonEncode;
import 'dart:io' show SocketException;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/features/ai/ai_controller.dart';
import 'package:star_note/features/ai/ai_settings_page.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

class _StubTransport implements ClaudeHttpTransport {
  _StubTransport(this.handler);

  final Future<ClaudeHttpResponse> Function() handler;

  @override
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) => handler();

  @override
  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  }) => throw UnimplementedError();
}

class _CorruptingSecureStorage implements SecureStorage {
  bool _present = true;

  @override
  bool get isSupported => true;

  @override
  Future<bool> containsKey(String key) async => _present;

  @override
  Future<void> delete(String key) async {
    _present = false;
  }

  @override
  Future<void> deleteAll(Iterable<String> keys) async {
    _present = false;
  }

  @override
  Future<String?> read(String key) async {
    // Simulate self-healing deletion on corrupted read (as on Android).
    _present = false;
    throw const SecureStorageException(
      SecureStorageError.corrupted,
      'Stored credential was corrupted and cleared.',
    );
  }

  @override
  Future<void> write(String key, String value) async {
    _present = true;
  }
}

void main() {
  Widget buildApp({
    required Widget home,
    required AiController aiController,
    DisplayController? displayController,
    Locale locale = const Locale('en'),
  }) {
    return StarNoteApp(
      localeController: LocaleController(locale),
      displayController: displayController ?? DisplayController(),
      aiController: aiController,
      home: home,
    );
  }

  group('AiSettingsPage', () {
    testWidgets('save, test connection, and delete key flows work end-to-end', (
      WidgetTester tester,
    ) async {
      final MemorySecureStorage storage = MemorySecureStorage();
      final AiController controller = AiController(
        secureStorage: storage,
        transport: _StubTransport(
          () async => ClaudeHttpResponse(
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{
              'id': 'msg_test',
              'model': ClaudeModels.fastModel,
              'content': <Map<String, Object?>>[
                <String, Object?>{'type': 'text', 'text': 'OK'},
              ],
            }),
          ),
        ),
      );
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AiSettingsPage(), aiController: controller),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not configured'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('ai-settings-delete-button')),
        findsNothing,
      );

      // Enter key and save.
      await tester.enterText(
        find.byKey(const ValueKey<String>('ai-settings-key-input')),
        'sk-ant-api03-valid-key',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('ai-settings-save-button')),
      );
      await tester.pumpAndSettle();

      expect(controller.hasApiKey, isTrue);
      expect(
        await storage.read(SecureStorageKeys.claudeApiKey),
        'sk-ant-api03-valid-key',
      );
      expect(find.text('Saved in device secure storage'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('ai-settings-delete-button')),
        findsOneWidget,
      );
      // Input field is cleared after saving.
      final TextField field = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('ai-settings-key-input')),
      );
      expect(field.controller!.text, isEmpty);

      // Test connection with stored key.
      await tester.tap(
        find.byKey(const ValueKey<String>('ai-settings-test-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Connection verified (${ClaudeModels.fastModel}).'),
        findsOneWidget,
      );

      // Delete key with confirmation dialog.
      await tester.tap(
        find.byKey(const ValueKey<String>('ai-settings-delete-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('ai-settings-delete-confirm')),
      );
      await tester.pumpAndSettle();

      expect(controller.hasApiKey, isFalse);
      expect(
        await storage.containsKey(SecureStorageKeys.claudeApiKey),
        isFalse,
      );
      expect(find.text('Not configured'), findsOneWidget);
      expect(find.text('Saved key deleted.'), findsOneWidget);
    });

    testWidgets('shows classified error feedback for invalid key and offline', (
      WidgetTester tester,
    ) async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-bad');

      bool offlineMode = false;
      final AiController controller = AiController(
        secureStorage: storage,
        transport: _StubTransport(() async {
          if (offlineMode) {
            throw const SocketException('Offline');
          }
          return const ClaudeHttpResponse(
            statusCode: 401,
            headers: <String, String>{},
            body:
                '{"error":{"type":"authentication_error","message":"invalid"}}',
          );
        }),
      );
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AiSettingsPage(), aiController: controller),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('ai-settings-test-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('The API key is invalid or was rejected by Anthropic.'),
        findsOneWidget,
      );

      offlineMode = true;
      await tester.tap(
        find.byKey(const ValueKey<String>('ai-settings-test-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Could not reach api.anthropic.com. Check your network connection.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'reconciles hasApiKey to false when stored key fails with corrupted read',
      (WidgetTester tester) async {
        final _CorruptingSecureStorage storage = _CorruptingSecureStorage();
        final AiController controller = AiController(
          secureStorage: storage,
          transport: _StubTransport(
            () async => throw StateError('Transport should not be called'),
          ),
        );
        await controller.load();
        expect(controller.hasApiKey, isTrue);

        await tester.pumpWidget(
          buildApp(home: const AiSettingsPage(), aiController: controller),
        );
        await tester.pumpAndSettle();

        expect(find.text('Saved in device secure storage'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('ai-settings-delete-button')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('ai-settings-test-button')),
        );
        await tester.pumpAndSettle();

        expect(controller.hasApiKey, isFalse);
        expect(find.text('Not configured'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('ai-settings-delete-button')),
          findsNothing,
        );
      },
    );

    testWidgets('shows modelUnavailable feedback on HTTP 404 not_found_error', (
      WidgetTester tester,
    ) async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-ok');
      final AiController controller = AiController(
        secureStorage: storage,
        transport: _StubTransport(
          () async => const ClaudeHttpResponse(
            statusCode: 404,
            headers: <String, String>{},
            body: '{"error":{"type":"not_found_error","message":"model retired"}}',
          ),
        ),
      );
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AiSettingsPage(), aiController: controller),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('ai-settings-test-button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'The Claude model this version uses is no longer available. '
          'Please update Star Note.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('disables saving when secure storage is unsupported', (
      WidgetTester tester,
    ) async {
      final AiController controller = AiController(
        secureStorage: const UnsupportedSecureStorage(),
      );
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AiSettingsPage(), aiController: controller),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Secure storage is unavailable'),
        findsOneWidget,
      );
      final FilledButton saveBtn = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('ai-settings-save-button')),
      );
      expect(saveBtn.onPressed, isNull);
    });

    testWidgets('DisplayPage navigates to AiSettingsPage', (
      WidgetTester tester,
    ) async {
      final AiController controller = AiController();
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const DisplayPage(), aiController: controller),
      );
      await tester.pumpAndSettle();

      final Finder entry = find.byKey(
        const ValueKey<String>('display-ai-entry'),
      );
      await tester.scrollUntilVisible(entry, 200);
      await tester.tap(entry);
      await tester.pumpAndSettle();

      expect(find.byType(AiSettingsPage), findsOneWidget);
    });

    testWidgets(
      'zero overflow at 360dp 145% text scale (zh-TW & en) and 1440px',
      (WidgetTester tester) async {
        for (final ({Size size, Locale locale, TextSizeMode textSize}) cfg
            in <({Size size, Locale locale, TextSizeMode textSize})>[
              (
                size: const Size(360, 800),
                locale: const Locale.fromSubtags(
                  languageCode: 'zh',
                  scriptCode: 'Hant',
                  countryCode: 'TW',
                ),
                textSize: TextSizeMode.extraLarge,
              ),
              (
                size: const Size(360, 800),
                locale: const Locale('en'),
                textSize: TextSizeMode.extraLarge,
              ),
              (
                size: const Size(1440, 900),
                locale: const Locale('en'),
                textSize: TextSizeMode.standard,
              ),
            ]) {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final MemorySecureStorage storage = MemorySecureStorage();
          await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-sample');
          final AiController controller = AiController(secureStorage: storage);
          await controller.load();

          await tester.pumpWidget(
            buildApp(
              home: const AiSettingsPage(),
              aiController: controller,
              displayController: DisplayController(
                null,
                DisplaySettings(textSize: cfg.textSize),
              ),
              locale: cfg.locale,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets('red-light mode emits zero green and blue pixels', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final GlobalKey boundaryKey = GlobalKey();
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-sample');
      final AiController controller = AiController(secureStorage: storage);
      await controller.load();

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: buildApp(
            home: const AiSettingsPage(),
            aiController: controller,
            displayController: DisplayController(
              null,
              const DisplaySettings(appearance: Appearance.red),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ByteData? byteData = await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await boundary.toImage();
        try {
          return await image.toByteData();
        } finally {
          image.dispose();
        }
      });
      expect(byteData, isNotNull);
      final Uint8List rgba = byteData!.buffer.asUint8List();
      int nonRedPixels = 0;
      for (int i = 0; i < rgba.length; i += 4) {
        final int g = rgba[i + 1];
        final int b = rgba[i + 2];
        if (g != 0 || b != 0) {
          nonRedPixels++;
        }
      }
      expect(nonRedPixels, 0);
    });
  });
}
