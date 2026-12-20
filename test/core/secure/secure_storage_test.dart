import 'dart:convert';
import 'dart:ffi';
import 'dart:io' show File, Platform;

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/secure/secure.dart';

/// In-memory fake for [WinCredBindings] that exercises the real FFI struct
/// marshaling, pointer cleanup, buffer zeroing, and Win32 error-code mapping
/// on every platform (including Linux CI).
class _FakeWinCredBindings implements WinCredBindings {
  final Map<String, Uint8List> store = <String, Uint8List>{};
  final Set<int> liveAllocations = <int>{};
  int lastError = 0;
  int? forcedWriteError;
  int? forcedReadError;
  int? forcedDeleteError;
  int lastWriteType = -1;
  int lastWritePersist = -1;
  String? lastWriteUserName;
  String? lastWriteTargetName;
  bool lastFreedBlobWasZeroed = false;

  @override
  int credWriteW(Pointer<WinCredentialW> credential, int flags) {
    if (forcedWriteError != null) {
      lastError = forcedWriteError!;
      return 0;
    }
    final WinCredentialW ref = credential.ref;
    final String target = ref.targetName.toDartString();
    lastWriteTargetName = target;
    lastWriteType = ref.type;
    lastWritePersist = ref.persist;
    lastWriteUserName = ref.userName == nullptr
        ? null
        : ref.userName.toDartString();
    final int size = ref.credentialBlobSize;
    if (size == 0) {
      store[target] = Uint8List(0);
    } else {
      store[target] = Uint8List.fromList(ref.credentialBlob.asTypedList(size));
    }
    lastError = 0;
    return 1;
  }

  @override
  int credReadW(
    Pointer<Utf16> targetName,
    int type,
    int flags,
    Pointer<Pointer<WinCredentialW>> outCredential,
  ) {
    if (forcedReadError != null) {
      lastError = forcedReadError!;
      return 0;
    }
    final String target = targetName.toDartString();
    final Uint8List? bytes = store[target];
    if (bytes == null) {
      lastError = WindowsCredentialStorage.errorNotFound;
      return 0;
    }
    final Pointer<WinCredentialW> cred = calloc<WinCredentialW>();
    Pointer<Uint8> blob = nullptr;
    if (bytes.isNotEmpty) {
      blob = calloc<Uint8>(bytes.length);
      blob.asTypedList(bytes.length).setAll(0, bytes);
    }
    cred.ref
      ..type = type
      ..credentialBlobSize = bytes.length
      ..credentialBlob = blob;
    liveAllocations.add(cred.address);
    outCredential.value = cred;
    lastError = 0;
    return 1;
  }

  @override
  int credDeleteW(Pointer<Utf16> targetName, int type, int flags) {
    if (forcedDeleteError != null) {
      lastError = forcedDeleteError!;
      return 0;
    }
    final String target = targetName.toDartString();
    if (!store.containsKey(target)) {
      lastError = WindowsCredentialStorage.errorNotFound;
      return 0;
    }
    store.remove(target);
    lastError = 0;
    return 1;
  }

  @override
  void credFree(Pointer<Void> buffer) {
    final Pointer<WinCredentialW> cred = buffer.cast<WinCredentialW>();
    final bool tracked = liveAllocations.remove(cred.address);
    expect(tracked, isTrue, reason: 'credFree called on untracked pointer');
    final int size = cred.ref.credentialBlobSize;
    final Pointer<Uint8> blob = cred.ref.credentialBlob;
    if (blob != nullptr) {
      if (size > 0 && size <= SecureStorageLimits.maxValueUtf8Bytes) {
        final Uint8List view = blob.asTypedList(size);
        lastFreedBlobWasZeroed = view.every((int b) => b == 0);
      }
      calloc.free(blob);
    }
    calloc.free(cred);
  }

