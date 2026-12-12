// Sky surface brightness in the direction of a target: the dark sky
// (natural + light pollution), scattered moonlight and twilight, summed as
// luminance.
//
// Moonlight follows Krisciunas & Schaefer (1991, PASP 103, 1033), "A model of
// the brightness of moonlight", V band. Twilight is a project approximation
// (see [twilightZenithMpsas]).

import 'dart:math' as math;

import 'sky_brightness.dart';

/// Typical V-band extinction coefficient at a lowland site, mag per air mass.
/// Krisciunas & Schaefer used 0.172 for Mauna Kea; lowland sites with more
/// aerosol run 0.2–0.3.
const double defaultExtinctionK = 0.20;

/// Where the Moon is, as seen by the observer, for the scattered-light model.
class MoonGeometry {
  const MoonGeometry({
    required this.altitudeDeg,
    required this.phaseAngleDeg,
    required this.separationDeg,
  });

  /// Apparent altitude of the Moon. Below 0 it contributes nothing.
  final double altitudeDeg;

  /// Sun–Moon phase angle as seen from the Moon (Krisciunas & Schaefer α):
  /// 0 at full Moon, 180 at new Moon. Use [fromElongationPhase] to convert the
  /// 0..360 phase of [MoonState.phaseAngleDeg].
  final double phaseAngleDeg;

  /// Angular distance from the Moon to the target.
  final double separationDeg;

  /// Converts the ecliptic-longitude phase used by MoonState (0 new,
  /// 180 full, 360 new) to the K&S phase angle (0 full, 180 new).
  static double fromElongationPhase(double phaseDeg) {
    final double p = phaseDeg % 360;
    return (180 - p).abs();
  }
}

/// Sky brightness toward a target and what it is made of.
class SkyAtTarget {
  const SkyAtTarget({
    required this.darkNl,
    required this.moonNl,
    required this.twilightNl,
  });

  /// Natural sky plus light pollution, nanolamberts.
  final double darkNl;

  /// Scattered moonlight, nanolamberts.
  final double moonNl;

  /// Twilight, nanolamberts.
  final double twilightNl;

  double get totalNl => darkNl + moonNl + twilightNl;

  /// Total sky surface brightness, mag/arcsec² (larger is darker).
  double get mpsas => SkyModel.nlToMpsas(totalNl);
}

/// The sky brightness model.
abstract final class SkyModel {
  /// Air mass for the scattering model, K&S eq. 3:
  /// X = (1 − 0.96 sin²Z)^−½. Finite at the horizon (≈ 5), unlike the
  /// Kasten–Young air mass used for extinction of a star's light.
  static double scatteringAirmass(double altitudeDeg) {
    final double z = (90 - altitudeDeg.clamp(0, 90)) * math.pi / 180;
    final double s = math.sin(z);
    return 1 / math.sqrt(1 - 0.96 * s * s);
  }

  /// mag/arcsec² → nanolamberts, K&S eq. 1: B = 34.08 exp(20.7233 − 0.92104 V).
  static double mpsasToNl(double mpsas) =>
      34.08 * math.exp(20.7233 - 0.92104 * mpsas);

  /// Inverse of [mpsasToNl].
  static double nlToMpsas(double nl) =>
      (20.7233 - math.log(nl / 34.08)) / 0.92104;

  /// Moonlight scattered into the line of sight, nanolamberts (K&S eqs. 15,
  /// 20, 21). Zero when the Moon is below the horizon or the target is.
  ///
  /// The scattering function is fitted for separations ≥ 10°; closer than
  /// that the value at 10° is used, an underestimate the caller should treat
  /// as "inside the Moon's glare".
  static double moonlightNl({
    required MoonGeometry moon,
    required double targetAltitudeDeg,
    double extinctionK = defaultExtinctionK,
  }) {
    if (moon.altitudeDeg <= 0 || targetAltitudeDeg <= 0) return 0;
    final double alpha = moon.phaseAngleDeg.abs().clamp(0, 180).toDouble();
    // Illuminance of the Moon outside the atmosphere, K&S eq. 20.
    final double iStar = math
        .pow(
          10,
          -0.4 * (3.84 + 0.026 * alpha + 4e-9 * math.pow(alpha, 4)),
        )
        .toDouble();
    final double rho = math.max(10, moon.separationDeg);
    final double cosRho = math.cos(rho * math.pi / 180);
    // Scattering function: Rayleigh + Mie terms, K&S eq. 21.
    final double f =
        math.pow(10, 5.36).toDouble() * (1.06 + cosRho * cosRho) +
        math.pow(10, 6.15 - rho / 40).toDouble();
    final double xMoon = scatteringAirmass(moon.altitudeDeg);
    final double xTarget = scatteringAirmass(targetAltitudeDeg);
    return f *
        iStar *
        math.pow(10, -0.4 * extinctionK * xMoon) *
        (1 - math.pow(10, -0.4 * extinctionK * xTarget));
  }

  /// Dark-sky brightness toward a target at [altitudeDeg], given the zenith
  /// value: K&S eq. 2, B(Z) = B_zen · 10^(−0.4k(X−1)) · X. Light domes on the
  /// horizon are not modelled.
  static double darkSkyNl({
    required double zenithMpsas,
    required double altitudeDeg,
    double extinctionK = defaultExtinctionK,
  }) {
    final double x = scatteringAirmass(altitudeDeg);
    return mpsasToNl(zenithMpsas) *
        math.pow(10, -0.4 * extinctionK * (x - 1)) *
        x;
  }

  /// Zenith twilight brightness, mag/arcsec², for a Sun at [sunAltitudeDeg];
  /// `null` once the Sun is 18° or more below the horizon.
  ///
  /// Project approximation, not a fitted model: linear in magnitude through
  /// 8.0 at sunset, 12.0 at the end of civil twilight and 23.5 at −18°, where
  /// it is ~1.5 mag fainter than a natural dark sky and so adds almost
  /// nothing. Daytime is held at 4.0 (a clear blue sky away from the Sun).
  /// To be replaced by a measured profile when the solar module needs it.
  static double? twilightZenithMpsas(double sunAltitudeDeg) {
    final double h = sunAltitudeDeg;
    if (h <= -18) return null;
    if (h >= 6) return 4.0;
    if (h >= 0) return 8.0 - h * (4.0 / 6);
    if (h >= -6) return 8.0 + (-h) * (4.0 / 6);
    return 12.0 + (-h - 6) * (11.5 / 12);
  }

  /// Sky brightness toward a target.
  static SkyAtTarget atTarget({
    required SkyBrightness darkSky,
    required double targetAltitudeDeg,
    required double sunAltitudeDeg,
    MoonGeometry? moon,
    double extinctionK = defaultExtinctionK,
  }) {
    final double? tw = twilightZenithMpsas(sunAltitudeDeg);
    return SkyAtTarget(
      darkNl: darkSkyNl(
        zenithMpsas: darkSky.mpsas,
        altitudeDeg: targetAltitudeDeg,
        extinctionK: extinctionK,
      ),
      moonNl: moon == null
          ? 0
          : moonlightNl(
              moon: moon,
              targetAltitudeDeg: targetAltitudeDeg,
              extinctionK: extinctionK,
            ),
      twilightNl: tw == null ? 0 : mpsasToNl(tw),
    );
  }
}
