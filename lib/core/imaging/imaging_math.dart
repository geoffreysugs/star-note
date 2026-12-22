import 'dart:math' as math;

import '../equipment/equipment_profile.dart';

/// How well an imaging setup's pixel scale matches typical atmospheric seeing.
enum SamplingAssessment {
  /// Pixel scale is finer than seeing / 3.5; stars spread across many pixels.
  oversampled,

  /// Pixel scale sits within the practical sweet spot relative to seeing.
  optimal,

  /// Pixel scale is coarser than seeing / 1.5; stars may appear blocky.
  undersampled,
}

/// Tracking configuration inferred from a mount or supplied explicitly.
enum TrackingMode {
  /// Fixed tripod without sidereal tracking; capped by star trailing (NPF).
  untracked,

  /// Polar-aligned equatorial mount without autoguiding.
  equatorialMount,

  /// Polar-aligned equatorial mount with active autoguiding.
  guidedEquatorial,
}

/// Primary factor capping the recommended single sub-exposure duration.
enum ExposureLimitReason {
  /// Star trailing on a fixed tripod (NPF rule).
  starTrailing,

  /// Residual periodic error / polar-alignment drift without autoguiding.
  trackingDrift,

  /// Sky background brightness (light pollution / focal ratio).
  skyBackground,

  /// Narrowband or dual-band filter extends background-limited exposure time.
  filterPassband,
}

/// Readiness of an [EquipmentProfile] for imaging calculations.
enum ImagingReadiness {
  /// Missing a telescope/lens focal length or aperture.
  missingOptics,

  /// Optics are known, but no imaging camera sensor is configured.
  missingCamera,

  /// Both optics and camera are configured; full FOV and NPF are available.
  ready,
}

/// Computed camera + telescope field of view and sampling metrics.
class FieldOfView {
  const FieldOfView({
    required this.focalLengthMm,
    required this.apertureMm,
    required this.sensorWidthMm,
    required this.sensorHeightMm,
    required this.pixelSizeUm,
    required this.widthArcmin,
    required this.heightArcmin,
    required this.diagonalArcmin,
    required this.imageScaleArcsecPerPx,
  });

  /// Computes exact rectilinear FOV (`2 * atan(sensor / (2 * f))`) and plate
  /// scale (`206.264806 * pixelUm / focalLengthMm`).
  ///
  /// Throws [ArgumentError] if any optical or sensor parameter is non-positive
  /// or non-finite.
  factory FieldOfView.fromOptics({
    required double focalLengthMm,
    required double apertureMm,
    required double sensorWidthMm,
    required double sensorHeightMm,
    required double pixelSizeUm,
  }) {
    _requirePositive(focalLengthMm, 'focalLengthMm');
    _requirePositive(apertureMm, 'apertureMm');
    _requirePositive(sensorWidthMm, 'sensorWidthMm');
    _requirePositive(sensorHeightMm, 'sensorHeightMm');
    _requirePositive(pixelSizeUm, 'pixelSizeUm');

    const double radToArcmin = 180 / math.pi * 60;
    final double widthArcmin =
        2 * math.atan(sensorWidthMm / (2 * focalLengthMm)) * radToArcmin;
    final double heightArcmin =
        2 * math.atan(sensorHeightMm / (2 * focalLengthMm)) * radToArcmin;
    final double diagonalMm = math.sqrt(
      sensorWidthMm * sensorWidthMm + sensorHeightMm * sensorHeightMm,
    );
    final double diagonalArcmin =
        2 * math.atan(diagonalMm / (2 * focalLengthMm)) * radToArcmin;
    final double imageScaleArcsecPerPx =
        206.264806 * pixelSizeUm / focalLengthMm;

    return FieldOfView(
      focalLengthMm: focalLengthMm,
      apertureMm: apertureMm,
      sensorWidthMm: sensorWidthMm,
      sensorHeightMm: sensorHeightMm,
      pixelSizeUm: pixelSizeUm,
      widthArcmin: widthArcmin,
      heightArcmin: heightArcmin,
      diagonalArcmin: diagonalArcmin,
      imageScaleArcsecPerPx: imageScaleArcsecPerPx,
    );
  }

  /// Creates a [FieldOfView] from [profile] when focal length, aperture, and
  /// camera specifications are all present.
  static FieldOfView? fromEquipment(EquipmentProfile profile) {
    final double? fl = profile.focalLengthMm;
    final double? ap = profile.apertureMm;
    final CameraSpec? cam = profile.camera;
    if (fl == null || ap == null || cam == null) {
      return null;
    }
    return FieldOfView.fromOptics(
      focalLengthMm: fl,
      apertureMm: ap,
      sensorWidthMm: cam.sensorWidthMm,
      sensorHeightMm: cam.sensorHeightMm,
      pixelSizeUm: cam.pixelSizeUm,
    );
  }

