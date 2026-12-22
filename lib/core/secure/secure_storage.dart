import 'dart:convert';
import 'dart:typed_data';

/// Well-known keys stored in [SecureStorage] by Star Note.
///
/// Centralising key names avoids typos across modules (AI client, account
/// tokens) and makes full sign-out / key-wipe straightforward.
abstract final class SecureStorageKeys {
  /// User-supplied Anthropic Claude API key (T4.2).
  static const String claudeApiKey = 'claude_api_key';

  /// Firebase Auth ID token (T3.7).
  static const String accountIdToken = 'account_id_token';

  /// Firebase Auth refresh token (T3.7).
  static const String accountRefreshToken = 'account_refresh_token';

  /// User-entered Firebase project configuration as JSON.
  static const String firebaseUserConfig = 'firebase_user_config';
}

/// Typed failure reasons for [SecureStorageException].
enum SecureStorageError {
  /// Current platform or OS version has no supported secure storage backend.
  unsupported,

  /// The supplied key is empty, too long, or contains disallowed characters.
  invalidKey,

  /// The UTF-8 encoded value exceeds [SecureStorageLimits.maxValueUtf8Bytes].
  valueTooLarge,

  /// The OS denied access to the credential store (e.g. logon session missing
  /// or permission denied).
  accessDenied,

  /// Stored credential bytes could not be decrypted or decoded as valid UTF-8.
  ///
  /// On Android, when [SecureStorage.read] fails with this error (for example
  /// after the Keystore key is cleared or invalidated, an AEAD tag check
  /// fails, or the stored blob is malformed), the unreadable entry has already
  /// been removed from local storage so subsequent [SecureStorage.containsKey]
  /// calls return `false`.
  corrupted,

  /// An unexpected OS or platform-channel failure occurred.
  platformError,
}

/// Shared size and format limits enforced by all [SecureStorage] backends.
abstract final class SecureStorageLimits {
  /// Maximum key length in ASCII characters.
  static const int maxKeyLength = 128;

  /// Maximum UTF-8 byte length of a stored secret.
  ///
  /// Matches Windows Credential Manager's `CRED_MAX_CREDENTIAL_BLOB_SIZE`
  /// (`5 * 512 = 2560` bytes), which comfortably holds Claude API keys (~108 B)
  /// and Firebase JWT / refresh tokens (~200–1200 B) while ensuring identical
  /// limits across Windows, Android, and test fakes.
  static const int maxValueUtf8Bytes = 2560;
}

/// Exception thrown when a [SecureStorage] operation fails.
///
/// Security invariant: [message] and [toString] must NEVER contain secret
/// values. Only the error category, optional non-secret key name, and OS error
/// code may be recorded.
class SecureStorageException implements Exception {
  const SecureStorageException(
    this.error,
    this.message, {
    this.key,
    this.osErrorCode,
  });

  final SecureStorageError error;
  final String message;

  /// Non-secret logical key name associated with the failure, if applicable.
  final String? key;

  /// Platform-specific error code (e.g. Win32 `GetLastError()`), if any.
  final int? osErrorCode;

  @override
  String toString() {
    final StringBuffer buf = StringBuffer('SecureStorageException(')
      ..write(error.name);
    if (key != null) {
      buf.write(', key=$key');
    }
    if (osErrorCode != null) {
      buf.write(', osError=$osErrorCode');
    }
    buf
      ..write(': ')
      ..write(message)
      ..write(')');
    return buf.toString();
  }
}

/// Platform-backed storage for small secrets such as API keys and auth tokens.
///
/// Secrets are never written to plain-text files, SQLite databases, or logs.
/// - Windows: Windows Credential Manager (`advapi32.dll` FFI, generic
///   credentials with `CRED_PERSIST_LOCAL_MACHINE`).
/// - Android: Android Keystore (`AES/GCM/NoPadding`, API 23+) wrapping private
///   encrypted preferences via `io.starnote/secure_storage`.
abstract interface class SecureStorage {
  /// Whether this backend is usable on the current platform.
  bool get isSupported;

  /// Stores [value] under [key], overwriting any existing entry.
  ///
  /// Throws [SecureStorageException] if [key] is invalid, [value] exceeds
  /// [SecureStorageLimits.maxValueUtf8Bytes], or the OS store rejects the write.
  Future<void> write(String key, String value);

  /// Reads the secret stored under [key], or returns `null` if not found.
  ///
  /// Throws [SecureStorageException] on invalid key, corruption, or OS error.
  Future<String?> read(String key);

  /// Returns `true` if a secret is currently stored under [key].
  Future<bool> containsKey(String key);

  /// Deletes the secret stored under [key].
  ///
  /// Succeeds silently if [key] does not exist.
  Future<void> delete(String key);

  /// Deletes every key in [keys], succeeding silently for missing entries.
  Future<void> deleteAll(Iterable<String> keys);
}

final RegExp _validKeyPattern = RegExp(r'^[A-Za-z0-9._-]+$');

/// Validates a logical [SecureStorage] key before passing it to any backend.
///
/// Restricting keys to `[A-Za-z0-9._-]` prevents Windows target-name wildcard
/// injection (`*`), path separators, control characters, and whitespace bugs.
void validateSecureStorageKey(String key) {
  if (key.isEmpty ||
      key.length > SecureStorageLimits.maxKeyLength ||
      !_validKeyPattern.hasMatch(key)) {
    throw const SecureStorageException(
      SecureStorageError.invalidKey,
      'Secure storage key must be 1..128 ASCII characters matching [A-Za-z0-9._-].',
    );
  }
}

/// Encodes [value] as UTF-8 and enforces [SecureStorageLimits.maxValueUtf8Bytes].
///
/// Returns a newly allocated [Uint8List] so callers can zero it in a `finally`
/// block after handing the bytes to the native store.
Uint8List encodeSecureStorageValue(String key, String value) {
  final Uint8List bytes = Uint8List.fromList(utf8.encode(value));
  if (bytes.length > SecureStorageLimits.maxValueUtf8Bytes) {
    bytes.fillRange(0, bytes.length, 0);
    throw SecureStorageException(
      SecureStorageError.valueTooLarge,
      'Secret exceeds ${SecureStorageLimits.maxValueUtf8Bytes} UTF-8 bytes.',
      key: key,
    );
  }
  return bytes;
}
