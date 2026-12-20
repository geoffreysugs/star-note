import 'dart:convert';
import 'dart:ffi';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'secure_storage.dart';

/// Win32 `FILETIME` struct (8 bytes, 4-byte aligned).
final class WinFileTime extends Struct {
  @Uint32()
  external int dwLowDateTime;

  @Uint32()
  external int dwHighDateTime;
}

/// Win32 `CREDENTIALW` struct from `<wincred.h>`.
///
/// Layout on 64-bit Windows is 80 bytes (4 bytes of natural padding between
/// [credentialBlobSize] and [credentialBlob]).
final class WinCredentialW extends Struct {
  @Uint32()
  external int flags;

  @Uint32()
  external int type;

  external Pointer<Utf16> targetName;

  external Pointer<Utf16> comment;

  external WinFileTime lastWritten;

  @Uint32()
  external int credentialBlobSize;

  external Pointer<Uint8> credentialBlob;

  @Uint32()
  external int persist;

  @Uint32()
  external int attributeCount;

  external Pointer<Void> attributes;

  external Pointer<Utf16> targetAlias;

  external Pointer<Utf16> userName;
}

/// Low-level Win32 Credential Manager calls (`advapi32.dll` + `kernel32.dll`).
///
/// Abstracted behind an interface so unit tests can exercise error mapping,
/// memory cleanup, and corruption handling on every platform without touching
/// the host Windows vault.
abstract interface class WinCredBindings {
  int credWriteW(Pointer<WinCredentialW> credential, int flags);

  int credReadW(
    Pointer<Utf16> targetName,
    int type,
    int flags,
    Pointer<Pointer<WinCredentialW>> outCredential,
  );

  int credDeleteW(Pointer<Utf16> targetName, int type, int flags);

  void credFree(Pointer<Void> buffer);

  int getLastError();
}

typedef _CredWriteWNative = Int32 Function(Pointer<WinCredentialW>, Uint32);
typedef _CredWriteWDart = int Function(Pointer<WinCredentialW>, int);

typedef _CredReadWNative = Int32 Function(
  Pointer<Utf16>,
  Uint32,
  Uint32,
  Pointer<Pointer<WinCredentialW>>,
);
typedef _CredReadWDart = int Function(
  Pointer<Utf16>,
  int,
  int,
  Pointer<Pointer<WinCredentialW>>,
);

typedef _CredDeleteWNative = Int32 Function(Pointer<Utf16>, Uint32, Uint32);
typedef _CredDeleteWDart = int Function(Pointer<Utf16>, int, int);

typedef _CredFreeNative = Void Function(Pointer<Void>);
typedef _CredFreeDart = void Function(Pointer<Void>);

typedef _GetLastErrorNative = Uint32 Function();
typedef _GetLastErrorDart = int Function();

/// Live FFI bindings to `advapi32.dll` and `kernel32.dll`.
class Advapi32WinCredBindings implements WinCredBindings {
  Advapi32WinCredBindings()
    : _advapi32 = DynamicLibrary.open('advapi32.dll'),
      _kernel32 = DynamicLibrary.open('kernel32.dll') {
    // All five Win32 calls never call back into Dart, so bind them with
    // `isLeaf: true` to avoid Dart VM state transitions that could clobber
    // the thread-local Win32 last-error code between `Cred*` and
    // `GetLastError` (dart-lang/sdk#38832).
    _credWriteW = _advapi32.lookupFunction<_CredWriteWNative, _CredWriteWDart>(
      'CredWriteW',
      isLeaf: true,
    );
    _credReadW = _advapi32.lookupFunction<_CredReadWNative, _CredReadWDart>(
      'CredReadW',
      isLeaf: true,
    );
    _credDeleteW = _advapi32
        .lookupFunction<_CredDeleteWNative, _CredDeleteWDart>(
          'CredDeleteW',
          isLeaf: true,
        );
    _credFree = _advapi32.lookupFunction<_CredFreeNative, _CredFreeDart>(
      'CredFree',
      isLeaf: true,
    );
    _getLastError = _kernel32
        .lookupFunction<_GetLastErrorNative, _GetLastErrorDart>(
          'GetLastError',
          isLeaf: true,
        );
  }

  final DynamicLibrary _advapi32;
  final DynamicLibrary _kernel32;

  late final _CredWriteWDart _credWriteW;
  late final _CredReadWDart _credReadW;
  late final _CredDeleteWDart _credDeleteW;
  late final _CredFreeDart _credFree;
  late final _GetLastErrorDart _getLastError;

  @override
  int credWriteW(Pointer<WinCredentialW> credential, int flags) =>
      _credWriteW(credential, flags);

  @override
  int credReadW(
    Pointer<Utf16> targetName,
    int type,
    int flags,
    Pointer<Pointer<WinCredentialW>> outCredential,
  ) => _credReadW(targetName, type, flags, outCredential);

