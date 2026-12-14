import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/update/app_version.dart';
import 'package:star_note/core/update/update_manifest.dart';

void main() {
  group('UpdateManifest', () {
    test('parses Star Note manifest with bilingual notes and round-trips', () {
      const String payload = '''
      {
        "version": "1.1.0",
        "build": 4,
        "publishedAt": "2026-12-20T08:30:00Z",
        "downloadUrl": "https://starnote.example/releases/v1.1.0",
        "notes": {
          "zh-TW": "新增天氣預報與匯出功能。",
          "en": "Added weather forecast and export."
        },
        "sha256": "abc123"
      }
      ''';

      final UpdateManifest manifest = UpdateManifest.parse(payload);
      expect(manifest.version, AppVersion.parse('1.1.0+4'));
      expect(
        manifest.downloadUrl.toString(),
        'https://starnote.example/releases/v1.1.0',
      );
      expect(manifest.notesForLocale(const Locale('zh', 'TW')), '新增天氣預報與匯出功能。');
      expect(
        manifest.notesForLocale(const Locale('en')),
        'Added weather forecast and export.',
      );
      expect(manifest.publishedAt, DateTime.utc(2026, 12, 20, 8, 30));
      expect(manifest.sha256, 'abc123');

      final UpdateManifest reparsed = UpdateManifest.parse(
        jsonEncode(manifest.toJson()),
      );
      expect(reparsed, manifest);
    });

    test('parses Star Note manifest with plain string notes', () {
      const String payload = '''
      {
        "version": "v1.0.2",
        "downloadUrl": "https://starnote.example/download",
        "notes": "Bug fixes for twilight timeline."
      }
      ''';

      final UpdateManifest manifest = UpdateManifest.parse(payload);
      expect(manifest.version.displayString, '1.0.2');
      expect(
        manifest.notesForLocale(const Locale('zh', 'TW')),
        'Bug fixes for twilight timeline.',
      );
      expect(
        manifest.notesForLocale(const Locale('en')),
        'Bug fixes for twilight timeline.',
      );
    });

    test('parses GitHub Releases latest API payload', () {
      const String payload = '''
      {
        "tag_name": "v1.2.0",
        "html_url": "https://github.com/example/star-note/releases/tag/v1.2.0",
        "body": "Includes offline weather cache and PDF export.",
        "published_at": "2027-01-10T12:00:00Z",
        "draft": false,
        "prerelease": false
      }
      ''';

      final UpdateManifest manifest = UpdateManifest.parse(payload);
      expect(manifest.version, AppVersion.parse('1.2.0'));
      expect(
        manifest.downloadUrl.toString(),
        'https://github.com/example/star-note/releases/tag/v1.2.0',
      );
      expect(
        manifest.notesForLocale(const Locale('en')),
        'Includes offline weather cache and PDF export.',
      );
      expect(manifest.publishedAt, DateTime.utc(2027, 1, 10, 12));
    });

    test('rejects GitHub draft releases', () {
      const String payload = '''
      {
        "tag_name": "v1.2.0",
        "html_url": "https://github.com/example/star-note/releases/tag/v1.2.0",
        "draft": true
      }
      ''';
      expect(() => UpdateManifest.parse(payload), throwsFormatException);
    });

    test('rejects non-HTTPS, credentialed, or malformed download URLs', () {
      for (final String badUrl in <String>[
        'http://starnote.example/v1.1.0',
        'file:///C:/Windows/System32/calc.exe',
        'javascript:alert(1)',
        'https://user:pass@starnote.example/v1.1.0',
        'https://',
        'not a url',
      ]) {
        final String payload = jsonEncode(<String, Object>{
          'version': '1.1.0',
          'downloadUrl': badUrl,
        });
        expect(
          () => UpdateManifest.parse(payload),
          throwsFormatException,
          reason: 'must reject $badUrl',
        );
      }
    });

    test('truncates overly long release notes', () {
      final String huge = 'a' * (UpdateManifest.maxNotesLength + 500);
      final String payload = jsonEncode(<String, Object>{
        'version': '1.1.0',
        'downloadUrl': 'https://starnote.example/v1.1.0',
        'notes': huge,
      });
      final UpdateManifest manifest = UpdateManifest.parse(payload);
      final String? notes = manifest.notesForLocale(const Locale('en'));
      expect(notes, isNotNull);
      expect(notes!.length, UpdateManifest.maxNotesLength);
      expect(notes.endsWith('…'), isTrue);
    });
  });
}
