import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';

const Locale _zh = Locale('zh', 'TW');
const Locale _en = Locale('en');

void main() {
  test('the choice is remembered, and can go back to the system', () async {
    final MemoryPreferenceStore store = MemoryPreferenceStore();
    final LocaleController first = LocaleController(null, store);
    await first.load();
    expect(first.value, isNull);
    await first.select(_zh);

    final LocaleController second = LocaleController(null, store);
    await second.load();
    expect(second.value, _zh);
    expect(await LocaleController.readSaved(store), _zh);

    await second.select(null);
    expect(await LocaleController.readSaved(store), isNull);
  });

  test('an unknown saved language follows the system', () async {
    final MemoryPreferenceStore store = MemoryPreferenceStore();
    await store.setString(LocaleController.preferenceKey, 'xx-YY');
    expect(await LocaleController.readSaved(store), isNull);
  });

  testWidgets('tapping a language changes the whole app at once', (
    WidgetTester tester,
  ) async {
    final LocaleController language = LocaleController(_en);
    await tester.pumpWidget(
      StarNoteApp(localeController: language, home: const DisplayPage()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    // Each language is listed under its own name.
    expect(find.text('繁體中文'), findsOneWidget);

    final Finder zh = find.byKey(
      const ValueKey<String>('display-language-zh-TW'),
    );
    await tester.ensureVisible(zh);
    await tester.tap(zh);
    await tester.pumpAndSettle();
    expect(language.value, _zh);
    expect(find.text('語言'), findsOneWidget);
    expect(find.text('Language'), findsNothing);
    expect(find.text('English'), findsOneWidget);

    final Finder system = find.byKey(
      const ValueKey<String>('display-language-system'),
    );
    await tester.ensureVisible(system);
    await tester.tap(system);
    await tester.pumpAndSettle();
    expect(language.value, isNull);
  });
}
