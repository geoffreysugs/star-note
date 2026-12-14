import 'dart:convert' show JsonEncoder, jsonDecode;

import 'update_manifest.dart';

/// Validates user- or build-configured update check URLs.
abstract final class UpdateUrlValidator {
  /// Returns the parsed [Uri] if [raw] is a valid, safe HTTPS endpoint URL,
  /// or `null` otherwise.
  ///
  /// Rejects non-HTTPS schemes (`http`, `file`, `ftp`, `javascript`), missing
  /// hosts, embedded credentials (`user:pass@host`), and whitespace.
  static Uri? tryParseHttps(String? raw) {
    if (raw == null) {
      return null;
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty || RegExp(r'\s').hasMatch(trimmed)) {
      return null;
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }
}

/// Persisted settings and lightweight state for in-app version checks.
class UpdateSettings {
  const UpdateSettings({
    this.checkUrl,
    this.autoCheckEnabled = true,
    this.lastCheckedAt,
    this.dismissedVersion,
    this.cachedLatest,
  });

  static const int schemaVersion = 1;

  /// Optional compile-time default endpoint supplied at release build time via
  /// `--dart-define=STAR_NOTE_UPDATE_URL=https://...`.
  ///
  /// Empty by default until a public release URL is decided (BLOCKERS B14).
  static const String compileTimeDefaultUrl = String.fromEnvironment(
    'STAR_NOTE_UPDATE_URL',
  );

  /// User-configured HTTPS update check URL, or `null` to use
  /// [compileTimeDefaultUrl] (which itself defaults to unconfigured).
  final String? checkUrl;

  /// Whether the app checks automatically on startup when an endpoint is
  /// configured (subject to throttling).
  final bool autoCheckEnabled;

  /// UTC timestamp of the last completed check attempt (used for throttling).
  final DateTime? lastCheckedAt;

  /// Display version string (e.g. `1.1.0`) dismissed from the home banner.
  final String? dismissedVersion;

  /// Last fetched release manifest, kept so settings can show known status
  /// even while offline or throttled.
  final UpdateManifest? cachedLatest;

  /// Active validated HTTPS endpoint URI, or `null` when unconfigured.
  Uri? get effectiveCheckUri {
    final String? candidate = (checkUrl != null && checkUrl!.trim().isNotEmpty)
        ? checkUrl
        : (compileTimeDefaultUrl.trim().isNotEmpty
              ? compileTimeDefaultUrl
              : null);
    return UpdateUrlValidator.tryParseHttps(candidate);
  }

  /// Active endpoint URL string, or `null` when unconfigured.
  String? get effectiveCheckUrl => effectiveCheckUri?.toString();

  /// Whether a valid HTTPS endpoint is currently configured.
  bool get isConfigured => effectiveCheckUri != null;

  UpdateSettings copyWith({
    String? checkUrl,
    bool clearCheckUrl = false,
    bool? autoCheckEnabled,
    DateTime? lastCheckedAt,
    bool clearLastCheckedAt = false,
    String? dismissedVersion,
    bool clearDismissedVersion = false,
    UpdateManifest? cachedLatest,
    bool clearCachedLatest = false,
  }) => UpdateSettings(
    checkUrl: clearCheckUrl ? null : (checkUrl ?? this.checkUrl),
    autoCheckEnabled: autoCheckEnabled ?? this.autoCheckEnabled,
    lastCheckedAt: clearLastCheckedAt
        ? null
        : (lastCheckedAt ?? this.lastCheckedAt),
    dismissedVersion: clearDismissedVersion
        ? null
        : (dismissedVersion ?? this.dismissedVersion),
    cachedLatest: clearCachedLatest
        ? null
        : (cachedLatest ?? this.cachedLatest),
  );

  Map<String, Object> toJson() => <String, Object>{
    'schemaVersion': schemaVersion,
    'autoCheckEnabled': autoCheckEnabled,
    if (checkUrl != null && checkUrl!.trim().isNotEmpty)
      'checkUrl': checkUrl!.trim(),
    if (lastCheckedAt != null)
      'lastCheckedAt': lastCheckedAt!.toUtc().toIso8601String(),
    if (dismissedVersion != null && dismissedVersion!.trim().isNotEmpty)
      'dismissedVersion': dismissedVersion!.trim(),
    if (cachedLatest != null) 'cachedLatest': cachedLatest!.toJson(),
  };

  String toJsonString() =>
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n';

  static UpdateSettings parse(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('update settings must be a JSON object');
    }
    final Object? ver = decoded['schemaVersion'];
    if (ver != null && ver != schemaVersion) {
      throw FormatException('Unsupported update settings schemaVersion: $ver');
    }
    final Object? rawAuto = decoded['autoCheckEnabled'];
    if (rawAuto != null && rawAuto is! bool) {
      throw const FormatException('autoCheckEnabled must be a boolean');
    }

    String? checkUrl;
    final Object? rawUrl = decoded['checkUrl'];
    if (rawUrl != null) {
      if (rawUrl is! String) {
        throw const FormatException('checkUrl must be a string');
      }
      final String trimmed = rawUrl.trim();
      if (trimmed.isNotEmpty) {
        if (UpdateUrlValidator.tryParseHttps(trimmed) == null) {
          throw const FormatException('checkUrl must be a valid https:// URL');
        }
        checkUrl = trimmed;
      }
    }

    DateTime? lastCheckedAt;
    final Object? rawLast = decoded['lastCheckedAt'];
    if (rawLast != null) {
      if (rawLast is! String) {
        throw const FormatException('lastCheckedAt must be an ISO-8601 string');
      }
      lastCheckedAt = DateTime.parse(rawLast).toUtc();
    }

    String? dismissedVersion;
    final Object? rawDismissed = decoded['dismissedVersion'];
    if (rawDismissed != null) {
      if (rawDismissed is! String) {
        throw const FormatException('dismissedVersion must be a string');
      }
      final String trimmed = rawDismissed.trim();
      if (trimmed.isNotEmpty) {
        dismissedVersion = trimmed;
      }
    }

    UpdateManifest? cachedLatest;
    final Object? rawCached = decoded['cachedLatest'];
    if (rawCached != null) {
      cachedLatest = UpdateManifest.fromJson(rawCached);
    }

    return UpdateSettings(
      checkUrl: checkUrl,
      autoCheckEnabled: rawAuto as bool? ?? true,
      lastCheckedAt: lastCheckedAt,
      dismissedVersion: dismissedVersion,
      cachedLatest: cachedLatest,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UpdateSettings &&
      other.checkUrl == checkUrl &&
      other.autoCheckEnabled == autoCheckEnabled &&
      other.lastCheckedAt == lastCheckedAt &&
      other.dismissedVersion == dismissedVersion &&
      other.cachedLatest == cachedLatest;

  @override
  int get hashCode => Object.hash(
    checkUrl,
    autoCheckEnabled,
    lastCheckedAt,
    dismissedVersion,
    cachedLatest,
  );
}
