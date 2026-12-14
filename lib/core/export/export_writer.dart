// Writes exported CSV/PDF bytes atomically to a user-chosen or default
// documents directory without requiring Flutter plugins.

import 'dart:io';
import 'dart:typed_data';

import 'export_models.dart';

/// Result of writing an exported observing sheet.
class ExportWriteResult {
  const ExportWriteResult({
    required this.path,
    required this.byteCount,
    required this.format,
    required this.targetCount,
  });

  final String path;
  final int byteCount;
  final ExportFormat format;
  final int targetCount;
}

/// Abstract destination for exported observing sheets (injectable in tests).
abstract interface class ExportWriter {
  /// Suggests a default folder path for the current platform, or `null` if
  /// none can be determined.
  Future<String?> defaultDirectoryPath();

  /// Writes [bytes] to [fileName] inside [directoryPath] and returns metadata
  /// about the saved file.
  Future<ExportWriteResult> write({
    required String directoryPath,
    required String fileName,
    required Uint8List bytes,
    required ExportFormat format,
    required int targetCount,
  });
}

/// Writes exported files directly to disk using atomic temp-file rename.
class FileExportWriter implements ExportWriter {
  FileExportWriter({this.fallbackDirectoryProvider});

  /// Optional platform-specific fallback folder (e.g. Android `filesDir` via
  /// `AppStorage.directory`).
  final Future<Directory?> Function()? fallbackDirectoryProvider;

  @override
  Future<String?> defaultDirectoryPath() async {
    if (Platform.isWindows) {
      final String? userProfile = Platform.environment['USERPROFILE'];
      if (userProfile != null && userProfile.isNotEmpty) {
        return '$userProfile\\Documents\\Star Note';
      }
      final String? appData = Platform.environment['APPDATA'];
      if (appData != null && appData.isNotEmpty) {
        return '$appData\\io.starnote\\Star Note\\exports';
      }
    }
    final Directory? fallback = await fallbackDirectoryProvider?.call();
    if (fallback != null) {
      return '${fallback.path}${Platform.pathSeparator}exports';
    }
    final String? home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      return '$home${Platform.pathSeparator}Documents'
          '${Platform.pathSeparator}Star Note';
    }
    return null;
  }

  @override
  Future<ExportWriteResult> write({
    required String directoryPath,
    required String fileName,
    required Uint8List bytes,
    required ExportFormat format,
    required int targetCount,
  }) async {
    final String trimmedDir = directoryPath.trim();
    if (trimmedDir.isEmpty) {
      throw const FileSystemException('Export directory path is empty');
    }
    final String? safeName = ExportFileNamer.normalizeFileName(
      fileName,
      format,
    );
    if (safeName == null) {
      throw FormatException('Invalid export file name: "$fileName"');
    }

    final Directory dir = Directory(trimmedDir);
    await dir.create(recursive: true);

    final String sep = Platform.pathSeparator;
    final String cleanDir = trimmedDir.endsWith(sep)
        ? trimmedDir.substring(0, trimmedDir.length - 1)
        : trimmedDir;
    final String targetPath = '$cleanDir$sep$safeName';
    final File tmp = File('$targetPath.tmp');
    try {
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(targetPath);
    } on Object {
      if (tmp.existsSync()) {
        try {
          await tmp.delete();
        } on FileSystemException {
          // Best-effort cleanup of temp file.
        }
      }
      rethrow;
    }

    return ExportWriteResult(
      path: targetPath,
      byteCount: bytes.length,
      format: format,
      targetCount: targetCount,
    );
  }
}

/// In-memory [ExportWriter] for deterministic widget and unit tests.
class MemoryExportWriter implements ExportWriter {
  MemoryExportWriter({this.defaultDir = '/exports'});

  final String defaultDir;
  final Map<String, Uint8List> files = <String, Uint8List>{};
  ExportWriteResult? lastResult;

  @override
  Future<String?> defaultDirectoryPath() async => defaultDir;

  @override
  Future<ExportWriteResult> write({
    required String directoryPath,
    required String fileName,
    required Uint8List bytes,
    required ExportFormat format,
    required int targetCount,
  }) async {
    final String? safeName = ExportFileNamer.normalizeFileName(
      fileName,
      format,
    );
    if (safeName == null) {
      throw FormatException('Invalid export file name: "$fileName"');
    }
    final String path = '$directoryPath/$safeName';
    files[path] = Uint8List.fromList(bytes);
    final ExportWriteResult result = ExportWriteResult(
      path: path,
      byteCount: bytes.length,
      format: format,
      targetCount: targetCount,
    );
    lastResult = result;
    return result;
  }
}
