// Privacy settings and local-only persistence over PreferenceStore.
//
// Observing sites are private by default:
// - Shared observing lists omit site names and coordinates unless the user
//   explicitly opts in.
// - Cloud sync fuzzes site & journal coordinates by default (~10 km grid) with
//   selectable precision.

import 'dart:convert' show jsonDecode, jsonEncode;

import '../store/preference_store.dart';
import '../store/user_database.dart' show PreferenceKeys;
import 'coordinate_fuzz.dart';

/// How much location information to include when sharing an observing list.
enum ShareLocationPrivacy {
  /// Default: omit site name, coordinates, elevation, and time zone.
  omit,

  /// Include approximate coordinates snapped to a ~50 km (0.5°) grid.
  approx50km,

  /// Include approximate coordinates snapped to a ~10 km (0.1°) grid.
  approx10km,

  /// Include approximate coordinates snapped to a ~1 km (0.01°) grid.
  approx1km,

  /// Include exact site coordinates (explicit user opt-in).
  exact;

  /// Whether any location information is included in the shared file.
  bool get includesLocation => this != ShareLocationPrivacy.omit;

  /// Corresponding [CoordinatePrecision], or `null` when [omit].
  CoordinatePrecision? get coordinatePrecision => switch (this) {
    ShareLocationPrivacy.omit => null,
    ShareLocationPrivacy.approx50km => CoordinatePrecision.approx50km,
    ShareLocationPrivacy.approx10km => CoordinatePrecision.approx10km,
    ShareLocationPrivacy.approx1km => CoordinatePrecision.approx1km,
    ShareLocationPrivacy.exact => CoordinatePrecision.exact,
  };

  /// Whether coordinates are fuzzed (true for approx50km/10km/1km).
  bool get isFuzzed => coordinatePrecision?.isFuzzed ?? false;

  static ShareLocationPrivacy? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final ShareLocationPrivacy value in ShareLocationPrivacy.values) {
      if (value.name == raw) {
        return value;
      }
    }
    return null;
  }
}

/// User privacy settings governing coordinate fuzzing in cloud sync and
/// shared observing lists.
class PrivacySettings {
  const PrivacySettings({
    this.fuzzSyncCoordinates = true,
    this.syncCoordinatePrecision = CoordinatePrecision.approx10km,
    this.shareLocationPrivacy = ShareLocationPrivacy.omit,
  });

  factory PrivacySettings.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('privacy settings is not an object');
    }
    final bool fuzzSync = json['fuzzSyncCoordinates'] is bool
        ? json['fuzzSyncCoordinates']! as bool
        : true;
    final CoordinatePrecision syncPrecision =
        CoordinatePrecision.tryParse(
          json['syncCoordinatePrecision'] as String?,
        ) ??
        CoordinatePrecision.approx10km;
    final ShareLocationPrivacy sharePrivacy =
        ShareLocationPrivacy.tryParse(
          json['shareLocationPrivacy'] as String?,
        ) ??
        ShareLocationPrivacy.omit;
    return PrivacySettings(
      fuzzSyncCoordinates: fuzzSync,
      syncCoordinatePrecision: syncPrecision,
      shareLocationPrivacy: sharePrivacy,
    );
  }

  /// Whether site and journal coordinates are fuzzed before pushing to cloud
  /// sync. Enabled by default so observing locations stay private.
  final bool fuzzSyncCoordinates;

  /// Grid precision used when [fuzzSyncCoordinates] is `true`.
  final CoordinatePrecision syncCoordinatePrecision;

  /// Default location privacy level when creating a shared observing list.
  /// Defaults to [ShareLocationPrivacy.omit] (private by default).
  final ShareLocationPrivacy shareLocationPrivacy;

  /// Effective precision applied to outbound sync payloads.
  CoordinatePrecision get effectiveSyncPrecision =>
      fuzzSyncCoordinates ? syncCoordinatePrecision : CoordinatePrecision.exact;

  PrivacySettings copyWith({
    bool? fuzzSyncCoordinates,
    CoordinatePrecision? syncCoordinatePrecision,
    ShareLocationPrivacy? shareLocationPrivacy,
  }) => PrivacySettings(
    fuzzSyncCoordinates: fuzzSyncCoordinates ?? this.fuzzSyncCoordinates,
    syncCoordinatePrecision:
        syncCoordinatePrecision ?? this.syncCoordinatePrecision,
    shareLocationPrivacy: shareLocationPrivacy ?? this.shareLocationPrivacy,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'fuzzSyncCoordinates': fuzzSyncCoordinates,
    'syncCoordinatePrecision': syncCoordinatePrecision.name,
    'shareLocationPrivacy': shareLocationPrivacy.name,
  };

  @override
  bool operator ==(Object other) =>
      other is PrivacySettings &&
      other.fuzzSyncCoordinates == fuzzSyncCoordinates &&
      other.syncCoordinatePrecision == syncCoordinatePrecision &&
      other.shareLocationPrivacy == shareLocationPrivacy;

  @override
  int get hashCode => Object.hash(
    fuzzSyncCoordinates,
    syncCoordinatePrecision,
    shareLocationPrivacy,
  );
}

/// Persists [PrivacySettings] in [PreferenceStore] under a `local.` key so
/// cloud sync cannot overwrite or weaken this device's privacy guardrails.
class PrivacySettingsStore {
  PrivacySettingsStore(this.preferences);

  static const String storageKey =
      '${PreferenceKeys.localPrefix}privacy.settings_v1';

  final PreferenceStore preferences;

  Future<PrivacySettings> load() async {
    final String? raw = await preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return const PrivacySettings();
    }
    try {
      return PrivacySettings.fromJson(jsonDecode(raw));
    } on FormatException {
      return const PrivacySettings();
    }
  }

  Future<void> save(PrivacySettings settings) =>
      preferences.setString(storageKey, jsonEncode(settings.toJson()));
}
