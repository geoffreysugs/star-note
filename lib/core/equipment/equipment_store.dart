import 'dart:convert' show utf8;
import 'dart:io';

import 'equipment_profile.dart';

/// Where the [EquipmentBook] is kept between runs.
abstract interface class EquipmentStore {
  /// The saved book; an empty book on first run. Throws [FormatException]
  /// if the saved data is damaged, and other exceptions (such as
  /// [FileSystemException]) if it could not be read at all.
  Future<EquipmentBook> load();

  Future<void> save(EquipmentBook book);

  /// Moves unreadable data out of the way so the next [save] does not
  /// overwrite it; returns where it went, or null if nothing was kept.
  Future<String?> setAsideUnreadable();
}

/// Keeps the book in memory only (tests, and when no storage folder exists).
class MemoryEquipmentStore implements EquipmentStore {
  MemoryEquipmentStore([EquipmentBook? initial])
    : book = initial ?? EquipmentBook();

  EquipmentBook book;

  /// Number of [save] calls, for tests.
  int saves = 0;

  @override
  Future<EquipmentBook> load() async => book;

  @override
  Future<void> save(EquipmentBook book) async {
    this.book = book;
    saves++;
  }

  @override
  Future<String?> setAsideUnreadable() async => null;
}

/// Keeps the book as JSON in `<directory>/equipment.json`.
///
/// Writes go to a temporary file that is then renamed over the old one, so
/// a crash mid-write leaves the previous book intact.
class FileEquipmentStore implements EquipmentStore {
  FileEquipmentStore(this.directory);

  final Directory directory;

  static const String fileName = 'equipment.json';

  File get file => File('${directory.path}${Platform.pathSeparator}$fileName');

  @override
  Future<EquipmentBook> load() async {
    final File f = file;
    if (!f.existsSync()) {
      return EquipmentBook();
    }
    final List<int> bytes = await f.readAsBytes();
    String text = utf8.decode(bytes);
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    return EquipmentBook.parse(text);
  }

  @override
  Future<void> save(EquipmentBook book) async {
    await directory.create(recursive: true);
    final File tmp = File('${file.path}.tmp');
    await tmp.writeAsString(book.toJsonString(), flush: true);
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
