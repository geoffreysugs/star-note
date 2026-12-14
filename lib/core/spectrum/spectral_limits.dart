// Spectroscopic limiting magnitude estimation based on equipment aperture,
// spectrograph resolution (R≈100 transmission grating vs R≈1000+ slit
// spectrograph), sky brightness, and target altitude.
//
// See docs/data/SPECTRUM.md for the physical model and anchor points.

import 'dart:math' as math;

import '../astro/types.dart' show airmass;
import '../equipment/equipment_profile.dart';
import '../sky/sky_brightness.dart';
import '../sky/sky_model.dart' show defaultExtinctionK;

/// Computed spectroscopic reach for a given equipment setup and dark-sky site.
class SpectralLimits {
  const SpectralLimits({
    required this.effectiveSpectrograph,
    required this.effectiveApertureMm,
    required this.lightLossMag,
    required this.isEstimatedWithDefaultGrating,
    required this.isEstimatedAperture,
    required this.zenithContinuumLimitMag,
    required this.zenithEmissionLimitMag,
    required this.skyPenaltyMag,
  });

  /// Spectrograph class used for the calculation (defaults to
  /// [SpectrographKind.transmissionGrating] when the active profile has none).
  final SpectrographKind effectiveSpectrograph;

  /// Objective aperture in mm used for the calculation.
  final double effectiveApertureMm;

  /// Optical transmission / obstruction loss in magnitudes.
  final double lightLossMag;

  /// True when no spectrograph was configured on the active profile, so the
  /// planner fell back to an entry-level R ≈ 100 transmission grating estimate.
  final bool isEstimatedWithDefaultGrating;

  /// True when the active profile had no telescope/binocular aperture (e.g.
  /// naked eye or no profile) and fell back to the starter 80 mm reference.
  final bool isEstimatedAperture;

  /// Faintest continuum star (V mag) reachable at the zenith under this sky.
  final double zenithContinuumLimitMag;

  /// Faintest emission-line nebula (integrated V mag) reachable at the zenith.
  final double zenithEmissionLimitMag;

  /// Light-pollution penalty already subtracted into the zenith limits (≥ 0).
  final double skyPenaltyMag;

  /// Approximate resolving power R of [effectiveSpectrograph].
  int get approximateResolvingPower => switch (effectiveSpectrograph) {
    SpectrographKind.highResSpectrograph => 1000,
    SpectrographKind.transmissionGrating || SpectrographKind.none => 100,
  };

  /// Limiting magnitude at [altitudeDeg] for a continuum or emission-line
  /// target, accounting for atmospheric extinction `k * (X - 1)`.
  ///
  /// Returns `double.negativeInfinity` at or below the horizon.
  double limitAtAltitude({
    required double altitudeDeg,
    required bool isEmissionNebula,
    double extinctionK = defaultExtinctionK,
  }) {
    final double? x = airmass(altitudeDeg);
    if (x == null) {
      return double.negativeInfinity;
    }
    final double base = isEmissionNebula
        ? zenithEmissionLimitMag
        : zenithContinuumLimitMag;
    return base - extinctionK * (x - 1.0);
  }

  /// Whether an extended target with major-axis angular diameter [sizeArcmin]
  /// is too large to yield a usable 1-D spectrum with a slitless transmission
  /// grating.
  bool isTooExtendedForSlitless(double? sizeArcmin) =>
      effectiveSpectrograph == SpectrographKind.transmissionGrating &&
      sizeArcmin != null &&
      sizeArcmin > SpectralLimitModel.slitlessMaxExtentArcmin;
}

/// Estimates spectroscopic limiting magnitudes from an [EquipmentProfile].
abstract final class SpectralLimitModel {
  /// Reference aperture (200 mm / 8-inch telescope) for anchor limits.
  static const double referenceApertureMm = 200.0;

  /// Fallback aperture (80 mm refractor) when the user has not configured a
  /// telescope or binocular profile yet.
  static const double defaultStarterApertureMm = 80.0;

