// Writes exported CSV/PDF bytes to a user-chosen or default documents
// directory without requiring Flutter plugins:
// - Windows / desktop: atomic temp-file rename with non-overwriting unique
//   filenames and Known Folder (FOLDERID_Documents) resolution.
// - Android: Storage Access Framework (ACTION_CREATE_DOCUMENT) via
//   `io.starnote/export` so users can save directly to Downloads / Drive / etc.
//   without storage permissions.

import 'dart:io';

import 'package:flutter/services.dart';

import 'export_models.dart';

/// Platform channel for native export helpers:
/// - Windows: `getDocumentsDirectory` (`SHGetKnownFolderPath(FOLDERID_Documents)`)
/// - Android: `saveDocument` (`Intent.ACTION_CREATE_DOCUMENT`)
const MethodChannel exportPlatformChannel = MethodChannel('io.starnote/export');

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
  /// Whether the OS save picker chooses the destination when [write] is called
  /// (e.g. Android Storage Access Framework), rather than taking a manual
  /// folder path upfront.
  bool get picksDestinationAtSave;

  /// Suggests a default folder path for the current platform, or `null` if
  /// none can be determined or [picksDestinationAtSave] is `true`.
  Future<String?> defaultDirectoryPath();

  /// Writes [bytes] to [fileName] (inside [directoryPath] when
  /// [picksDestinationAtSave] is `false`) and returns metadata about the saved
  /// file, or `null` if the user cancelled a system save picker.
  Future<ExportWriteResult?> write({
    required String directoryPath,
    required String fileName,
    required Uint8List bytes,
    required ExportFormat format,
    required int targetCount,
  });
}

/// Writes exported files directly to disk using atomic temp-file rename and
/// non-overwriting unique filenames (`_2`, `_3`, …).
class FileExportWriter implements ExportWriter {
  FileExportWriter({
    this.documentsDirectoryProvider,
    this.fallbackDirectoryProvider,
    MethodChannel? channel,
  }) : _channel = channel ?? exportPlatformChannel;

  /// Optional override for resolving the platform Documents directory (e.g.
  /// Windows `FOLDERID_Documents` via `SHGetKnownFolderPath`).
  final Future<String?> Function()? documentsDirectoryProvider;

  /// Optional platform-specific fallback folder (e.g. `AppStorage.directory`).
  final Future<Directory?> Function()? fallbackDirectoryProvider;

  final MethodChannel _channel;

  @override
  bool get picksDestinationAtSave => false;

  Future<String?> _resolveWindowsDocuments() async {
    if (documentsDirectoryProvider != null) {
      return documentsDirectoryProvider!();
    }
    try {
      final String? docs = await _channel.invokeMethod<String>(
        'getDocumentsDirectory',
      );
      if (docs != null && docs.trim().isNotEmpty) {
        return docs.trim();
      }
    } on MissingPluginException {
      // Running in headless tests or platform without the channel.
    } on PlatformException {
      // Fall back to environment variables below.
    }
    return null;
  }

  @override
  Future<String?> defaultDirectoryPath() async {
    if (Platform.isWindows) {
      final String? knownDocs = await _resolveWindowsDocuments();
      if (knownDocs != null && knownDocs.isNotEmpty) {
        final String clean = knownDocs.endsWith('\\')
            ? knownDocs.substring(0, knownDocs.length - 1)
            : knownDocs;
        return '$clean\\Star Note';
      }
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
  Future<ExportWriteResult?> write({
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

    final String uniqueName = ExportFileNamer.uniqueName(dir, safeName);
    final String sep = Platform.pathSeparator;
    final String cleanDir = trimmedDir.endsWith(sep)
        ? trimmedDir.substring(0, trimmedDir.length - 1)
        : trimmedDir;
    final String targetPath = '$cleanDir$sep$uniqueName';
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

/// Saves exported files on Android via the Storage Access Framework
/// (`Intent.ACTION_CREATE_DOCUMENT`), letting the user choose any accessible
/// location without requiring storage permissions.
class AndroidSafExportWriter implements ExportWriter {
  AndroidSafExportWriter({MethodChannel? channel})
    : _channel = channel ?? exportPlatformChannel;

  final MethodChannel _channel;

  @override
  bool get picksDestinationAtSave => true;

  @override
  Future<String?> defaultDirectoryPath() async => null;

  @override
  Future<ExportWriteResult?> write({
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
    final String mimeType = switch (format) {
      ExportFormat.csv => 'text/csv',
      ExportFormat.pdf => 'application/pdf',
      ExportFormat.json => 'application/json',
      // Android appends the extension of a known type (`.sol.json`,
      // `.skylist.txt`), which those programs then do not list.
      ExportFormat.stellarium ||
      ExportFormat.skysafari => 'application/octet-stream',
      ExportFormat.ninaJson => 'application/json',
    };

    final Object? response = await _channel.invokeMethod<Object?>(
      'saveDocument',
      <String, Object>{
        'fileName': safeName,
        'mimeType': mimeType,
        'bytes': bytes,
      },
    );
    if (response == null) {
      // User dismissed the system document picker.
      return null;
    }

    String displayPath = safeName;
    if (response is Map<Object?, Object?>) {
      final Object? displayName = response['displayName'];
      final Object? uri = response['uri'];
      if (displayName is String && displayName.trim().isNotEmpty) {
        displayPath = displayName.trim();
      } else if (uri is String && uri.trim().isNotEmpty) {
        displayPath = uri.trim();
      }
    } else if (response is String && response.trim().isNotEmpty) {
      displayPath = response.trim();
    }

    return ExportWriteResult(
      path: displayPath,
      byteCount: bytes.length,
      format: format,
      targetCount: targetCount,
    );
  }
}

/// In-memory [ExportWriter] for deterministic widget and unit tests.
class MemoryExportWriter implements ExportWriter {
  MemoryExportWriter({
    this.defaultDir = '/exports',
    this.picksDestinationAtSave = false,
    this.simulateCancel = false,
    this.errorToThrow,
  });

  final String defaultDir;

  @override
  final bool picksDestinationAtSave;

  /// When `true`, [write] returns `null` (simulating a cancelled SAF picker).
  bool simulateCancel;

  /// When non-null, [write] throws this object instead of saving.
  Object? errorToThrow;

  final Map<String, Uint8List> files = <String, Uint8List>{};
  ExportWriteResult? lastResult;

  @override
  Future<String?> defaultDirectoryPath() async =>
      picksDestinationAtSave ? null : defaultDir;

  @override
  Future<ExportWriteResult?> write({
    required String directoryPath,
    required String fileName,
    required Uint8List bytes,
    required ExportFormat format,
    required int targetCount,
  }) async {
    final Object? err = errorToThrow;
    if (err != null) {
      throw err;
    }
    final String? safeName = ExportFileNamer.normalizeFileName(
      fileName,
      format,
    );
    if (safeName == null) {
      throw FormatException('Invalid export file name: "$fileName"');
    }
    if (simulateCancel) {
      return null;
    }
    final String uniqueName = ExportFileNamer.uniqueFileName(
      safeName,
      (String candidate) => files.containsKey(
        picksDestinationAtSave ? candidate : '$directoryPath/$candidate',
      ),
    );
    final String path = picksDestinationAtSave
        ? uniqueName
        : '$directoryPath/$uniqueName';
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