  @override
  int getLastError() => lastError;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('validateSecureStorageKey & limits', () {
    test('accepts well-known and valid ASCII keys', () {
      expect(
        () => validateSecureStorageKey(SecureStorageKeys.claudeApiKey),
        returnsNormally,
      );
      expect(
        () => validateSecureStorageKey(SecureStorageKeys.accountIdToken),
        returnsNormally,
      );
      expect(
        () => validateSecureStorageKey(SecureStorageKeys.accountRefreshToken),
        returnsNormally,
      );
      expect(
        () => validateSecureStorageKey('a' * SecureStorageLimits.maxKeyLength),
        returnsNormally,
      );
      expect(
        () => validateSecureStorageKey('token.v1-abc_09'),
        returnsNormally,
      );
    });

    test(
      'rejects empty, overlong, wildcard, whitespace, or non-ASCII keys',
      () {
        const List<String> badKeys = <String>[
          '',
          ' ',
          'has space',
          'star*wildcard',
          'path/sep',
          r'path\sep',
          'colon:prefix',
          'null\u0000byte',
          '中文鍵名',
        ];
        for (final String bad in badKeys) {
          expect(
            () => validateSecureStorageKey(bad),
            throwsA(
              isA<SecureStorageException>().having(
                (SecureStorageException e) => e.error,
                'error',
                SecureStorageError.invalidKey,
              ),
            ),
            reason: 'Expected invalidKey for "$bad"',
          );
        }
        expect(
          () => validateSecureStorageKey(
            'a' * (SecureStorageLimits.maxKeyLength + 1),
          ),
          throwsA(
            isA<SecureStorageException>().having(
              (SecureStorageException e) => e.error,
              'error',
              SecureStorageError.invalidKey,
            ),
          ),
        );
      },
    );
  });

