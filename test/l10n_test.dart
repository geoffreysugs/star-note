import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/l10n/locale_resolution.dart';

void main() {
  group('resolveAppLocale', () {
    test('every Chinese variant resolves to Traditional Chinese', () {
      for (final Locale l in const <Locale>[
        Locale('zh'),
        Locale('zh', 'TW'),
        Locale('zh', 'HK'),
        Locale('zh', 'CN'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      ]) {
        expect(resolveAppLocale(<Locale>[l]), const Locale('zh', 'TW'));
      }
    });

    test('English and unsupported languages resolve to English', () {
      expect(
        resolveAppLocale(const <Locale>[Locale('en', 'GB')]),
        const Locale('en'),
      );
      expect(
        resolveAppLocale(const <Locale>[Locale('ja')]),
        const Locale('en'),
      );
      expect(resolveAppLocale(null), const Locale('en'));
    });

    test('first supported language in the preference list wins', () {
      expect(
        resolveAppLocale(const <Locale>[Locale('ja'), Locale('zh', 'TW')]),
        const Locale('zh', 'TW'),
      );
    });
  });

  testWidgets('switching language updates visible text', (
    WidgetTester tester,
  ) async {
    final LocaleController controller = LocaleController(
      const Locale('zh', 'TW'),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(StarNoteApp(localeController: controller));
    await tester.pumpAndSettle();
    // The app name is English in every language, so check a translated navigation label.
    expect(find.text('Star Note'), findsOneWidget);
    expect(find.text('太陽'), findsWidgets);

    controller.select(const Locale('en'));
    await tester.pumpAndSettle();
    expect(find.text('Star Note'), findsOneWidget);
    expect(find.text('Solar'), findsWidgets);
    expect(find.text('太陽'), findsNothing);
  });
}
