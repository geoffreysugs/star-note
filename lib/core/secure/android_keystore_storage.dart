import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;

import 'secure_storage.dart';

/// Android Keystore [SecureStorage] backed by `MainActivity`'s
/// `io.starnote/secure_storage` [MethodChannel] (AES-256-GCM with AAD bound to
/// the key name, stored encrypted in private `SharedPreferences`; requires
/// Android API 23+).
///
/// Implemented directly on Android's platform APIs so no Flutter plugin is
/// required (avoiding Windows Developer Mode symlink requirements).
class AndroidKeystoreStorage implements SecureStorage {
  const AndroidKeystoreStorage({MethodChannel? channel, this.supportedOverride})
    : _channel = channel ?? defaultChannel;

  static const MethodChannel defaultChannel = MethodChannel(
    'io.starnote/secure_storage',
  );

  final MethodChannel _channel;

  /// Optional test override for [isSupported].
  final bool? supportedOverride;

  @override
  bool get isSupported => supportedOverride ?? Platform.isAndroid;

  void _requireSupported(String key) {
    if (!isSupported) {
      throw SecureStorageException(
        SecureStorageError.unsupported,
        'Android Keystore secure storage is only available on Android.',
        key: key,
      );
    }
  }

  @override
  Future<void> write(String key, String value) async {
    validateSecureStorageKey(key);
    final Uint8List bytes = encodeSecureStorageValue(key, value);
    bytes.fillRange(0, bytes.length, 0);
    _requireSupported(key);
    try {
      await _channel.invokeMethod<void>('write', <String, Object>{
        'key': key,
        'value': value,
      });
    } on MissingPluginException {
      throw SecureStorageException(
        SecureStorageError.unsupported,
        'Android secure storage channel is not registered.',
        key: key,
      );
    } on PlatformException catch (e) {
      throw _mapPlatformException('write', key, e);
    }
  }

  @override
  Future<String?> read(String key) async {
    validateSecureStorageKey(key);
    _requireSupported(key);
    try {
      return await _channel.invokeMethod<String?>('read', <String, Object>{
        'key': key,
      });
    } on MissingPluginException {
      throw SecureStorageException(
        SecureStorageError.unsupported,
        'Android secure storage channel is not registered.',
        key: key,
      );
    } on PlatformException catch (e) {
      throw _mapPlatformException('read', key, e);
    }
  }

  @override
  Future<bool> containsKey(String key) async {
    validateSecureStorageKey(key);
    _requireSupported(key);
    try {
      final bool? present = await _channel.invokeMethod<bool>(
        'containsKey',
        <String, Object>{'key': key},
      );
      return present ?? false;
    } on MissingPluginException {
      throw SecureStorageException(
        SecureStorageError.unsupported,
        'Android secure storage channel is not registered.',
        key: key,
      );
    } on PlatformException catch (e) {
      throw _mapPlatformException('containsKey', key, e);
    }
  }

  @override
  Future<void> delete(String key) async {
    validateSecureStorageKey(key);
    _requireSupported(key);
    try {
      await _channel.invokeMethod<void>('delete', <String, Object>{'key': key});
    } on MissingPluginException {
      throw SecureStorageException(
        SecureStorageError.unsupported,
        'Android secure storage channel is not registered.',
        key: key,
      );
    } on PlatformException catch (e) {
      throw _mapPlatformException('delete', key, e);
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

  SecureStorageException _mapPlatformException(
    String operation,
    String key,
    PlatformException e,
  ) {
    final SecureStorageError error = switch (e.code) {
      'unsupported' => SecureStorageError.unsupported,
      'invalid_key' => SecureStorageError.invalidKey,
      'value_too_large' => SecureStorageError.valueTooLarge,
      'access_denied' => SecureStorageError.accessDenied,
      'corrupted' => SecureStorageError.corrupted,
      _ => SecureStorageError.platformError,
    };
    return SecureStorageException(
      error,
      'Android Keystore $operation failed (${e.code}).',
      key: key,
    );
  }
}
