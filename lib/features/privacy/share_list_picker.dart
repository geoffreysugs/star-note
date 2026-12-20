import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;

import '../../core/privacy/shared_list.dart';

/// Why a shared observing list file could not be picked.
enum SharedListPickError {
  /// No native picker is available on this platform or build.
  unavailable,

  /// Selected file exceeds [SharedObservingList.maxImportBytes].
  tooLarge,

  /// The selected file could not be opened or read.
  readFailed,
}

/// Failure while picking a shared observing list file.
class SharedListPickException implements Exception {
  const SharedListPickException(this.error, [this.detail]);

  final SharedListPickError error;
  final String? detail;

  @override
  String toString() =>
      'SharedListPickException(${error.name}${detail == null ? '' : ': $detail'})';
}

/// A file chosen by the user from the native document picker.
///
/// Android SAF returns [bytes] directly (and optional [name]); Windows returns
/// a readable local [path] which Dart loads through [SharedListFileReader].
class PickedSharedListFile {
  const PickedSharedListFile({this.name, this.path, this.bytes});

  /// Display name reported by the picker, when available.
  final String? name;

  /// Readable local file path (desktop pickers).
  final String? path;

  /// File bytes read directly by the platform (Android SAF).
  final Uint8List? bytes;

  /// Best available file name for UI display and fallback list titles.
  String get displayName {
    final String? trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      return trimmedName;
    }
    final String? trimmedPath = path?.trim();
    if (trimmedPath != null && trimmedPath.isNotEmpty) {
      final List<String> parts = trimmedPath.split(RegExp(r'[/\\]'));
      for (int i = parts.length - 1; i >= 0; i--) {
        if (parts[i].isNotEmpty) {
          return parts[i];
        }
      }
      return trimmedPath;
    }
    return '';
  }
}

/// Opens a native file picker for `.json` / `.csv` shared observing lists.
/// Returns `null` when the user cancels.
abstract interface class SharedListFilePicker {
  /// Whether this picker can be used on the current platform.
  bool get isSupported;

  /// Prompts the user to pick one file, enforcing [maxBytes].
  Future<PickedSharedListFile?> pickFile({
    String? title,
    String? filterLabel,
    String? allFilesLabel,
    int maxBytes = SharedObservingList.maxImportBytes,
  });
}

/// [SharedListFilePicker] backed by the `io.starnote/media` channel:
/// `ACTION_OPEN_DOCUMENT` on Android (returns bytes directly) and
/// `GetOpenFileNameW` on Windows (returns path).
class NativeSharedListFilePicker implements SharedListFilePicker {
  const NativeSharedListFilePicker();

  static const MethodChannel _channel = MethodChannel('io.starnote/media');

  @override
  bool get isSupported => Platform.isAndroid || Platform.isWindows;

  @override
  Future<PickedSharedListFile?> pickFile({
    String? title,
    String? filterLabel,
    String? allFilesLabel,
    int maxBytes = SharedObservingList.maxImportBytes,
  }) async {
    final Object? raw;
    try {
      raw = await _channel.invokeMethod<Object?>(
        'pickSharedList',
        <String, Object?>{
          'title': ?title,
          'filterLabel': ?filterLabel,
          'allFilesLabel': ?allFilesLabel,
          'maxBytes': maxBytes,
        },
      );
    } on MissingPluginException {
      throw const SharedListPickException(SharedListPickError.unavailable);
    } on PlatformException catch (e) {
      throw SharedListPickException(switch (e.code) {
        'too_large' => SharedListPickError.tooLarge,
        'read_failed' || 'access_denied' => SharedListPickError.readFailed,
        _ => SharedListPickError.unavailable,
      }, e.message);
    }
    if (raw == null) {
      return null;
    }
    if (raw is! Map<Object?, Object?>) {
      throw const SharedListPickException(SharedListPickError.unavailable);
    }
    final String? name = raw['name'] is String ? raw['name'] as String : null;
    final String? path = raw['path'] is String ? raw['path'] as String : null;
    final Object? rawBytes = raw['bytes'];
    final Uint8List? bytes = rawBytes is Uint8List
        ? rawBytes
        : (rawBytes is List<int> ? Uint8List.fromList(rawBytes) : null);

    if (bytes != null && bytes.length > maxBytes) {
      throw const SharedListPickException(SharedListPickError.tooLarge);
    }
    if ((path == null || path.isEmpty) && bytes == null) {
      throw const SharedListPickException(SharedListPickError.readFailed);
    }
    return PickedSharedListFile(name: name, path: path, bytes: bytes);
  }
}
