import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/account/account.dart';

void main() {
  group('FirebaseConfig & FirebaseConfigLoader', () {
    const FirebaseConfigLoader loader = FirebaseConfigLoader();

    test('parses valid config with Google OAuth fields', () {
      final FirebaseConfigLoadResult result = loader.loadFromJsonString('''
{
  "projectId": "star-note-dev-123",
  "webApiKey": "AIzaSyTestKeyValue1234567890",
  "googleOAuthClientId": "12345-abc.apps.googleusercontent.com",
  "googleOAuthClientSecret": "GOCSPX-secret-value"
}
''');

      expect(result.isConfigured, isTrue);
      expect(result.status, FirebaseConfigLoadStatus.configured);
      final FirebaseConfig cfg = result.config!;
      expect(cfg.projectId, 'star-note-dev-123');
      expect(cfg.webApiKey, 'AIzaSyTestKeyValue1234567890');
      expect(cfg.googleOAuthClientId, '12345-abc.apps.googleusercontent.com');
      expect(cfg.googleOAuthClientSecret, 'GOCSPX-secret-value');
      expect(cfg.supportsGoogleSignIn, isTrue);

      // Security invariant: toString never leaks secrets.
      final String desc = cfg.toString();
      expect(desc, isNot(contains('AIzaSyTestKeyValue1234567890')));
      expect(desc, isNot(contains('GOCSPX-secret-value')));
      expect(desc, contains('star-note-dev-123'));
    });

    test('parses valid config without Google OAuth fields', () {
      final FirebaseConfigLoadResult result = loader.loadFromJsonString('''
{
  "projectId": "star-note-prod",
  "webApiKey": "AIzaSyAnotherValidKey987654"
}
''');

      expect(result.isConfigured, isTrue);
      expect(result.config!.supportsGoogleSignIn, isFalse);
      expect(result.config!.googleOAuthClientId, isNull);
      expect(result.config!.googleOAuthClientSecret, isNull);
    });

    test('rejects template placeholders and invalid projectId', () {
      final FirebaseConfigLoadResult placeholder = loader.loadFromJsonString('''
{
  "projectId": "your-firebase-project-id",
  "webApiKey": "your-firebase-web-api-key"
}
''');
      expect(placeholder.status, FirebaseConfigLoadStatus.invalid);
      expect(placeholder.isConfigured, isFalse);

      final FirebaseConfigLoadResult badProject = loader.loadFromJsonString('''
{
  "projectId": "Bad_Project/Id",
  "webApiKey": "AIzaSyValidKey123"
}
''');
      expect(badProject.status, FirebaseConfigLoadStatus.invalid);

      final FirebaseConfigLoadResult badKey = loader.loadFromJsonString('''
{
  "projectId": "star-note-prod",
  "webApiKey": "has whitespace"
}
''');
      expect(badKey.status, FirebaseConfigLoadStatus.invalid);
    });

    test('returns notConfigured for empty input or missing file', () async {
      expect(
        loader.loadFromJsonString('   ').status,
        FirebaseConfigLoadStatus.notConfigured,
      );

      final Directory dir = await Directory.systemTemp.createTemp(
        'star_note_fb_cfg_',
      );
      addTearDown(() => dir.delete(recursive: true));

      final File missing = File('${dir.path}/firebase.json');
      final FirebaseConfigLoadResult res = await loader.loadFromFile(missing);
      expect(res.status, FirebaseConfigLoadStatus.notConfigured);
      expect(res.isConfigured, isFalse);
    });

    test('loadFromCandidates picks first existing file in order', () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'star_note_fb_cand_',
      );
      addTearDown(() => dir.delete(recursive: true));

      final File first = File('${dir.path}/missing.json');
      final File second = File('${dir.path}/second.json');
      final File third = File('${dir.path}/third.json');
      await second.writeAsString(
        jsonEncode(<String, Object?>{
          'projectId': 'star-note-second',
          'webApiKey': 'AIzaSySecondKey12345',
        }),
      );
      await third.writeAsString(
        jsonEncode(<String, Object?>{
          'projectId': 'star-note-third',
          'webApiKey': 'AIzaSyThirdKey12345',
        }),
      );

      final FirebaseConfigLoadResult res = await loader.loadFromCandidates(
        <File>[first, second, third],
      );
      expect(res.isConfigured, isTrue);
      expect(res.config!.projectId, 'star-note-second');
      expect(res.sourcePath, second.path);
    });

    test('repository config/firebase.example.json exists and is rejected as '
        'placeholder until user fills real values', () async {
      final File example = File('config/firebase.example.json');
      expect(example.existsSync(), isTrue);

      final String raw = await example.readAsString();
      final Object? decoded = jsonDecode(raw);
      expect(decoded, isA<Map<String, Object?>>());
      final Map<String, Object?> map = decoded! as Map<String, Object?>;
      expect(map.containsKey('projectId'), isTrue);
      expect(map.containsKey('webApiKey'), isTrue);
      expect(map.containsKey('googleOAuthClientId'), isTrue);

      final FirebaseConfigLoadResult result = await loader.loadFromFile(
        example,
      );
      expect(result.status, FirebaseConfigLoadStatus.invalid);
      expect(result.isConfigured, isFalse);
    });

    test('.gitignore excludes real firebase.json while allowing example', () {
      final String gitignore = File('.gitignore').readAsStringSync();
      expect(gitignore, contains('config/firebase.json'));
      expect(gitignore, contains('!config/firebase.example.json'));
      expect(gitignore, contains('!config/firebase.define.example.json'));
      expect(gitignore, contains('android/app/google-services.json'));
    });

    test('fromEnvironment returns null when no dart-defines are set', () {
      expect(FirebaseConfig.fromEnvironment(), isNull);
      expect(
        loader.loadFromEnvironment().status,
        FirebaseConfigLoadStatus.notConfigured,
      );
    });

    test('fromEnvironmentValues validates defines identically to fromJson', () {
      expect(
        FirebaseConfig.fromEnvironmentValues(projectId: '  ', webApiKey: ''),
        isNull,
      );

      final FirebaseConfig? valid = FirebaseConfig.fromEnvironmentValues(
        projectId: 'star-note-env',
        webApiKey: 'AIzaSyEnvKey123456',
        googleClientId: '12345.apps.googleusercontent.com',
        googleClientSecret: 'GOCSPX-env-secret',
      );
      expect(valid, isNotNull);
      expect(valid!.projectId, 'star-note-env');
      expect(valid.supportsGoogleSignIn, isTrue);

      expect(
        () => FirebaseConfig.fromEnvironmentValues(
          projectId: 'your-firebase-project-id',
          webApiKey: 'AIzaSyEnvKey123456',
        ),
        throwsFormatException,
      );
      expect(
        () => FirebaseConfig.fromEnvironmentValues(
          projectId: 'star-note-env',
          webApiKey: '',
        ),
        throwsFormatException,
      );
    });

    test(
      'loadFromCandidates prefers local file over injected environment',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_fb_prio_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final File missing = File('${dir.path}/missing.json');
        final File overrideFile = File('${dir.path}/firebase.json');
        await overrideFile.writeAsString(
          jsonEncode(<String, Object?>{
            'projectId': 'star-note-file-override',
            'webApiKey': 'AIzaSyFileKey12345',
          }),
        );

        FirebaseConfig injected() => const FirebaseConfig(
          projectId: 'star-note-build-define',
          webApiKey: 'AIzaSyDefineKey12345',
        );

        // 1. Existing local file overrides build-time defines.
        final FirebaseConfigLoadResult fromFile = await loader
            .loadFromCandidates(<File>[
              overrideFile,
            ], readEnvironment: injected);
        expect(fromFile.isConfigured, isTrue);
        expect(fromFile.config!.projectId, 'star-note-file-override');
        expect(fromFile.sourcePath, overrideFile.path);

        // 2. When no local file exists, falls back to build-time defines.
        final FirebaseConfigLoadResult fromEnv = await loader
            .loadFromCandidates(<File>[missing], readEnvironment: injected);
        expect(fromEnv.isConfigured, isTrue);
        expect(fromEnv.config!.projectId, 'star-note-build-define');
        expect(fromEnv.sourcePath, FirebaseConfigLoader.environmentSourceName);

        // 3. Invalid build-time defines surface as invalid.
        final FirebaseConfigLoadResult invalidEnv = await loader
            .loadFromCandidates(
              <File>[missing],
              readEnvironment: () => FirebaseConfig.fromEnvironmentValues(
                projectId: 'Bad_Project',
                webApiKey: 'AIzaSyDefineKey12345',
              ),
            );
        expect(invalidEnv.status, FirebaseConfigLoadStatus.invalid);
        expect(
          invalidEnv.sourcePath,
          FirebaseConfigLoader.environmentSourceName,
        );

        // 4. Invalid local file is surfaced rather than masked by defines.
        final File brokenFile = File('${dir.path}/broken.json');
        await brokenFile.writeAsString('{not json');
        final FirebaseConfigLoadResult brokenResult = await loader
            .loadFromCandidates(<File>[brokenFile], readEnvironment: injected);
        expect(brokenResult.status, FirebaseConfigLoadStatus.invalid);
        expect(brokenResult.sourcePath, brokenFile.path);
      },
    );

    test('repository config/firebase.define.example.json exists, has define '
        'keys, and is rejected as placeholder', () async {
      final File defineExample = File('config/firebase.define.example.json');
      expect(defineExample.existsSync(), isTrue);

      final Object? decoded = jsonDecode(await defineExample.readAsString());
      expect(decoded, isA<Map<String, Object?>>());
      final Map<String, Object?> map = decoded! as Map<String, Object?>;
      expect(map.containsKey(FirebaseConfig.envProjectIdKey), isTrue);
      expect(map.containsKey(FirebaseConfig.envWebApiKeyKey), isTrue);
      expect(map.containsKey(FirebaseConfig.envGoogleClientIdKey), isTrue);
      expect(map.containsKey(FirebaseConfig.envGoogleClientSecretKey), isTrue);

      final FirebaseConfigLoadResult result = await loader.loadFromFile(
        defineExample,
      );
      expect(result.status, FirebaseConfigLoadStatus.invalid);
      expect(result.isConfigured, isFalse);
    });

    test('firebaseConfigCandidates omits relative working-dir path in release mode', () {
      // 用目前平台上的絕對路徑：'C:/…' 在 Linux（GitHub CI）不算絕對路徑。
      final Directory storageDir = Directory(
        '${Directory.systemTemp.absolute.path}${Platform.pathSeparator}star-note',
      );

      final List<File> releaseCandidates = firebaseConfigCandidates(
        storageDir: storageDir,
        includeWorkingDirectory: false,
      );
      expect(releaseCandidates.length, 1);
      expect(
        releaseCandidates.single.path,
        '${storageDir.path}${Platform.pathSeparator}firebase.json',
      );
      expect(
        releaseCandidates.any((File f) => !f.isAbsolute),
        isFalse,
        reason: 'Release builds must never read working-directory config.',
      );

      expect(firebaseConfigCandidates(includeWorkingDirectory: false), isEmpty);

      final List<File> debugCandidates = firebaseConfigCandidates(
        storageDir: storageDir,
        includeWorkingDirectory: true,
      );
      expect(debugCandidates.length, 2);
      expect(debugCandidates.first.path, releaseCandidates.single.path);
      expect(
        debugCandidates.last.path,
        'config${Platform.pathSeparator}firebase.json',
      );
    });
  });
}
