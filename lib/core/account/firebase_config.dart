import 'dart:convert';
import 'dart:io';

/// Local or build-time Firebase project configuration.
///
/// Can be loaded from an untracked JSON file or injected at build time via
/// `--dart-define` / `--dart-define-from-file`.
///
/// Security invariant: [toString] never prints [webApiKey] or
/// [googleOAuthClientSecret].
class FirebaseConfig {
  const FirebaseConfig({
    required this.projectId,
    required this.webApiKey,
    this.googleOAuthClientId,
    this.googleOAuthClientSecret,
  });

  static const String envProjectIdKey = 'STAR_NOTE_FIREBASE_PROJECT_ID';
  static const String envWebApiKeyKey = 'STAR_NOTE_FIREBASE_WEB_API_KEY';
  static const String envGoogleClientIdKey =
      'STAR_NOTE_FIREBASE_GOOGLE_CLIENT_ID';
  static const String envGoogleClientSecretKey =
      'STAR_NOTE_FIREBASE_GOOGLE_CLIENT_SECRET';

  /// Firebase project ID (e.g. `star-note-prod`).
  final String projectId;

  /// Firebase Web API key from Firebase Console -> Project settings.
  final String webApiKey;

  /// Optional Google OAuth 2.0 client ID for system-browser loopback sign-in.
  final String? googleOAuthClientId;

  /// Optional Google OAuth 2.0 client secret (required by Google for Desktop
  /// installed-app clients during authorization-code exchange).
  final String? googleOAuthClientSecret;

  /// Whether Google system-browser sign-in is configured.
  bool get supportsGoogleSignIn =>
      googleOAuthClientId != null && googleOAuthClientId!.isNotEmpty;

  static final RegExp _projectIdPattern = RegExp(r'^[a-z0-9][a-z0-9-]{4,62}$');
  static final RegExp _whitespacePattern = RegExp(r'\s');

  /// Whether [value] is a plausible, non-placeholder Firebase project ID.
  static bool isValidProjectId(String value) {
    final String v = value.trim();
    return !_isPlaceholder(v) && _projectIdPattern.hasMatch(v);
  }

  /// Whether [value] is a non-empty, non-placeholder Web API key.
  static bool isValidWebApiKey(String value) {
    final String v = value.trim();
    return v.isNotEmpty &&
        !_isPlaceholder(v) &&
        !_whitespacePattern.hasMatch(v);
  }

  /// Reads build-time Firebase configuration from `--dart-define` /
  /// `--dart-define-from-file` environment values.
  ///
  /// Returns `null` when all four defines are empty. Otherwise validates using
  /// [fromJson] and throws [FormatException] if invalid or incomplete.
  static FirebaseConfig? fromEnvironment() {
    const String projectId = String.fromEnvironment(envProjectIdKey);
    const String webApiKey = String.fromEnvironment(envWebApiKeyKey);
    const String googleClientId = String.fromEnvironment(envGoogleClientIdKey);
    const String googleClientSecret = String.fromEnvironment(
      envGoogleClientSecretKey,
    );
    return fromEnvironmentValues(
      projectId: projectId,
      webApiKey: webApiKey,
      googleClientId: googleClientId,
      googleClientSecret: googleClientSecret,
    );
  }

  /// Validates explicit environment define values using [fromJson].
  ///
  /// Returns `null` when all supplied values are empty/whitespace.
  static FirebaseConfig? fromEnvironmentValues({
    required String projectId,
    required String webApiKey,
    String? googleClientId,
    String? googleClientSecret,
  }) {
    final String cleanGoogleClientId = (googleClientId ?? '').trim();
    final String cleanGoogleClientSecret = (googleClientSecret ?? '').trim();
    if (projectId.trim().isEmpty &&
        webApiKey.trim().isEmpty &&
        cleanGoogleClientId.isEmpty &&
        cleanGoogleClientSecret.isEmpty) {
      return null;
    }
    return fromJson(<String, Object?>{
      'projectId': projectId,
      'webApiKey': webApiKey,
      if (cleanGoogleClientId.isNotEmpty)
        'googleOAuthClientId': cleanGoogleClientId,
      if (cleanGoogleClientSecret.isNotEmpty)
        'googleOAuthClientSecret': cleanGoogleClientSecret,
    });
  }

