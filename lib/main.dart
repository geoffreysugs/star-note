import 'dart:async' show unawaited;
import 'dart:io';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/account/account.dart';
import 'core/equipment/equipment_store.dart';
import 'core/events/minor_bodies/minor_bodies.dart';
import 'core/events/satellites/satellites.dart';
import 'core/geo/map_tiles.dart';
import 'core/geo/site_store.dart';
import 'core/notify/notify.dart';
import 'core/secure/secure.dart';
import 'core/settings/display_settings.dart';
import 'core/settings/display_store.dart';
import 'core/solar/solar_activity.dart';
import 'core/solar/solar_safety.dart';
import 'core/store/store.dart';
import 'core/sync/sync.dart';
import 'core/update/external_link.dart';
import 'core/update/update_store.dart';
import 'core/weather/weather.dart';
import 'features/account/account_controller.dart';
import 'features/account/sync_controller.dart';
import 'features/ai/ai_controller.dart';
import 'features/equipment/equipment_controller.dart';
import 'features/events/minor_body_controller.dart';
import 'features/events/satellite_controller.dart';
import 'features/journal/journal_controller.dart';
import 'features/journal/journal_media.dart';
import 'features/location/app_storage.dart';
import 'features/location/map_layer_controller.dart';
import 'features/location/site_controller.dart';
import 'features/notify/reminder_controller.dart';
import 'features/notify/reminder_monitor.dart';
import 'features/privacy/privacy_controller.dart';
import 'features/settings/display_controller.dart';
import 'features/settings/locale_controller.dart';
import 'features/settings/screen_wake_controller.dart';
import 'features/settings/update_controller.dart';
import 'features/solar/solar_controller.dart';
import 'features/tonight/observing_prefs_controller.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_resolution.dart';

