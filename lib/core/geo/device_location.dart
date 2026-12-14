import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

import 'observing_site.dart';

/// Current state of the runtime location permission.
enum LocationPermissionState {
  /// Fine or coarse foreground location permission is granted.
  granted,

  /// Not granted yet, or denied once; the OS will still show a prompt.
  denied,

  /// Denied with "Don't ask again" (or revoked twice on Android 11+); the user
  /// must re-enable it in system app settings.
  permanentlyDenied,
}

/// A single on-demand position reading from the device.
class DevicePosition {
  const DevicePosition({
    required this.latitudeDeg,
    required this.longitudeDeg,
    this.elevationM,
    this.altitudeIsEllipsoidal = false,
    this.accuracyM,
    this.approximate = false,
  });

  final double latitudeDeg;
  final double longitudeDeg;

  /// Elevation in metres, when reported and within
  /// [ObservingSite.minElevationM]..[ObservingSite.maxElevationM].
  ///
  /// On Android 14+ (API 34+) this is mean sea level (MSL) altitude when
  /// available ([altitudeIsEllipsoidal] is false). On older Android versions or
  /// when MSL altitude is unavailable, Android reports WGS84 ellipsoidal height
  /// ([altitudeIsEllipsoidal] is true), which can differ from MSL by tens of
  /// metres depending on local geoid undulation.
  final double? elevationM;

  /// True when [elevationM] is a WGS84 ellipsoidal height rather than mean sea
  /// level (MSL) altitude.
  final bool altitudeIsEllipsoidal;

  /// Horizontal accuracy radius in metres, when reported.
  final double? accuracyM;

  /// True when Android only granted approximate (coarse) location.
  final bool approximate;
}

/// Why an on-demand location lookup did not return a fix.
enum DeviceLocationFailureKind {
  permissionDenied,
  permissionPermanentlyDenied,
  serviceDisabled,
  timeout,
  unavailable,
  unsupported,
}

/// Outcome of a single [DeviceLocationService.currentPosition] call.
class DeviceLocationResult {
  const DeviceLocationResult.ok(DevicePosition this.position) : failure = null;

  const DeviceLocationResult.failed(DeviceLocationFailureKind this.failure)
    : position = null;

  final DevicePosition? position;
  final DeviceLocationFailureKind? failure;

  bool get isSuccess => position != null;
}

/// On-demand device GPS lookup. Coordinates are only requested when the user
/// explicitly asks and are never read in the background.
abstract class DeviceLocationService {
  /// Whether this platform supports on-demand GPS lookup (Android only).
  bool get isSupported;

  /// Checks whether location permission is already granted without prompting.
  Future<LocationPermissionState> checkPermission();

  /// Requests foreground location permission from the OS.
  Future<LocationPermissionState> requestPermission();

  /// Reads one current position fix, timing out after [timeout].
  Future<DeviceLocationResult> currentPosition({
    Duration timeout = const Duration(seconds: 15),
  });

  /// Opens the OS settings page for this app (used after permanent denial).
  Future<bool> openAppSettings();

  /// Opens the OS location-services settings page (used when GPS is off).
  Future<bool> openLocationSettings();
}

/// Android [DeviceLocationService] backed by `MainActivity`'s
/// `io.starnote/location` [MethodChannel].
class AndroidDeviceLocationService implements DeviceLocationService {
  const AndroidDeviceLocationService({
    MethodChannel? channel,
    this.supportedOverride,
  }) : _channel = channel ?? defaultChannel;

  static const MethodChannel defaultChannel = MethodChannel(
    'io.starnote/location',
  );

  final MethodChannel _channel;

  /// Optional test override for [isSupported].
  final bool? supportedOverride;

  @override
  bool get isSupported =>
      supportedOverride ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  @override
  Future<LocationPermissionState> checkPermission() async {
    if (!isSupported) {
      return LocationPermissionState.denied;
    }
    try {
      final String? raw = await _channel.invokeMethod<String>(
        'checkPermission',
      );
      return _parsePermission(raw);
    } on MissingPluginException {
      return LocationPermissionState.denied;
    } on PlatformException {
      return LocationPermissionState.denied;
    }
  }