  /// Parses and validates a decoded JSON object.
  ///
  /// Accepts both camelCase keys (`projectId`, `webApiKey`,
  /// `googleOAuthClientId`, `googleOAuthClientSecret`) and the build-time
  /// define keys (`STAR_NOTE_FIREBASE_*`).
  ///
  /// Throws [FormatException] (without echoing secret values) if required
  /// fields are missing, malformed, or still contain template placeholders.
  static FirebaseConfig fromJson(Map<String, Object?> json) {
    final String projectId = _readRequiredString(
      json,
      'projectId',
      fallbackKey: envProjectIdKey,
    );
    final String webApiKey = _readRequiredString(
      json,
      'webApiKey',
      fallbackKey: envWebApiKeyKey,
    );

    if (!isValidProjectId(projectId)) {
      throw const FormatException(
        'Firebase projectId must be a valid lowercase project identifier.',
      );
    }
    if (!isValidWebApiKey(webApiKey)) {
      throw const FormatException('Firebase webApiKey is missing or invalid.');
    }

    final String? oauthClientId = _readOptionalString(
      json,
      'googleOAuthClientId',
      fallbackKey: envGoogleClientIdKey,
    );
    final String? oauthClientSecret = _readOptionalString(
      json,
      'googleOAuthClientSecret',
      fallbackKey: envGoogleClientSecretKey,
    );

    final String? cleanClientId =
        oauthClientId != null && !_isPlaceholder(oauthClientId)
        ? oauthClientId
        : null;
    final String? cleanClientSecret =
        oauthClientSecret != null && !_isPlaceholder(oauthClientSecret)
        ? oauthClientSecret
        : null;

    if (cleanClientId != null && _whitespacePattern.hasMatch(cleanClientId)) {
      throw const FormatException(
        'googleOAuthClientId must not contain whitespace.',
      );
    }
    if (cleanClientSecret != null &&
        _whitespacePattern.hasMatch(cleanClientSecret)) {
      throw const FormatException(
        'googleOAuthClientSecret must not contain whitespace.',
      );
    }

    return FirebaseConfig(
      projectId: projectId,
      webApiKey: webApiKey,
      googleOAuthClientId: cleanClientId,
      googleOAuthClientSecret: cleanClientSecret,
    );
  }

  static String _readRequiredString(
    Map<String, Object?> json,
    String key, {
    String? fallbackKey,
  }) {
    final Object? raw = json.containsKey(key)
        ? json[key]
        : (fallbackKey != null ? json[fallbackKey] : null);
    if (raw is! String) {
      throw FormatException('Missing required Firebase config field "$key".');
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw FormatException('Firebase config field "$key" cannot be empty.');
    }
    return trimmed;
  }

  static String? _readOptionalString(
    Map<String, Object?> json,
    String key, {
    String? fallbackKey,
  }) {
    final Object? raw = json.containsKey(key)
        ? json[key]
        : (fallbackKey != null ? json[fallbackKey] : null);
    if (raw == null) {
      return null;
    }
    if (raw is! String) {
      throw FormatException('Firebase config field "$key" must be a string.');
    }
    final String trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static bool _isPlaceholder(String value) {
    final String lower = value.toLowerCase();
    return lower.startsWith('your-') ||
        lower.startsWith('your_') ||
        lower.contains('replace-me') ||
        lower.contains('replace_me');
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FirebaseConfig &&
            other.projectId == projectId &&
            other.webApiKey == webApiKey &&
            other.googleOAuthClientId == googleOAuthClientId &&
            other.googleOAuthClientSecret == googleOAuthClientSecret;
  }

  @override
  int get hashCode => Object.hash(
    projectId,
    webApiKey,
    googleOAuthClientId,
    googleOAuthClientSecret,
  );

  @override
  String toString() =>
      'FirebaseConfig(projectId=$projectId, webApiKey=[redacted], '
      'supportsGoogleSignIn=$supportsGoogleSignIn)';
}

/// Outcome of attempting to load a local [FirebaseConfig].
enum FirebaseConfigLoadStatus {
  /// A valid Firebase configuration was loaded.
  configured,

  /// No configuration file was found; the app runs offline-only.
  notConfigured,

  /// A configuration file exists, but could not be parsed or failed validation.
  invalid,
}

/// Result of loading [FirebaseConfig] from disk or JSON text.
class FirebaseConfigLoadResult {
  const FirebaseConfigLoadResult._({
    required this.status,
    this.config,
    this.sourcePath,
    this.errorMessage,
  });

  const FirebaseConfigLoadResult.configured(
    FirebaseConfig config, {
    String? sourcePath,
  }) : this._(
         status: FirebaseConfigLoadStatus.configured,
         config: config,
         sourcePath: sourcePath,
       );

  const FirebaseConfigLoadResult.notConfigured({String? sourcePath})
    : this._(
        status: FirebaseConfigLoadStatus.notConfigured,
        sourcePath: sourcePath,
      );

  const FirebaseConfigLoadResult.invalid(
    String errorMessage, {
    String? sourcePath,
  }) : this._(
         status: FirebaseConfigLoadStatus.invalid,
         sourcePath: sourcePath,
         errorMessage: errorMessage,
       );

