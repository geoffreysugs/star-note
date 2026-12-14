import 'dart:convert' show jsonDecode;
import 'dart:ui' show Locale;

import 'app_version.dart';

/// Parsed remote release metadata returned by an HTTPS update check endpoint.
///
/// Only exposes verified metadata and an external HTTPS download link; Star
/// Note never downloads or executes unverified binaries automatically.
class UpdateManifest {
  const UpdateManifest({
    required this.version,
    required this.downloadUrl,
    this.notesByLocale = const <String, String>{},
    this.publishedAt,
    this.sha256,
  });

  /// Maximum release-note length accepted from a remote payload.
  static const int maxNotesLength = 4000;

  final AppVersion version;

  /// Validated HTTPS URL pointing to the release/download page.
  final Uri downloadUrl;

  /// Release notes keyed by normalized locale (`zh_TW`, `en`, or `default`).
  final Map<String, String> notesByLocale;

  /// Optional UTC publication timestamp.
  final DateTime? publishedAt;

  /// Optional informational SHA-256 checksum string published alongside the
  /// release.
  final String? sha256;

  /// Returns the most suitable release note text for [locale], or `null` if
  /// none was provided.
  String? notesForLocale(Locale locale) {
    if (notesByLocale.isEmpty) {
      return null;
    }
    final bool isChinese = locale.languageCode.toLowerCase() == 'zh';
    if (isChinese) {
      return notesByLocale['zh_TW'] ??
          notesByLocale['zh'] ??
          notesByLocale['default'] ??
          notesByLocale['en'];
    }
    return notesByLocale['en'] ??
        notesByLocale['default'] ??
        notesByLocale['zh_TW'] ??
        notesByLocale['zh'];
  }

  /// Parses a JSON payload in either Star Note's manifest schema or the
  /// GitHub Releases `/releases/latest` API schema.
  ///
  /// Throws [FormatException] if required fields are missing, mistyped,
  /// marked as draft, or if `downloadUrl` is not a valid `https://` URI.
  static UpdateManifest parse(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    return fromJson(decoded);
  }

