import 'dart:convert';
import 'dart:io';

/// Local Firebase project configuration loaded from an untracked JSON file.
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

  /// Parses and validates a decoded JSON object.
  ///
  /// Throws [FormatException] (without echoing secret values) if required
  /// fields are missing, malformed, or still contain template placeholders.
  static FirebaseConfig fromJson(Map<String, Object?> json) {
    final String projectId = _readRequiredString(json, 'projectId');
    final String webApiKey = _readRequiredString(json, 'webApiKey');

    if (_isPlaceholder(projectId) || !_projectIdPattern.hasMatch(projectId)) {
      throw const FormatException(
        'Firebase projectId must be a valid lowercase project identifier.',
      );
    }
    if (_isPlaceholder(webApiKey) || _whitespacePattern.hasMatch(webApiKey)) {
      throw const FormatException('Firebase webApiKey is missing or invalid.');
    }

    final String? oauthClientId = _readOptionalString(
      json,
      'googleOAuthClientId',
    );
    final String? oauthClientSecret = _readOptionalString(
      json,
      'googleOAuthClientSecret',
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

  static String _readRequiredString(Map<String, Object?> json, String key) {
    final Object? raw = json[key];
    if (raw is! String) {
      throw FormatException('Missing required Firebase config field "$key".');
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw FormatException('Firebase config field "$key" cannot be empty.');
    }
    return trimmed;
  }

  static String? _readOptionalString(Map<String, Object?> json, String key) {
    final Object? raw = json[key];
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

/// Loads [FirebaseConfig] from local untracked JSON files.
class FirebaseConfigLoader {
  const FirebaseConfigLoader();

  /// Default file name under the app data directory or `config/`.
  static const String defaultFileName = 'firebase.json';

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

  /// Checks [candidates] in order and returns the first existing file's result.
  ///
  /// If none of the files exist, returns [FirebaseConfigLoadStatus.notConfigured].
  Future<FirebaseConfigLoadResult> loadFromCandidates(
    List<File> candidates,
  ) async {
    for (final File file in candidates) {
      final FirebaseConfigLoadResult result = await loadFromFile(file);
      if (result.status != FirebaseConfigLoadStatus.notConfigured) {
        return result;
      }
    }
    return const FirebaseConfigLoadResult.notConfigured();
  }
}
