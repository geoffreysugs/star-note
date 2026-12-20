import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

/// Reported calibration accuracy of the device orientation sensor.
enum OrientationAccuracy {
  /// Magnetometer or fused sensor readings are unreliable; prompt calibration.
  unreliable,

  /// Low accuracy; headings may drift noticeably.
  low,

  /// Moderate accuracy.
  medium,

  /// High accuracy.
  high,

  /// Platform did not report an accuracy level.
  unknown;

  static OrientationAccuracy fromAndroidAccuracy(int? value) => switch (value) {
    -1 => OrientationAccuracy.unknown,
    0 => OrientationAccuracy.unreliable,
    1 => OrientationAccuracy.low,
    2 => OrientationAccuracy.medium,
    3 => OrientationAccuracy.high,
    _ => OrientationAccuracy.unknown,
  };

  bool get needsCalibration =>
      this == OrientationAccuracy.unreliable || this == OrientationAccuracy.low;
}

/// Hardware/software source producing an [OrientationReading].
enum OrientationSensorSource {
  /// Android fused `TYPE_ROTATION_VECTOR` (gyroscope + accel + magnetometer).
  rotationVector,

  /// Android `TYPE_GEOMAGNETIC_ROTATION_VECTOR` (accel + magnetometer, no gyro).
  geomagneticRotationVector,

  /// Android raw `TYPE_ACCELEROMETER` + `TYPE_MAGNETIC_FIELD` fallback.
  accelMagnetometer,

  /// Manually set or simulated orientation (e.g. desktop preview or tests).
  simulated;

  static OrientationSensorSource fromName(String? raw) => switch (raw) {
    'rotation_vector' => OrientationSensorSource.rotationVector,
    'geomagnetic_rotation_vector' =>
      OrientationSensorSource.geomagneticRotationVector,
    'accel_magnetometer' => OrientationSensorSource.accelMagnetometer,
    'simulated' => OrientationSensorSource.simulated,
    _ => OrientationSensorSource.rotationVector,
  };
}

/// Immutable 3D unit vector in East-North-Up (ENU) world coordinates.
class EnuVector {
  const EnuVector(this.east, this.north, this.up);

  /// Converts horizontal coordinates (degrees) to a unit ENU vector.
  ///
  /// Azimuth 0° is North, 90° is East, 180° is South, 270° is West.
  /// Altitude 0° is horizon, +90° is zenith, -90° is nadir.
  factory EnuVector.fromHorizontal({
    required double azimuthDeg,
    required double altitudeDeg,
  }) {
    final double az = azimuthDeg * math.pi / 180.0;
    final double alt = altitudeDeg * math.pi / 180.0;
    final double cosAlt = math.cos(alt);
    return EnuVector(
      cosAlt * math.sin(az),
      cosAlt * math.cos(az),
      math.sin(alt),
    );
  }

  final double east;
  final double north;
  final double up;

  double dot(EnuVector other) =>
      east * other.east + north * other.north + up * other.up;

  EnuVector cross(EnuVector other) => EnuVector(
    north * other.up - up * other.north,
    up * other.east - east * other.up,
    east * other.north - north * other.east,
  );

  double get length => math.sqrt(east * east + north * north + up * up);

  EnuVector normalized() {
    final double len = length;
    if (len < 1e-12) {
      return const EnuVector(0, 1, 0);
    }
    return EnuVector(east / len, north / len, up / len);
  }

  /// Azimuth in degrees normalized to `[0, 360)`.
  double get azimuthDeg {
    final double deg = math.atan2(east, north) * 180.0 / math.pi;
    return SkyPointerMath.normalizeAzimuth(deg);
  }

  /// Altitude in degrees clamped to `[-90, 90]`.
  double get altitudeDeg {
    final double clamped = up.clamp(-1.0, 1.0);
    return math.asin(clamped) * 180.0 / math.pi;
  }
}

/// One orientation snapshot mapping phone device axes to world ENU axes.
///
/// Device frame (portrait natural):
/// - `+X`: right edge of screen
/// - `+Y`: top edge of screen
/// - `+Z`: out of the screen toward the observer
/// - `-Z`: out the back of the phone toward the sky
class OrientationReading {
  const OrientationReading({
    required this.rotationMatrix,
    required this.accuracy,
    required this.source,
    required this.timestampMs,
    this.declinationDeg,
  }) : assert(rotationMatrix.length == 9);

