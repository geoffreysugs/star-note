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

  /// Reconciles an incoming remote record against [local] so that exact local
  /// coordinates are preserved when the remote coordinates are merely a fuzzed
  /// form of [local] (including multi-device relay across different precision
  /// settings, or after this device loosens or disables fuzzing).
  ///
  /// Known limitation: if another device intentionally moves the site to the
  /// exact grid point produced by fuzzing [local]'s coordinates (and matching
  /// fuzzed elevation), this check treats the coordinates as unchanged and
  /// retains [local]'s exact values.
  @override
  SyncRecord reconcileIncoming({
    required SyncRecord? local,
    required SyncRecord remote,
  }) {
    if (local == null ||
        local.isDeleted ||
        local.payload == null ||
        remote.isDeleted ||
        remote.payload == null ||
        local.collection != remote.collection) {
      return remote;
    }

    return switch (remote.collection) {
      SyncCollection.sites => _reconcilePayloadFields(
        local: local,
        remote: remote,
        latKey: 'latitudeDeg',
        lonKey: 'longitudeDeg',
        elevKey: 'elevationM',
      ),
      SyncCollection.journalEntries => _reconcilePayloadFields(
        local: local,
        remote: remote,
        latKey: 'siteLatitudeDeg',
        lonKey: 'siteLongitudeDeg',
        elevKey: 'siteElevationM',
      ),
      SyncCollection.equipment ||
      SyncCollection.displaySettings ||
      SyncCollection.preferences => remote,
    };
  }

  static SyncRecord _reconcilePayloadFields({
    required SyncRecord local,
    required SyncRecord remote,
    required String latKey,
    required String lonKey,
    required String elevKey,
  }) {
    final Map<String, Object?> localPayload = local.payload!;
    final Map<String, Object?> remotePayload = remote.payload!;
    final Object? rawLocalLat = localPayload[latKey];
    final Object? rawLocalLon = localPayload[lonKey];
    final Object? rawRemoteLat = remotePayload[latKey];
    final Object? rawRemoteLon = remotePayload[lonKey];
    if (rawLocalLat is! num ||
        rawLocalLon is! num ||
        rawRemoteLat is! num ||
        rawRemoteLon is! num) {
      return remote;
    }
    final double localLat = rawLocalLat.toDouble();
    final double localLon = rawLocalLon.toDouble();
    final double remoteLat = rawRemoteLat.toDouble();
    final double remoteLon = rawRemoteLon.toDouble();
    if (!localLat.isFinite ||
        !localLon.isFinite ||
        !remoteLat.isFinite ||
        !remoteLon.isFinite) {
      return remote;
    }

    final Object? rawLocalElev = localPayload[elevKey];
    final Object? rawRemoteElev = remotePayload[elevKey];
    final double? localElev;
    final double? remoteElev;
    if (rawLocalElev is num && rawRemoteElev is num) {
      localElev = rawLocalElev.toDouble();
      remoteElev = rawRemoteElev.toDouble();
      if (!localElev.isFinite || !remoteElev.isFinite) {
        return remote;
      }
    } else if (rawLocalElev == null && rawRemoteElev == null) {
      localElev = null;
      remoteElev = null;
    } else {
      return remote;
    }

    bool matched = false;
    for (final (double expectedLat, double expectedLon, double? expectedElev)
        in CoordinateFuzzer.possibleFuzzedForms(
          localLat,
          localLon,
          localElev,
        )) {
      if ((remoteLat - expectedLat).abs() <= 1e-9 &&
          (remoteLon - expectedLon).abs() <= 1e-9 &&
          (remoteElev == null ||
              (expectedElev != null &&
                  (remoteElev - expectedElev).abs() <= 1e-6))) {
        matched = true;
        break;
      }
    }
    if (!matched) {
      return remote;
    }

    final Map<String, Object?> next = Map<String, Object?>.of(remotePayload);
    next[latKey] = localLat;
    next[lonKey] = localLon;
    if (localElev != null) {
      next[elevKey] = localElev;
    }
    return remote.copyWith(payload: next);
  }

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
