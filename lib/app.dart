import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'features/debug/ephemeris_page.dart';
import 'features/settings/appearance_controller.dart';
import 'features/settings/locale_controller.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_resolution.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/palette.dart';

/// Root widget of Star Note.
class StarNoteApp extends StatefulWidget {
  const StarNoteApp({
    super.key,
    this.localeController,
    this.appearanceController,
    this.home,
  });

  /// Injected for tests; the app creates its own otherwise.
  final LocaleController? localeController;

  /// Injected for tests; the app creates its own otherwise.
  final AppearanceController? appearanceController;

  /// Overrides the home screen (debug screens, tests).
  final Widget? home;

  @override
  State<StarNoteApp> createState() => _StarNoteAppState();
}

class _StarNoteAppState extends State<StarNoteApp> {
  late final LocaleController _locale =
      widget.localeController ?? LocaleController();
  late final AppearanceController _appearance =
      widget.appearanceController ?? AppearanceController();

  @override
  void dispose() {
    if (widget.localeController == null) {
      _locale.dispose();
    }
    if (widget.appearanceController == null) {
      _appearance.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[_locale, _appearance]),
      builder: (BuildContext context, Widget? _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context).appTitle,
          theme: AppTheme.build(_appearance.value),
          themeAnimationDuration: Duration.zero,
          locale: _locale.value,
          supportedLocales: appLocales,
          localizationsDelegates: const <LocalizationsDelegate<Object>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          localeListResolutionCallback: (
            List<Locale>? preferred,
            Iterable<Locale> _,
          ) => resolveAppLocale(preferred),
          home: widget.home ?? const _PlaceholderHome(),
        );
      },
    );
  }
}

/// Temporary home until the Tonight screen exists (T1.7).
class _PlaceholderHome extends StatelessWidget {
  const _PlaceholderHome();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.appTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.appSubtitle,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) => const EphemerisPage(),
                ),
              ),
              child: Text(l10n.ephemerisOpen),
            ),
          ],
        ),
      ),
    );
  }
}
