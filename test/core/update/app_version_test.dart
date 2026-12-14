import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/update/app_version.dart';

void main() {
  group('AppVersion', () {
    test('currentRaw matches version in pubspec.yaml', () {
      final String pubspec = File('pubspec.yaml').readAsStringSync();
      final RegExpMatch? match = RegExp(
        r'^version:\s*([^\s#]+)',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull);
      expect(AppVersion.currentRaw, equals(match!.group(1)));
      expect(AppVersion.current.fullString, equals(match.group(1)));
    });

    test('parses standard, v-prefixed, pre-release, and build versions', () {
      final AppVersion plain = AppVersion.parse('1.2.3');
      expect(plain.major, 1);
      expect(plain.minor, 2);
      expect(plain.patch, 3);
      expect(plain.preRelease, isNull);
      expect(plain.buildNumber, isNull);
      expect(plain.displayString, '1.2.3');
      expect(plain.fullString, '1.2.3');

      final AppVersion tagged = AppVersion.parse('v2.0.1-beta.2+15');
      expect(tagged.major, 2);
      expect(tagged.minor, 0);
      expect(tagged.patch, 1);
      expect(tagged.preRelease, 'beta.2');
      expect(tagged.buildNumber, 15);
      expect(tagged.isPreRelease, isTrue);
      expect(tagged.displayString, '2.0.1-beta.2');
      expect(tagged.fullString, '2.0.1-beta.2+15');
    });

    test('rejects invalid version strings', () {
      for (final String bad in <String>[
        '',
        '   ',
        '1.0',
        '1.0.0.0',
        'v1.x.0',
        '-1.0.0',
        '1.0.0-',
        'latest',
      ]) {
        expect(AppVersion.tryParse(bad), isNull, reason: 'should reject $bad');
        expect(() => AppVersion.parse(bad), throwsFormatException);
      }
    });

    test('orders core versions, pre-releases, and build numbers properly', () {
      final AppVersion v100rc1 = AppVersion.parse('1.0.0-rc.1');
      final AppVersion v100rc2 = AppVersion.parse('1.0.0-rc.2');
      final AppVersion v100rc10 = AppVersion.parse('1.0.0-rc.10');
      final AppVersion v100 = AppVersion.parse('1.0.0');
      final AppVersion v100b1 = AppVersion.parse('1.0.0+1');
      final AppVersion v100b2 = AppVersion.parse('1.0.0+2');
      final AppVersion v101 = AppVersion.parse('1.0.1');
      final AppVersion v110 = AppVersion.parse('1.1.0');
      final AppVersion v200 = AppVersion.parse('2.0.0');

      expect(v100rc2.isNewerThan(v100rc1), isTrue);
      expect(v100rc10.isNewerThan(v100rc2), isTrue);
      expect(v100.isNewerThan(v100rc10), isTrue);
      expect(v100rc10.isNewerThan(v100), isFalse);

      // Remote 1.0.0 without build does not falsely trigger update over 1.0.0+1.
      expect(v100.isNewerThan(v100b1), isFalse);
      expect(v100b1.isNewerThan(v100), isFalse);
      // Both carrying build numbers compares build numbers.
      expect(v100b2.isNewerThan(v100b1), isTrue);
      expect(v100b1.isNewerThan(v100b2), isFalse);

      expect(v101.isNewerThan(v100b2), isTrue);
      expect(v110.isNewerThan(v101), isTrue);
      expect(v200.isNewerThan(v110), isTrue);
      expect(v100b1.isNewerThan(v110), isFalse);
    });
  });
}