  final double focalLengthMm;
  final double apertureMm;
  final double sensorWidthMm;
  final double sensorHeightMm;
  final double pixelSizeUm;

  final double widthArcmin;
  final double heightArcmin;
  final double diagonalArcmin;
  final double imageScaleArcsecPerPx;

  /// Focal ratio (`f / D`).
  double get focalRatio => focalLengthMm / apertureMm;

  double get widthDeg => widthArcmin / 60;
  double get heightDeg => heightArcmin / 60;
  double get diagonalDeg => diagonalArcmin / 60;

  /// Approximate sensor resolution in pixels along width.
  int get resolutionWidthPx => (sensorWidthMm * 1000 / pixelSizeUm).round();

  /// Approximate sensor resolution in pixels along height.
  int get resolutionHeightPx => (sensorHeightMm * 1000 / pixelSizeUm).round();

  /// Evaluates pixel sampling against an assumed atmospheric seeing FWHM in
  /// arcseconds (default 2.5″).
  SamplingAssessment assessSampling({double seeingArcsec = 2.5}) {
    _requirePositive(seeingArcsec, 'seeingArcsec');
    if (imageScaleArcsecPerPx < seeingArcsec / 3.5) {
      return SamplingAssessment.oversampled;
    }
    if (imageScaleArcsecPerPx > seeingArcsec / 1.5) {
      return SamplingAssessment.undersampled;
    }
    return SamplingAssessment.optimal;
  }

  /// True if a target with angular size [majorArcmin] × [minorArcmin] fits
  /// inside the frame (checking best 0°/90° rotation) with optional
  /// [marginFraction] (e.g. 0.1 reserves 10% breathing room).
  bool fitsTarget({
    required double majorArcmin,
    double? minorArcmin,
    double marginFraction = 0.0,
  }) {
    _requireNonNegative(majorArcmin, 'majorArcmin');
    final double minor = minorArcmin ?? majorArcmin;
    _requireNonNegative(minor, 'minorArcmin');
    if (!marginFraction.isFinite || marginFraction < 0 || marginFraction >= 1) {
      throw ArgumentError.value(
        marginFraction,
        'marginFraction',
        'must be in [0, 1)',
      );
    }
    final double usableW = widthArcmin * (1 - marginFraction);
    final double usableH = heightArcmin * (1 - marginFraction);
    final double reqMajor = math.max(majorArcmin, minor);
    final double reqMinor = math.min(majorArcmin, minor);
    final double frameLong = math.max(usableW, usableH);
    final double frameShort = math.min(usableW, usableH);
    return reqMajor <= frameLong && reqMinor <= frameShort;
  }

  /// Fraction of the frame's long edge spanned by [targetArcmin].
  double coverageFraction(double targetArcmin) {
    _requireNonNegative(targetArcmin, 'targetArcmin');
    final double frameLong = math.max(widthArcmin, heightArcmin);
    return targetArcmin / frameLong;
  }
}

/// Star-trailing shutter speed limits computed with the NPF rule and the
/// classic 500 rule for comparison.
class NpfResult {
  const NpfResult({
    required this.fullSeconds,
    required this.relaxedSeconds,
    required this.simplifiedSeconds,
    required this.rule500Seconds,
    required this.declinationDeg,
    required this.toleranceFactor,
    required this.isNearPole,
  });

