import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:material_ui/material_ui.dart';

import 'core/equipment/equipment_profile.dart';
import 'core/equipment/equipment_store.dart';
import 'core/geo/observing_site.dart';
import 'core/geo/place_search.dart';
import 'core/geo/site_store.dart';
import 'features/debug/ephemeris_page.dart';
import 'features/equipment/equipment_controller.dart';
import 'features/equipment/equipment_page.dart';
import 'features/equipment/equipment_presets_l10n.dart';
import 'features/equipment/setup_wizard_page.dart';
import 'features/location/locations_page.dart';
import 'features/location/site_controller.dart';
import 'features/settings/appearance_controller.dart';
import 'features/settings/locale_controller.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_resolution.dart';
import 'ui/format/sky_format.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/palette.dart';

/// Root widget of Star Note.
class StarNoteApp extends StatefulWidget {
  const StarNoteApp({
    super.key,
    this.localeController,
    this.appearanceController,
    this.siteController,
    this.equipmentController,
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
            const _CurrentSite(),
            const SizedBox(height: 16),
            const _CurrentEquipment(),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => const SetupWizardPage(),
                    ),
                  ),
                  child: Text(l10n.homeOpenWizard),
                ),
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
          ],
        ),
      ),
    );
  }
}

/// The location in use, with a way to change it.
class _CurrentSite extends StatelessWidget {
  const _CurrentSite();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    return ListenableBuilder(
      listenable: sites,
      builder: (BuildContext context, Widget? _) {
        final ObservingSite? site = sites.value.selected;
        return Column(
          children: <Widget>[
            Text(
              site?.name ?? l10n.homeNoLocation,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (site != null)
              Text(
                '${SkyFormat.latitude(site.latitudeDeg)}  '
                '${SkyFormat.longitude(site.longitudeDeg)}',
                style: sn.figures(size: 12, muted: true),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) => const LocationsPage(),
                ),
              ),
              child: Text(l10n.homeChooseLocation),
            ),
          ],
        );
      },
    );
  }
}

/// The equipment profile in use, with a way to change it.
class _CurrentEquipment extends StatelessWidget {
  const _CurrentEquipment();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final EquipmentController equipment = EquipmentScope.of(context);
    return ListenableBuilder(
      listenable: equipment,
      builder: (BuildContext context, Widget? _) {
        final EquipmentBook book = equipment.value;
        final EquipmentProfile? active = book.selected;
        return Column(
          children: <Widget>[
            Text(
              active?.name ?? l10n.homeNoEquipment,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (active != null)
              Text(
                '${EquipmentFormat.profileFigures(active)}  '
                '${EquipmentFormat.experience(book.experienceLevel, l10n)}',
                style: sn.figures(size: 12, muted: true),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) => const EquipmentPage(),
                ),
              ),
              child: Text(l10n.homeChooseEquipment),
            ),
          ],
        );
      },
    );
  }
}