  static UpdateManifest fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('Update manifest must be a JSON object');
    }

    // Detect GitHub Releases API shape (`tag_name` + `html_url`).
    if (json.containsKey('tag_name') && !json.containsKey('version')) {
      return _fromGitHubRelease(json);
    }
    return _fromStarNoteManifest(json);
  }

  static UpdateManifest _fromStarNoteManifest(Map<String, Object?> json) {
    final Object? rawVersion = json['version'];
    if (rawVersion is! String || rawVersion.trim().isEmpty) {
      throw const FormatException('Missing or invalid "version" string');
    }
    AppVersion version = AppVersion.parse(rawVersion);
    final Object? rawBuild = json['build'];
    if (rawBuild != null) {
      if (rawBuild is! int || rawBuild < 0) {
        throw const FormatException('"build" must be a non-negative integer');
      }
      if (version.buildNumber == null) {
        version = AppVersion(
          major: version.major,
          minor: version.minor,
          patch: version.patch,
          preRelease: version.preRelease,
          buildNumber: rawBuild,
        );
      }
    }

    final Object? rawUrl = json['downloadUrl'];
    if (rawUrl is! String) {
      throw const FormatException('Missing or invalid "downloadUrl" string');
    }
    final Uri downloadUrl = _parseHttpsUrl(rawUrl, fieldName: 'downloadUrl');

    final Map<String, String> notes = _parseNotes(json['notes']);
    final DateTime? publishedAt = _parseDateTime(json['publishedAt']);
    final String? sha256 = _parseOptionalString(json['sha256'], 'sha256');

    return UpdateManifest(
      version: version,
      downloadUrl: downloadUrl,
      notesByLocale: Map<String, String>.unmodifiable(notes),
      publishedAt: publishedAt,
      sha256: sha256,
    );
  }

  static UpdateManifest _fromGitHubRelease(Map<String, Object?> json) {
    final Object? draft = json['draft'];
    if (draft == true) {
      throw const FormatException('Draft releases are ignored');
    }
    final Object? rawTag = json['tag_name'];
    if (rawTag is! String || rawTag.trim().isEmpty) {
      throw const FormatException('Missing or invalid "tag_name" string');
    }
    final AppVersion version = AppVersion.parse(rawTag);

    final Object? rawUrl = json['html_url'];
    if (rawUrl is! String) {
      throw const FormatException('Missing or invalid "html_url" string');
    }
    final Uri downloadUrl = _parseHttpsUrl(rawUrl, fieldName: 'html_url');

    final Map<String, String> notes = <String, String>{};
    final Object? body = json['body'];
    if (body is String) {
      final String cleaned = _sanitizeNotes(body);
      if (cleaned.isNotEmpty) {
        notes['default'] = cleaned;
      }
    }
    final DateTime? publishedAt = _parseDateTime(json['published_at']);

    return UpdateManifest(
      version: version,
      downloadUrl: downloadUrl,
      notesByLocale: Map<String, String>.unmodifiable(notes),
      publishedAt: publishedAt,
    );
  }

  static Uri _parseHttpsUrl(String raw, {required String fieldName}) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty || RegExp(r'\s').hasMatch(trimmed)) {
      throw FormatException('"$fieldName" must be a valid HTTPS URL');
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw FormatException('"$fieldName" must use https:// with a valid host');
    }
    return uri;
  }

  static Map<String, String> _parseNotes(Object? raw) {
    if (raw == null) {
      return const <String, String>{};
    }
    if (raw is String) {
      final String cleaned = _sanitizeNotes(raw);
      return cleaned.isEmpty
          ? const <String, String>{}
          : <String, String>{'default': cleaned};
    }
    if (raw is Map<String, Object?>) {
      final Map<String, String> out = <String, String>{};
      for (final MapEntry<String, Object?> entry in raw.entries) {
        if (entry.value is! String) {
          throw FormatException('notes["${entry.key}"] must be a string');
        }
        final String cleaned = _sanitizeNotes(entry.value! as String);
        if (cleaned.isEmpty) {
          continue;
        }
        final String key = _normalizeLocaleKey(entry.key);
        out[key] = cleaned;
      }
      return out;
    }
    throw const FormatException('"notes" must be a string or locale map');
  }

  static String _normalizeLocaleKey(String key) {
    final String k = key.trim().replaceAll('-', '_').toLowerCase();
    if (k == 'zh_tw' || k == 'zh_hant' || k == 'zh_hant_tw') {
      return 'zh_TW';
    }
    if (k == 'zh') {
      return 'zh';
    }
    if (k == 'en' || k.startsWith('en_')) {
      return 'en';
    }
    return key.trim();
  }

  static String _sanitizeNotes(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.length <= maxNotesLength) {
      return trimmed;
    }
    return '${trimmed.substring(0, maxNotesLength - 1)}…';
  }

  static DateTime? _parseDateTime(Object? raw) {
    if (raw == null) {
      return null;
    }
    if (raw is! String) {
      throw const FormatException('Timestamp must be an ISO-8601 string');
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return DateTime.parse(trimmed).toUtc();
  }

  static String? _parseOptionalString(Object? raw, String field) {
    if (raw == null) {
      return null;
    }
    if (raw is! String) {
      throw FormatException('"$field" must be a string');
    }
    final String trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, Object> toJson() => <String, Object>{
    'version': version.fullString,
    'downloadUrl': downloadUrl.toString(),
    if (notesByLocale.isNotEmpty) 'notes': notesByLocale,
    if (publishedAt != null)
      'publishedAt': publishedAt!.toUtc().toIso8601String(),
    'sha256': ?sha256,
  };

  @override
  bool operator ==(Object other) {
    if (other is! UpdateManifest) {
      return false;
    }
    if (other.version != version ||
        other.downloadUrl != downloadUrl ||
        other.publishedAt != publishedAt ||
        other.sha256 != sha256 ||
        other.notesByLocale.length != notesByLocale.length) {
      return false;
    }
    for (final MapEntry<String, String> entry in notesByLocale.entries) {
      if (other.notesByLocale[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    version,
    downloadUrl,
    publishedAt,
    sha256,
    Object.hashAllUnordered(
      notesByLocale.entries.map(
        (MapEntry<String, String> e) => Object.hash(e.key, e.value),
      ),
    ),
  );
}
