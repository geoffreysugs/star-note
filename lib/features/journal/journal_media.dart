import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;

/// Why a photo could not be attached to a journal entry.
enum JournalMediaError {
  /// No picker or no app folder on this platform / build.
  unavailable,

  /// Not one of [JournalMediaStore.supportedExtensions], or the content is
  /// not an image.
  unsupportedType,

  /// Larger than [JournalMediaStore.maxBytes].
  tooLarge,

  /// The chosen file vanished or could not be read.
  notFound,

  /// Copying into the app folder failed (disk full, permissions).
  writeFailed,
}

/// Failure while picking or importing a journal photo.
class JournalMediaException implements Exception {
  const JournalMediaException(this.error, [this.detail]);

  final JournalMediaError error;
  final String? detail;

  @override
  String toString() =>
      'JournalMediaException(${error.name}${detail == null ? '' : ': $detail'})';
}

/// A file chosen by the user in the platform picker.
class PickedImage {
  const PickedImage({required this.path, this.temporary = false});

  /// Readable local path of the chosen image.
  final String path;

  /// True when the platform made a throw-away copy (Android cache) that should
  /// be deleted once it has been imported.
  final bool temporary;
}

/// Lets the user choose one local image. Returns `null` when cancelled.
abstract interface class JournalPhotoPicker {
  /// Throws [JournalMediaException] when no picker is available.
  Future<PickedImage?> pickImage({String? title, String? filterLabel});
}

/// [JournalPhotoPicker] backed by the `io.starnote/media` channel:
/// `GetOpenFileNameW` on Windows, `ACTION_OPEN_DOCUMENT` on Android. No
/// plugin is used (Windows plugin builds need Developer Mode).
class NativeJournalPhotoPicker implements JournalPhotoPicker {
  const NativeJournalPhotoPicker();

  static const MethodChannel _channel = MethodChannel('io.starnote/media');

  @override
  Future<PickedImage?> pickImage({String? title, String? filterLabel}) async {
    final Object? raw;
    try {
      raw = await _channel.invokeMethod<Object?>('pickImage', <String, Object?>{
        'title': ?title,
        'filterLabel': ?filterLabel,
      });
    } on MissingPluginException {
      throw const JournalMediaException(JournalMediaError.unavailable);
    } on PlatformException catch (e) {
      throw JournalMediaException(switch (e.code) {
        'unsupported_type' => JournalMediaError.unsupportedType,
        'too_large' => JournalMediaError.tooLarge,
        'read_failed' || 'access_denied' => JournalMediaError.notFound,
        _ => JournalMediaError.unavailable,
      }, e.message);
    }
    if (raw == null) {
      return null;
    }
    if (raw is! Map<Object?, Object?>) {
      throw const JournalMediaException(JournalMediaError.unavailable);
    }
    final Object? path = raw['path'];
    if (path is! String || path.isEmpty) {
      throw const JournalMediaException(JournalMediaError.notFound);
    }
    return PickedImage(path: path, temporary: raw['temporary'] == true);
  }
}

/// Keeps journal photos inside the app's private folder.
///
/// Photos are copied (never moved or modified) into `<root>/journal_media/`
/// and referenced from [JournalAttachment.localPath] by a relative path such
/// as `journal_media/j-abc.jpg`, so the journal stays valid if the app folder
/// moves. Photos are local only and are not synced (PROJECT_PLAN §4.13).
class JournalMediaStore {
  JournalMediaStore(this.root, {this.maxBytes = defaultMaxBytes});

  /// The app's private data folder (the one holding `user.sqlite`).
  final Directory root;

  /// Largest photo accepted, in bytes.
  final int maxBytes;

  static const int defaultMaxBytes = 40 * 1024 * 1024;

  /// Folder name below [root]; also the prefix of stored relative paths.
  static const String folderName = 'journal_media';