  @override
  int credDeleteW(Pointer<Utf16> targetName, int type, int flags) =>
      _credDeleteW(targetName, type, flags);

  @override
  void credFree(Pointer<Void> buffer) => _credFree(buffer);

  @override
  int getLastError() => _getLastError();
}

/// Windows Credential Manager [SecureStorage] via `advapi32.dll` FFI.
///
/// Stores generic credentials (`CRED_TYPE_GENERIC`) with
/// `CRED_PERSIST_LOCAL_MACHINE` under `<targetPrefix><key>`. Secrets are never
/// written to any file or log, and temporary native/Dart byte buffers are
/// zeroed before release.
class WindowsCredentialStorage implements SecureStorage {
  WindowsCredentialStorage({
    this.targetPrefix = defaultTargetPrefix,
    this.userName = defaultUserName,
    this.bindings,
    this.supportedOverride,
  }) {
    if (targetPrefix.isEmpty) {
      throw ArgumentError.value(targetPrefix, 'targetPrefix', 'must not empty');
    }
  }

  /// Default target-name namespace in Windows Credential Manager.
  static const String defaultTargetPrefix = 'io.starnote.app:';

  /// Display user name stored on the generic credential metadata.
  static const String defaultUserName = 'Star Note';

  /// `CRED_TYPE_GENERIC` from `<wincred.h>`.
  static const int credTypeGeneric = 1;

  /// `CRED_PERSIST_LOCAL_MACHINE` from `<wincred.h>` — persists for the current
  /// user on this machine only (not roamed across domain machines).
  static const int credPersistLocalMachine = 2;

  /// Win32 `ERROR_ACCESS_DENIED`.
  static const int errorAccessDenied = 5;

  /// Win32 `ERROR_INVALID_PARAMETER`.
  static const int errorInvalidParameter = 87;

  /// Win32 `ERROR_NOT_FOUND`.
  static const int errorNotFound = 1168;

  /// Win32 `ERROR_NO_SUCH_LOGON_SESSION`.
  static const int errorNoSuchLogonSession = 1312;

  final String targetPrefix;
  final String userName;

  /// Optional custom [WinCredBindings] for testing.
  final WinCredBindings? bindings;

  /// Optional test override for [isSupported].
  final bool? supportedOverride;

  WinCredBindings? _liveBindings;

  @override
  bool get isSupported => supportedOverride ?? Platform.isWindows;

  /// Full Credential Manager target name for [key].
  String targetNameFor(String key) {
    validateSecureStorageKey(key);
    return '$targetPrefix$key';
  }

  WinCredBindings _requireBindings(String key) {
    if (!isSupported) {
      throw SecureStorageException(
        SecureStorageError.unsupported,
        'Windows Credential Manager is only available on Windows.',
        key: key,
      );
    }
    return bindings ?? (_liveBindings ??= Advapi32WinCredBindings());
  }

  @override
  Future<void> write(String key, String value) async {
    final String target = targetNameFor(key);
    final Uint8List utf8Bytes = encodeSecureStorageValue(key, value);
    final WinCredBindings api;
    try {
      api = _requireBindings(key);
    } catch (_) {
      utf8Bytes.fillRange(0, utf8Bytes.length, 0);
      rethrow;
    }

    final Pointer<Utf16> targetPtr = target.toNativeUtf16(allocator: calloc);
    final Pointer<Utf16> userPtr = userName.toNativeUtf16(allocator: calloc);
    final Pointer<WinCredentialW> credPtr = calloc<WinCredentialW>();
    Pointer<Uint8> blobPtr = nullptr;

    try {
      if (utf8Bytes.isNotEmpty) {
        blobPtr = calloc<Uint8>(utf8Bytes.length);
        blobPtr.asTypedList(utf8Bytes.length).setAll(0, utf8Bytes);
      }

      credPtr.ref
        ..flags = 0
        ..type = credTypeGeneric
        ..targetName = targetPtr
        ..comment = nullptr
        ..credentialBlobSize = utf8Bytes.length
        ..credentialBlob = blobPtr
        ..persist = credPersistLocalMachine
        ..attributeCount = 0
        ..attributes = nullptr
        ..targetAlias = nullptr
        ..userName = userPtr;

      // Both CredWriteW and GetLastError are bound with `isLeaf: true`, so
      // calling GetLastError immediately avoids Dart VM transitions clobbering
      // the Win32 thread last-error slot (dart-lang/sdk#38832).
      final int ok = api.credWriteW(credPtr, 0);
      if (ok == 0) {
        final int err = api.getLastError();
        throw _mapWin32Error('write', key, err);
      }
    } finally {
      utf8Bytes.fillRange(0, utf8Bytes.length, 0);
      if (blobPtr != nullptr) {
        blobPtr.asTypedList(utf8Bytes.length).fillRange(0, utf8Bytes.length, 0);
        calloc.free(blobPtr);
      }
      calloc.free(credPtr);
      calloc.free(userPtr);
      calloc.free(targetPtr);
    }
  }

