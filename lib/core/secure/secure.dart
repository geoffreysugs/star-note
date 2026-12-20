import 'dart:io' show Platform;

import 'android_keystore_storage.dart';
import 'memory_secure_storage.dart';
import 'secure_storage.dart';
import 'windows_credential_storage.dart';

export 'android_keystore_storage.dart';
export 'memory_secure_storage.dart';
export 'secure_storage.dart';
export 'windows_credential_storage.dart';

/// Creates the default [SecureStorage] backend for the current platform.
///
/// - Windows: [WindowsCredentialStorage] (`advapi32.dll` FFI)
/// - Android: [AndroidKeystoreStorage] (`io.starnote/secure_storage` channel)
/// - Other platforms: [UnsupportedSecureStorage] (never degrades to plaintext)
SecureStorage createPlatformSecureStorage() {
  if (Platform.isWindows) {
    return WindowsCredentialStorage();
  }
  if (Platform.isAndroid) {
    return const AndroidKeystoreStorage();
  }
  return const UnsupportedSecureStorage();
}
