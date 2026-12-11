import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';

void main() {
  testWidgets('app shell builds a MaterialApp with a Scaffold', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StarNoteApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('debug banner is hidden (screenshots must stay clean)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StarNoteApp());

    final MaterialApp app = tester.widget(find.byType(MaterialApp));
    expect(app.debugShowCheckedModeBanner, isFalse);
  });
}
