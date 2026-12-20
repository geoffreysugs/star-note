// SyncPayloadTransform implementation that fuzzes observing site and journal
// coordinates before records leave the device during cloud synchronization.

import '../sync/sync_models.dart';
import 'coordinate_fuzz.dart';
import 'privacy_settings.dart';

/// Applies [PrivacySettings.effectiveSyncPrecision] to outbound sync records.
///
/// Local database rows remain exact; only the payload sent to [SyncRemote] is
/// fuzzed. Tombstones and non-location collections pass through unchanged.
class PrivacySyncTransform implements SyncPayloadTransform {
  PrivacySyncTransform({required this.readSettings});

  /// Convenience constructor bound to a fixed [PrivacySettings] snapshot.
  factory PrivacySyncTransform.fixed(PrivacySettings settings) =>
      PrivacySyncTransform(readSettings: () => settings);

  final PrivacySettings Function() readSettings;

  @override
  SyncRecord beforePush(SyncRecord record) {
    if (record.isDeleted || record.payload == null) {
      return record;
    }
    final CoordinatePrecision precision = readSettings().effectiveSyncPrecision;
    if (!precision.isFuzzed) {
      return record;
    }

    return switch (record.collection) {
      SyncCollection.sites => _fuzzPayloadFields(
        record,
        latKey: 'latitudeDeg',
        lonKey: 'longitudeDeg',
        elevKey: 'elevationM',
        precision: precision,
      ),
      SyncCollection.journalEntries => _fuzzPayloadFields(
        record,
        latKey: 'siteLatitudeDeg',
        lonKey: 'siteLongitudeDeg',
        elevKey: 'siteElevationM',
        precision: precision,
      ),
      SyncCollection.equipment ||
      SyncCollection.displaySettings ||
      SyncCollection.preferences => record,
    };
  }

  @override
  SyncRecord afterPull(SyncRecord record) => record;

  static SyncRecord _fuzzPayloadFields(
    SyncRecord record, {
    required String latKey,
    required String lonKey,
    required String elevKey,
    required CoordinatePrecision precision,
  }) {
    final Map<String, Object?> payload = record.payload!;
    final Object? rawLat = payload[latKey];
    final Object? rawLon = payload[lonKey];
    final Object? rawElev = payload[elevKey];
    if (rawLat is! num || rawLon is! num) {
      return record;
    }
    final double lat = rawLat.toDouble();
    final double lon = rawLon.toDouble();
    if (!lat.isFinite || !lon.isFinite) {
      return record;
    }
    final Map<String, Object?> next = Map<String, Object?>.of(payload);
    next[latKey] = CoordinateFuzzer.fuzzLatitude(lat, precision);
    next[lonKey] = CoordinateFuzzer.fuzzLongitude(lon, precision);
    if (rawElev is num && rawElev.toDouble().isFinite) {
      next[elevKey] = CoordinateFuzzer.fuzzElevation(
        rawElev.toDouble(),
        precision,
      );
    }
    return record.copyWith(payload: next);
  }
}
