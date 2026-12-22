import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tutorials/tutorial_detail_page.dart';
import 'package:star_note/features/tutorials/tutorials_page.dart';

Future<String> _diskReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

Widget _wrap(Widget home, {TextSizeMode textSize = TextSizeMode.standard}) =>
    StarNoteApp(
      localeController: LocaleController(const Locale('zh', 'TW')),
      displayController: DisplayController(
        null,
        DisplaySettings(textSize: textSize),
      ),
      home: home,
    );

void main() {
  testWidgets('glossary opens from the tutorial centre and searches', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const TutorialsPage(contentReader: _diskReader)),
    );
    await tester.pumpAndSettle();
    final Finder open = find.byKey(
      const ValueKey<String>('tutorials-open-glossary'),
    );
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('glossary-search-field')),
      'collimation',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('glossary-row-collimation')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('glossary-row-seeing')),
      findsNothing,
    );

    // A related term opens in a dialog even though it is filtered out.
    await tester.tap(
      find.byKey(
        const ValueKey<String>('glossary-related-collimation-aperture'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('glossary-dialog-aperture')),
      findsOneWidget,
    );
  });

  testWidgets('tapping a marked word in a tutorial explains it (narrow)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        const TutorialDetailPage(
          tutorialId: 'first-observation',
          contentReader: _diskReader,
        ),
        textSize: TextSizeMode.extraLarge,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final Finder line = find.textContaining('越少越好', findRichText: true).first;
    await tester.ensureVisible(line);
    await tester.pumpAndSettle();
    TextSpan? word;
    tester.widget<RichText>(line).text.visitChildren((InlineSpan s) {
      if (s is TextSpan && s.text == '光害' && s.recognizer != null) word = s;
      return word == null;
    });
    expect(word, isNotNull);
    (word!.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('glossary-dialog-light-pollution')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
