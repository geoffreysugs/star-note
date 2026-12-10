import 'package:material_ui/material_ui.dart';

/// Root widget of Star Note.
///
/// Deliberately bare for now: localization (T0.5) and the night / day /
/// red-light themes (T0.6) are wired in by their own tasks. Until then the
/// shell shows no user-visible text, so nothing here needs an ARB entry.
class StarNoteApp extends StatelessWidget {
  const StarNoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: SizedBox.expand()),
    );
  }
}
