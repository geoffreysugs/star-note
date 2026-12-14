import 'dart:convert' show utf8;
import 'dart:io';

import 'update_settings.dart';

/// Persistence layer for [UpdateSettings].
abstract interface class UpdateStore {
  /// Loads saved settings, or defaults on first run. Throws [FormatException]
  /// if corrupt, or [FileSystemException] on I/O error.
  Future<UpdateSettings> load();

  Future<void> save(UpdateSettings settings);

  /// Moves an unreadable file aside so the next [save] does not overwrite it.
  Future<String?> setAsideUnreadable();
}

/// In-memory store for tests or session-only fallback when no storage folder
/// is available.
class MemoryUpdateStore implements UpdateStore {
  MemoryUpdateStore([this.settings = const UpdateSettings()]);

  UpdateSettings settings;

  /// Number of [save] calls, for tests.
  int saves = 0;

  @override
  Future<UpdateSettings> load() async => settings;

  @override
  Future<void> save(UpdateSettings settings) async {
    this.settings = settings;
    saves++;
  }

  @override
  Future<String?> setAsideUnreadable() async => null;
}

/// Persists update check settings atomically in `<directory>/update.json`.
class FileUpdateStore implements UpdateStore {
  FileUpdateStore(this.directory);

  final Directory directory;

  static const String fileName = 'update.json';

  File get file => File('${directory.path}${Platform.pathSeparator}$fileName');

  @override
  Future<UpdateSettings> load() async {
    final File f = file;
    if (!f.existsSync()) {
      return const UpdateSettings();
    }
    final List<int> bytes = await f.readAsBytes();
    String text = utf8.decode(bytes);
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    return UpdateSettings.parse(text);
  }

  @override
  Future<void> save(UpdateSettings settings) async {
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
