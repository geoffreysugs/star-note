// Real Windows Credential Manager integration test (T4.1).
//
// Run on Windows:
//   flutter test integration_test/windows_secure_storage_test.dart -d windows
//
// Uses an isolated target prefix scoped to this process and deletes every
// credential in tearDown so no test entries remain in the user's Windows vault.

import 'dart:io' show Platform, pid;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:star_note/core/secure/secure.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final String runPrefix =
      'io.starnote.app.test.$pid.${DateTime.now().microsecondsSinceEpoch}:';
  final WindowsCredentialStorage storage = WindowsCredentialStorage(
    targetPrefix: runPrefix,
  );
  final List<String> createdKeys = <String>[];

  String track(String key) {
    if (!createdKeys.contains(key)) {
      createdKeys.add(key);
    }
    return key;
  }

  tearDown(() async {
    if (Platform.isWindows && createdKeys.isNotEmpty) {
      await storage.deleteAll(createdKeys);
      createdKeys.clear();
    }
  });

  testWidgets('round-trips secrets in real Windows Credential Manager', (
    WidgetTester tester,
  ) async {
    if (!Platform.isWindows) {
      return;
    }

    expect(storage.isSupported, isTrue);

    final String apiKey = track(SecureStorageKeys.claudeApiKey);
    final String tokenKey = track(SecureStorageKeys.accountIdToken);
    final String unicodeKey = track('unicode_secret');
    final String emptyKey = track('empty_secret');
    final String maxKey = track('max_secret');

    // Missing key returns null / false.
    expect(await storage.read(apiKey), isNull);
    expect(await storage.containsKey(apiKey), isFalse);

    // Write & read Claude-like API key.
    const String sampleApiKey = 'sk-ant-api03-test-0123456789abcdef';
    await storage.write(apiKey, sampleApiKey);
    expect(await storage.containsKey(apiKey), isTrue);
    expect(await storage.read(apiKey), sampleApiKey);

    // Overwrite existing credential.
    const String updatedApiKey = 'sk-ant-api03-updated-fedcba9876543210';
    await storage.write(apiKey, updatedApiKey);
    expect(await storage.read(apiKey), updatedApiKey);

    // JWT-like token.
    final String sampleJwt = 'eyJhbGciOiJSUzI1NiJ9.${'a' * 600}.sig';
    await storage.write(tokenKey, sampleJwt);
    expect(await storage.read(tokenKey), sampleJwt);

    // Multi-byte Unicode round-trip.
    const String sampleUnicode = '合歡山暗空公園-StarNote-αβγ';
    await storage.write(unicodeKey, sampleUnicode);
    expect(await storage.read(unicodeKey), sampleUnicode);

    // Empty string round-trip.
    await storage.write(emptyKey, '');
    expect(await storage.containsKey(emptyKey), isTrue);
    expect(await storage.read(emptyKey), '');

    // Exact 2560-byte UTF-8 boundary round-trip.
    final String maxPayload = 'M' * SecureStorageLimits.maxValueUtf8Bytes;
    await storage.write(maxKey, maxPayload);
    expect(await storage.read(maxKey), maxPayload);

    // Delete single key and confirm removal + idempotent repeat delete.
    await storage.delete(apiKey);
    expect(await storage.containsKey(apiKey), isFalse);
    expect(await storage.read(apiKey), isNull);
    await storage.delete(apiKey);

    // Delete remaining keys via deleteAll.
    await storage.deleteAll(<String>[tokenKey, unicodeKey, emptyKey, maxKey]);
    for (final String k in <String>[tokenKey, unicodeKey, emptyKey, maxKey]) {
      expect(await storage.containsKey(k), isFalse);
      expect(await storage.read(k), isNull);
    }
    createdKeys.clear();
  });
}
