import 'dart:typed_data';

import 'secure_storage.dart';

/// In-memory [SecureStorage] fake for unit and widget tests.
///
/// Enforces the exact same key validation and UTF-8 byte-length limits as the
/// native Windows and Android implementations. Never persists to disk.
class MemorySecureStorage implements SecureStorage {
  MemorySecureStorage({Map<String, String>? initial}) {
    if (initial != null) {
      for (final MapEntry<String, String> entry in initial.entries) {
        validateSecureStorageKey(entry.key);
        final Uint8List bytes = encodeSecureStorageValue(
          entry.key,
          entry.value,
        );
        bytes.fillRange(0, bytes.length, 0);
        _entries[entry.key] = entry.value;
      }
    }
  }

  final Map<String, String> _entries = <String, String>{};

  @override
  bool get isSupported => true;

  /// Unmodifiable snapshot of currently stored keys (names only, not values).
  Set<String> get keys => Set<String>.unmodifiable(_entries.keys);

  /// Number of currently stored entries.
  int get length => _entries.length;

  @override
  Future<void> write(String key, String value) async {
    validateSecureStorageKey(key);
    final Uint8List bytes = encodeSecureStorageValue(key, value);
    bytes.fillRange(0, bytes.length, 0);
    _entries[key] = value;
  }

  @override
  Future<String?> read(String key) async {
    validateSecureStorageKey(key);
    return _entries[key];
  }

  @override
  Future<bool> containsKey(String key) async {
    validateSecureStorageKey(key);
    return _entries.containsKey(key);
  }

  @override
  Future<void> delete(String key) async {
    validateSecureStorageKey(key);
    _entries.remove(key);
  }

  @override
  Future<void> deleteAll(Iterable<String> keys) async {
    for (final String key in keys) {
      validateSecureStorageKey(key);
    }
    for (final String key in keys) {
      _entries.remove(key);
    }
  }
}

/// [SecureStorage] implementation for platforms without a supported OS vault.
///
/// Refuses to store secrets in plain text rather than silently degrading.
class UnsupportedSecureStorage implements SecureStorage {
  const UnsupportedSecureStorage();

  @override
  bool get isSupported => false;

  @override
  Future<void> write(String key, String value) async {
    validateSecureStorageKey(key);
    throw SecureStorageException(
      SecureStorageError.unsupported,
      'Secure storage is not supported on this platform.',
      key: key,
    );
  }

  @override
  Future<String?> read(String key) async {
    validateSecureStorageKey(key);
    throw SecureStorageException(
      SecureStorageError.unsupported,
      'Secure storage is not supported on this platform.',
      key: key,
    );
  }

  @override
  Future<bool> containsKey(String key) async {
    validateSecureStorageKey(key);
    return false;
  }

  @override
  Future<void> delete(String key) async {
    validateSecureStorageKey(key);
    throw SecureStorageException(
      SecureStorageError.unsupported,
      'Secure storage is not supported on this platform.',
      key: key,
    );
  }

  @override
  Future<void> deleteAll(Iterable<String> keys) async {
    for (final String key in keys) {
      validateSecureStorageKey(key);
    }
    throw const SecureStorageException(
      SecureStorageError.unsupported,
      'Secure storage is not supported on this platform.',
    );
  }
}