  final FirebaseConfigLoadStatus status;
  final FirebaseConfig? config;
  final String? sourcePath;
  final String? errorMessage;

  bool get isConfigured =>
      status == FirebaseConfigLoadStatus.configured && config != null;
}

/// Loads [FirebaseConfig] from local untracked JSON files or compile-time
/// `--dart-define` values.
class FirebaseConfigLoader {
  const FirebaseConfigLoader();

  /// Default file name under the app data directory or `config/`.
  static const String defaultFileName = 'firebase.json';

  /// Logical source label when configuration comes from `--dart-define`.
  static const String environmentSourceName = 'dart-define';

  /// Parses [rawJson] into a [FirebaseConfigLoadResult].
  ///
  /// Empty or whitespace-only input is treated as [FirebaseConfigLoadStatus.notConfigured].
  FirebaseConfigLoadResult loadFromJsonString(
    String rawJson, {
    String? sourcePath,
  }) {
    final String trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return FirebaseConfigLoadResult.notConfigured(sourcePath: sourcePath);
    }
    try {
      final Object? decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, Object?>) {
        return FirebaseConfigLoadResult.invalid(
          'Firebase config root must be a JSON object.',
          sourcePath: sourcePath,
        );
      }
      final FirebaseConfig config = FirebaseConfig.fromJson(decoded);
      return FirebaseConfigLoadResult.configured(
        config,
        sourcePath: sourcePath,
      );
    } on FormatException catch (e) {
      return FirebaseConfigLoadResult.invalid(
        e.message,
        sourcePath: sourcePath,
      );
    }
  }

  /// Loads [FirebaseConfig] from a single [file].
  ///
  /// Missing files return [FirebaseConfigLoadStatus.notConfigured].
  Future<FirebaseConfigLoadResult> loadFromFile(File file) async {
    try {
      final String raw = await file.readAsString();
      return loadFromJsonString(raw, sourcePath: file.path);
    } on PathNotFoundException {
      return FirebaseConfigLoadResult.notConfigured(sourcePath: file.path);
    } on FileSystemException catch (e) {
      return FirebaseConfigLoadResult.invalid(
        'Could not read Firebase config file: ${e.message}',
        sourcePath: file.path,
      );
    }
  }

  /// Loads [FirebaseConfig] from compile-time `--dart-define` values.
  ///
  /// Returns [FirebaseConfigLoadStatus.notConfigured] when no values were
  /// injected at build time.
  FirebaseConfigLoadResult loadFromEnvironment({
    FirebaseConfig? Function()? readEnvironment,
  }) {
    try {
      final FirebaseConfig? config =
          (readEnvironment ?? FirebaseConfig.fromEnvironment)();
      if (config == null) {
        return const FirebaseConfigLoadResult.notConfigured();
      }
      return FirebaseConfigLoadResult.configured(
        config,
        sourcePath: environmentSourceName,
      );
    } on FormatException catch (e) {
      return FirebaseConfigLoadResult.invalid(
        e.message,
        sourcePath: environmentSourceName,
      );
    }
  }

  /// Checks [candidates] in order and returns the first existing file's result.
  ///
  /// When no candidate file exists and [fallbackToEnvironment] is true, falls
  /// back to compile-time `--dart-define` values via [loadFromEnvironment].
  /// If neither files nor build-time defines provide a configuration, returns
  /// [FirebaseConfigLoadStatus.notConfigured].
  Future<FirebaseConfigLoadResult> loadFromCandidates(
    List<File> candidates, {
    bool fallbackToEnvironment = true,
    FirebaseConfig? Function()? readEnvironment,
  }) async {
    for (final File file in candidates) {
      final FirebaseConfigLoadResult result = await loadFromFile(file);
      if (result.status != FirebaseConfigLoadStatus.notConfigured) {
        return result;
      }
    }
    if (fallbackToEnvironment) {
      return loadFromEnvironment(readEnvironment: readEnvironment);
    }
    return const FirebaseConfigLoadResult.notConfigured();
  }
}

/// Builds the ordered list of local `firebase.json` candidate files.
///
/// [storageDir] is checked first (when non-null) so users can override
/// configuration in the app data directory. The working-directory
/// `config/firebase.json` path is included only when [includeWorkingDirectory]
/// is `true` (debug builds only), preventing release builds from loading
/// arbitrary config files from the launch directory.
List<File> firebaseConfigCandidates({
  required bool includeWorkingDirectory,
  Directory? storageDir,
}) {
  return <File>[
    if (storageDir != null)
      File(
        '${storageDir.path}${Platform.pathSeparator}${FirebaseConfigLoader.defaultFileName}',
      ),
    if (includeWorkingDirectory)
      File(
        'config${Platform.pathSeparator}${FirebaseConfigLoader.defaultFileName}',
      ),
  ];
}
