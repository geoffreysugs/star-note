/// Raw FFI bindings to native/astronomy/sn_astro.c.
///
/// The shared library is compiled and bundled by hook/build.dart under this
/// library's asset id. Use [AstroEngine] instead of calling these directly.
@DefaultAsset('package:star_note/core/astro/sn_astro_bindings.dart')
library;

import 'dart:ffi';

@Native<Int32 Function()>(symbol: 'sn_version', isLeaf: true)
external int snVersion();

@Native<
  Int32 Function(Int32, Double, Double, Double, Double, Int32, Pointer<Double>)
>(symbol: 'sn_body_position', isLeaf: true)
external int snBodyPosition(
  int body,
  double ut,
  double lat,
  double lon,
  double elev,
  int refraction,
  Pointer<Double> out,
);

@Native<
  Int32 Function(
    Int32,
    Pointer<Double>,
    Pointer<Double>,
    Double,
    Double,
    Double,
    Double,
    Int32,
    Pointer<Double>,
    Pointer<Double>,
  )
>(symbol: 'sn_fixed_horizon_batch', isLeaf: true)
external int snFixedHorizonBatch(
  int count,
  Pointer<Double> raHours,
  Pointer<Double> decDeg,
  double ut,
  double lat,
  double lon,
  double elev,
  int refraction,
  Pointer<Double> outAz,
  Pointer<Double> outAlt,
);

@Native<
  Int32 Function(
    Int32,
    Double,
    Double,
    Double,
    Int32,
    Double,
    Double,
    Pointer<Double>,
  )
>(symbol: 'sn_search_rise_set', isLeaf: true)
external int snSearchRiseSet(
  int body,
  double lat,
  double lon,
  double elev,
  int direction,
  double utStart,
  double limitDays,
  Pointer<Double> outUt,
);

@Native<
  Int32 Function(
    Int32,
    Double,
    Double,
    Double,
    Int32,
    Double,
    Double,
    Double,
    Pointer<Double>,
  )
>(symbol: 'sn_search_altitude', isLeaf: true)
external int snSearchAltitude(
  int body,
  double lat,
  double lon,
  double elev,
  int direction,
  double utStart,
  double limitDays,
  double altitudeDeg,
  Pointer<Double> outUt,
);

@Native<
  Int32 Function(
    Int32,
    Double,
    Double,
    Double,
    Double,
    Double,
    Int32,
    Pointer<Double>,
  )
>(symbol: 'sn_search_hour_angle', isLeaf: true)
external int snSearchHourAngle(
  int body,
  double lat,
  double lon,
  double elev,
  double hourAngle,
  double utStart,
  int direction,
  Pointer<Double> out,
);

@Native<Int32 Function(Double, Pointer<Double>)>(
  symbol: 'sn_moon_phase',
  isLeaf: true,
)
external int snMoonPhase(double ut, Pointer<Double> outDeg);

@Native<Int32 Function(Int32, Double, Pointer<Double>)>(
  symbol: 'sn_illumination',
  isLeaf: true,
)
external int snIllumination(int body, double ut, Pointer<Double> out);

@Native<Int32 Function(Double, Pointer<Double>)>(
  symbol: 'sn_search_moon_quarter',
  isLeaf: true,
)
external int snSearchMoonQuarter(double ut, Pointer<Double> out);

@Native<Int32 Function(Double, Double, Double, Double, Int32, Pointer<Double>)>(
  symbol: 'sn_search_local_solar_eclipse',
  isLeaf: true,
)
external int snSearchLocalSolarEclipse(
  double utStart,
  double lat,
  double lon,
  double elev,
  int next,
  Pointer<Double> out,
);

@Native<Int32 Function(Double, Int32, Pointer<Double>)>(
  symbol: 'sn_search_global_solar_eclipse',
  isLeaf: true,
)
external int snSearchGlobalSolarEclipse(
  double utStart,
  int next,
  Pointer<Double> out,
);

@Native<Int32 Function(Int32, Double, Int32, Pointer<Double>)>(
  symbol: 'sn_search_transit',
  isLeaf: true,
)
external int snSearchTransit(
  int body,
  double utStart,
  int next,
  Pointer<Double> out,
);

@Native<Int32 Function(Int32, Double, Pointer<Double>)>(
  symbol: 'sn_search_max_elongation',
  isLeaf: true,
)
external int snSearchMaxElongation(
  int body,
  double utStart,
  Pointer<Double> out,
);

@Native<Int32 Function(Int32, Double, Double, Pointer<Double>)>(
  symbol: 'sn_search_relative_longitude',
  isLeaf: true,
)
external int snSearchRelativeLongitude(
  int body,
  double targetRelLon,
  double utStart,
  Pointer<Double> outUt,
);

@Native<Int32 Function(Double, Double, Double, Pointer<Double>)>(
  symbol: 'sn_search_sun_longitude',
  isLeaf: true,
)
external int snSearchSunLongitude(
  double targetLon,
  double utStart,
  double limitDays,
  Pointer<Double> outUt,
);

@Native<Int32 Function(Double, Int32, Pointer<Double>)>(
  symbol: 'sn_search_lunar_eclipse',
  isLeaf: true,
)
external int snSearchLunarEclipse(
  double utStart,
  int next,
  Pointer<Double> out,
);

@Native<Int32 Function(Int32, Double, Double, Double, Double, Pointer<Double>)>(
  symbol: 'sn_body_j2000_astrometric',
  isLeaf: true,
)
external int snBodyJ2000Astrometric(
  int body,
  double ut,
  double lat,
  double lon,
  double elev,
  Pointer<Double> out,
);

@Native<Int32 Function(Int32, Double, Double, Double, Double, Pointer<Double>)>(
  symbol: 'sn_body_vector',
  isLeaf: true,
)
external int snBodyVector(
  int body,
  double ut,
  double lat,
  double lon,
  double elev,
  Pointer<Double> out,
);

@Native<Int32 Function(Int32, Double, Pointer<Double>)>(
  symbol: 'sn_helio_vector',
  isLeaf: true,
)
external int snHelioVector(int body, double ut, Pointer<Double> out);

@Native<Int32 Function(Int32, Double, Pointer<Double>)>(
  symbol: 'sn_rotation_axis',
  isLeaf: true,
)
external int snRotationAxis(int body, double ut, Pointer<Double> out);

@Native<Int32 Function(Double, Pointer<Double>)>(
  symbol: 'sn_jupiter_moons',
  isLeaf: true,
)
external int snJupiterMoons(double ut, Pointer<Double> out);