  /// Reference optical loss for a typical 200 mm amateur telescope.
  static const double referenceLightLossMag = 0.4;

  /// Practical zenith continuum limiting magnitude (V) for a 200 mm telescope
  /// under a dark rural sky (SQM ≥ 21.0) with an R ≈ 100 transmission grating
  /// (e.g. Star Analyser 100) and a typical amateur CMOS/CCD camera.
  static const double gratingBaseLimit200mm = 9.5;

  /// Practical zenith continuum limiting magnitude (V) for a 200 mm telescope
  /// with an R ≈ 1000+ slit spectrograph (higher dispersion + slit loss,
  /// partially offset by longer guided exposures).
  static const double highResBaseLimit200mm = 7.5;

  /// Bonus in integrated V magnitude for emission-line nebulae (PN, H II),
  /// whose light is concentrated in discrete [O III] / Hα lines rather than
  /// spread across the entire visible continuum.
  static const double emissionLineBonusMag = 1.5;

  /// Sky brightness threshold (mag/arcsec²) below which sky background
  /// noticeably degrades spectroscopic SNR.
  static const double darkSkyReferenceMpsas = 21.0;

  /// Penalty in limiting magnitude per mag/arcsec² of sky brighter than
  /// [darkSkyReferenceMpsas]. Slitless gratings suffer more from sky glow than
  /// slit spectrographs.
  static const double gratingSkyPenaltyPerMag = 0.35;
  static const double highResSkyPenaltyPerMag = 0.20;

  /// Maximum angular diameter (arcminutes) for an extended nebula to produce
  /// a usable 1-D spectrum with a slitless transmission grating (e.g. Star
  /// Analyser 100). Larger nebulae disperse into overlapping monochromatic
  /// images rather than separated emission lines.
  static const double slitlessMaxExtentArcmin = 2.0;

  /// Computes [SpectralLimits] for [equipment] under [darkSky].
  static SpectralLimits forEquipment({
    required SkyBrightness darkSky,
    EquipmentProfile? equipment,
  }) {
    final bool noSpectrograph =
        equipment == null || equipment.spectrograph == SpectrographKind.none;
    final SpectrographKind effectiveSpec = noSpectrograph
        ? SpectrographKind.transmissionGrating
        : equipment.spectrograph;

    final bool hasOpticalAperture =
        equipment != null &&
        equipment.opticsKind != OpticsKind.nakedEye &&
        equipment.apertureMm != null &&
        equipment.apertureMm! > 0;
    final double apertureMm = hasOpticalAperture
        ? equipment.apertureMm!
        : defaultStarterApertureMm;
    final double lightLossMag = hasOpticalAperture
        ? equipment.lightLossMag
        : referenceLightLossMag;

    final double base200 = effectiveSpec == SpectrographKind.highResSpectrograph
        ? highResBaseLimit200mm
        : gratingBaseLimit200mm;
    final double apertureGain =
        5.0 * math.log(apertureMm / referenceApertureMm) / math.ln10;
    final double lossDelta = lightLossMag - referenceLightLossMag;

    final double skySlope =
        effectiveSpec == SpectrographKind.highResSpectrograph
        ? highResSkyPenaltyPerMag
        : gratingSkyPenaltyPerMag;
    final double skyPenalty = math.max(
      0.0,
      (darkSkyReferenceMpsas - darkSky.mpsas) * skySlope,
    );

    final double zenithContinuum =
        base200 + apertureGain - lossDelta - skyPenalty;
    final double zenithEmission = zenithContinuum + emissionLineBonusMag;

    return SpectralLimits(
      effectiveSpectrograph: effectiveSpec,
      effectiveApertureMm: apertureMm,
      lightLossMag: lightLossMag,
      isEstimatedWithDefaultGrating: noSpectrograph,
      isEstimatedAperture: !hasOpticalAperture,
      zenithContinuumLimitMag: zenithContinuum,
      zenithEmissionLimitMag: zenithEmission,
      skyPenaltyMag: skyPenalty,
    );
  }
}
