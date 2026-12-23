// Dart side of the Android background check (`ReminderJobService.kt`): one
// evaluation with no window, then the engine is destroyed.

import 'dart:io';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/services.dart' show MethodChannel;
import 'package:material_ui/material_ui.dart';

import '../../core/events/satellites/satellites.dart';
import '../../core/notify/notify.dart';
import '../../core/store/store.dart';
import '../../core/weather/weather.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_resolution.dart';
import '../location/app_storage.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import '../settings/locale_controller.dart';
import 'reminder_controller.dart';
import 'reminder_monitor.dart';

@pragma('vm:entry-point')
Future<void> reminderBackgroundMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  UserDatabase? db;
  try {
    final Directory? storage = await AppStorage.directory();
    if (storage == null) {
      return;
    }
    final Directory? tiles = await AppStorage.tileCacheDirectory();
    db = UserDatabase.openDirectory(storage);
    final ReminderController reminders = ReminderController(
      preferences: DatabasePreferenceStore(db),
      notificationDispatcher: createPlatformNotificationDispatcher(),
    );
    await reminders.load();
    if (!reminders.systemNotificationsEnabled) {
      await createReminderBackgroundScheduler().sync(enabled: false);
      return;
    }
    final TimeZoneGridSource timeZones = TimeZoneGridSource();
    final SiteController sites = SiteController(
      DatabaseSiteStore(db, legacyDirectory: storage),
      timeZones: timeZones,
    );
    await sites.load();
    final DisplayController display = DisplayController(
      DatabaseDisplayStore(db, legacyDirectory: storage),
    );
    await display.load();
    final Directory weatherDir = AppStorage.cacheDirectory(
      'weather_cache',
      storage,
      tiles,
    )!;
    final Directory satelliteDir = AppStorage.cacheDirectory(
      'satellite_cache',
      storage,
      tiles,
    )!;
    // The language chosen in the app, else the system's.
    final Locale locale =
        await LocaleController.readSaved(DatabasePreferenceStore(db)) ??
        resolveAppLocale(PlatformDispatcher.instance.locales);
    final ReminderMonitor monitor = ReminderMonitor(
      reminders: reminders,
      sites: sites,
      display: display,
      weather: OpenMeteoService(
        forecastDays: 14,
        cacheStore: FileWeatherCacheStore(weatherDir),
      ),
      satellites: CelesTrakService(cacheStore: FileTleCacheStore(satelliteDir)),
      scheduler: createReminderBackgroundScheduler(),
    )..localizations = lookupAppLocalizations(locale);
    await monitor.refresh();
  } on Object catch (e) {
    debugPrint('Background reminder check failed: $e');
  } finally {
    await db?.close();
    await const MethodChannel('io.starnote/background')
        .invokeMethod<void>('done');
  }
}
