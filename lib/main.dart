import 'dart:io';

import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/geo/site_store.dart';
import 'features/location/app_storage.dart';
import 'features/location/site_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SiteStore? store = await _siteStore();
  final TimeZoneGridSource timeZones = TimeZoneGridSource();
  final SiteController sites = store == null
      ? SiteController(
          MemorySiteStore(),
          timeZones: timeZones,
          sessionOnly: true,
        )
      : SiteController(store, timeZones: timeZones);
  // The file is a few kilobytes; reading it first avoids a flash of the
  // "no location" state. load() handles its own errors, but nothing here may
  // keep runApp from being reached.
  try {
    await sites.load();
  } on Object catch (e) {
    debugPrint('Saved locations not loaded: $e');
  }
  runApp(StarNoteApp(siteController: sites, timeZones: timeZones));
}

/// Saved sites live in the app's private folder; null if the platform gives
/// none, in which case the app still runs and keeps them for this session.
Future<SiteStore?> _siteStore() async {
  try {
    final Directory? dir = await AppStorage.directory();
    if (dir != null) {
      return FileSiteStore(dir);
    }
  } on PlatformException {
    // Fall through to memory.
  } on MissingPluginException {
    // Fall through to memory.
  } on FileSystemException {
    // Fall through to memory.
  }
  return null;
}