  @override
  Future<LocationPermissionState> requestPermission() async {
    if (!isSupported) {
      return LocationPermissionState.denied;
    }
    try {
      final String? raw = await _channel.invokeMethod<String>(
        'requestPermission',
      );
      return _parsePermission(raw);
    } on MissingPluginException {
      return LocationPermissionState.denied;
    } on PlatformException {
      return LocationPermissionState.denied;
    }
  }

  @override
  Future<DeviceLocationResult> currentPosition({
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (!isSupported) {
      return const DeviceLocationResult.failed(
        DeviceLocationFailureKind.unsupported,
      );
    }
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMapMethod<Object?, Object?>(
            'getCurrentPosition',
            <String, Object>{'timeoutMs': timeout.inMilliseconds},
          );
      final DevicePosition? pos = _parsePosition(raw);
      if (pos == null) {
        return const DeviceLocationResult.failed(
          DeviceLocationFailureKind.unavailable,
        );
      }
      return DeviceLocationResult.ok(pos);
    } on MissingPluginException {
      return const DeviceLocationResult.failed(
        DeviceLocationFailureKind.unsupported,
      );
    } on PlatformException catch (e) {
      return DeviceLocationResult.failed(_mapPlatformError(e.code));
    }
  }

  @override
  Future<bool> openAppSettings() async {
    if (!isSupported) {
      return false;
    }
    try {
      final bool? opened = await _channel.invokeMethod<bool>('openAppSettings');
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    if (!isSupported) {
      return false;
    }
    try {
      final bool? opened = await _channel.invokeMethod<bool>(
        'openLocationSettings',
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static LocationPermissionState _parsePermission(String? raw) => switch (raw) {
    'granted' => LocationPermissionState.granted,
    'permanentlyDenied' => LocationPermissionState.permanentlyDenied,
    _ => LocationPermissionState.denied,
  };

  static DeviceLocationFailureKind _mapPlatformError(String code) =>
      switch (code) {
        'permission_denied' => DeviceLocationFailureKind.permissionDenied,
        'permission_permanently_denied' =>
          DeviceLocationFailureKind.permissionPermanentlyDenied,
        'service_disabled' => DeviceLocationFailureKind.serviceDisabled,
        'timeout' => DeviceLocationFailureKind.timeout,
        _ => DeviceLocationFailureKind.unavailable,
      };

  static DevicePosition? _parsePosition(Map<Object?, Object?>? raw) {
    if (raw == null) {
      return null;
    }
    final double? lat = _asFiniteDouble(raw['latitude']);
    final double? lon = _asFiniteDouble(raw['longitude']);
    if (lat == null ||
        lon == null ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      return null;
    }
    final double? rawAlt = _asFiniteDouble(raw['altitude']);
    final double? elevationM =
        rawAlt != null &&
            rawAlt >= ObservingSite.minElevationM &&
            rawAlt <= ObservingSite.maxElevationM
        ? rawAlt
        : null;
    final bool altitudeIsEllipsoidal =
        elevationM != null && raw['altitudeIsEllipsoidal'] == true;
    final double? rawAcc = _asFiniteDouble(raw['accuracy']);
    final double? accuracyM = rawAcc != null && rawAcc >= 0 ? rawAcc : null;
    final bool approximate = raw['approximate'] == true;
    return DevicePosition(
      latitudeDeg: lat,
      longitudeDeg: lon,
      elevationM: elevationM,
      altitudeIsEllipsoidal: altitudeIsEllipsoidal,
      accuracyM: accuracyM,
      approximate: approximate,
    );
  }

  static double? _asFiniteDouble(Object? value) {
    if (value is num) {
      final double d = value.toDouble();
      return d.isFinite ? d : null;
    }
    return null;
  }
}
