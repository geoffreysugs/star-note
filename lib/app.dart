import 'dart:async' show unawaited;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:material_ui/material_ui.dart';

import 'core/account/account.dart' show kAccountsEnabled;
import 'core/content/tutorial_library.dart';
import 'core/equipment/equipment_store.dart';
import 'core/geo/device_location.dart';
import 'core/geo/place_search.dart';
import 'core/geo/site_store.dart';
import 'core/settings/display_settings.dart';
import 'core/weather/weather.dart';
import 'features/account/account_controller.dart';
import 'features/account/sync_controller.dart';
import 'features/ai/ai_controller.dart';
import 'features/equipment/equipment_controller.dart';
import 'features/equipment/first_run_wizard.dart';
import 'features/events/minor_body_controller.dart';
import 'features/events/satellite_controller.dart';
import 'features/journal/journal_controller.dart';
import 'features/location/map_layer_controller.dart';
import 'features/location/site_controller.dart';
import 'features/notify/reminder_controller.dart';
import 'features/notify/reminder_monitor.dart';
import 'features/privacy/privacy_controller.dart';
import 'features/settings/appearance_controller.dart';
import 'features/settings/display_controller.dart';
import 'features/settings/locale_controller.dart';
import 'features/settings/screen_wake_controller.dart';
import 'features/settings/update_controller.dart';
import 'features/shell/app_keyboard.dart';
import 'features/shell/app_shell.dart';
import 'features/solar/solar_controller.dart';
import 'features/spectrum/spectrum_controller.dart';
import 'features/tonight/observing_prefs_controller.dart';
import 'features/tonight/tonight_controller.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_resolution.dart';
import 'ui/content/target_notes_scope.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/palette.dart';

/// Root widget of Star Note.
class StarNoteApp extends StatefulWidget {
  const StarNoteApp({
    super.key,
    this.localeController,
    this.appearanceController,
    this.displayController,
    this.screenWakeController,
    this.siteController,
    this.equipmentController,
    this.tonightController,
    this.weatherService,
    this.solarController,
    this.spectrumController,
    this.targetNotesController,
    this.updateController,
    this.journalController,
    this.privacyController,
    this.accountController,
    this.accountsEnabled = kAccountsEnabled,
    this.syncController,
    this.reminderController,
    this.reminderMonitor,
    this.aiController,
    this.satelliteController,
    this.minorBodyController,
    this.observingPrefsController,
    this.contentReader,
    this.timeZones,
    this.placeSearch,
    this.mapTileProviderBuilder,
    this.mapLayerController,
    this.deviceLocation,
    this.home,
    this.firstRunWizard = false,
  });

  /// Injected for tests; the app creates its own otherwise.
  final LocaleController? localeController;

  /// Injected for tests; kept in sync with [displayController].
  final AppearanceController? appearanceController;

  /// Display preferences (appearance, red-light brightness, text size).
  /// Kept in memory when omitted; main.dart passes one backed by a file.
  final DisplayController? displayController;

  /// Whether red-light mode keeps the phone screen on; in memory when omitted.
  final ScreenWakeController? screenWakeController;

  /// Saved locations. Without one the app keeps locations in memory only
  /// (tests); main.dart passes one backed by a file.
  final SiteController? siteController;

  /// Saved equipment profiles and experience level; in memory when omitted.
  final EquipmentController? equipmentController;

  /// Remembered night list choices; in memory when omitted.
  final ObservingPrefsController? observingPrefsController;

  /// Nightly observing plan controller; created internally when omitted.
  final TonightController? tonightController;

  /// Optional Open-Meteo weather service passed to [TonightPage].
  final OpenMeteoService? weatherService;

  /// Solar observing controller (safety gate, daytime curve, activity, imagery).
  final SolarController? solarController;

  /// Spectroscopy observing controller (OBAFGKM tour, special stars, A0V match).
  final SpectrumController? spectrumController;

  /// Pre-generated target notes controller (Messier + spectral representative stars).
  final TargetNotesController? targetNotesController;

  /// In-app version check controller; in memory and unconfigured when omitted.
  final UpdateController? updateController;

  /// Observing journal; in memory (no photos) when omitted. main.dart passes
  /// one backed by `user.sqlite` and the app's media folder.
  final JournalController? journalController;

  /// Privacy preferences (coordinate fuzzing) and imported shared lists; in
  /// memory when omitted. main.dart passes one backed by `user.sqlite`.
  final PrivacyController? privacyController;

  /// Optional Star Note account controller; offline unconfigured in memory when
  /// omitted. main.dart passes one backed by local `firebase.json` + secure
  /// storage.
  final AccountController? accountController;

