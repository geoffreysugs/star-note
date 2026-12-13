import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/geo/map_tiles.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/ui/theme/palette.dart';
import 'package:star_note/ui/theme/red_light_filter.dart';

void main() {
  group('DisplaySettings', () {
    test(
      'defaults to night appearance, 100% red brightness, standard text',
      () {
        const DisplaySettings s = DisplaySettings();
        expect(s.appearance, Appearance.night);
        expect(s.redBrightness, 1.0);
        expect(s.redBrightnessPercent, 100);
        expect(s.textSize, TextSizeMode.standard);
        expect(s.isRedLight, isFalse);
        expect(s.isLargeText, isFalse);
        expect(s.lastNonRedAppearance, Appearance.night);
      },
    );

    test('toggleRedLight remembers previous non-red appearance', () {
      const DisplaySettings night = DisplaySettings();
      final DisplaySettings fromNight = night.toggleRedLight();
      expect(fromNight.appearance, Appearance.red);
      expect(fromNight.lastNonRedAppearance, Appearance.night);
      expect(fromNight.toggleRedLight().appearance, Appearance.night);

      final DisplaySettings day = night.withAppearance(Appearance.day);
      final DisplaySettings fromDay = day.toggleRedLight();
      expect(fromDay.appearance, Appearance.red);
      expect(fromDay.lastNonRedAppearance, Appearance.day);
      expect(fromDay.toggleRedLight().appearance, Appearance.day);
    });

    test('redBrightness clamps to [minRedBrightness, maxRedBrightness]', () {
      const DisplaySettings s = DisplaySettings();
      expect(s.withRedBrightness(0.0).redBrightness, Palette.minRedBrightness);
      expect(s.withRedBrightness(-1.0).redBrightness, Palette.minRedBrightness);
      expect(s.withRedBrightness(2.5).redBrightness, Palette.maxRedBrightness);
      expect(
        s.withRedBrightness(double.nan).redBrightness,
        Palette.maxRedBrightness,
      );
      expect(s.withRedBrightness(0.624).redBrightness, 0.62);
      expect(s.withRedBrightness(0.624).redBrightnessPercent, 62);
    });

    test('toggleLargeText switches between standard and large', () {
      const DisplaySettings s = DisplaySettings();
      expect(s.toggleLargeText().textSize, TextSizeMode.large);
      expect(
        s.toggleLargeText().toggleLargeText().textSize,
        TextSizeMode.standard,
      );
      expect(
        s.withTextSize(TextSizeMode.extraLarge).toggleLargeText().textSize,
        TextSizeMode.standard,
      );
    });

    test('JSON round-trip preserves all fields', () {
      final DisplaySettings original = const DisplaySettings()
          .withAppearance(Appearance.day)
          .withAppearance(Appearance.red)
          .withRedBrightness(0.55)
          .withTextSize(TextSizeMode.extraLarge);
      final DisplaySettings parsed = DisplaySettings.parse(
        original.toJsonString(),
      );
      expect(parsed, original);
    });

    test(
      'parse tolerates missing or unknown fields and rejects invalid root',
      () {
        final DisplaySettings fallback = DisplaySettings.parse(
          '{"appearance":"unknown","textSize":"giant","redBrightness":0.1}',
        );
        expect(fallback.appearance, Appearance.night);
        expect(fallback.textSize, TextSizeMode.standard);
        expect(fallback.redBrightness, Palette.minRedBrightness);

        expect(() => DisplaySettings.parse('[1,2,3]'), throwsFormatException);
        expect(
          () => DisplaySettings.parse('{"schemaVersion":"1"}'),
          throwsFormatException,
        );
      },
    );
  });

  group('TextSizeMode.resolveTextScaler', () {
    test('standard leaves platform scaler untouched', () {
      const TextScaler custom = TextScaler.linear(1.3);
      expect(TextSizeMode.standard.resolveTextScaler(custom), same(custom));
    });

    test(
      'large and extraLarge compose with platform scaler and cap at 2.0',
      () {
        final TextScaler large = TextSizeMode.large.resolveTextScaler(
          TextScaler.noScaling,
        );
        expect(large.scale(14), closeTo(14 * 1.25, 1e-9));

        final TextScaler extra = TextSizeMode.extraLarge.resolveTextScaler(
          TextScaler.noScaling,
        );
        expect(extra.scale(14), closeTo(14 * 1.45, 1e-9));

        final TextScaler capped = TextSizeMode.extraLarge.resolveTextScaler(
          const TextScaler.linear(1.8),
        );
        expect(
          capped.scale(14),
          closeTo(14 * TextSizeMode.maxEffectiveScale, 1e-9),
        );
      },
    );
  });

  group('FileDisplayStore', () {
    test(
      'persists, reloads, handles UTF-8 BOM, and sets aside corrupt JSON',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'starnote_display_test_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final FileDisplayStore store = FileDisplayStore(dir);
        expect(await store.load(), const DisplaySettings());

        final DisplaySettings custom = const DisplaySettings()
            .withAppearance(Appearance.red)
            .withRedBrightness(0.45)
            .withTextSize(TextSizeMode.large);
        await store.save(custom);
        expect(await store.load(), custom);

        // UTF-8 BOM prefix is accepted.
        final String raw = await store.file.readAsString();
        await store.file.writeAsString('\uFEFF$raw');
        expect(await store.load(), custom);

        // Corrupt JSON throws FormatException and can be set aside safely.
        await store.file.writeAsString('{broken');
        await expectLater(store.load(), throwsFormatException);
        final String? moved = await store.setAsideUnreadable();
        expect(moved, isNotNull);
        expect(File(moved!).existsSync(), isTrue);
        expect(store.file.existsSync(), isFalse);
      },
    );
  });

  group('Pure red-light palette and image/tile matrices', () {
    test('Palette.redScaled emits zero green and blue at every brightness', () {
      expect(Palette.redScaled(1.0), same(Palette.red));
      for (final double b in <double>[0.35, 0.4, 0.55, 0.7, 0.85, 1.0]) {
        final Palette p = Palette.redScaled(b);
        for (final Color c in p.all) {
          expect(c.g, 0, reason: 'brightness $b color $c has green');
          expect(c.b, 0, reason: 'brightness $b color $c has blue');
        }
        // Strict tonal hierarchy preserved even at minimum dimming.
        expect(p.background.r, 0);
        expect(p.surface.r, greaterThan(p.background.r));
        expect(p.rule.r, greaterThan(p.surface.r));
        expect(p.muted.r, greaterThan(p.rule.r));
        expect(p.text.r, greaterThan(p.muted.r));
        expect(p.accent.r, greaterThanOrEqualTo(p.text.r));
      }
      expect(
        Palette.redScaled(0.40).text.r,
        lessThan(Palette.redScaled(1.0).text.r),
      );
    });

    test('redLightImageMatrix and mapTileColorMatrix emit zero G/B at all brightnesses', () {
      const List<(int, int, int)> samples = <(int, int, int)>[
        (255, 255, 255),
        (0, 255, 0),
        (0, 0, 255),
        (120, 200, 180),
        (0, 0, 0),
      ];
      for (final double b in <double>[0.35, 0.6, 1.0]) {
        final List<double> imgMatrix = redLightImageMatrix(brightness: b);
        final List<double> tileMatrix = mapTileColorMatrix(
          Appearance.red,
          redBrightness: b,
        )!;
        for (final (int r, int g, int bl) in samples) {
          final ({int r, int g, int b}) imgOut = applyColorMatrix(
            imgMatrix,
            r,
            g,
            bl,
          );
          expect(imgOut.g, 0);
          expect(imgOut.b, 0);

          final ({int r, int g, int b}) tileOut = applyColorMatrix(
            tileMatrix,
            r,
            g,
            bl,
          );
          expect(tileOut.g, 0);
          expect(tileOut.b, 0);
        }
      }
      final ({int r, int g, int b}) fullWhite = applyColorMatrix(
        redLightImageMatrix(),
        255,
        255,
        255,
      );
      final ({int r, int g, int b}) dimWhite = applyColorMatrix(
        redLightImageMatrix(brightness: 0.4),
        255,
        255,
        255,
      );
      expect(dimWhite.r, lessThan(fullWhite.r));
      expect(dimWhite.r, greaterThan(0));
    });
  });
}
