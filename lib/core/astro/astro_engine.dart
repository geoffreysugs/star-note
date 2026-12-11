import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'sn_astro_bindings.dart';
import 'types.dart';

/// Status code Astronomy Engine returns when a search finds no event in its
/// window (e.g. the Sun never sets during polar day).
const int _searchFailure = 6;

/// Thrown when the native engine reports an unexpected error.
class AstroException implements Exception {
  AstroException(this.operation, this.status);

  final String operation;
  final int status;

  @override
  String toString() => 'AstroException: $operation failed (status $status)';
}

/// Safe, typed access to Astronomy Engine.
///
/// All methods are synchronous and allocation-light, so they can run inside
/// an isolate for bulk work. Times go in and come out as UTC [DateTime]s.
abstract final class AstroEngine {
  /// Version of the native shim; bump together with sn_astro.c.
  static const int expectedNativeVersion = 1;

  static int get nativeVersion => snVersion();

  /// Position of a solar-system body seen by [observer] at [time].
  static BodyPosition position(
    Body body,
    DateTime time,
    Observer observer, {
    bool refraction = true,
  }) {
    final Pointer<Double> out = malloc<Double>(7);
    try {
      _check(
        'position',
        snBodyPosition(
          body.id,
          utFromDateTime(time),
          observer.latitudeDeg,
          observer.longitudeDeg,
          observer.elevationM,
          refraction ? 1 : 0,
          out,
        ),
      );
      return BodyPosition(
        horizontal: Horizontal(out[0], out[1]),
        ofDate: Equatorial(out[2], out[3]),
        distanceAu: out[4],
        j2000: Equatorial(out[5], out[6]),
      );
    } finally {
      malloc.free(out);
    }
  }

  /// Horizontal coordinates of fixed objects given in J2000 (catalogue)
  /// coordinates, all at the same [time].
  ///
  /// Returns parallel arrays of azimuth and altitude in degrees.
  static ({Float64List azimuthDeg, Float64List altitudeDeg}) fixedHorizon(
    Float64List raHours,
    Float64List decDeg,
    DateTime time,
    Observer observer, {
    bool refraction = true,
  }) {
    if (raHours.length != decDeg.length) {
      throw ArgumentError('raHours and decDeg must have the same length');
    }
    final int n = raHours.length;
    final Float64List az = Float64List(n);
    final Float64List alt = Float64List(n);
    if (n == 0) {
      return (azimuthDeg: az, altitudeDeg: alt);
    }
    final Pointer<Double> buf = malloc<Double>(4 * n);
    try {
      final Pointer<Double> ra = buf;
      final Pointer<Double> dec = buf + n;
      final Pointer<Double> outAz = buf + 2 * n;
      final Pointer<Double> outAlt = buf + 3 * n;
      ra.asTypedList(n).setAll(0, raHours);
      dec.asTypedList(n).setAll(0, decDeg);
      _check(
        'fixedHorizon',
        snFixedHorizonBatch(
          n,
          ra,
          dec,
          utFromDateTime(time),
          observer.latitudeDeg,
          observer.longitudeDeg,
          observer.elevationM,
          refraction ? 1 : 0,
          outAz,
          outAlt,
        ),
      );
      az.setAll(0, outAz.asTypedList(n));
      alt.setAll(0, outAlt.asTypedList(n));
      return (azimuthDeg: az, altitudeDeg: alt);
    } finally {
      malloc.free(buf);
    }
  }

  /// Next rise of [body] after [from], or `null` if it does not rise within
  /// [limitDays].
  static DateTime? nextRise(
    Body body,
    Observer observer,
    DateTime from, {
    double limitDays = 2,
  }) => _riseSet(body, observer, from, 1, limitDays);

  /// Next set of [body] after [from], or `null` if it does not set within
  /// [limitDays].
  static DateTime? nextSet(
    Body body,
    Observer observer,
    DateTime from, {
    double limitDays = 2,
  }) => _riseSet(body, observer, from, -1, limitDays);