  /// Shows account and cloud sync entries; tests turn it on explicitly.
  final bool accountsEnabled;

  /// Optional cloud sync controller; offline no-op when omitted. main.dart
  /// wires it to `UserDatabase`, `PrivacyController`, and `FirestoreSyncRemote`
  /// when Firebase is configured.
  final SyncController? syncController;

  /// In-app reminder rules and schedule; in memory when omitted. main.dart
  /// passes one backed by `user.sqlite`.
  final ReminderController? reminderController;

  /// Periodic reminder evaluation; none when omitted (tests).
  final ReminderMonitor? reminderMonitor;

  /// Bring-your-own-key Claude AI controller; backed by memory secure storage
  /// when omitted. main.dart passes one backed by OS secure storage.
  final AiController? aiController;

  /// Satellite TLE & pass prediction controller; backed by memory cache when
  /// omitted. main.dart passes one backed by a local file cache.
  final SatelliteController? satelliteController;

  /// Comets & asteroids MPC elements controller and pinned minor-body targets;
  /// backed by memory cache when omitted. main.dart passes one backed by disk.
  final MinorBodyController? minorBodyController;

  /// Reader for bundled Markdown content (e.g. `solar-safety` guide); defaults
  /// to `rootBundle.loadString`.
  final ContentReader? contentReader;

  /// Coordinate → time zone grid; loaded from assets when not given.
  final TimeZoneGridSource? timeZones;

  /// Place-name search; tests pass one with a fake network.
  final NominatimPlaceSearch? placeSearch;

  /// Map tile provider factory; tests pass an in-memory provider.
  final TileProvider Function()? mapTileProviderBuilder;

  /// Map picker layers; the choice is kept in memory when omitted. main.dart
  /// passes one backed by `user.sqlite`.
  final MapLayerController? mapLayerController;

  /// On-demand device GPS service; tests inject a fake.
  final DeviceLocationService? deviceLocation;

  /// Overrides the home screen (debug screens, tests).
  final Widget? home;

  /// Opens the setup wizard by itself on the very first launch (main.dart).
  final bool firstRunWizard;

  @override
  State<StarNoteApp> createState() => _StarNoteAppState();
}

class _StarNoteAppState extends State<StarNoteApp> with WidgetsBindingObserver {
  Widget _home() {
    final Widget home =
        widget.home ??
        AppShell(
          tonightController: widget.tonightController,
          weatherService: widget.weatherService,
          contentReader: widget.contentReader,
        );
    return widget.firstRunWizard ? FirstRunWizard(child: home) : home;
  }

