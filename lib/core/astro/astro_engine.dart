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
  static const int expectedNativeVersion = 4;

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

  /// First local solar eclipse visible from [observer] after [from].
  static LocalSolarEclipse searchLocalSolarEclipse(
    Observer observer,
    DateTime from,
  ) => _localSolarEclipse(observer, from, next: false);

  /// Next local solar eclipse for [observer] following a previous eclipse's
  /// peak time.
  static LocalSolarEclipse nextLocalSolarEclipse(
    Observer observer,
    DateTime previousPeak,
  ) => _localSolarEclipse(observer, previousPeak, next: true);

  static LocalSolarEclipse _localSolarEclipse(
    Observer o,
    DateTime from, {
    required bool next,
  }) {
    final Pointer<Double> out = malloc<Double>(12);
    try {
      _check(
        next ? 'nextLocalSolarEclipse' : 'searchLocalSolarEclipse',
        snSearchLocalSolarEclipse(
          utFromDateTime(from),
          o.latitudeDeg,
          o.longitudeDeg,
          o.elevationM,
          next ? 1 : 0,
          out,
        ),
      );
      final SolarEclipseKind kind = _eclipseKind(out[0].round());
      final bool hasCentral =
          kind == SolarEclipseKind.annular || kind == SolarEclipseKind.total;
      return LocalSolarEclipse(
        kind: kind,
        obscuration: out[1],
        partialBegin: SolarEclipseInstant(
          time: dateTimeFromUt(out[2]),
          sunAltitudeDeg: out[3],
        ),
        centralBegin: hasCentral
            ? SolarEclipseInstant(
                time: dateTimeFromUt(out[4]),
                sunAltitudeDeg: out[5],
              )
            : null,
        peak: SolarEclipseInstant(
          time: dateTimeFromUt(out[6]),
          sunAltitudeDeg: out[7],
        ),
        centralEnd: hasCentral
            ? SolarEclipseInstant(
                time: dateTimeFromUt(out[8]),
                sunAltitudeDeg: out[9],
              )
            : null,
        partialEnd: SolarEclipseInstant(
          time: dateTimeFromUt(out[10]),
          sunAltitudeDeg: out[11],
        ),
      );
    } finally {
      malloc.free(out);
    }
  }

  /// First global solar eclipse after [from].
  static GlobalSolarEclipse searchGlobalSolarEclipse(DateTime from) =>
      _globalSolarEclipse(from, next: false);

  /// Next global solar eclipse following a previous eclipse's peak time.
  static GlobalSolarEclipse nextGlobalSolarEclipse(DateTime previousPeak) =>
      _globalSolarEclipse(previousPeak, next: true);

  static GlobalSolarEclipse _globalSolarEclipse(
    DateTime from, {
    required bool next,
  }) {
    final Pointer<Double> out = malloc<Double>(6);
    try {
      _check(
        next ? 'nextGlobalSolarEclipse' : 'searchGlobalSolarEclipse',
        snSearchGlobalSolarEclipse(utFromDateTime(from), next ? 1 : 0, out),
      );
      final SolarEclipseKind kind = _eclipseKind(out[0].round());
      final bool hasCentral =
          kind == SolarEclipseKind.annular || kind == SolarEclipseKind.total;
      return GlobalSolarEclipse(
        kind: kind,
        obscuration: hasCentral ? out[1] : null,
        peak: dateTimeFromUt(out[2]),
        distanceKm: out[3],
        latitudeDeg: hasCentral ? out[4] : null,
        longitudeDeg: hasCentral ? out[5] : null,
      );
    } finally {
      malloc.free(out);
    }
  }

  /// First transit of [body] (must be [Body.mercury] or [Body.venus]) after
  /// [from].
  static PlanetaryTransit searchTransit(Body body, DateTime from) =>
      _transit(body, from, next: false);

  /// Next transit of [body] following a previous transit's peak time.
  static PlanetaryTransit nextTransit(Body body, DateTime previousPeak) =>
      _transit(body, previousPeak, next: true);

  static PlanetaryTransit _transit(
    Body body,
    DateTime from, {
    required bool next,
  }) {
    if (body != Body.mercury && body != Body.venus) {
      throw ArgumentError.value(
        body,
        'body',
        'transits only exist for Mercury and Venus',
      );
    }
    final Pointer<Double> out = malloc<Double>(4);
    try {
      _check(
        next ? 'nextTransit' : 'searchTransit',
        snSearchTransit(body.id, utFromDateTime(from), next ? 1 : 0, out),
      );
      return PlanetaryTransit(
        body: body,
        start: dateTimeFromUt(out[0]),
        peak: dateTimeFromUt(out[1]),
        finish: dateTimeFromUt(out[2]),
        separationArcmin: out[3],
      );
    } finally {
      malloc.free(out);
    }
  }

  static SolarEclipseKind _eclipseKind(int raw) => switch (raw) {
    2 => SolarEclipseKind.partial,
    3 => SolarEclipseKind.annular,
    4 => SolarEclipseKind.total,
    _ => throw AstroException('solarEclipseKind', raw),
  };

  static LunarEclipseKind _lunarEclipseKind(int raw) => switch (raw) {
    1 => LunarEclipseKind.penumbral,
    2 => LunarEclipseKind.partial,
    4 => LunarEclipseKind.total,
    _ => throw AstroException('lunarEclipseKind', raw),
  };

  /// Next greatest elongation of [body] ([Body.mercury] or [Body.venus]) after
  /// [from].
  static MaxElongation searchMaxElongation(Body body, DateTime from) {
    if (body != Body.mercury && body != Body.venus) {
      throw ArgumentError.value(
        body,
        'body',
        'maximum elongation only applies to Mercury and Venus',
      );
    }
    final Pointer<Double> out = malloc<Double>(4);
    try {
      _check(
        'searchMaxElongation',
        snSearchMaxElongation(body.id, utFromDateTime(from), out),
      );
      return MaxElongation(
        body: body,
        time: dateTimeFromUt(out[0]),
        side: out[1] >= 0.5 ? ElongationSide.eastern : ElongationSide.western,
        elongationDeg: out[2],
        eclipticSeparationDeg: out[3],
      );
    } finally {
      malloc.free(out);
    }
  }

  /// Next time the heliocentric ecliptic longitude of [body] relative to Earth
  /// reaches [targetRelLonDeg] (in `[0, 360)`).
  ///
  /// For superior planets (Mars through Pluto), `0` is opposition and `180` is
  /// conjunction.
  static DateTime searchRelativeLongitude(
    Body body,
    double targetRelLonDeg,
    DateTime from,
  ) {
    if (body == Body.sun || body == Body.moon) {
      throw ArgumentError.value(
        body,
        'body',
        'relative longitude search applies to planets only',
      );
    }
    final Pointer<Double> out = malloc<Double>();
    try {
      _check(
        'searchRelativeLongitude',
        snSearchRelativeLongitude(
          body.id,
          targetRelLonDeg,
          utFromDateTime(from),
          out,
        ),
      );
      return dateTimeFromUt(out.value);
    } finally {
      malloc.free(out);
    }
  }

  /// Next time the Sun's apparent ecliptic longitude reaches [targetLonDeg]
  /// within [limitDays] after [from], or `null` if it does not occur in that
  /// window.
  static DateTime? searchSunLongitude(
    double targetLonDeg,
    DateTime from, {
    double limitDays = 370,
  }) {
    final Pointer<Double> out = malloc<Double>();
    try {
      final int status = snSearchSunLongitude(
        targetLonDeg % 360,
        utFromDateTime(from),
        limitDays,
        out,
      );
      if (status == _searchFailure) {
        return null;
      }
      _check('searchSunLongitude', status);
      return dateTimeFromUt(out.value);
    } finally {
      malloc.free(out);
    }
  }

  /// First lunar eclipse after [from].
  static LunarEclipse searchLunarEclipse(DateTime from) =>
      _lunarEclipse(from, next: false);

  /// Next lunar eclipse following a previous eclipse's [previousPeak].
  static LunarEclipse nextLunarEclipse(DateTime previousPeak) =>
      _lunarEclipse(previousPeak, next: true);

  static LunarEclipse _lunarEclipse(DateTime from, {required bool next}) {
    final Pointer<Double> out = malloc<Double>(6);
    try {
      _check(
        next ? 'nextLunarEclipse' : 'searchLunarEclipse',
        snSearchLunarEclipse(utFromDateTime(from), next ? 1 : 0, out),
      );
      return LunarEclipse(
        kind: _lunarEclipseKind(out[0].round()),
        obscuration: out[1],
        peak: dateTimeFromUt(out[2]),
        penumbralSemiDurationMin: out[3],
        partialSemiDurationMin: out[4],
        totalSemiDurationMin: out[5],
      );
    } finally {
      malloc.free(out);
    }
  }

  /// Topocentric astrometric J2000 coordinates (no annual aberration) and
  /// topocentric distance in AU for [body]. Directly comparable with J2000
  /// catalogue star positions for lunar occultations.
  static AstrometricPosition j2000Astrometric(
    Body body,
    DateTime time,
    Observer observer,
  ) {
    final Pointer<Double> out = malloc<Double>(3);
    try {
      _check(
        'j2000Astrometric',
        snBodyJ2000Astrometric(
          body.id,
          utFromDateTime(time),
          observer.latitudeDeg,
          observer.longitudeDeg,
          observer.elevationM,
          out,
        ),
      );
      return AstrometricPosition(
        j2000: Equatorial(out[0], out[1]),
        distanceAu: out[2],
      );
    } finally {
      malloc.free(out);
    }
  }

  /// Astrometric vector (AU, J2000 equatorial) from [observer] to [body] as
  /// seen at [time], with the one-way light time.
  static ({Vector3 vector, Duration lightTime}) bodyVector(
    Body body,
    DateTime time,
    Observer observer,
  ) {
    final List<double> v = _doubles(
      'bodyVector',
      4,
      (Pointer<Double> out) => snBodyVector(
        body.id,
        utFromDateTime(time),
        observer.latitudeDeg,
        observer.longitudeDeg,
        observer.elevationM,
        out,
      ),
    );
    return (
      vector: Vector3(v[0], v[1], v[2]),
      lightTime: Duration(
        microseconds: (v[3] * Duration.microsecondsPerDay).round(),
      ),
    );
  }

  /// Heliocentric position (AU, J2000 equatorial) of [body] at [time].
  static Vector3 helioVector(Body body, DateTime time) {
    final List<double> v = _doubles(
      'helioVector',
      3,
      (Pointer<Double> out) =>
          snHelioVector(body.id, utFromDateTime(time), out),
    );
    return Vector3(v[0], v[1], v[2]);
  }

  /// IAU rotation axis of [body] at [time] (pass the light emission time).
  static RotationAxis rotationAxis(Body body, DateTime time) {
    final List<double> v = _doubles(
      'rotationAxis',
      5,
      (Pointer<Double> out) =>
          snRotationAxis(body.id, utFromDateTime(time), out),
    );
    return RotationAxis(
      north: Vector3(v[0], v[1], v[2]),
      spinDeg: v[3],
      ttDays: v[4],
    );
  }

  /// Io, Europa, Ganymede and Callisto relative to Jupiter's centre (AU,
  /// J2000 equatorial) at [time] (pass the light emission time).
  static List<Vector3> jupiterMoons(DateTime time) {
    final List<double> v = _doubles(
      'jupiterMoons',
      12,
      (Pointer<Double> out) => snJupiterMoons(utFromDateTime(time), out),
    );
    return <Vector3>[
      for (int i = 0; i < 12; i += 3) Vector3(v[i], v[i + 1], v[i + 2]),
    ];
  }

  static List<double> _doubles(
    String op,
    int count,
    int Function(Pointer<Double> out) call,
  ) {
    final Pointer<Double> out = malloc<Double>(count);
    try {
      _check(op, call(out));
      return List<double>.of(out.asTypedList(count));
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
