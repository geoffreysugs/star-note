import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/content/glossary.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tutorials/glossary_text.dart';
import 'package:star_note/features/tutorials/glossary_views.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';

final Glossary _glossary = Glossary.parse(
  File(glossaryPath).readAsStringSync(),
);

Widget _app(Widget child) => StarNoteApp(
  localeController: LocaleController(const Locale('zh', 'TW')),
  displayController: DisplayController(
    null,
    const DisplaySettings(textSize: TextSizeMode.extraLarge),
  ),
  home: Scaffold(
    body: GlossaryScope(
      glossary: _glossary,
      child: Center(child: child),
    ),
  ),
);

void main() {
  testWidgets('a plain label can line up with a term beside it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GlossaryText('大氣質量'),
            GlossaryText('月光', matchTermHeight: true),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('月光')).dy,
      tester.getTopLeft(find.text('大氣質量')).dy,
    );
  });

  testWidgets('a term opens its entry and has a button for screen readers', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(const GlossaryText('大氣質量')));
    await tester.pumpAndSettle();

    final Finder term = find.byKey(
      const ValueKey<String>('glossary-term-airmass'),
    );
    expect(tester.getSize(term).height, greaterThanOrEqualTo(40));
    expect(
      tester.getSemantics(find.byType(GlossaryText)),
      matchesSemantics(
        label: '大氣質量',
        hint: '查看名詞解釋',
        isButton: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(term);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('glossary-dialog-airmass')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('a label without an entry is plain text', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const GlossaryText('日出')));
    await tester.pumpAndSettle();
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('every mapped label points at a glossary entry', (
    WidgetTester tester,
  ) async {
    for (final Locale locale in <Locale>[
      const Locale('en'),
      const Locale('zh', 'TW'),
    ]) {
      final AppLocalizations l10n = lookupAppLocalizations(locale);
      for (final String label in <String>[
        l10n.tonightAdvAirmass,
        l10n.targetDetailSurfaceBrightness,
        l10n.targetDetailSiteSky,
        l10n.weatherSeeingLabel,
        l10n.weatherTransparencyLabel,
        l10n.targetDetailPositionAngle,
        l10n.targetDetailColourIndex,
        l10n.solarMetricLatestFlare,
        l10n.solarActiveFiltersLabel,
      ]) {
        final String? id = glossaryIdFor(label, l10n);
        expect(id, isNotNull, reason: label);
        expect(_glossary.byId(id!), isNotNull, reason: id);
      }
    }
  });
}