  group('MemorySecureStorage', () {
    test(
      'round-trips secrets, overwrite, containsKey, delete, deleteAll',
      () async {
        final MemorySecureStorage storage = MemorySecureStorage();
        expect(storage.isSupported, isTrue);
        expect(await storage.read(SecureStorageKeys.claudeApiKey), isNull);
        expect(
          await storage.containsKey(SecureStorageKeys.claudeApiKey),
          isFalse,
        );

        await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-test-123');
        expect(
          await storage.containsKey(SecureStorageKeys.claudeApiKey),
          isTrue,
        );
        expect(
          await storage.read(SecureStorageKeys.claudeApiKey),
          'sk-ant-test-123',
        );

        // Overwrite
        await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-test-456');
        expect(
          await storage.read(SecureStorageKeys.claudeApiKey),
          'sk-ant-test-456',
        );

        // Empty string & Unicode
        await storage.write('empty_val', '');
        expect(await storage.read('empty_val'), '');
        expect(await storage.containsKey('empty_val'), isTrue);

        await storage.write('unicode_val', '星圖密鑰-αβγ-🔭');
        expect(await storage.read('unicode_val'), '星圖密鑰-αβγ-🔭');

        // Delete & idempotent delete
        await storage.delete('empty_val');
        expect(await storage.read('empty_val'), isNull);
        await storage.delete('empty_val');

        await storage.deleteAll(<String>[
          SecureStorageKeys.claudeApiKey,
          'unicode_val',
          'never_existed',
        ]);
        expect(storage.length, 0);
      },
    );

    test('enforces exact 2560-byte UTF-8 limit without leaking secret', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      final String exactMax = 'x' * SecureStorageLimits.maxValueUtf8Bytes;
      await storage.write('max_key', exactMax);
      expect(await storage.read('max_key'), exactMax);

      final String secretSentinel =
          'SUPER_SECRET_SENTINEL_${'z' * SecureStorageLimits.maxValueUtf8Bytes}';
      await expectLater(
        () => storage.write('too_big', secretSentinel),
        throwsA(
          isA<SecureStorageException>()
              .having(
                (SecureStorageException e) => e.error,
                'error',
                SecureStorageError.valueTooLarge,
              )
              .having(
                (SecureStorageException e) => e.toString(),
                'toString must not leak secret',
                isNot(contains('SUPER_SECRET_SENTINEL')),
              ),
        ),
      );
    });

    test('validates initial map entries', () {
      final MemorySecureStorage storage = MemorySecureStorage(
        initial: <String, String>{SecureStorageKeys.claudeApiKey: 'sk-init'},
      );
      expect(storage.keys, <String>{SecureStorageKeys.claudeApiKey});

      expect(
        () => MemorySecureStorage(initial: <String, String>{'bad key': 'v'}),
        throwsA(isA<SecureStorageException>()),
      );
    });
  });

  group('UnsupportedSecureStorage', () {
    test('refuses all mutating/read calls and reports unsupported', () async {
      const UnsupportedSecureStorage storage = UnsupportedSecureStorage();
      expect(storage.isSupported, isFalse);
      expect(await storage.containsKey('k'), isFalse);

      await expectLater(
        () => storage.write('k', 'secret'),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.unsupported,
          ),
        ),
      );
      await expectLater(
        () => storage.read('k'),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.unsupported,
          ),
        ),
      );
      await expectLater(
        () => storage.delete('k'),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.unsupported,
          ),
        ),
      );
      await expectLater(
        () => storage.deleteAll(<String>['k']),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.unsupported,
          ),
        ),
      );
    });
  });

  group('WindowsCredentialStorage (fake FFI bindings)', () {
    test(
      'writes generic local-machine credential and zeroes native blob on read',
      () async {
        final _FakeWinCredBindings fake = _FakeWinCredBindings();
        final WindowsCredentialStorage storage = WindowsCredentialStorage(
          bindings: fake,
          supportedOverride: true,
        );

        await storage.write(
          SecureStorageKeys.claudeApiKey,
          'sk-ant-secret-999',
        );
        expect(fake.lastWriteTargetName, 'io.starnote.app:claude_api_key');
        expect(fake.lastWriteType, WindowsCredentialStorage.credTypeGeneric);
        expect(
          fake.lastWritePersist,
          WindowsCredentialStorage.credPersistLocalMachine,
        );
        expect(
          fake.lastWriteUserName,
          WindowsCredentialStorage.defaultUserName,
        );

        expect(
          await storage.containsKey(SecureStorageKeys.claudeApiKey),
          isTrue,
        );
        expect(fake.liveAllocations, isEmpty);
        expect(fake.lastFreedBlobWasZeroed, isTrue);

        fake.lastFreedBlobWasZeroed = false;
        expect(
          await storage.read(SecureStorageKeys.claudeApiKey),
          'sk-ant-secret-999',
        );
        expect(fake.liveAllocations, isEmpty);
        expect(fake.lastFreedBlobWasZeroed, isTrue);

        await storage.delete(SecureStorageKeys.claudeApiKey);
        expect(await storage.read(SecureStorageKeys.claudeApiKey), isNull);
        expect(
          await storage.containsKey(SecureStorageKeys.claudeApiKey),
          isFalse,
        );
        // Idempotent delete
        await storage.delete(SecureStorageKeys.claudeApiKey);
      },
    );

    test('handles empty string and multi-byte Unicode round-trip', () async {
      final _FakeWinCredBindings fake = _FakeWinCredBindings();
      final WindowsCredentialStorage storage = WindowsCredentialStorage(
        bindings: fake,
        supportedOverride: true,
      );

      await storage.write('empty', '');
      expect(await storage.read('empty'), '');
      expect(fake.liveAllocations, isEmpty);

      await storage.write('zh', '合歡山暗空公園-2026');
      expect(await storage.read('zh'), '合歡山暗空公園-2026');
      expect(fake.liveAllocations, isEmpty);
    });

    test(
      'maps Win32 error codes and frees memory on corrupted UTF-8',
      () async {
        final _FakeWinCredBindings fake = _FakeWinCredBindings();
        final WindowsCredentialStorage storage = WindowsCredentialStorage(
          bindings: fake,
          supportedOverride: true,
        );

        fake.forcedWriteError = WindowsCredentialStorage.errorAccessDenied;
        await expectLater(
          () => storage.write('k', 'secret-never-shown'),
          throwsA(
            isA<SecureStorageException>()
                .having(
                  (SecureStorageException e) => e.error,
                  'error',
                  SecureStorageError.accessDenied,
                )
                .having(
                  (SecureStorageException e) => e.osErrorCode,
                  'osErrorCode',
                  WindowsCredentialStorage.errorAccessDenied,
                )
                .having(
                  (SecureStorageException e) => e.toString(),
                  'no secret in message',
                  isNot(contains('secret-never-shown')),
                ),
          ),
        );
        fake.forcedWriteError = null;

        fake.forcedReadError = WindowsCredentialStorage.errorNoSuchLogonSession;
        await expectLater(
          () => storage.read('k'),
          throwsA(
            isA<SecureStorageException>().having(
              (SecureStorageException e) => e.error,
              'error',
              SecureStorageError.accessDenied,
            ),
          ),
        );
        fake.forcedReadError = null;

        fake.forcedDeleteError = 9999;
        await expectLater(
          () => storage.delete('k'),
          throwsA(
            isA<SecureStorageException>()
                .having(
                  (SecureStorageException e) => e.error,
                  'error',
                  SecureStorageError.platformError,
                )
                .having(
                  (SecureStorageException e) => e.osErrorCode,
                  'osErrorCode',
                  9999,
                ),
          ),
        );
        fake.forcedDeleteError = null;

        // Inject invalid UTF-8 bytes directly into fake store.
        fake.store[storage.targetNameFor('corrupt')] = Uint8List.fromList(<int>[
          0xFF,
          0xFE,
          0xFD,
        ]);
        await expectLater(
          () => storage.read('corrupt'),
          throwsA(
            isA<SecureStorageException>().having(
              (SecureStorageException e) => e.error,
              'error',
              SecureStorageError.corrupted,
            ),
          ),
        );
        // Native buffer must still have been freed and zeroed even on failure.
        expect(fake.liveAllocations, isEmpty);
        expect(fake.lastFreedBlobWasZeroed, isTrue);

        // Oversized blob in vault is rejected as corrupted and still freed.
        fake.store[storage.targetNameFor('oversized')] = Uint8List(
          SecureStorageLimits.maxValueUtf8Bytes + 1,
        );
        await expectLater(
          () => storage.read('oversized'),
          throwsA(
            isA<SecureStorageException>().having(
              (SecureStorageException e) => e.error,
              'error',
              SecureStorageError.corrupted,
            ),
          ),
        );
        expect(fake.liveAllocations, isEmpty);
      },
    );

    test('throws unsupported when supportedOverride is false', () async {
      final WindowsCredentialStorage storage = WindowsCredentialStorage(
        supportedOverride: false,
      );
      expect(storage.isSupported, isFalse);
      await expectLater(
        () => storage.read('k'),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.unsupported,
          ),
        ),
      );
    });

    test('WinCredentialW struct size matches 64-bit Win32 CREDENTIALW', () {
      // On 64-bit architectures (x64/arm64), sizeof(CREDENTIALW) is 80 bytes.
      if (sizeOf<IntPtr>() == 8) {
        expect(sizeOf<WinCredentialW>(), 80);
      }
      expect(sizeOf<WinFileTime>(), 8);
    });
  });

  group('AndroidKeystoreStorage (mock MethodChannel)', () {
    const MethodChannel channel = MethodChannel('io.starnote/secure_storage');
    final Map<String, String> backing = <String, String>{};
    final Set<String> corruptedKeys = <String>{};
    String? forcedErrorCode;
    int channelCallCount = 0;

    setUp(() {
      backing.clear();
      corruptedKeys.clear();
      forcedErrorCode = null;
      channelCallCount = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            channelCallCount++;
            if (forcedErrorCode != null) {
              throw PlatformException(code: forcedErrorCode!, message: 'err');
            }
            final Map<Object?, Object?> args =
                (call.arguments as Map<Object?, Object?>?) ??
                const <Object?, Object?>{};
            final String key = args['key']! as String;
            switch (call.method) {
              case 'write':
                backing[key] = args['value']! as String;
                corruptedKeys.remove(key);
                return null;
              case 'read':
                if (corruptedKeys.remove(key)) {
                  // Mirrors MainActivity.handleSecureRead self-healing: remove
                  // unreadable ciphertext before returning `corrupted`.
                  backing.remove(key);
                  throw PlatformException(
                    code: 'corrupted',
                    message: 'Keystore key missing',
                  );
                }
                return backing[key];
              case 'containsKey':
                return backing.containsKey(key);
              case 'delete':
                backing.remove(key);
                corruptedKeys.remove(key);
                return null;
              default:
                throw MissingPluginException();
            }
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('round-trips write, read, containsKey, delete, deleteAll', () async {
      const AndroidKeystoreStorage storage = AndroidKeystoreStorage(
        supportedOverride: true,
      );
      expect(storage.isSupported, isTrue);
      expect(await storage.read(SecureStorageKeys.accountIdToken), isNull);
      expect(
        await storage.containsKey(SecureStorageKeys.accountIdToken),
        isFalse,
      );

      await storage.write(SecureStorageKeys.accountIdToken, 'jwt.payload.sig');
      expect(
        await storage.containsKey(SecureStorageKeys.accountIdToken),
        isTrue,
      );
      expect(
        await storage.read(SecureStorageKeys.accountIdToken),
        'jwt.payload.sig',
      );

      await storage.deleteAll(<String>[
        SecureStorageKeys.accountIdToken,
        SecureStorageKeys.accountRefreshToken,
      ]);
      expect(await storage.read(SecureStorageKeys.accountIdToken), isNull);
    });

    test('validates key and size before invoking platform channel', () async {
      const AndroidKeystoreStorage storage = AndroidKeystoreStorage(
        supportedOverride: true,
      );

      await expectLater(
        () => storage.write('bad key', 'val'),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.invalidKey,
          ),
        ),
      );
      await expectLater(
        () => storage.write(
          'ok_key',
          utf8.decode(
            List<int>.filled(SecureStorageLimits.maxValueUtf8Bytes + 1, 65),
          ),
        ),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.valueTooLarge,
          ),
        ),
      );
      expect(channelCallCount, 0);
    });

    test('maps PlatformException codes and MissingPluginException', () async {
      const AndroidKeystoreStorage storage = AndroidKeystoreStorage(
        supportedOverride: true,
      );

      for (final (String code, SecureStorageError expected)
          in <(String, SecureStorageError)>[
            ('unsupported', SecureStorageError.unsupported),
            ('corrupted', SecureStorageError.corrupted),
            ('access_denied', SecureStorageError.accessDenied),
            ('invalid_key', SecureStorageError.invalidKey),
            ('value_too_large', SecureStorageError.valueTooLarge),
            ('unknown_code', SecureStorageError.platformError),
          ]) {
        forcedErrorCode = code;
        await expectLater(
          () => storage.read('k'),
          throwsA(
            isA<SecureStorageException>().having(
              (SecureStorageException e) => e.error,
              'error',
              expected,
            ),
          ),
        );
      }
      forcedErrorCode = null;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await expectLater(
        () => storage.read('k'),
        throwsA(
          isA<SecureStorageException>().having(
            (SecureStorageException e) => e.error,
            'error',
            SecureStorageError.unsupported,
          ),
        ),
      );
    });

    test(
      'containsKey returns false after corrupted read self-heals entry',
      () async {
        const AndroidKeystoreStorage storage = AndroidKeystoreStorage(
          supportedOverride: true,
        );
        await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-test');
        expect(
          await storage.containsKey(SecureStorageKeys.claudeApiKey),
          isTrue,
        );

        // Simulate Keystore key cleared / AEAD failure on next read.
        corruptedKeys.add(SecureStorageKeys.claudeApiKey);
        await expectLater(
          () => storage.read(SecureStorageKeys.claudeApiKey),
          throwsA(
            isA<SecureStorageException>().having(
              (SecureStorageException e) => e.error,
              'error',
              SecureStorageError.corrupted,
            ),
          ),
        );

        expect(
          await storage.containsKey(SecureStorageKeys.claudeApiKey),
          isFalse,
        );
        expect(await storage.read(SecureStorageKeys.claudeApiKey), isNull);
      },
    );

    test(
      'Android manifest and backup rules exclude Keystore-encrypted prefs',
      () {
        final File manifest = File('android/app/src/main/AndroidManifest.xml');
        final File extractionRules = File(
          'android/app/src/main/res/xml/data_extraction_rules.xml',
        );
        final File backupRules = File(
          'android/app/src/main/res/xml/backup_rules.xml',
        );

        expect(manifest.existsSync(), isTrue);
        expect(extractionRules.existsSync(), isTrue);
        expect(backupRules.existsSync(), isTrue);

        final String manifestText = manifest.readAsStringSync();
        expect(
          manifestText,
          contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
        );
        expect(
          manifestText,
          contains('android:fullBackupContent="@xml/backup_rules"'),
        );
        expect(manifestText, isNot(contains('android:allowBackup="false"')));

        final String extractionText = extractionRules.readAsStringSync();
        expect(
          RegExp(
            r'<exclude\s+domain="sharedpref"\s+path="starnote_secure_v1\.xml"\s*/>',
          ).allMatches(extractionText).length,
          2,
        );

        final String backupText = backupRules.readAsStringSync();
        expect(
          backupText,
          contains(
            '<exclude domain="sharedpref" path="starnote_secure_v1.xml"/>',
          ),
        );
      },
    );
  });

  group('createPlatformSecureStorage', () {
    test('returns expected concrete type for host OS', () {
      final SecureStorage storage = createPlatformSecureStorage();
      if (Platform.isWindows) {
        expect(storage, isA<WindowsCredentialStorage>());
        expect(storage.isSupported, isTrue);
      } else if (Platform.isAndroid) {
        expect(storage, isA<AndroidKeystoreStorage>());
        expect(storage.isSupported, isTrue);
      } else {
        expect(storage, isA<UnsupportedSecureStorage>());
        expect(storage.isSupported, isFalse);
      }
    });
  });
}
