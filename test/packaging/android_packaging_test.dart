import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android release signing and packaging', () {
    late String buildGradle;

    setUpAll(() {
      final File gradleFile = File('android/app/build.gradle.kts');
      expect(gradleFile.existsSync(), isTrue);
      buildGradle = gradleFile.readAsStringSync();
    });

    test('reads android/key.properties and validates required fields', () {
      expect(buildGradle, contains('rootProject.file("key.properties")'));
      for (final String key in const <String>[
        '"storeFile"',
        '"storePassword"',
        '"keyAlias"',
        '"keyPassword"',
      ]) {
        expect(buildGradle, contains(key));
      }
      expect(buildGradle, contains('create("release")'));
      expect(buildGradle, contains('signingConfigs.getByName("release")'));
      expect(buildGradle, contains('throw GradleException('));
    });

    test('falls back to debug signing with a clear warning when absent', () {
      expect(buildGradle, contains('signingConfigs.getByName("debug")'));
      expect(buildGradle, contains('logger.warn('));
      expect(buildGradle, contains('android/key.properties not found'));
      expect(buildGradle, contains('falling back'));
      expect(buildGradle, contains('Do NOT distribute a debug-signed APK'));
      expect(buildGradle, contains('docs/RELEASE_ANDROID.md'));
    });

    test(
      'uses Flutter versionCode/versionName and production applicationId',
      () {
        expect(buildGradle, contains('namespace = "io.starnote.app"'));
        expect(buildGradle, contains('applicationId = "io.starnote.app"'));
        expect(buildGradle, contains('versionCode = flutter.versionCode'));
        expect(buildGradle, contains('versionName = flutter.versionName'));
      },
    );

    test(
      'does not hardcode keystore files or passwords and ignores secrets',
      () {
        expect(buildGradle.toLowerCase(), isNot(contains('.jks')));
        expect(buildGradle.toLowerCase(), isNot(contains('.keystore')));
        final ProcessResult tracked = Process.runSync('git', <String>[
          'ls-files',
          'android/key.properties',
          '*.jks',
          '*.keystore',
        ]);
        expect(tracked.exitCode, 0);
        expect((tracked.stdout as String).trim(), isEmpty);

        final String rootGitignore = File('.gitignore').readAsStringSync();
        expect(rootGitignore, contains('android/key.properties'));
        expect(rootGitignore, contains('*.jks'));
        expect(rootGitignore, contains('*.keystore'));

        final String androidGitignore = File('android/.gitignore')
            .readAsStringSync();
        expect(androidGitignore, contains('key.properties'));
        expect(androidGitignore, contains('*.jks'));
        expect(androidGitignore, contains('*.keystore'));
      },
    );

    test('key.properties.example provides template placeholders only', () {
      final File exampleFile = File('android/key.properties.example');
      expect(exampleFile.existsSync(), isTrue);
      final String example = exampleFile.readAsStringSync();

      expect(example, contains('storePassword=REPLACE_WITH_STORE_PASSWORD'));
      expect(example, contains('keyPassword=REPLACE_WITH_KEY_PASSWORD'));
      expect(example, contains('keyAlias='));
      expect(example, contains('storeFile='));
      expect(example, contains('docs/RELEASE_ANDROID.md'));
    });

    test(
      'RELEASE_ANDROID.md documents signing, C:\\star, and verification',
      () {
        final File docFile = File('docs/RELEASE_ANDROID.md');
        expect(docFile.existsSync(), isTrue);
        final String doc = docFile.readAsStringSync();

        expect(doc, contains(r'C:\star'));
        expect(doc, contains(r'git -C C:\star checkout --detach main'));
        expect(doc, contains('key.properties.off'));
        expect(doc, contains('android/key.properties'));
        expect(doc, contains('android/key.properties.example'));
        expect(doc, contains('keytool'));
        expect(doc, contains('flutter build apk --release'));
        expect(doc, contains('flutter build appbundle --release'));
        expect(doc, contains('apksigner'));
        expect(doc, contains('debug'));
        expect(doc, contains('OpenStreetMap'));
        expect(doc, contains('B6'));
      },
    );
  });
}