  late final LocaleController _locale =
      widget.localeController ?? LocaleController();
  late final DisplayController _display =
      widget.displayController ??
      DisplayController(
        null,
        DisplaySettings(
          appearance: widget.appearanceController?.value ?? Appearance.night,
        ),
      );
  late final ScreenWakeController _screenWake =
      widget.screenWakeController ?? ScreenWakeController();
  late final TimeZoneGridSource _timeZones =
      widget.timeZones ?? TimeZoneGridSource();
  late final SiteController _sites =
      widget.siteController ??
      (SiteController(MemorySiteStore(), timeZones: _timeZones)..load());
  late final EquipmentController _equipment =
      widget.equipmentController ??
      (EquipmentController(MemoryEquipmentStore())..load());
  late final SolarController _solar =
      widget.solarController ?? SolarController();
  late final SpectrumController _spectrum =
      widget.spectrumController ?? SpectrumController();
  late final TargetNotesController _targetNotes =
      widget.targetNotesController ??
      (TargetNotesController(reader: widget.contentReader)..load());
  late final UpdateController _update =
      widget.updateController ?? UpdateController();
  late final JournalController _journal =
      widget.journalController ?? (JournalController()..load());
  late final PrivacyController _privacy =
      widget.privacyController ?? (PrivacyController()..load());
  late final AccountController _account =
      widget.accountController ?? (AccountController()..load());
  late final SyncController _sync =
      widget.syncController ??
      (SyncController(accountController: _account, privacyController: _privacy)
        ..load());
  late final ReminderController _reminders =
      widget.reminderController ?? (ReminderController()..load());
  late final AiController _ai = widget.aiController ?? (AiController()..load());
  late final SatelliteController _satellites =
      widget.satelliteController ?? SatelliteController();
  late final MinorBodyController _minorBodies =
      widget.minorBodyController ?? (MinorBodyController()..loadPinned());
  late final ObservingPrefsController _observingPrefs =
      widget.observingPrefsController ?? ObservingPrefsController();
  late final NominatimPlaceSearch _places =
      widget.placeSearch ?? NominatimPlaceSearch();

  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  late final MapLayerController _mapLayers =
      widget.mapLayerController ?? MapLayerController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.appearanceController?.addListener(_onExternalAppearanceChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_sync.onAppResumed());
    }
  }

  void _onExternalAppearanceChanged() {
    final Appearance? next = widget.appearanceController?.value;
    if (next != null) {
      _display.syncExternalAppearance(next);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.appearanceController?.removeListener(_onExternalAppearanceChanged);
    if (widget.localeController == null) {
      _locale.dispose();
    }
    if (widget.displayController == null) {
      _display.dispose();
    }
    if (widget.screenWakeController == null) {
      _screenWake.dispose();
    }
    if (widget.mapLayerController == null) {
      _mapLayers.dispose();
    }
    if (widget.siteController == null) {
      _sites.dispose();
    }
    if (widget.equipmentController == null) {
      _equipment.dispose();
    }
    if (widget.solarController == null) {
      _solar.dispose();
    }
    if (widget.spectrumController == null) {
      _spectrum.dispose();
    }
    if (widget.targetNotesController == null) {
      _targetNotes.dispose();
    }
    if (widget.updateController == null) {
      _update.dispose();
    }
    if (widget.journalController == null) {
      _journal.dispose();
    }
    if (widget.privacyController == null) {
      _privacy.dispose();
    }
    if (widget.syncController == null) {
      _sync.dispose();
    }
    if (widget.accountController == null) {
      _account.dispose();
    }
    if (widget.reminderController == null) {
      _reminders.dispose();
    }
    if (widget.aiController == null) {
      _ai.dispose();
    }
    if (widget.satelliteController == null) {
      _satellites.dispose();
    }
    if (widget.minorBodyController == null) {
      _minorBodies.dispose();
    }
    if (widget.observingPrefsController == null) {
      _observingPrefs.dispose();
    }
    super.dispose();
  }

  /// The language choice, the keep-screen-on setting and the holder that acts
  /// on it.
  Widget _screenWakeLayer(Widget child) => LocaleScope(
    controller: _locale,
    child: ScreenWakeScope(
      controller: _screenWake,
      child: RedModeWakeHost(
        display: _display,
        wake: _screenWake,
        child: child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[_locale, _display]),
      builder: (BuildContext context, Widget? _) {
        final DisplaySettings display = _display.value;
        return MaterialApp(
          navigatorKey: _navigator,
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context).appTitle,
          theme: AppTheme.build(
            display.appearance,
            redBrightness: display.redBrightness,
            textSize: display.textSize,
          ),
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
          builder: (BuildContext context, Widget? child) {
            final MediaQueryData media = MediaQuery.of(context);
            final TextScaler effectiveScaler = display.textSize
                .resolveTextScaler(media.textScaler);
            final ReminderMonitor? monitor = widget.reminderMonitor;
            final Widget content = AppKeyboard(
              navigatorKey: _navigator,
              display: _display,
              child: child ?? const SizedBox.shrink(),
            );
            return MediaQuery(
              data: media.copyWith(textScaler: effectiveScaler),
              child: _screenWakeLayer(
                DisplayScope(
                  controller: _display,
                  child: LocationScope(
                    sites: _sites,
                    timeZones: _timeZones,
                    places: _places,
                    mapTileProviderBuilder: widget.mapTileProviderBuilder,
                    mapLayers: _mapLayers,
                    deviceLocation:
                        widget.deviceLocation ??
                        const AndroidDeviceLocationService(),
                    child: EquipmentScope(
                      equipment: _equipment,
                      child: SolarScope(
                        controller: _solar,
                        contentReader: widget.contentReader,
                        child: SpectrumScope(
                          controller: _spectrum,
                          child: TargetNotesScope(
                            controller: _targetNotes,
                            child: UpdateScope(
                              controller: _update,
                              child: JournalScope(
                                controller: _journal,
                                child: PrivacyScope(
                                  controller: _privacy,
                                  child: AccountScope(
                                    controller: _account,
                                    entriesVisible: widget.accountsEnabled,
                                    child: SyncScope(
                                      controller: _sync,
                                      child: ReminderScope(
                                        controller: _reminders,
                                        child: AiScope(
                                          controller: _ai,
                                          child: SatelliteScope(
                                            controller: _satellites,
                                            child: MinorBodyScope(
                                              controller: _minorBodies,
                                              child: ObservingPrefsScope(
                                                controller: _observingPrefs,
                                                child: monitor == null
                                                    ? content
                                                    : ReminderMonitorHost(
                                                        monitor: monitor,
                                                        child: content,
                                                      ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          home: _home(),
        );
      },
    );
  }
}
