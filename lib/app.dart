import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:material_ui/material_ui.dart';

import 'core/equipment/equipment_store.dart';
import 'core/geo/place_search.dart';
import 'core/geo/site_store.dart';
import 'features/equipment/equipment_controller.dart';
import 'features/location/site_controller.dart';
import 'features/settings/appearance_controller.dart';
import 'features/settings/locale_controller.dart';
import 'features/tonight/tonight_controller.dart';
import 'features/tonight/tonight_page.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_resolution.dart';
import 'ui/theme/app_theme.dart';

/// Root widget of Star Note.
class StarNoteApp extends StatefulWidget {
  const StarNoteApp({
    super.key,
    this.localeController,
    this.appearanceController,
    this.siteController,
    this.equipmentController,
    this.tonightController,
    this.timeZones,
    this.placeSearch,
    this.mapTileProviderBuilder,
    this.home,
  });

  /// Injected for tests; the app creates its own otherwise.
  final LocaleController? localeController;

  /// Injected for tests; the app creates its own otherwise.
  final AppearanceController? appearanceController;

  /// Saved locations. Without one the app keeps locations in memory only
  /// (tests); main.dart passes one backed by a file.
  final SiteController? siteController;

  /// Saved equipment profiles and experience level; in memory when omitted.
  final EquipmentController? equipmentController;

  /// Nightly observing plan controller; created internally when omitted.
  final TonightController? tonightController;

  /// Coordinate → time zone grid; loaded from assets when not given.
  final TimeZoneGridSource? timeZones;

  /// Place-name search; tests pass one with a fake network.
  final NominatimPlaceSearch? placeSearch;

  /// Map tile provider factory; tests pass an in-memory provider.
  final TileProvider Function()? mapTileProviderBuilder;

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
  late final TimeZoneGridSource _timeZones =
      widget.timeZones ?? TimeZoneGridSource();
  late final SiteController _sites =
      widget.siteController ??
      (SiteController(MemorySiteStore(), timeZones: _timeZones)..load());
  late final EquipmentController _equipment =
      widget.equipmentController ??
      (EquipmentController(MemoryEquipmentStore())..load());
  late final NominatimPlaceSearch _places =
      widget.placeSearch ?? NominatimPlaceSearch();

  @override
  void dispose() {
    if (widget.localeController == null) {
      _locale.dispose();
    }
    if (widget.appearanceController == null) {
      _appearance.dispose();
    }
    if (widget.siteController == null) {
      _sites.dispose();
    }
    if (widget.equipmentController == null) {
      _equipment.dispose();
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
          builder: (BuildContext context, Widget? child) => LocationScope(
            sites: _sites,
            timeZones: _timeZones,
            places: _places,
            mapTileProviderBuilder: widget.mapTileProviderBuilder,
            child: EquipmentScope(
              equipment: _equipment,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home:
              widget.home ?? TonightPage(controller: widget.tonightController),
        );
      },
    );
  }
}
