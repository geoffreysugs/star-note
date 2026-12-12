import 'dart:io';

import 'observing_site.dart';

/// Where the [SiteBook] is kept between runs.
abstract interface class SiteStore {
  /// The saved book; an empty book on first run. Throws [FormatException]
  /// if the saved data cannot be read.
  Future<SiteBook> load();

  Future<void> save(SiteBook book);

  /// Moves unreadable data out of the way so the next [save] does not
  /// overwrite it; returns where it went, or null if nothing was kept.
  Future<String?> setAsideUnreadable();
}

/// Keeps the book in memory only (tests, and the app before storage is set
/// up).
class MemorySiteStore implements SiteStore {
  MemorySiteStore([SiteBook? initial]) : book = initial ?? SiteBook();

  SiteBook book;

  /// Number of [save] calls, for tests.
  int saves = 0;

  @override
  Future<SiteBook> load() async => book;

  @override
  Future<void> save(SiteBook book) async {
    this.book = book;
    saves++;
  }

  @override
  Future<String?> setAsideUnreadable() async => null;
}

/// Keeps the book as JSON in `<directory>/sites.json`.
///
/// Writes go to a temporary file that is then renamed over the old one, so
/// a crash mid-write leaves the previous book intact.
class FileSiteStore implements SiteStore {
  FileSiteStore(this.directory);

  final Directory directory;

  static const String fileName = 'sites.json';

  File get file => File('${directory.path}${Platform.pathSeparator}$fileName');

  @override
  Future<SiteBook> load() async {
    final File f = file;
    if (!f.existsSync()) {
      return SiteBook();
    }
    return SiteBook.parse(await f.readAsString());
  }

  @override
  Future<void> save(SiteBook book) async {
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
