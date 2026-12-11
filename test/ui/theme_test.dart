import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

/// WCAG 2.x relative luminance.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final double la = _luminance(a);
  final double lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('Palette', () {
    test('red-light palette emits no green or blue light at all', () {
      for (final Color c in Palette.red.all) {
        expect(c.g, 0, reason: '$c has green');
        expect(c.b, 0, reason: '$c has blue');
      }
    });

    for (final Appearance a in <Appearance>[Appearance.night, Appearance.day]) {
      test('$a: body text meets WCAG AAA (7:1) on background and surface', () {
        final Palette p = Palette.of(a);
        expect(_contrast(p.text, p.background), greaterThanOrEqualTo(7));
        expect(_contrast(p.text, p.surface), greaterThanOrEqualTo(7));
      });

      test('$a: muted text and accent meet WCAG AA (4.5:1)', () {
        final Palette p = Palette.of(a);
        expect(_contrast(p.muted, p.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.accent, p.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
      });
    }

    test('red-light text is still readable against black', () {
      expect(
        _contrast(Palette.red.text, Palette.red.background),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  group('AppTheme', () {
    for (final Appearance a in Appearance.values) {
      test('$a builds without shadows and exposes its tokens', () {
        final ThemeData t = AppTheme.build(a);
        expect(t.extension<StarNoteTheme>()!.appearance, a);
        expect(t.cardTheme.elevation, 0);
        expect(t.appBarTheme.elevation, 0);
        expect(t.colorScheme.shadow.a, 0);
      });
    }

    test('figures use tabular numerals so columns align', () {
      final TextStyle s = const StarNoteTheme(
        palette: Palette.night,
        appearance: Appearance.night,
      ).figures();
      expect(s.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(s.fontFamily, 'IBM Plex Mono');
    });
  });

  testWidgets('switching appearance re-themes the app instantly', (
    WidgetTester tester,
  ) async {
    final AppearanceController controller = AppearanceController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(StarNoteApp(appearanceController: controller));
    await tester.pumpAndSettle();

    Color background() =>
        tester.widget<Material>(find.byType(Material).first).color!;
    expect(background(), Palette.night.background);

    controller.select(Appearance.red);
    await tester.pump();
    expect(background(), Palette.red.background);
  });
}