  /// The NPF rule as published by Frédéric Michaud for the Société
  /// Astronomique du Havre (https://sahavre.fr/wp/regle-npf-rule/):
  ///
  /// - full: `t = k * (16.9 N + 0.10 f + 13.7 p) / (f * cos(δ))`
  /// - simplified: `t = (35 N + 30 p) / f`, with no declination term
  ///
  /// `N` is the focal ratio, `f` the focal length in mm and `p` the pixel
  /// size in µm. `k` runs from 1 (round stars) to 3 (slightly elongated) and
  /// `δ` is the smallest declination, ignoring sign, inside the frame.
  ///
  /// When `|δ| >= 85°`, [isNearPole] is true. `δ` is capped at 89° so the
  /// division stays finite.
  factory NpfResult.compute({
    required double focalRatio,
    required double focalLengthMm,
    required double pixelSizeUm,
    double declinationDeg = 0,
    double toleranceFactor = 1.0,
    double cropFactor = 1.0,
  }) {
    _requirePositive(focalRatio, 'focalRatio');
    _requirePositive(focalLengthMm, 'focalLengthMm');
    _requirePositive(pixelSizeUm, 'pixelSizeUm');
    _requirePositive(toleranceFactor, 'toleranceFactor');
    _requirePositive(cropFactor, 'cropFactor');
    if (!declinationDeg.isFinite ||
        declinationDeg < -90 ||
        declinationDeg > 90) {
      throw ArgumentError.value(
        declinationDeg,
        'declinationDeg',
        'must be in [-90, 90]',
      );
    }

    final double absDec = declinationDeg.abs();
    final bool isNearPole = absDec >= 85;
    final double effectiveDecDeg = math.min(absDec, 89.0);
    final double cosDec = math.cos(effectiveDecDeg * math.pi / 180);

    final double numerator =
        16.9 * focalRatio + 0.1 * focalLengthMm + 13.7 * pixelSizeUm;
    final double baseFull = numerator / (focalLengthMm * cosDec);
    final double fullSeconds = toleranceFactor * baseFull;
    final double relaxedSeconds = 2.0 * baseFull;

    final double simplifiedSeconds =
        (35 * focalRatio + 30 * pixelSizeUm) / focalLengthMm;

    final double rule500Seconds = 500 / (focalLengthMm * cropFactor);

    return NpfResult(
      fullSeconds: fullSeconds,
      relaxedSeconds: relaxedSeconds,
      simplifiedSeconds: simplifiedSeconds,
      rule500Seconds: rule500Seconds,
      declinationDeg: declinationDeg,
      toleranceFactor: toleranceFactor,
      isNearPole: isNearPole,
    );
  }

  /// Strict full NPF result scaled by [toleranceFactor] (pinpoint stars).
  final double fullSeconds;

  /// Relaxed full NPF result (`k = 2.0`), still visually acceptable when
  /// resized or stacked.
  final double relaxedSeconds;

  /// Simplified NPF rule `(35 * N + 30 * p) / f`.
  final double simplifiedSeconds;

  /// Classic 500 rule `500 / (f * cropFactor)` shown only for reference.
  final double rule500Seconds;

  final double declinationDeg;
  final double toleranceFactor;

  /// True when `|declinationDeg| >= 85°` (polar cap where angular drift slows).
  final bool isNearPole;
}

/// Recommended single sub-exposure duration and integration helper.
///
/// Only the untracked star-trailing limit comes from a published rule
/// ([NpfResult]). The sky-background table and the unguided tracking ceiling
/// are this app's own starting points and must be presented as such.
class ExposureRecommendation {
  const ExposureRecommendation({
    required this.recommendedSubSec,
    required this.minSubSec,
    required this.maxSubSec,
    required this.trackingMode,
    required this.limitReason,
    required this.bortleClass,
    required this.usesNarrowband,
  }) : assert(
         minSubSec > 0 &&
             minSubSec <= recommendedSubSec &&
             recommendedSubSec <= maxSubSec,
       );