  /// Builds a level, zero-roll reading aiming the back of the phone at
  /// `(azimuthDeg, altitudeDeg)`.
  factory OrientationReading.fromAim({
    required double azimuthDeg,
    required double altitudeDeg,
    OrientationAccuracy accuracy = OrientationAccuracy.high,
    OrientationSensorSource source = OrientationSensorSource.simulated,
    int timestampMs = 0,
    double? declinationDeg,
  }) {
    final EnuVector aim = EnuVector.fromHorizontal(
      azimuthDeg: azimuthDeg,
      altitudeDeg: altitudeDeg,
    );
    final EnuVector zAxis = EnuVector(-aim.east, -aim.north, -aim.up);
    final EnuVector rawRight = aim.cross(const EnuVector(0, 0, 1));
    final EnuVector right = rawRight.length > 1e-6
        ? rawRight.normalized()
        : EnuVector(
            math.cos(azimuthDeg * math.pi / 180.0),
            -math.sin(azimuthDeg * math.pi / 180.0),
            0,
          );
    final EnuVector screenUp = zAxis.cross(right).normalized();

    return OrientationReading(
      rotationMatrix: <double>[
        right.east,
        screenUp.east,
        zAxis.east,
        right.north,
        screenUp.north,
        zAxis.north,
        right.up,
        screenUp.up,
        zAxis.up,
      ],
      accuracy: accuracy,
      source: source,
      timestampMs: timestampMs,
      declinationDeg: declinationDeg,
    );
  }

  /// Row-major 3×3 matrix transforming device vectors to world ENU vectors.
  final List<double> rotationMatrix;

  final OrientationAccuracy accuracy;
  final OrientationSensorSource source;
  final int timestampMs;

  /// Local magnetic declination in degrees (east positive) that was applied to
  /// convert this reading from magnetic north to true north, or `null` when no
  /// declination correction was supplied.
  final double? declinationDeg;

  /// Back-camera aiming direction (`-Z` device axis) in world ENU.
  EnuVector get aimVector => EnuVector(
    -rotationMatrix[2],
    -rotationMatrix[5],
    -rotationMatrix[8],
  ).normalized();

  /// Screen right edge (`+X` device axis) in world ENU.
  EnuVector get screenRightVector => EnuVector(
    rotationMatrix[0],
    rotationMatrix[3],
    rotationMatrix[6],
  ).normalized();

  /// Screen top edge (`+Y` device axis) in world ENU.
  EnuVector get screenUpVector => EnuVector(
    rotationMatrix[1],
    rotationMatrix[4],
    rotationMatrix[7],
  ).normalized();

  /// Azimuth the phone back is pointing toward, `[0, 360)` (true north when
  /// [declinationDeg] has been applied).
  double get azimuthDeg => aimVector.azimuthDeg;

  /// Altitude above horizon the phone back is pointing toward, `[-90, 90]`.
  double get altitudeDeg => aimVector.altitudeDeg;

  /// Returns a copy of this reading rotated around the Up axis from magnetic
  /// north to true north by [declinationDeg] (east positive).
  OrientationReading withDeclination(double declinationDeg) {
    if (!declinationDeg.isFinite) {
      return this;
    }
    return OrientationReading(
      rotationMatrix: SkyPointerMath.applyDeclination(
        rotationMatrix,
        declinationDeg,
      ),
      accuracy: accuracy,
      source: source,
      timestampMs: timestampMs,
      declinationDeg: declinationDeg,
    );
  }

  /// Smoothly blends this reading toward [next] with factor [alpha] in `(0, 1]`.
  OrientationReading smoothedToward(OrientationReading next, double alpha) {
    final double t = alpha.clamp(0.0, 1.0);
    final List<double> blended = List<double>.generate(
      9,
      (int i) => rotationMatrix[i] * (1.0 - t) + next.rotationMatrix[i] * t,
      growable: false,
    );
    // Re-orthonormalize columns so the matrix remains a pure rotation.
    final EnuVector right = EnuVector(
      blended[0],
      blended[3],
      blended[6],
    ).normalized();
    final EnuVector rawZ = EnuVector(blended[2], blended[5], blended[8]);
    final EnuVector up = rawZ.cross(right).normalized();
    final EnuVector z = right.cross(up).normalized();
    return OrientationReading(
      rotationMatrix: <double>[
        right.east,
        up.east,
        z.east,
        right.north,
        up.north,
        z.north,
        right.up,
        up.up,
        z.up,
      ],
      accuracy: next.accuracy,
      source: next.source,
      timestampMs: next.timestampMs,
      declinationDeg: next.declinationDeg,
    );
  }
}

/// Pure-math guidance result comparing phone aim against a sky target.
class SkyPointerGuidance {
  const SkyPointerGuidance({
    required this.separationDeg,
    required this.screenArrowAngleRad,
    required this.deltaAzimuthDeg,
    required this.deltaAltitudeDeg,
    required this.isOnTarget,
    required this.isBehindObserver,
  });