  static DateTime? _riseSet(
    Body body,
    Observer o,
    DateTime from,
    int direction,
    double limitDays,
  ) {
    final Pointer<Double> out = malloc<Double>();
    try {
      final int status = snSearchRiseSet(
        body.id,
        o.latitudeDeg,
        o.longitudeDeg,
        o.elevationM,
        direction,
        utFromDateTime(from),
        limitDays,
        out,
      );
      if (status == _searchFailure) {
        return null;
      }
      _check('riseSet', status);
      return dateTimeFromUt(out.value);
    } finally {
      malloc.free(out);
    }
  }

  /// Next time the centre of [body] crosses the geometric (unrefracted)
  /// [altitudeDeg], going up when [ascending] is true. `null` if it does not
  /// happen within [limitDays].
  static DateTime? altitudeCrossing(
    Body body,
    Observer o,
    DateTime from,
    double altitudeDeg, {
    required bool ascending,
    double limitDays = 2,
  }) {
    final Pointer<Double> out = malloc<Double>();
    try {
      final int status = snSearchAltitude(
        body.id,
        o.latitudeDeg,
        o.longitudeDeg,
        o.elevationM,
        ascending ? 1 : -1,
        utFromDateTime(from),
        limitDays,
        altitudeDeg,
        out,
      );
      if (status == _searchFailure) {
        return null;
      }
      _check('altitudeCrossing', status);
      return dateTimeFromUt(out.value);
    } finally {
      malloc.free(out);
    }
  }

  /// Next upper culmination of [body] after [from].
  static Culmination nextCulmination(Body body, Observer o, DateTime from) =>
      _hourAngle(body, o, from, 0);

  /// Next lower culmination (hour angle 12h) of [body] after [from]. For the
  /// Sun this is solar midnight, the darkest moment of the night.
  static Culmination nextLowerCulmination(
    Body body,
    Observer o,
    DateTime from,
  ) => _hourAngle(body, o, from, 12);

  static Culmination _hourAngle(
    Body body,
    Observer o,
    DateTime from,
    double hourAngle,
  ) {
    final Pointer<Double> out = malloc<Double>(3);
    try {
      _check(
        'culmination',
        snSearchHourAngle(
          body.id,
          o.latitudeDeg,
          o.longitudeDeg,
          o.elevationM,
          hourAngle,
          utFromDateTime(from),
          1,
          out,
        ),
      );
      return Culmination(dateTimeFromUt(out[0]), Horizontal(out[2], out[1]));
    } finally {
      malloc.free(out);
    }
  }

  /// Moon phase angle in degrees: 0 new, 90 first quarter, 180 full,
  /// 270 last quarter.
  static double moonPhaseDeg(DateTime time) {
    final Pointer<Double> out = malloc<Double>();
    try {
      _check('moonPhase', snMoonPhase(utFromDateTime(time), out));
      return out.value;
    } finally {
      malloc.free(out);
    }
  }

  /// Magnitude and phase of [body] at [time].
  static Illumination illumination(Body body, DateTime time) {
    final Pointer<Double> out = malloc<Double>(4);
    try {
      _check(
        'illumination',
        snIllumination(body.id, utFromDateTime(time), out),
      );
      return Illumination(
        magnitude: out[0],
        phaseAngleDeg: out[1],
        illuminatedFraction: out[2],
      );
    } finally {
      malloc.free(out);
    }
  }

  /// Next principal lunar phase after [from]: quarter 0 new, 1 first
  /// quarter, 2 full, 3 last quarter.
  static ({int quarter, DateTime time}) nextMoonQuarter(DateTime from) {
    final Pointer<Double> out = malloc<Double>(2);
    try {
      _check('moonQuarter', snSearchMoonQuarter(utFromDateTime(from), out));
      return (quarter: out[0].round(), time: dateTimeFromUt(out[1]));
    } finally {
      malloc.free(out);
    }
  }

  static void _check(String op, int status) {
    if (status != 0) {
      throw AstroException(op, status);
    }
  }
}
