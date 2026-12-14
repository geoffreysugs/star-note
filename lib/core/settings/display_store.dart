import 'dart:convert' show utf8;
import 'dart:io';

import 'display_settings.dart';

/// Where [DisplaySettings] are persisted between runs.
abstract interface class DisplayStore {
  /// Loads saved settings, or defaults on first run. Throws [FormatException]
  /// if the stored file is corrupt, or [FileSystemException] on I/O failure.
  Future<DisplaySettings> load();

  Future<void> save(DisplaySettings settings);

  /// Renames an unreadable file aside so the next [save] does not overwrite it.
  Future<String?> setAsideUnreadable();
}

/// Keeps display settings in memory only (tests, or when no storage directory
/// is available).
class MemoryDisplayStore implements DisplayStore {
  MemoryDisplayStore([this.settings = const DisplaySettings()]);

  DisplaySettings settings;

  /// Number of [save] calls, for tests.
  int saves = 0;

  @override
  Future<DisplaySettings> load() async => settings;

  @override
  Future<void> save(DisplaySettings settings) async {
    this.settings = settings;
    saves++;
  }

  @override
  Future<String?> setAsideUnreadable() async => null;
}

/// Persists display settings atomically as JSON in `<directory>/display.json`.
class FileDisplayStore implements DisplayStore {
  FileDisplayStore(this.directory);

  final Directory directory;

  static const String fileName = 'display.json';

  File get file => File('${directory.path}${Platform.pathSeparator}$fileName');

  @override
  Future<DisplaySettings> load() async {
    final File f = file;
    if (!f.existsSync()) {
      return const DisplaySettings();
    }
    final List<int> bytes = await f.readAsBytes();
    String text = utf8.decode(bytes);
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    return DisplaySettings.parse(text);
  }

  @override
  Future<void> save(DisplaySettings settings) async {
    await directory.create(recursive: true);
    final File tmp = File('${file.path}.tmp');
    await tmp.writeAsString(settings.toJsonString(), flush: true);
    await tmp.rename(file.path);
  }

  @override
  Future<String?> setAsideUnreadable() async {
    final File f = file;
    if (!f.existsSync()) {
      return null;
    }
    final String stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(RegExp('[^0-9]'), '')
        .substring(0, 14);
    final File moved = await f.rename('${f.path}.unreadable-$stamp');
    return moved.path;
  }
}
