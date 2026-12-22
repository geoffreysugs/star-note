import 'dart:convert';

import '../secure/secure_storage.dart';
import 'firebase_config.dart';

/// Stores the [FirebaseConfig] a user entered in the app, so everyone can sync
/// through their own Firebase project without rebuilding Star Note.
///
/// The values live only in OS [SecureStorage]; they are never written to plain
/// files, the user database, or logs.
class UserFirebaseConfigStore {
  const UserFirebaseConfigStore(this._storage);

  /// Logical [FirebaseConfigLoadResult.sourcePath] for user-entered values.
  static const String sourceName = 'secure-storage';

  final SecureStorage _storage;

  /// Loads the saved configuration.
  ///
  /// Returns `notConfigured` when nothing was saved or this device has no
  /// readable secure storage, and `invalid` when the saved value is damaged.
  Future<FirebaseConfigLoadResult> load() async {
    final String? raw;
    try {
      raw = await _storage.read(SecureStorageKeys.firebaseUserConfig);
    } on SecureStorageException {
      return const FirebaseConfigLoadResult.notConfigured();
    }
    return const FirebaseConfigLoader().loadFromJsonString(
      raw ?? '',
      sourcePath: sourceName,
    );
  }

  /// Saves [config]. Throws [SecureStorageException] when the OS rejects it.
  Future<void> save(FirebaseConfig config) {
    return _storage.write(
      SecureStorageKeys.firebaseUserConfig,
      jsonEncode(<String, String>{
        'projectId': config.projectId,
        'webApiKey': config.webApiKey,
        'googleOAuthClientId': ?config.googleOAuthClientId,
        'googleOAuthClientSecret': ?config.googleOAuthClientSecret,
      }),
    );
  }

  /// Removes the saved configuration. Throws [SecureStorageException] on
  /// failure.
  Future<void> delete() =>
      _storage.delete(SecureStorageKeys.firebaseUserConfig);
}