  /// Suggests a practical single sub-exposure duration for [focalRatio] and
  /// [focalLengthMm].
  ///
  /// - [TrackingMode.untracked]: capped by [npf] (or falls back to the 500
  ///   rule when no camera pixel size is known).
  /// - [TrackingMode.equatorialMount]: capped by unguided tracking drift and
  ///   sky-background limits.
  /// - [TrackingMode.guidedEquatorial]: primarily capped by sky background
  ///   brightness and filter passband.
  factory ExposureRecommendation.suggest({
    required double focalRatio,
    required double focalLengthMm,
    required TrackingMode trackingMode,
    NpfResult? npf,
    int bortleClass = 4,
    Set<ObservingFilter> filters = const <ObservingFilter>{},
  }) {
    _requirePositive(focalRatio, 'focalRatio');
    _requirePositive(focalLengthMm, 'focalLengthMm');
    if (bortleClass < 1 || bortleClass > 9) {
      throw ArgumentError.value(bortleClass, 'bortleClass', 'must be in 1..9');
    }

    final bool hasNarrowband = filters.any(
      (ObservingFilter f) =>
          f == ObservingFilter.dualBand ||
          f == ObservingFilter.hAlpha ||
          f == ObservingFilter.oiii ||
          f == ObservingFilter.sII,
    );
    final bool hasLightPollutionFilter = filters.any(
      (ObservingFilter f) =>
          f == ObservingFilter.lightPollution || f == ObservingFilter.uhc,
    );

    // Sky-background limit scaled from a baseline f/4 Bortle 4 broadband sub.
    final double bortleBaseSec = switch (bortleClass) {
      1 => 300,
      2 => 240,
      3 => 180,
      4 => 120,
      5 => 75,
      6 => 45,
      7 => 30,
      8 => 20,
      _ => 12,
    };
    final double fRatioScale = math.pow(focalRatio / 4.0, 2).toDouble();
    double filterScale = 1.0;
    if (hasNarrowband) {
      filterScale = 3.0;
    } else if (hasLightPollutionFilter) {
      filterScale = 1.5;
    }

    final double skyCapSec = (bortleBaseSec * fRatioScale * filterScale).clamp(
      2.0,
      600.0,
    );

    if (trackingMode == TrackingMode.untracked) {
      final double limitSec = npf != null
          ? npf.fullSeconds
          : (500 / focalLengthMm);
      final double relaxedSec = npf != null
          ? npf.relaxedSeconds
          : (limitSec * 1.5);
      final double recommended = math.min(limitSec, skyCapSec);
      final double maxAllowed = math.min(relaxedSec, skyCapSec);
      final double minAllowed = math.max(0.25, recommended * 0.5);
      return ExposureRecommendation(
        recommendedSubSec: recommended,
        minSubSec: math.min(minAllowed, recommended),
        maxSubSec: math.max(recommended, maxAllowed),
        trackingMode: trackingMode,
        limitReason: recommended < limitSec
            ? ExposureLimitReason.skyBackground
            : ExposureLimitReason.starTrailing,
        bortleClass: bortleClass,
        usesNarrowband: hasNarrowband,
      );
    }

    if (trackingMode == TrackingMode.equatorialMount) {
      // Typical unguided tracking ceiling shrinks as focal length grows.
      final double trackingCapSec = (18000 / focalLengthMm).clamp(15.0, 120.0);
      final bool limitedByDrift = trackingCapSec <= skyCapSec;
      final double recommended = math.min(trackingCapSec, skyCapSec);
      return ExposureRecommendation(
        recommendedSubSec: recommended,
        minSubSec: math.min(recommended, math.max(5.0, recommended * 0.5)),
        maxSubSec: limitedByDrift
            ? math.min(skyCapSec, trackingCapSec * 1.25)
            : skyCapSec,
        trackingMode: trackingMode,
        limitReason: limitedByDrift
            ? ExposureLimitReason.trackingDrift
            : (hasNarrowband
                  ? ExposureLimitReason.filterPassband
                  : ExposureLimitReason.skyBackground),
        bortleClass: bortleClass,
        usesNarrowband: hasNarrowband,
      );
    }

    // Guided equatorial mount: background-limited (with practical 600s cap).
    final double recommended = skyCapSec.clamp(5.0, 600.0);
    return ExposureRecommendation(
      recommendedSubSec: recommended,
      minSubSec: math.max(5.0, recommended * 0.5),
      maxSubSec: math.min(600.0, recommended * 1.5),
      trackingMode: trackingMode,
      limitReason: hasNarrowband
          ? ExposureLimitReason.filterPassband
          : ExposureLimitReason.skyBackground,
      bortleClass: bortleClass,
      usesNarrowband: hasNarrowband,
    );
  }

  final double recommendedSubSec;
  final double minSubSec;
  final double maxSubSec;
  final TrackingMode trackingMode;
  final ExposureLimitReason limitReason;
  final int bortleClass;
  final bool usesNarrowband;

  /// Number of sub-exposures needed to reach [totalMinutes] of integration.
  int suggestedSubCount({required double totalMinutes}) {
    _requirePositive(totalMinutes, 'totalMinutes');
    final double totalSec = totalMinutes * 60;
    return math.max(1, (totalSec / recommendedSubSec).ceil());
  }
}

/// Complete imaging analysis tied to an [EquipmentProfile].
class ImagingPlan {
  const ImagingPlan({
    required this.profile,
    required this.readiness,
    required this.trackingMode,
    this.fov,
    this.npf,
    this.exposure,
  });

  final EquipmentProfile profile;
  final ImagingReadiness readiness;
  final TrackingMode trackingMode;
  final FieldOfView? fov;
  final NpfResult? npf;
  final ExposureRecommendation? exposure;

  bool get canComputeCameraFov => fov != null;
  bool get canComputeNpf => npf != null;
}

/// Entry point for computing imaging metrics directly from [EquipmentProfile].
abstract final class ImagingCalculator {
  /// Infers [TrackingMode] from a profile's mount and guider flags.
  static TrackingMode trackingModeFor(EquipmentProfile profile) {
    if (profile.hasEquatorialMount && profile.hasGuider) {
      return TrackingMode.guidedEquatorial;
    }
    if (profile.hasEquatorialMount) {
      return TrackingMode.equatorialMount;
    }
    return TrackingMode.untracked;
  }