  static const Set<String> supportedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'bmp',
  };

  Directory get mediaDirectory =>
      Directory('${root.path}${Platform.pathSeparator}$folderName');

  /// Lower-case extension of [path] without the dot, or `''`.
  static String extensionOf(String path) {
    final int slash = path.lastIndexOf(RegExp(r'[\\/]'));
    final String name = slash < 0 ? path : path.substring(slash + 1);
    final int dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) {
      return '';
    }
    return name.substring(dot + 1).toLowerCase();
  }

  /// Whether [header] (the first 12 bytes or more) starts like a JPEG, PNG,
  /// GIF, BMP or WebP file. The extension alone is not enough: a renamed text
  /// file would be stored as a photo that can never be shown.
  static bool looksLikeImage(List<int> header) {
    bool has(int offset, List<int> magic) {
      if (header.length < offset + magic.length) {
        return false;
      }
      for (int i = 0; i < magic.length; i++) {
        if (header[offset + i] != magic[i]) {
          return false;
        }
      }
      return true;
    }

    return has(0, const <int>[0xFF, 0xD8, 0xFF]) || // JPEG
        has(0, const <int>[0x89, 0x50, 0x4E, 0x47]) || // PNG
        has(0, const <int>[0x47, 0x49, 0x46, 0x38]) || // "GIF8"
        has(0, const <int>[0x42, 0x4D]) || // "BM"
        (has(0, const <int>[0x52, 0x49, 0x46, 0x46]) && // "RIFF"
            has(8, const <int>[0x57, 0x45, 0x42, 0x50])); // "WEBP"
  }

  static Future<List<int>> _readHeader(File source) async {
    try {
      final RandomAccessFile file = await source.open();
      try {
        return await file.read(12);
      } finally {
        await file.close();
      }
    } on FileSystemException catch (e) {
      throw JournalMediaException(JournalMediaError.notFound, e.message);
    }
  }

  /// Whether [localPath] names a file this store created (a plain file name
  /// directly inside `journal_media/`, no traversal).
  static bool isOwnedPath(String localPath) {
    const String prefix = '$folderName/';
    if (!localPath.startsWith(prefix)) {
      return false;
    }
    final String name = localPath.substring(prefix.length);
    return name.isNotEmpty &&
        !name.contains('/') &&
        !name.contains(r'\') &&
        !name.contains(':') &&
        name != '.' &&
        name != '..' &&
        !name.contains('\x00');
  }

  /// Copies [sourcePath] into the media folder as `<id>.<ext>` and returns
  /// the relative path to store in the journal entry.
  Future<String> importPhoto(String sourcePath, {required String id}) async {
    _checkId(id);
    final String ext = extensionOf(sourcePath);
    if (!supportedExtensions.contains(ext)) {
      throw JournalMediaException(JournalMediaError.unsupportedType, ext);
    }
    final File source = File(sourcePath);
    final int length;
    try {
      if (!source.existsSync()) {
        throw const JournalMediaException(JournalMediaError.notFound);
      }
      length = await source.length();
    } on FileSystemException catch (e) {
      throw JournalMediaException(JournalMediaError.notFound, e.message);
    }
    if (length > maxBytes) {
      throw JournalMediaException(JournalMediaError.tooLarge, '$length');
    }
    if (!looksLikeImage(await _readHeader(source))) {
      throw JournalMediaException(JournalMediaError.unsupportedType, ext);
    }
    return _write('$id.$ext', (File partial) async {
      await source.copy(partial.path);
    });
  }

  /// Writes a drawing made in the app as `<id>.png` in the media folder and
  /// returns the relative path.
  Future<String> savePng(Uint8List bytes, {required String id}) async {
    _checkId(id);
    if (bytes.length > maxBytes) {
      throw JournalMediaException(
        JournalMediaError.tooLarge,
        '${bytes.length}',
      );
    }
    return _write('$id.png', (File partial) async {
      await partial.writeAsBytes(bytes, flush: true);
    });
  }

  static void _checkId(String id) {
    if (id.isEmpty || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) {
      throw ArgumentError.value(id, 'id', 'must be [A-Za-z0-9_-]+');
    }
  }

  /// Fills `<fileName>.part` with [fill], then renames it into place.
  Future<String> _write(
    String fileName,
    Future<void> Function(File partial) fill,
  ) async {
    final Directory dir = mediaDirectory;
    final File target = File('${dir.path}${Platform.pathSeparator}$fileName');
    final File partial = File('${target.path}.part');
    try {
      await dir.create(recursive: true);
      await fill(partial);
      if (target.existsSync()) {
        await target.delete();
      }
      await partial.rename(target.path);
    } on FileSystemException catch (e) {
      try {
        if (partial.existsSync()) {
          await partial.delete();
        }
      } on FileSystemException {
        // Best effort.
      }
      throw JournalMediaException(JournalMediaError.writeFailed, e.message);
    }
    return '$folderName/$fileName';
  }

  /// Local file for [localPath]: owned relative paths resolve under [root];
  /// anything else is treated as an absolute path chosen elsewhere.
  File resolve(String localPath) {
    if (isOwnedPath(localPath)) {
      final String name = localPath.substring(folderName.length + 1);
      return File('${mediaDirectory.path}${Platform.pathSeparator}$name');
    }
    return File(localPath);
  }

  /// Deletes [localPath] if (and only if) this store created it. Files
  /// outside `journal_media/` are never touched. Returns whether a file was
  /// removed.
  Future<bool> deleteOwned(String localPath) async {
    if (!isOwnedPath(localPath)) {
      return false;
    }
    final File file = resolve(localPath);
    try {
      if (file.existsSync()) {
        await file.delete();
        return true;
      }
    } on FileSystemException {
      // Locked or already gone; leave it.
    }
    return false;
  }

  /// Deletes a temporary picker copy (Android cache). Only files whose name
  /// starts with `pick-` inside a `journal_import` folder are removed.
  static Future<void> deleteTemporaryPick(String path) async {
    final String normalized = path.replaceAll(r'\', '/');
    final int slash = normalized.lastIndexOf('/');
    if (slash < 0) {
      return;
    }
    final String parent = normalized.substring(0, slash);
    final String name = normalized.substring(slash + 1);
    if (!parent.endsWith('/journal_import') || !name.startsWith('pick-')) {
      return;
    }
    try {
      final File f = File(path);
      if (f.existsSync()) {
        await f.delete();
      }
    } on FileSystemException {
      // Best effort; the OS clears cacheDir eventually.
    }
  }
}
