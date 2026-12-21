import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/store/preference_store.dart';

class _FailingSecureStorage extends MemorySecureStorage {
  SecureStorageException? writeError;
  SecureStorageException? readError;
  SecureStorageException? deleteError;

  @override
  Future<void> write(String key, String value) async {
    if (writeError != null) {
      throw writeError!;
    }
    return super.write(key, value);
  }

  @override
  Future<String?> read(String key) async {
    if (readError != null) {
      throw readError!;
    }
    return super.read(key);
  }

  @override
  Future<void> deleteAll(Iterable<String> keys) async {
    if (deleteError != null) {
      throw deleteError!;
    }
    return super.deleteAll(keys);
  }
}

void main() {
  group('AccountSessionStore', () {
    final AuthSession sampleSession = AuthSession(
      user: AccountUser(
        uid: 'uid-42',
        email: 'observer@example.com',
        displayName: 'M42 Observer',
        emailVerified: true,
        provider: AuthProviderKind.google,
        createdAtUtc: DateTime.utc(2026, 12, 1, 10, 30),
      ),
      idToken: 'secret-id-token-abc123',
      refreshToken: 'secret-refresh-token-xyz789',
      expiresAtUtc: DateTime.utc(2026, 12, 21, 16),
    );

    test(
      'persists tokens in SecureStorage and non-secret metadata in prefs',
      () async {
        final MemorySecureStorage secure = MemorySecureStorage();
        final MemoryPreferenceStore prefs = MemoryPreferenceStore();
        final AccountSessionStore store = AccountSessionStore(
          secureStorage: secure,
          preferences: prefs,
        );

        final AccountResult<void> saved = await store.save(sampleSession);
        expect(saved.isSuccess, isTrue);

        expect(
          await secure.read(SecureStorageKeys.accountIdToken),
          'secret-id-token-abc123',
        );
        expect(
          await secure.read(SecureStorageKeys.accountRefreshToken),
          'secret-refresh-token-xyz789',
        );

        // Metadata preference must use local. prefix and never contain tokens.
        expect(AccountSessionStore.metadataPreferenceKey, startsWith('local.'));
        final String? rawMeta = await prefs.getString(
          AccountSessionStore.metadataPreferenceKey,
        );
        expect(rawMeta, isNotNull);
        expect(rawMeta, isNot(contains('secret-id-token-abc123')));
        expect(rawMeta, isNot(contains('secret-refresh-token-xyz789')));

        final AccountResult<AuthSession?> loaded = await store.read();
        expect(loaded.isSuccess, isTrue);
        expect(loaded.valueOrNull, sampleSession);
      },
    );

    test('AuthSession.toString never includes idToken or refreshToken', () {
      final String text = sampleSession.toString();
      expect(text, isNot(contains('secret-id-token-abc123')));
      expect(text, isNot(contains('secret-refresh-token-xyz789')));
      expect(text, contains('uid-42'));
    });

    test('clear wipes both SecureStorage keys and metadata', () async {
      final MemorySecureStorage secure = MemorySecureStorage();
      final MemoryPreferenceStore prefs = MemoryPreferenceStore();
      final AccountSessionStore store = AccountSessionStore(
        secureStorage: secure,
        preferences: prefs,
      );

      await store.save(sampleSession);
      final AccountResult<void> cleared = await store.clear();
      expect(cleared.isSuccess, isTrue);

      expect(
        await secure.containsKey(SecureStorageKeys.accountIdToken),
        isFalse,
      );
      expect(
        await secure.containsKey(SecureStorageKeys.accountRefreshToken),
        isFalse,
      );
      expect(
        await prefs.getString(AccountSessionStore.metadataPreferenceKey),
        isNull,
      );
      expect((await store.read()).valueOrNull, isNull);
    });

    test(
      'handles corrupted metadata or corrupted keystore entry cleanly',
      () async {
        final _FailingSecureStorage secure = _FailingSecureStorage();
        final MemoryPreferenceStore prefs = MemoryPreferenceStore();
        final AccountSessionStore store = AccountSessionStore(
          secureStorage: secure,
          preferences: prefs,
        );

        await secure.write(SecureStorageKeys.accountIdToken, 'tok1');
        await secure.write(SecureStorageKeys.accountRefreshToken, 'tok2');
        await prefs.setString(
          AccountSessionStore.metadataPreferenceKey,
          '{not valid json',
        );

        final AccountResult<AuthSession?> malformed = await store.read();
        expect(malformed.isSuccess, isTrue);
        expect(malformed.valueOrNull, isNull);
        expect(
          await prefs.getString(AccountSessionStore.metadataPreferenceKey),
          isNull,
        );

        // Corrupted keystore read returns null and cleans metadata.
        await prefs.setString(AccountSessionStore.metadataPreferenceKey, '{}');
        secure.readError = const SecureStorageException(
          SecureStorageError.corrupted,
          'AEAD tag mismatch',
        );
        final AccountResult<AuthSession?> corrupted = await store.read();
        expect(corrupted.isSuccess, isTrue);
        expect(corrupted.valueOrNull, isNull);
      },
    );

    test(
      'surfaces non-corrupted SecureStorage errors as storageError',
      () async {
        final _FailingSecureStorage secure = _FailingSecureStorage()
          ..writeError = const SecureStorageException(
            SecureStorageError.accessDenied,
            'Access denied',
          );
        final MemoryPreferenceStore prefs = MemoryPreferenceStore();
        final AccountSessionStore store = AccountSessionStore(
          secureStorage: secure,
          preferences: prefs,
        );

        final AccountResult<void> saveRes = await store.save(sampleSession);
        expect(saveRes.isFailure, isTrue);
        expect(saveRes.errorOrNull!.code, AccountErrorCode.storageError);
        expect(saveRes.errorOrNull!.debugCode, 'accessDenied');
      },
    );
  });
}
