import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stargazers_notebook/app.dart';

void main() {
  testWidgets('debug banner is hidden (screenshots must stay clean)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StargazerApp());

    final MaterialApp app = tester.widget(find.byType(MaterialApp));
    expect(app.debugShowCheckedModeBanner, isFalse);
  });
}