  @override
  Future<String?> read(String key) async {
    final String target = targetNameFor(key);
    final WinCredBindings api = _requireBindings(key);

    final Pointer<Utf16> targetPtr = target.toNativeUtf16(allocator: calloc);
    final Pointer<Pointer<WinCredentialW>> outPtr =
        calloc<Pointer<WinCredentialW>>();

    try {
      final int ok = api.credReadW(targetPtr, credTypeGeneric, 0, outPtr);
      if (ok == 0) {
        final int err = api.getLastError();
        if (err == errorNotFound) {
          return null;
        }
        throw _mapWin32Error('read', key, err);
      }

      final Pointer<WinCredentialW> credPtr = outPtr.value;
      if (credPtr == nullptr) {
        return null;
      }

      try {
        final int size = credPtr.ref.credentialBlobSize;
        final Pointer<Uint8> blobPtr = credPtr.ref.credentialBlob;
        if (size == 0) {
          return '';
        }
        if (blobPtr == nullptr ||
            size > SecureStorageLimits.maxValueUtf8Bytes) {
          throw SecureStorageException(
            SecureStorageError.corrupted,
            'Credential blob size or pointer is invalid.',
            key: key,
          );
        }

        final Uint8List copy = Uint8List.fromList(blobPtr.asTypedList(size));
        try {
          return utf8.decode(copy);
        } on FormatException {
          throw SecureStorageException(
            SecureStorageError.corrupted,
            'Stored credential is not valid UTF-8.',
            key: key,
          );
        } finally {
          copy.fillRange(0, copy.length, 0);
        }
      } finally {
        final int size = credPtr.ref.credentialBlobSize;
        final Pointer<Uint8> blobPtr = credPtr.ref.credentialBlob;
        if (blobPtr != nullptr &&
            size > 0 &&
            size <= SecureStorageLimits.maxValueUtf8Bytes) {
          blobPtr.asTypedList(size).fillRange(0, size, 0);
        }
        api.credFree(credPtr.cast<Void>());
      }
    } finally {
      calloc.free(outPtr);
      calloc.free(targetPtr);
    }
  }

  @override
  Future<bool> containsKey(String key) async {
    final String target = targetNameFor(key);
    final WinCredBindings api = _requireBindings(key);

    final Pointer<Utf16> targetPtr = target.toNativeUtf16(allocator: calloc);
    final Pointer<Pointer<WinCredentialW>> outPtr =
        calloc<Pointer<WinCredentialW>>();

    try {
      final int ok = api.credReadW(targetPtr, credTypeGeneric, 0, outPtr);
      if (ok == 0) {
        final int err = api.getLastError();
        if (err == errorNotFound) {
          return false;
        }
        throw _mapWin32Error('containsKey', key, err);
      }

      final Pointer<WinCredentialW> credPtr = outPtr.value;
      if (credPtr == nullptr) {
        return false;
      }
      try {
        return true;
      } finally {
        final int size = credPtr.ref.credentialBlobSize;
        final Pointer<Uint8> blobPtr = credPtr.ref.credentialBlob;
        if (blobPtr != nullptr &&
            size > 0 &&
            size <= SecureStorageLimits.maxValueUtf8Bytes) {
          blobPtr.asTypedList(size).fillRange(0, size, 0);
        }
        api.credFree(credPtr.cast<Void>());
      }
    } finally {
      calloc.free(outPtr);
      calloc.free(targetPtr);
    }
  }

  @override
  Future<void> delete(String key) async {
    final String target = targetNameFor(key);
    final WinCredBindings api = _requireBindings(key);

    final Pointer<Utf16> targetPtr = target.toNativeUtf16(allocator: calloc);
    try {
      final int ok = api.credDeleteW(targetPtr, credTypeGeneric, 0);
      if (ok == 0) {
        final int err = api.getLastError();
        if (err == errorNotFound) {
          return;
        }
        throw _mapWin32Error('delete', key, err);
      }
    } finally {
      calloc.free(targetPtr);
    }
  }

  @override
  Future<void> deleteAll(Iterable<String> keys) async {
    final List<String> validated = keys.toList(growable: false);
    for (final String key in validated) {
      validateSecureStorageKey(key);
    }
    for (final String key in validated) {
      await delete(key);
    }
  }

  SecureStorageException _mapWin32Error(
    String operation,
    String key,
    int code,
  ) {
    final SecureStorageError error = switch (code) {
      errorAccessDenied ||
      errorNoSuchLogonSession => SecureStorageError.accessDenied,
      errorInvalidParameter => SecureStorageError.invalidKey,
      _ => SecureStorageError.platformError,
    };
    return SecureStorageException(
      error,
      'Windows Credential Manager $operation failed.',
      key: key,
      osErrorCode: code,
    );
  }
}
