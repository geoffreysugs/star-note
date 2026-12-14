import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/update/app_version.dart';
import 'package:star_note/core/update/update_manifest.dart';
import 'package:star_note/core/update/update_settings.dart';
import 'package:star_note/core/update/update_store.dart';

void main() {
  group('UpdateUrlValidator', () {
    test('accepts valid HTTPS URLs', () {
      expect(
        UpdateUrlValidator.tryParseHttps(
          'https://starnote.example/releases/latest.json',
        ),
        isNotNull,
      );
      expect(
        UpdateUrlValidator.tryParseHttps(
          '  https://api.github.com/repos/org/star-note/releases/latest  ',
        ),
        isNotNull,
      );
    });

    test('rejects HTTP, file, credentialed, blank, or spaced URLs', () {
      for (final String? bad in <String?>[
        null,
        '',
        '   ',
        'http://starnote.example/latest.json',
        'ftp://starnote.example/latest.json',
        'file:///tmp/latest.json',
        'https://user:pass@starnote.example/latest.json',
        'https://starnote.example/latest .json',
        'https://',
      ]) {
        expect(
          UpdateUrlValidator.tryParseHttps(bad),
          isNull,
          reason: 'must reject $bad',
        );
      }
    });
  });

  group('FileUpdateStore', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('star_note_update_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'returns default unconfigured settings when file does not exist',
      () async {
        final FileUpdateStore store = FileUpdateStore(tempDir);
        final UpdateSettings loaded = await store.load();
        expect(loaded, const UpdateSettings());
        expect(loaded.isConfigured, isFalse);
        expect(loaded.autoCheckEnabled, isTrue);
      },
    );

    test('saves and loads full UpdateSettings atomically', () async {
      final FileUpdateStore store = FileUpdateStore(tempDir);
      final UpdateSettings original = UpdateSettings(
        checkUrl: 'https://starnote.example/latest.json',
        autoCheckEnabled: false,
        lastCheckedAt: DateTime.utc(2026, 12, 14, 10, 30),
        dismissedVersion: '1.1.0',
        cachedLatest: UpdateManifest(
          version: AppVersion.parse('1.1.0+2'),
          downloadUrl: Uri.parse('https://starnote.example/v1.1.0'),
          notesByLocale: const <String, String>{
            'en': 'Release notes',
            'zh_TW': '更新說明',
          },
        ),
      );

      await store.save(original);
      expect(store.file.existsSync(), isTrue);

      final UpdateSettings loaded = await store.load();
      expect(loaded, original);
    });

    test('handles corrupt JSON and moves unreadable file aside', () async {
      final FileUpdateStore store = FileUpdateStore(tempDir);
      await store.file.writeAsString('{not valid json');

      await expectLater(store.load(), throwsFormatException);

      final String? moved = await store.setAsideUnreadable();
      expect(moved, isNotNull);
      expect(File(moved!).existsSync(), isTrue);
      expect(store.file.existsSync(), isFalse);
    });
  });
}
