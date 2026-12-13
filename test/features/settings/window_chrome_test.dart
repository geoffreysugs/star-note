import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/window_chrome.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  group('WindowChrome', () {
    test('AppearanceController can be constructed in pure Dart tests', () {
      final AppearanceController controller = AppearanceController();
      expect(controller.value, Appearance.night);
      controller.select(Appearance.day);
      expect(controller.value, Appearance.day);
      controller.dispose();
    });

    test('maps night and red appearances to dark title bar, day to light', () {
      expect(WindowChrome.usesDarkTitleBar(Appearance.night), isTrue);
      expect(WindowChrome.usesDarkTitleBar(Appearance.red), isTrue);
      expect(WindowChrome.usesDarkTitleBar(Appearance.day), isFalse);
    });

    test(
      'sends setDarkTitleBar calls over io.starnote/window channel',
      () async {
        final TestWidgetsFlutterBinding binding =
            TestWidgetsFlutterBinding.ensureInitialized();
        final List<MethodCall> calls = <MethodCall>[];
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          WindowChrome.channel,
          (MethodCall call) async {
            calls.add(call);
            return null;
          },
        );
        addTearDown(() {
          binding.defaultBinaryMessenger.setMockMethodCallHandler(
            WindowChrome.channel,
            null,
          );
        });

        await WindowChrome.applyAppearance(Appearance.day);
        await WindowChrome.applyAppearance(Appearance.night);
        await WindowChrome.applyAppearance(Appearance.red);

        expect(calls, hasLength(3));
        expect(calls[0].method, 'setDarkTitleBar');
        expect(calls[0].arguments, <String, Object>{'dark': false});
        expect(calls[1].method, 'setDarkTitleBar');
        expect(calls[1].arguments, <String, Object>{'dark': true});
        expect(calls[2].method, 'setDarkTitleBar');
        expect(calls[2].arguments, <String, Object>{'dark': true});
      },
    );

    test(
      'ignores MissingPluginException and PlatformException safely',
      () async {
        final TestWidgetsFlutterBinding binding =
            TestWidgetsFlutterBinding.ensureInitialized();
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          WindowChrome.channel,
          null,
        );
        await expectLater(
          WindowChrome.applyAppearance(Appearance.night),
          completes,
        );

        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          WindowChrome.channel,
          (MethodCall _) async {
            throw PlatformException(code: 'DWM_ERROR', message: 'simulated');
          },
        );
        addTearDown(() {
          binding.defaultBinaryMessenger.setMockMethodCallHandler(
            WindowChrome.channel,
            null,
          );
        });

        await expectLater(
          WindowChrome.applyAppearance(Appearance.day),
          completes,
        );
      },
    );

    test(
      'AppearanceController syncs window chrome on Windows target platform',
      () async {
        final TestWidgetsFlutterBinding binding =
            TestWidgetsFlutterBinding.ensureInitialized();
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
        });

        final List<bool> received = <bool>[];
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          WindowChrome.channel,
          (MethodCall call) async {
            if (call.method == 'setDarkTitleBar') {
              final Map<Object?, Object?> args =
                  call.arguments as Map<Object?, Object?>;
              received.add(args['dark']! as bool);
            }
            return null;
          },
        );
        addTearDown(() {
          binding.defaultBinaryMessenger.setMockMethodCallHandler(
            WindowChrome.channel,
            null,
          );
        });

        final AppearanceController controller = AppearanceController(
          Appearance.day,
        );
        addTearDown(controller.dispose);
        await Future<void>.delayed(Duration.zero);

        expect(received, <bool>[false]);

        // Selecting the same appearance does not emit a redundant call.
        controller.select(Appearance.day);
        await Future<void>.delayed(Duration.zero);
        expect(received, <bool>[false]);

        controller.select(Appearance.night);
        await Future<void>.delayed(Duration.zero);
        expect(received, <bool>[false, true]);

        controller.select(Appearance.red);
        await Future<void>.delayed(Duration.zero);
        expect(received, <bool>[false, true, true]);

        controller.value = Appearance.day;
        await Future<void>.delayed(Duration.zero);
        expect(received, <bool>[false, true, true, false]);
      },
    );

    test('AppearanceController skips channel calls on non-Windows target platforms', () async {
      final TestWidgetsFlutterBinding binding =
          TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });

      final List<MethodCall> calls = <MethodCall>[];
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        WindowChrome.channel,
        (MethodCall call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(() {
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          WindowChrome.channel,
          null,
        );
      });

      final AppearanceController controller = AppearanceController();
      addTearDown(controller.dispose);
      controller.select(Appearance.day);
      controller.select(Appearance.red);
      await Future<void>.delayed(Duration.zero);

      expect(calls, isEmpty);
    });
  });

  group('Windows app_icon.ico', () {
    test('is a valid multi-resolution PNG-backed ICO obeying DESIGN.md palette', () {
      final File icoFile = File('windows/runner/resources/app_icon.ico');
      expect(icoFile.existsSync(), isTrue);

      final Uint8List bytes = icoFile.readAsBytesSync();
      // Custom generated icon is ~13.8 KB (Flutter's default template icon
      // is 33,772 bytes BMP-backed). Verify header and PNG frames directly.
      expect(bytes.length, greaterThan(1000));
      expect(bytes.length, isNot(33772));

      final ByteData view = ByteData.sublistView(bytes);
      final int reserved = view.getUint16(0, Endian.little);
      final int type = view.getUint16(2, Endian.little);
      final int count = view.getUint16(4, Endian.little);

      expect(reserved, 0);
      expect(type, 1); // 1 = ICO
      expect(count, 7);

      const List<int> expectedSizes = <int>[16, 24, 32, 48, 64, 128, 256];
      const List<int> pngMagic = <int>[
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ];

      for (int i = 0; i < count; i++) {
        final int entryOffset = 6 + i * 16;
        final int rawW = bytes[entryOffset];
        final int rawH = bytes[entryOffset + 1];
        final int width = rawW == 0 ? 256 : rawW;
        final int height = rawH == 0 ? 256 : rawH;
        final int planes = view.getUint16(entryOffset + 4, Endian.little);
        final int bitCount = view.getUint16(entryOffset + 6, Endian.little);
        final int sizeInBytes = view.getUint32(entryOffset + 8, Endian.little);
        final int imageOffset = view.getUint32(entryOffset + 12, Endian.little);

        expect(width, expectedSizes[i]);
        expect(height, expectedSizes[i]);
        expect(planes, 1);
        expect(bitCount, 32);
        expect(sizeInBytes, greaterThan(60));
        expect(imageOffset + sizeInBytes, lessThanOrEqualTo(bytes.length));

        // Each frame is a standard RGBA8 PNG whose IHDR dimensions match.
        expect(bytes.sublist(imageOffset, imageOffset + 8), pngMagic);
        final String ihdrTag = String.fromCharCodes(
          bytes.sublist(imageOffset + 12, imageOffset + 16),
        );
        expect(ihdrTag, 'IHDR');
        final int pngW = view.getUint32(imageOffset + 16);
        final int pngH = view.getUint32(imageOffset + 20);
        final int bitDepth = bytes[imageOffset + 24];
        final int colorType = bytes[imageOffset + 25];
        expect(pngW, expectedSizes[i]);
        expect(pngH, expectedSizes[i]);
        expect(bitDepth, 8);
        expect(colorType, 6); // 6 = RGBA

        // Decode raw zlib IDAT scanlines to verify palette compliance:
        // no blue/purple neon pixels (in every opaque pixel with saturation,
        // warm brass/paper has R >= B, while cool slate ink has B - R <= 12).
        int cursor = imageOffset + 8;
        final BytesBuilder idat = BytesBuilder(copy: false);
        while (cursor + 8 <= imageOffset + sizeInBytes) {
          final int chunkLen = view.getUint32(cursor);
          final String tag = String.fromCharCodes(
            bytes.sublist(cursor + 4, cursor + 8),
          );
          if (tag == 'IDAT') {
            idat.add(bytes.sublist(cursor + 8, cursor + 8 + chunkLen));
          } else if (tag == 'IEND') {
            break;
          }
          cursor += 12 + chunkLen;
        }
        final List<int> rawScanlines = zlib.decode(idat.takeBytes());
        final int stride = 1 + width * 4;
        expect(rawScanlines.length, height * stride);

        int brassPixels = 0;
        for (int y = 0; y < height; y++) {
          final int rowStart = y * stride;
          expect(rawScanlines[rowStart], 0); // filter type 0
          for (int x = 0; x < width; x++) {
            final int px = rowStart + 1 + x * 4;
            final int r = rawScanlines[px];
            final int g = rawScanlines[px + 1];
            final int b = rawScanlines[px + 2];
            final int a = rawScanlines[px + 3];
            if (a < 16) {
              continue;
            }
            // Forbid Flutter blue / purple / cyan hues: blue channel may only
            // exceed red slightly on the neutral dark slate (#0F1214..#2A3034),
            // never by more than 12 intensity levels.
            expect(
              b - r,
              lessThanOrEqualTo(12),
              reason:
                  'Unexpected cool/blue pixel ($r,$g,$b) at ($x,$y) in ${width}x$height',
            );
            if (r > 160 && g > 120 && b < 120 && r > b + 50) {
              brassPixels++;
            }
          }
        }
        expect(
          brassPixels,
          greaterThan(0),
          reason: '${width}x$height frame must contain visible brass strokes',
        );
      }
    });
  });
}