  /// Great-circle angular distance between phone aim and target (`0..180°`).
  final double separationDeg;

  /// Clockwise angle on screen in radians where `0` is straight up,
  /// `+pi/2` is right, `pi` is down, and `-pi/2` is left.
  final double screenArrowAngleRad;

  /// Shortest signed azimuth delta (`targetAz - aimAz`) in `[-180, 180]`.
  final double deltaAzimuthDeg;

  /// Altitude delta (`targetAlt - aimAlt`) in degrees.
  final double deltaAltitudeDeg;

  /// True when [separationDeg] is within the lock-on tolerance.
  final bool isOnTarget;

  /// True when the target is in the hemisphere behind the phone back (> 90°).
  final bool isBehindObserver;
}

/// Pure spherical geometry helpers for the sky pointer.
abstract final class SkyPointerMath {
  /// Default lock-on threshold in degrees.
  static const double onTargetThresholdDeg = 5.0;

  /// Normalizes any angle in degrees into `[0, 360)`.
  static double normalizeAzimuth(double degrees) {
    final double wrapped = degrees % 360.0;
    return wrapped < 0 ? wrapped + 360.0 : wrapped;
  }

  /// Shortest signed angular difference `(toDeg - fromDeg)` in `[-180, 180]`.
  static double shortestDeltaAzimuth(double fromDeg, double toDeg) {
    final double raw = (toDeg - fromDeg + 540.0) % 360.0;
    return raw - 180.0;
  }

  /// Computes great-circle angular separation between two horizontal coords.
  static double angularSeparationDeg({
    required double az1Deg,
    required double alt1Deg,
    required double az2Deg,
    required double alt2Deg,
  }) {
    final EnuVector a = EnuVector.fromHorizontal(
      azimuthDeg: az1Deg,
      altitudeDeg: alt1Deg,
    );
    final EnuVector b = EnuVector.fromHorizontal(
      azimuthDeg: az2Deg,
      altitudeDeg: alt2Deg,
    );
    return math.acos(a.dot(b).clamp(-1.0, 1.0)) * 180.0 / math.pi;
  }

  /// Rotates a row-major 3×3 device-to-ENU rotation matrix around the Up axis
  /// by [declinationDeg] (east positive) so magnetic north becomes true north.
  ///
  /// For each column `(E, N, U)`:
  /// `E' = E·cos(D) + N·sin(D)`, `N' = N·cos(D) − E·sin(D)`, `U' = U`,
  /// increasing azimuth by `D` (`trueAz = magneticAz + D`).
  static List<double> applyDeclination(
    List<double> rotationMatrix,
    double declinationDeg,
  ) {
    assert(rotationMatrix.length == 9);
    if (!declinationDeg.isFinite || declinationDeg == 0.0) {
      return List<double>.of(rotationMatrix, growable: false);
    }
    final double rad = declinationDeg * math.pi / 180.0;
    final double cosD = math.cos(rad);
    final double sinD = math.sin(rad);
    return <double>[
      rotationMatrix[0] * cosD + rotationMatrix[3] * sinD,
      rotationMatrix[1] * cosD + rotationMatrix[4] * sinD,
      rotationMatrix[2] * cosD + rotationMatrix[5] * sinD,
      rotationMatrix[3] * cosD - rotationMatrix[0] * sinD,
      rotationMatrix[4] * cosD - rotationMatrix[1] * sinD,
      rotationMatrix[5] * cosD - rotationMatrix[2] * sinD,
      rotationMatrix[6],
      rotationMatrix[7],
      rotationMatrix[8],
    ];
  }

  /// Projects a sky target at `(targetAzimuthDeg, targetAltitudeDeg)` onto the
  /// phone screen plane described by [reading].
  static SkyPointerGuidance computeGuidance({
    required OrientationReading reading,
    required double targetAzimuthDeg,
    required double targetAltitudeDeg,
    double onTargetDeg = onTargetThresholdDeg,
  }) {
    final EnuVector aim = reading.aimVector;
    final EnuVector target = EnuVector.fromHorizontal(
      azimuthDeg: targetAzimuthDeg,
      altitudeDeg: targetAltitudeDeg,
    );

    final double forwardDot = aim.dot(target).clamp(-1.0, 1.0);
    final double separationDeg = math.acos(forwardDot) * 180.0 / math.pi;

    final double screenX = target.dot(reading.screenRightVector);
    final double screenY = target.dot(reading.screenUpVector);
    final double arrowAngleRad = (screenX.abs() < 1e-6 && screenY.abs() < 1e-6)
        ? (forwardDot < 0 ? math.pi : 0.0)
        : math.atan2(screenX, screenY);

    return SkyPointerGuidance(
      separationDeg: separationDeg,
      screenArrowAngleRad: arrowAngleRad,
      deltaAzimuthDeg: shortestDeltaAzimuth(aim.azimuthDeg, targetAzimuthDeg),
      deltaAltitudeDeg: targetAltitudeDeg - aim.altitudeDeg,
      isOnTarget: separationDeg <= onTargetDeg,
      isBehindObserver: forwardDot < 0,
    );
  }
}