  /// Smallest declination, ignoring sign, inside a frame of diagonal
  /// [diagonalDeg] centred on [declinationDeg]: the `δ` of the NPF rule. Zero
  /// when the frame reaches the celestial equator.
  static double fieldMinimumDeclination(
    double declinationDeg,
    double diagonalDeg,
  ) => math.max(0, declinationDeg.abs() - diagonalDeg / 2);

  /// Total integration to aim for, in minutes. The app's own starting point:
  /// a fixed tripod gets 15, tracked setups 60 to 180 as the sky gets
  /// brighter. Never more than [visibleMinutes] when that is above zero.
  static int suggestedTotalMinutes({
    required TrackingMode trackingMode,
    required int bortleClass,
    int visibleMinutes = 0,
  }) {
    final int base = trackingMode == TrackingMode.untracked
        ? 15
        : (bortleClass <= 4 ? 60 : (bortleClass <= 6 ? 120 : 180));
    return visibleMinutes > 0 ? math.min(base, visibleMinutes) : base;
  }

  /// Runs FOV, NPF, and recommended sub-exposure calculations for [profile].
  ///
  /// [declinationDeg] is the centre of the frame; the NPF rule is applied to
  /// the [fieldMinimumDeclination] of the camera's frame around it.
  ///
  /// Missing optics or camera fields yield graceful `null` outputs with an
  /// explicit [ImagingReadiness] status rather than throwing.
  ///
  /// When [cropFactor] is omitted and a camera is configured, the 35 mm
  /// equivalent crop factor is derived from the sensor diagonal
  /// (`43.27 / diagonalMm`).
  static ImagingPlan analyze(
    EquipmentProfile profile, {
    double declinationDeg = 0,
    int bortleClass = 4,
    double npfToleranceFactor = 1.0,
    double? cropFactor,
    TrackingMode? trackingOverride,
  }) {
    final TrackingMode trackingMode =
        trackingOverride ?? trackingModeFor(profile);
    final double? fl = profile.focalLengthMm;
    final double? ap = profile.apertureMm;
    final CameraSpec? cam = profile.camera;

    if (fl == null || ap == null) {
      return ImagingPlan(
        profile: profile,
        readiness: ImagingReadiness.missingOptics,
        trackingMode: trackingMode,
      );
    }

    final double fRatio = fl / ap;

    if (cam == null) {
      final ExposureRecommendation exposure = ExposureRecommendation.suggest(
        focalRatio: fRatio,
        focalLengthMm: fl,
        trackingMode: trackingMode,
        bortleClass: bortleClass,
        filters: profile.filters,
      );
      return ImagingPlan(
        profile: profile,
        readiness: ImagingReadiness.missingCamera,
        trackingMode: trackingMode,
        exposure: exposure,
      );
    }

    final FieldOfView fov = FieldOfView.fromOptics(
      focalLengthMm: fl,
      apertureMm: ap,
      sensorWidthMm: cam.sensorWidthMm,
      sensorHeightMm: cam.sensorHeightMm,
      pixelSizeUm: cam.pixelSizeUm,
    );
    final double sensorDiagonalMm = math.sqrt(
      cam.sensorWidthMm * cam.sensorWidthMm +
          cam.sensorHeightMm * cam.sensorHeightMm,
    );
    final double effectiveCropFactor = cropFactor ?? (43.27 / sensorDiagonalMm);
    final NpfResult npf = NpfResult.compute(
      focalRatio: fRatio,
      focalLengthMm: fl,
      pixelSizeUm: cam.pixelSizeUm,
      declinationDeg: fieldMinimumDeclination(declinationDeg, fov.diagonalDeg),
      toleranceFactor: npfToleranceFactor,
      cropFactor: effectiveCropFactor,
    );
    final ExposureRecommendation exposure = ExposureRecommendation.suggest(
      focalRatio: fRatio,
      focalLengthMm: fl,
      trackingMode: trackingMode,
      npf: npf,
      bortleClass: bortleClass,
      filters: profile.filters,
    );

    return ImagingPlan(
      profile: profile,
      readiness: ImagingReadiness.ready,
      trackingMode: trackingMode,
      fov: fov,
      npf: npf,
      exposure: exposure,
    );
  }
}

void _requirePositive(double value, String name) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError.value(value, name, 'must be finite and > 0');
  }
}

void _requireNonNegative(double value, String name) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError.value(value, name, 'must be finite and >= 0');
  }
}