// Keeps the Android background entry point in the compiled app.
export 'features/notify/reminder_background.dart' show reminderBackgroundMain;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Directory? storageDir = await _storageDirectory();
  final Directory? tileCacheDir = await _tileCacheDirectory();
  final TimeZoneGridSource timeZones = TimeZoneGridSource();
  final UserDatabase? userDb = storageDir == null
      ? null
      : UserDatabase.openDirectory(storageDir);
  final SiteController sites = userDb == null
      ? SiteController(
          MemorySiteStore(),
          timeZones: timeZones,
          sessionOnly: true,
        )
      : SiteController(
          DatabaseSiteStore(userDb, legacyDirectory: storageDir),
          timeZones: timeZones,
        );
  final EquipmentController equipment = userDb == null
      ? EquipmentController(MemoryEquipmentStore(), sessionOnly: true)
      : EquipmentController(
          DatabaseEquipmentStore(userDb, legacyDirectory: storageDir),
        );
  final DisplayController display = userDb == null
      ? DisplayController(MemoryDisplayStore(), const DisplaySettings(), true)
      : DisplayController(
          DatabaseDisplayStore(userDb, legacyDirectory: storageDir),
        );
  // Assigned below, before anything can be logged.
  late final WeatherCacheStore weatherCache;
  final JournalController journal = userDb == null
      ? JournalController(sessionOnly: true)
      : JournalController(
          store: DatabaseJournalStore(userDb),
          media: JournalMediaStore(storageDir!),
          cachedForecast: (double latitudeDeg, double longitudeDeg) =>
              weatherCache.load(
                OpenMeteoService.siteKey(latitudeDeg, longitudeDeg),
              ),
        );
  final PrivacyController privacy = userDb == null
      ? PrivacyController(sessionOnly: true)
      : PrivacyController(
          preferences: DatabasePreferenceStore(userDb),
          onSyncPrecisionTightened: () async {
            await LocalSyncAdapter(userDb).touchLocationRecords(
              userDb.clock().toUtc().millisecondsSinceEpoch,
            );
          },
        );
  final ObservingPrefsController observingPrefs = ObservingPrefsController(
    store: userDb == null ? null : DatabasePreferenceStore(userDb),
  );
  final LocaleController language = LocaleController(
    null,
    userDb == null ? null : DatabasePreferenceStore(userDb),
  );
  await language.load();
  final ScreenWakeController screenWake = ScreenWakeController(
    store: userDb == null ? null : DatabasePreferenceStore(userDb),
  );
  final SystemNotificationDispatcher notificationDispatcher =
      createPlatformNotificationDispatcher();
  final ReminderController reminders = userDb == null
      ? ReminderController(
          notificationDispatcher: notificationDispatcher,
          sessionOnly: true,
        )
      : ReminderController(
          preferences: DatabasePreferenceStore(userDb),
          notificationDispatcher: notificationDispatcher,
        );
  final UpdateController update = storageDir == null
      ? UpdateController(store: MemoryUpdateStore(), sessionOnly: true)
      : UpdateController(store: FileUpdateStore(storageDir));
  final SecureStorage secureStorage = createPlatformSecureStorage();
  final AiController ai = AiController(secureStorage: secureStorage);
  final List<File> configCandidates = firebaseConfigCandidates(
    storageDir: storageDir,
    includeWorkingDirectory: kDebugMode,
  );
  // A project the user entered in the app wins over files and build defines.
  final UserFirebaseConfigStore userFirebaseConfig = UserFirebaseConfigStore(
    secureStorage,
  );
  final FirebaseConfigLoadResult userConfigResult = kAccountsEnabled
      ? await userFirebaseConfig.load()
      : const FirebaseConfigLoadResult.notConfigured();
  final FirebaseConfigLoadResult firebaseConfigResult = !kAccountsEnabled
      ? userConfigResult
      : userConfigResult.status == FirebaseConfigLoadStatus.notConfigured
      ? await const FirebaseConfigLoader().loadFromCandidates(configCandidates)
      : userConfigResult;
  if (firebaseConfigResult.status == FirebaseConfigLoadStatus.invalid) {
    debugPrint(
      'Firebase config invalid (${firebaseConfigResult.sourcePath}): '
      '${firebaseConfigResult.errorMessage}',
    );
  }
  final Locale oauthLocale =
      language.value ??
      resolveAppLocale(
        PlatformDispatcher.instance.locales.isNotEmpty
            ? PlatformDispatcher.instance.locales
            : <Locale>[PlatformDispatcher.instance.locale],
      );
  final AppLocalizations oauthL10n = lookupAppLocalizations(oauthLocale);
  final AccountController account = AccountController(
    service: FirebaseAuthClient(
      config: firebaseConfigResult.config,
      sessionStore: AccountSessionStore(
        secureStorage: secureStorage,
        preferences: userDb == null
            ? MemoryPreferenceStore()
            : DatabasePreferenceStore(userDb),
      ),
      googleOAuthFlow: LoopbackGoogleOAuthFlow(
        launchBrowser: const ExternalLinkOpener().openHttpsUrl,
        pages: LoopbackPageStrings(
          languageTag: oauthLocale.toLanguageTag(),
          received: oauthL10n.accountOAuthPageReceived,
          cancelled: oauthL10n.accountOAuthPageCancelled,
          failed: oauthL10n.accountOAuthPageFailed,
          verificationFailed: oauthL10n.accountOAuthPageVerificationFailed,
          alreadyCompleted: oauthL10n.accountOAuthPageAlreadyCompleted,
        ),
      ),
    ),
    configLoadResult: firebaseConfigResult,
    userConfigStore: userFirebaseConfig,
    sessionOnly: userDb == null,
  );
  final Directory? solarCacheDir = AppStorage.cacheDirectory(
    'solar_cache',
    storageDir,
    tileCacheDir,
  );
  final Directory? weatherCacheDir = AppStorage.cacheDirectory(
    'weather_cache',
    storageDir,
    tileCacheDir,
  );
  weatherCache = weatherCacheDir == null
      ? MemoryWeatherCacheStore()
      : FileWeatherCacheStore(weatherCacheDir);
  final OpenMeteoService weather = OpenMeteoService(
    forecastDays: 14,
    cacheStore: weatherCache,
  );
  final Directory? satelliteCacheDir = AppStorage.cacheDirectory(
    'satellite_cache',
    storageDir,
    tileCacheDir,
  );
  final CelesTrakService celesTrak = CelesTrakService(
    cacheStore: satelliteCacheDir == null
        ? MemoryTleCacheStore()
        : FileTleCacheStore(satelliteCacheDir),
  );
  final SatelliteController satellites = SatelliteController(
    service: celesTrak,
  );
  final Directory? minorBodyCacheDir = AppStorage.cacheDirectory(
    'mpc_cache',
    storageDir,
    tileCacheDir,
  );
  final MinorBodyController minorBodies = MinorBodyController(
    service: MpcService(
      cacheStore: minorBodyCacheDir == null
          ? MemoryMpcCacheStore()
          : FileMpcCacheStore(minorBodyCacheDir),
    ),
    preferences: userDb == null
        ? MemoryPreferenceStore()
        : DatabasePreferenceStore(userDb),
  );
  final FirebaseConfig? firebaseConfig = firebaseConfigResult.config;
  final SyncRemote? syncRemote = userDb != null && firebaseConfig != null
      ? FirestoreSyncRemote(
          projectId: firebaseConfig.projectId,
          authProvider: AccountControllerTokenProvider(
            accountController: account,
          ),
        )
      : null;
  final SyncController sync = SyncController(
    accountController: account,
    privacyController: privacy,
    userDatabase: userDb,
    remote: syncRemote,
    preferences: userDb == null
        ? MemoryPreferenceStore()
        : DatabasePreferenceStore(userDb),
    thumbnailStore: storageDir == null
        ? null
        : FileSyncThumbnailStore(JournalMediaStore(storageDir)),
    localChangeSources: <Listenable>[
      sites,
      equipment,
      display,
      journal,
      minorBodies,
    ],
    onRemoteDataApplied: () async {
      await Future.wait<void>(<Future<void>>[
        sites.load(),
        equipment.load(),
        display.load(),
        journal.load(),
        privacy.load(),
        minorBodies.loadPinned(),
      ]);
    },
  );
  final SolarController solar = SolarController(
    safetyStore: storageDir == null
        ? MemorySolarSafetyStore()
        : FileSolarSafetyStore(storageDir),
    activityService: SolarActivityService(
      cacheStore: solarCacheDir == null
          ? MemorySolarActivityCacheStore()
          : FileSolarActivityCacheStore(solarCacheDir),
    ),
    imageryService: SolarImageryService(
      cacheStore: solarCacheDir == null
          ? MemorySolarImageCacheStore()
          : FileSolarImageCacheStore(solarCacheDir),
    ),
    sessionOnly: storageDir == null,
  );
  // The files are a few kilobytes; reading them first avoids a flash of the
  // empty state. load() handles its own errors, but nothing here may keep
  // runApp from being reached.
  try {
    await sites.load();
  } on Object catch (e) {
    debugPrint('Saved locations not loaded: $e');
  }
  try {
    await equipment.load();
  } on Object catch (e) {
    debugPrint('Saved equipment not loaded: $e');
  }
  try {
    await display.load();
  } on Object catch (e) {
    debugPrint('Saved display settings not loaded: $e');
  }
  await observingPrefs.load();
  await screenWake.load();
  try {
    await solar.loadSafety();
  } on Object catch (e) {
    debugPrint('Saved solar safety record not loaded: $e');
  }
  try {
    await journal.load();
  } on Object catch (e) {
    debugPrint('Observing journal not loaded: $e');
  }
  try {
    await privacy.load();
  } on Object catch (e) {
    debugPrint('Saved privacy settings not loaded: $e');
  }
  try {
    await reminders.load();
  } on Object catch (e) {
    debugPrint('Saved reminder settings not loaded: $e');
  }
  try {
    await update.load();
  } on Object catch (e) {
    debugPrint('Saved update settings not loaded: $e');
  }
  try {
    await ai.load();
  } on Object catch (e) {
    debugPrint('Saved AI key status not loaded: $e');
  }
  try {
    await account.load();
  } on Object catch (e) {
    debugPrint('Saved account session not loaded: $e');
  }
  try {
    await minorBodies.loadPinned();
  } on Object catch (e) {
    debugPrint('Saved pinned minor bodies not loaded: $e');
  }
  try {
    await sync.load();
  } on Object catch (e) {
    debugPrint('Saved sync state not loaded: $e');
  }
  // Silent, throttled startup check; does nothing when unconfigured or offline.
  unawaited(update.checkOnStartup());
  // Automatic startup sync (respects backoff and cross-account merge check).
  unawaited(sync.syncOnStartup());
  runApp(
    StarNoteApp(
      firstRunWizard: true,
      localeController: language,
      displayController: display,
      screenWakeController: screenWake,
      siteController: sites,
      equipmentController: equipment,
      weatherService: weather,
      solarController: solar,
      updateController: update,
      journalController: journal,
      privacyController: privacy,
      accountController: account,
      syncController: sync,
      reminderController: reminders,
      reminderMonitor: ReminderMonitor(
        reminders: reminders,
        sites: sites,
        display: display,
        weather: weather,
        satellites: celesTrak,
        scheduler: createReminderBackgroundScheduler(),
      ),
      aiController: ai,
      satelliteController: satellites,
      minorBodyController: minorBodies,
      observingPrefsController: observingPrefs,
      timeZones: timeZones,
      mapLayerController: MapLayerController(
        preferences: userDb == null
            ? MemoryPreferenceStore()
            : DatabasePreferenceStore(userDb),
      ),
      mapTileProviderBuilder: () =>
          OsmTilePolicy.defaultTileProvider(cacheDirectory: tileCacheDir),
    ),
  );
}

/// Private folder for saved sites and equipment; null if the platform gives
/// none, in which case the app still runs and keeps them for this session.
Future<Directory?> _storageDirectory() async {
  try {
    return await AppStorage.directory();
  } on PlatformException {
    // Fall through to memory.
  } on MissingPluginException {
    // Fall through to memory.
  } on FileSystemException {
    // Fall through to memory.
  }
  return null;
}

/// Private folder for cached OSM tiles; null disables disk persistence.
Future<Directory?> _tileCacheDirectory() async {
  try {
    return await AppStorage.tileCacheDirectory();
  } on PlatformException {
    // Fall through to no disk cache.
  } on MissingPluginException {
    // Fall through to no disk cache.
  } on FileSystemException {
    // Fall through to no disk cache.
  }
  return null;
}
