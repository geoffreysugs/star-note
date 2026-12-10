import 'package:material_ui/material_ui.dart';

/// Root widget of Stargazer's Notebook.
///
/// Deliberately bare for now: localization (T0.5) and the night / day /
/// red-light themes (T0.6) are wired in by their own tasks. Until then the
/// shell shows no user-visible text, so nothing here needs an ARB entry.
class StargazerApp extends StatelessWidget {
  const StargazerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: SizedBox.expand()),
    );
  }
}
