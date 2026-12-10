import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';

void main() {
  testWidgets('debug banner is hidden (screenshots must stay clean)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StarNoteApp());

    final MaterialApp app = tester.widget(find.byType(MaterialApp));
    expect(app.debugShowCheckedModeBanner, isFalse);
  });
}
