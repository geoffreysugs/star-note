import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/update/app_version.dart';

void main() {
  group('Windows release packaging', () {
    late String iss;

    setUpAll(() {
      final File issFile = File('packaging/windows/star_note.iss');
      expect(issFile.existsSync(), isTrue);
      iss = issFile.readAsStringSync();
    });

    test('Inno Setup version constants stay in sync with pubspec.yaml', () {
      final RegExpMatch? appVersionMatch = RegExp(
        r'#define\s+AppVersion\s+"([^"]+)"',
      ).firstMatch(iss);
      expect(appVersionMatch, isNotNull);
      expect(appVersionMatch!.group(1), AppVersion.current.displayString);

      final RegExpMatch? buildVersionMatch = RegExp(
        r'#define\s+AppVersionBuild\s+"([^"]+)"',
      ).firstMatch(iss);
      expect(buildVersionMatch, isNotNull);
      final AppVersion v = AppVersion.current;
      final String expectedWindowsVersion =
          '${v.major}.${v.minor}.${v.patch}.${v.buildNumber ?? 0}';
      expect(buildVersionMatch!.group(1), expectedWindowsVersion);
    });

    test('executable name matches windows/CMakeLists.txt BINARY_NAME', () {
      final String cmake = File('windows/CMakeLists.txt').readAsStringSync();
      final RegExpMatch? binaryMatch = RegExp(r'set\(BINARY_NAME\s+"([^"]+)"\)')
          .firstMatch(cmake);
      expect(binaryMatch, isNotNull);
      final String expectedExe = '${binaryMatch!.group(1)}.exe';

      final RegExpMatch? issExeMatch = RegExp(
        r'#define\s+MyAppExeName\s+"([^"]+)"',
      ).firstMatch(iss);
      expect(issExeMatch, isNotNull);
      expect(issExeMatch!.group(1), expectedExe);
    });

    test(
      'SetupIconFile points to an existing icon and OutputDir stays in build',
      () {
        final RegExpMatch? iconMatch = RegExp(
          r'^SetupIconFile=(.+)$',
          multiLine: true,
        ).firstMatch(iss);
        expect(iconMatch, isNotNull);
        final String normalized = iconMatch!
            .group(1)!
            .trim()
            .replaceAll(r'\', '/');
        final File resolvedIcon = File('packaging/windows/$normalized');
        expect(resolvedIcon.existsSync(), isTrue);

        expect(iss, contains('#define MyAppPublisher "Star Note"'));
        expect(
          iss,
          contains(
            r'#define ReleaseDir "..\..\build\windows\x64\runner\Release"',
          ),
        );
        expect(
          iss,
          contains(r'#define OutputDir "..\..\build\windows\installer"'),
        );
      },
    );

    test(
      'explicitly packages required runtime DLLs, AOT snapshot, and assets',
      () {
        for (final String requiredEntry in const <String>[
          r'Source: "{#ReleaseDir}\{#MyAppExeName}"',
          r'Source: "{#ReleaseDir}\flutter_windows.dll"',
          r'Source: "{#ReleaseDir}\sn_astro.dll"',
          r'Source: "{#ReleaseDir}\sqlite3.dll"',
          r'Source: "{#ReleaseDir}\*.dll"',
          r'Source: "{#ReleaseDir}\data\app.so"',
          r'Source: "{#ReleaseDir}\data\icudtl.dat"',
          r'Source: "{#ReleaseDir}\data\flutter_assets\*"',
        ]) {
          expect(iss, contains(requiredEntry));
        }
      },
    );

    test('does not hardcode code-signing certificates or secrets', () {
      final String lower = iss.toLowerCase();
      expect(lower, isNot(contains('signtool=')));
      expect(lower, isNot(contains('.pfx')));
      expect(lower, isNot(contains('.p12')));
      expect(lower, isNot(contains('password=')));

      final String gitignore = File('.gitignore').readAsStringSync();
      expect(gitignore, contains('/build/'));
      expect(gitignore, contains('*.pfx'));
      expect(gitignore, contains('*.p12'));
      expect(gitignore, contains('*.key'));
    });

    test(
      'RELEASE_WINDOWS.md documents build, version sync, and SmartScreen',
      () {
        final File docFile = File('docs/RELEASE_WINDOWS.md');
        expect(docFile.existsSync(), isTrue);
        final String doc = docFile.readAsStringSync();

        expect(doc, contains('flutter build windows --release'));
        expect(doc, contains('sn_astro.dll'));
        expect(doc, contains('sqlite3.dll'));
        expect(doc, contains('SmartScreen'));
        expect(doc, contains('pubspec.yaml'));
        expect(doc, contains('app_version.dart'));
        expect(doc, contains('star_note.iss'));
        expect(doc, contains('iscc'));
        expect(doc, contains('verify_windows_release.py'));
      },
    );
  });
}
