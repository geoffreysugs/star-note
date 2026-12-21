import 'dart:convert';

import '../secure/secure_storage.dart';
import '../store/preference_store.dart';
import 'account_models.dart';

/// Persists [AuthSession] across restarts using [SecureStorage] for secret
/// tokens and [PreferenceStore] for non-secret user metadata.
///
/// Security invariants:
/// - `idToken` is stored exclusively under [SecureStorageKeys.accountIdToken].
/// - `refreshToken` is stored exclusively under
///   [SecureStorageKeys.accountRefreshToken].
/// - Metadata is stored under `local.account.session_meta_v1` (the `local.`
///   prefix ensures [LocalSyncAdapter] never syncs it to Firestore) and never
///   contains tokens or passwords.
class AccountSessionStore {
  const AccountSessionStore({
    required this.secureStorage,
    required this.preferences,
  });

  /// Preference key for non-secret session metadata (excluded from cloud sync).
  static const String metadataPreferenceKey = 'local.account.session_meta_v1';

  final SecureStorage secureStorage;
  final PreferenceStore preferences;

  /// Saves [session] tokens to [SecureStorage] and non-secret metadata to
  /// [PreferenceStore].
  Future<AccountResult<void>> save(AuthSession session) async {
    try {
      await secureStorage.write(
        SecureStorageKeys.accountIdToken,
        session.idToken,
      );
      await secureStorage.write(
        SecureStorageKeys.accountRefreshToken,
        session.refreshToken,
      );
      final Map<String, Object?> meta = <String, Object?>{
        'user': session.user.toJson(),
        'expiresAtUtcMs': session.expiresAtUtc.toUtc().millisecondsSinceEpoch,
      };
      await preferences.setString(metadataPreferenceKey, jsonEncode(meta));
      return const AccountSuccess<void>(null);
    } on SecureStorageException catch (e) {
      return AccountFailure<void>(
        AccountError(AccountErrorCode.storageError, debugCode: e.error.name),
      );
    }
  }

  /// Reads the persisted [AuthSession], or `null` if no session is stored.
  ///
  /// If tokens or metadata are partially missing or corrupted, cleans up the
  /// broken state and returns `AccountSuccess(null)` so the user can sign in
  /// cleanly without crashing.
  Future<AccountResult<AuthSession?>> read() async {
    try {
      final String? rawMeta = await preferences.getString(
        metadataPreferenceKey,
      );
      final String? idToken = await secureStorage.read(
        SecureStorageKeys.accountIdToken,
      );
      final String? refreshToken = await secureStorage.read(
        SecureStorageKeys.accountRefreshToken,
      );
      if (rawMeta == null ||
          rawMeta.isEmpty ||
          idToken == null ||
          idToken.isEmpty ||
          refreshToken == null ||
          refreshToken.isEmpty) {
        return const AccountSuccess<AuthSession?>(null);
      }

      final Object? decoded = jsonDecode(rawMeta);
      if (decoded is! Map<String, Object?>) {
        await _bestEffortClearMetadata();
        return const AccountSuccess<AuthSession?>(null);
      }
      final Object? userRaw = decoded['user'];
      final Object? expiresRaw = decoded['expiresAtUtcMs'];
      if (userRaw is! Map<String, Object?> || expiresRaw is! int) {
        await _bestEffortClearMetadata();
        return const AccountSuccess<AuthSession?>(null);
      }
      final AccountUser user = AccountUser.fromJson(userRaw);
      final DateTime expiresAtUtc = DateTime.fromMillisecondsSinceEpoch(
        expiresRaw,
        isUtc: true,
      );
      return AccountSuccess<AuthSession?>(
        AuthSession(
          user: user,
          idToken: idToken,
          refreshToken: refreshToken,
          expiresAtUtc: expiresAtUtc,
        ),
      );
    } on FormatException {
      await _bestEffortClearMetadata();
      return const AccountSuccess<AuthSession?>(null);
    } on SecureStorageException catch (e) {
      if (e.error == SecureStorageError.corrupted) {
        await _bestEffortClearMetadata();
        return const AccountSuccess<AuthSession?>(null);
      }
      return AccountFailure<AuthSession?>(
        AccountError(AccountErrorCode.storageError, debugCode: e.error.name),
      );
    }
  }

  /// Deletes both tokens from [SecureStorage] and removes local metadata.
  Future<AccountResult<void>> clear() async {
    AccountError? storageError;
    try {
      await secureStorage.deleteAll(const <String>[
        SecureStorageKeys.accountIdToken,
        SecureStorageKeys.accountRefreshToken,
      ]);
    } on SecureStorageException catch (e) {
      storageError = AccountError(
        AccountErrorCode.storageError,
        debugCode: e.error.name,
      );
    }
    await _bestEffortClearMetadata();
    if (storageError != null) {
      return AccountFailure<void>(storageError);
    }
    return const AccountSuccess<void>(null);
  }

  Future<void> _bestEffortClearMetadata() async {
    await preferences.remove(metadataPreferenceKey);
  }
}
