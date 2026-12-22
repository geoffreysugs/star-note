import 'dart:io';

import 'package:flutter/services.dart';

/// Private per-app folder for user data (saved sites, later settings).
///
/// Found without a plugin: Flutter plugins on Windows need symlink support
/// (Developer Mode), which the build machine does not have yet.
/// - Windows: `%APPDATA%\io.starnote\Star Note` (the same folder the
///   path_provider plugin would use, so switching later keeps the data).
/// - Android: `Context.getFilesDir()`, asked from MainActivity.
abstract final class AppStorage {
  static const MethodChannel _channel = MethodChannel('io.starnote/storage');

  /// Returns null if the platform gives no usable folder.
  static Future<Directory?> directory() async {
    if (Platform.isWindows) {
      final String? appData = Platform.environment['APPDATA'];
      if (appData == null || appData.isEmpty) {
        return null;
      }
      return Directory('$appData\\io.starnote\\Star Note');
    }
    if (Platform.isAndroid) {
      final String? path = await _channel.invokeMethod<String>('filesDir');
      return path == null ? null : Directory(path);
    }
    return null;
  }

  /// Folder for a rebuildable cache called [name]: beside the tile cache when
  /// there is one, otherwise inside the data folder.
  static Directory? cacheDirectory(
    String name,
    Directory? storage,
    Directory? tiles,
  ) {
    final String? base = tiles?.parent.path ?? storage?.path;
    return base == null
        ? null
        : Directory('$base${Platform.pathSeparator}$name');
  }

  /// Private per-app folder for cached map tiles; null if unavailable.
  ///
  /// - Windows: `%LOCALAPPDATA%\io.starnote\Star Note\tile_cache` (keeps
  ///   rebuildable cache data out of roaming `%APPDATA%`), falling back to
  ///   `<directory>/tile_cache`.
  /// - Android: `<filesDir>/tile_cache`.
  static Future<Directory?> tileCacheDirectory() async {
    if (Platform.isWindows) {
      final String? localAppData = Platform.environment['LOCALAPPDATA'];
      if (localAppData != null && localAppData.isNotEmpty) {
        return Directory('$localAppData\\io.starnote\\Star Note\\tile_cache');
      }
    }
    final Directory? base = await directory();
    if (base == null) {
      return null;
    }
    return Directory('${base.path}${Platform.pathSeparator}tile_cache');
  }
}