/// Abstract stream of device orientation readings for sky pointing.
abstract class OrientationSensor {
  /// Whether this device/platform provides live orientation sensor updates.
  bool get isSupported;

  /// Broadcast stream of fused orientation snapshots.
  ///
  /// When [latitudeDeg] and [longitudeDeg] are provided, platform sensors use
  /// them to compute local magnetic declination so readings are referenced to
  /// true north.
  Stream<OrientationReading> readings({
    double? latitudeDeg,
    double? longitudeDeg,
    double elevationM = 0.0,
  });
}

/// Fallback sensor implementation for platforms without gyro/compass (e.g. Windows).
class UnsupportedOrientationSensor implements OrientationSensor {
  const UnsupportedOrientationSensor();

  @override
  bool get isSupported => false;

  @override
  Stream<OrientationReading> readings({
    double? latitudeDeg,
    double? longitudeDeg,
    double elevationM = 0.0,
  }) => const Stream<OrientationReading>.empty();
}

/// Android [OrientationSensor] backed by `MainActivity`'s
/// `io.starnote/orientation` [EventChannel].
class AndroidOrientationSensor implements OrientationSensor {
  AndroidOrientationSensor({EventChannel? channel, this.supportedOverride})
    : _channel = channel ?? defaultChannel;

  static const EventChannel defaultChannel = EventChannel(
    'io.starnote/orientation',
  );

  final EventChannel _channel;

  /// Optional test override for [isSupported].
  final bool? supportedOverride;

  @override
  bool get isSupported =>
      supportedOverride ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  @override
  Stream<OrientationReading> readings({
    double? latitudeDeg,
    double? longitudeDeg,
    double elevationM = 0.0,
  }) {
    if (!isSupported) {
      return const Stream<OrientationReading>.empty();
    }
    final Map<String, Object?>? args =
        (latitudeDeg != null &&
            longitudeDeg != null &&
            latitudeDeg.isFinite &&
            longitudeDeg.isFinite)
        ? <String, Object?>{
            'latitudeDeg': latitudeDeg,
            'longitudeDeg': longitudeDeg,
            'elevationM': elevationM.isFinite ? elevationM : 0.0,
          }
        : null;
    return _channel
        .receiveBroadcastStream(args)
        .map(parseEvent)
        .where((OrientationReading? r) => r != null)
        .cast<OrientationReading>();
  }

  /// Parses one raw platform event map into an [OrientationReading].
  ///
  /// When `declinationDeg` is present and finite, the rotation matrix is
  /// rotated around Up from magnetic north to true north. Returns `null` when
  /// malformed so transient corrupt events never break the live UI stream.
  static OrientationReading? parseEvent(Object? event) {
    if (event is! Map<Object?, Object?>) {
      return null;
    }
    final Object? rawMatrix = event['matrix'];
    if (rawMatrix is! List<Object?> || rawMatrix.length != 9) {
      return null;
    }
    final List<double> matrix = <double>[];
    for (final Object? item in rawMatrix) {
      if (item is! num || !item.toDouble().isFinite) {
        return null;
      }
      matrix.add(item.toDouble());
    }
    final Object? rawAccuracy = event['accuracy'];
    final int? accuracyInt = rawAccuracy is num ? rawAccuracy.toInt() : null;
    final Object? rawSource = event['source'];
    final String? sourceStr = rawSource is String ? rawSource : null;
    final Object? rawTimestamp = event['timestampMs'];
    final int timestampMs = rawTimestamp is num ? rawTimestamp.toInt() : 0;
    final Object? rawDeclination = event['declinationDeg'];
    final double? declinationDeg =
        rawDeclination is num && rawDeclination.toDouble().isFinite
        ? rawDeclination.toDouble()
        : null;
    final List<double> correctedMatrix = declinationDeg != null
        ? SkyPointerMath.applyDeclination(matrix, declinationDeg)
        : matrix;

    return OrientationReading(
      rotationMatrix: correctedMatrix,
      accuracy: OrientationAccuracy.fromAndroidAccuracy(accuracyInt),
      source: OrientationSensorSource.fromName(sourceStr),
      timestampMs: timestampMs,
      declinationDeg: declinationDeg,
    );
  }
}
