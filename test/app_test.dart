import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stargazers_notebook/app.dart';

void main() {
  testWidgets('app shell builds a MaterialApp with a Scaffold', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StargazerApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
