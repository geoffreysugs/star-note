import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/imaging/imaging.dart';

void main() {
  group('FieldOfView', () {
    test('matches EquipmentProfile.cameraFovArcmin and plate scale', () {
      final EquipmentProfile smart = EquipmentPresets.smart50.toProfile(
        profileId: 's50',
        name: 'Seestar S50',
      );
      final FieldOfView? fov = FieldOfView.fromEquipment(smart);
      expect(fov, isNotNull);

      final ({double widthArcmin, double heightArcmin}) legacy =
          smart.cameraFovArcmin!;
      expect(fov!.widthArcmin, closeTo(legacy.widthArcmin, 1e-9));
      expect(fov.heightArcmin, closeTo(legacy.heightArcmin, 1e-9));
      expect(
        fov.imageScaleArcsecPerPx,
        closeTo(smart.imageScaleArcsecPerPx!, 1e-9),
      );
      expect(fov.focalRatio, closeTo(5.0, 1e-9));

      // Diagonal must exceed both edges via Pythagorean relation (approx).
      expect(fov.diagonalArcmin, greaterThan(fov.widthArcmin));
      expect(fov.diagonalArcmin, greaterThan(fov.heightArcmin));
      expect(fov.widthDeg, closeTo(fov.widthArcmin / 60, 1e-9));
      expect(fov.heightDeg, closeTo(fov.heightArcmin / 60, 1e-9));
      expect(fov.diagonalDeg, closeTo(fov.diagonalArcmin / 60, 1e-9));

      // Seestar S50 uses IMX462-class 1920x1080 sensor (5.57x3.13mm, 2.9um).
      expect(fov.resolutionWidthPx, closeTo(1921, 2));
      expect(fov.resolutionHeightPx, closeTo(1079, 2));
    });

    test('computes known 80ED f/6 + APS-C framing accurately', () {
      final FieldOfView fov = FieldOfView.fromOptics(
        focalLengthMm: 480,
        apertureMm: 80,
        sensorWidthMm: 23.5,
        sensorHeightMm: 15.6,
        pixelSizeUm: 3.76,
      );

      // 2 * atan(23.5 / 960) in deg = 2.8045 deg = 168.27 arcmin.
      expect(fov.widthArcmin, closeTo(168.27, 0.1));
      expect(fov.heightArcmin, closeTo(111.71, 0.1));
      // 206.265 * 3.76 / 480 = 1.616 "/px
      expect(fov.imageScaleArcsecPerPx, closeTo(1.616, 0.01));
    });

    test('evaluates target fit with rotation and margin', () {
      final FieldOfView fov = FieldOfView.fromOptics(
        focalLengthMm: 480,
        apertureMm: 80,
        sensorWidthMm: 23.5,
        sensorHeightMm: 15.6,
        pixelSizeUm: 3.76,
      );

      // M42 (~85' x 60') fits comfortably.
      expect(fov.fitsTarget(majorArcmin: 85, minorArcmin: 60), isTrue);
      expect(
        fov.fitsTarget(majorArcmin: 85, minorArcmin: 60, marginFraction: 0.1),
        isTrue,
      );
      // Even passed rotated (minor > major) it uses best 0/90° alignment.
      expect(fov.fitsTarget(majorArcmin: 60, minorArcmin: 140), isTrue);
      // M31 (~178' x 63') exceeds the 168' long edge.
      expect(fov.fitsTarget(majorArcmin: 178, minorArcmin: 63), isFalse);
      expect(fov.coverageFraction(85), closeTo(85 / fov.widthArcmin, 1e-6));
    });

    test('classifies sampling against seeing FWHM', () {
      final FieldOfView longFocal = FieldOfView.fromOptics(
        focalLengthMm: 2032,
        apertureMm: 203,
        sensorWidthMm: 11.1,
        sensorHeightMm: 7.4,
        pixelSizeUm: 2.9,
      );
      // ~0.29 "/px vs 2.5" seeing -> oversampled.
      expect(longFocal.assessSampling(), SamplingAssessment.oversampled);

      final FieldOfView midFocal = FieldOfView.fromOptics(
        focalLengthMm: 480,
        apertureMm: 80,
        sensorWidthMm: 23.5,
        sensorHeightMm: 15.6,
        pixelSizeUm: 3.76,
      );
      // ~1.62 "/px vs 2.5" seeing -> optimal (2.5/3.5=0.71, 2.5/1.5=1.67).
      expect(midFocal.assessSampling(), SamplingAssessment.optimal);

      final FieldOfView wideLens = FieldOfView.fromOptics(
        focalLengthMm: 50,
        apertureMm: 25,
        sensorWidthMm: 36,
        sensorHeightMm: 24,
        pixelSizeUm: 6.0,
      );
      // ~24.75 "/px vs 2.5" seeing -> undersampled.
      expect(wideLens.assessSampling(), SamplingAssessment.undersampled);
    });

    test('rejects invalid optics and margin parameters', () {
      expect(
        () => FieldOfView.fromOptics(
          focalLengthMm: 0,
          apertureMm: 80,
          sensorWidthMm: 23.5,
          sensorHeightMm: 15.6,
          pixelSizeUm: 3.76,
        ),
        throwsArgumentError,
      );
      expect(
        () => FieldOfView.fromOptics(
          focalLengthMm: 480,
          apertureMm: -1,
          sensorWidthMm: 23.5,
          sensorHeightMm: 15.6,
          pixelSizeUm: 3.76,
        ),
        throwsArgumentError,
      );
      final FieldOfView fov = FieldOfView.fromOptics(
        focalLengthMm: 480,
        apertureMm: 80,
        sensorWidthMm: 23.5,
        sensorHeightMm: 15.6,
        pixelSizeUm: 3.76,
      );
      expect(
        () => fov.fitsTarget(majorArcmin: 10, marginFraction: 1.0),
        throwsArgumentError,
      );
    });
  });

  group('NpfResult', () {
    test(
      'matches reference 24mm f/2.8 6um full, simplified, and 500 rules',
      () {
        final NpfResult res = NpfResult.compute(
          focalRatio: 2.8,
          focalLengthMm: 24,
          pixelSizeUm: 6.0,
          declinationDeg: 0,
        );

        // (16.9*2.8 + 0.1*24 + 13.7*6) / 24 = 131.92 / 24 = 5.4967 s
        expect(res.fullSeconds, closeTo(131.92 / 24, 1e-4));
        expect(res.relaxedSeconds, closeTo(2 * res.fullSeconds, 1e-4));
        // (35*2.8 + 30*6) / 24 = 278 / 24 = 11.5833 s
        expect(res.simplifiedSeconds, closeTo(278 / 24, 1e-4));
        // 500 / 24 = 20.8333 s
        expect(res.rule500Seconds, closeTo(500 / 24, 1e-4));
        expect(res.isNearPole, isFalse);
        expect(res.fullSeconds, lessThan(res.simplifiedSeconds));
        expect(res.simplifiedSeconds, lessThan(res.rule500Seconds));
      },
    );

    test('applies declination cosine factor and clamps safely near pole', () {
      final NpfResult eq = NpfResult.compute(
        focalRatio: 4.0,
        focalLengthMm: 50,
        pixelSizeUm: 4.0,
        declinationDeg: 0,
      );
      final NpfResult mid = NpfResult.compute(
        focalRatio: 4.0,
        focalLengthMm: 50,
        pixelSizeUm: 4.0,
        declinationDeg: 60,
      );
      expect(
        mid.fullSeconds,
        closeTo(eq.fullSeconds / math.cos(math.pi / 3), 1e-4),
      );
      expect(mid.isNearPole, isFalse);

      final NpfResult pole = NpfResult.compute(
        focalRatio: 4.0,
        focalLengthMm: 50,
        pixelSizeUm: 4.0,
        declinationDeg: 90,
      );
      expect(pole.isNearPole, isTrue);
      expect(pole.fullSeconds.isFinite, isTrue);
      expect(pole.fullSeconds, greaterThan(mid.fullSeconds));
    });

    test('scales fullSeconds with toleranceFactor and rule500 with crop', () {
      final NpfResult k1 = NpfResult.compute(
        focalRatio: 2.8,
        focalLengthMm: 24,
        pixelSizeUm: 6.0,
      );
      final NpfResult k3 = NpfResult.compute(
        focalRatio: 2.8,
        focalLengthMm: 24,
        pixelSizeUm: 6.0,
        toleranceFactor: 3.0,
        cropFactor: 1.5,
      );
      expect(k3.fullSeconds, closeTo(3 * k1.fullSeconds, 1e-4));
      expect(k3.rule500Seconds, closeTo(k1.rule500Seconds / 1.5, 1e-4));
    });

    test('rejects invalid declination or non-positive values', () {
      expect(
        () => NpfResult.compute(
          focalRatio: 2.8,
          focalLengthMm: 24,
          pixelSizeUm: 6.0,
          declinationDeg: 91,
        ),
        throwsArgumentError,
      );
      expect(
        () => NpfResult.compute(
          focalRatio: 0,
          focalLengthMm: 24,
          pixelSizeUm: 6.0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('published NPF rule (sahavre.fr/wp/regle-npf-rule/)', () {
    test('the simplified form has no declination term', () {
      final NpfResult equator = NpfResult.compute(
        focalRatio: 2.8,
        focalLengthMm: 24,
        pixelSizeUm: 6,
      );
      final NpfResult high = NpfResult.compute(
        focalRatio: 2.8,
        focalLengthMm: 24,
        pixelSizeUm: 6,
        declinationDeg: 60,
      );
      expect(high.simplifiedSeconds, equator.simplifiedSeconds);
      expect(high.fullSeconds, closeTo(2 * equator.fullSeconds, 1e-9));
    });

    test('uses the smallest declination inside the frame', () {
      expect(ImagingCalculator.fieldMinimumDeclination(41, 10), 36);
      expect(ImagingCalculator.fieldMinimumDeclination(-29, 84), 0);
      expect(ImagingCalculator.fieldMinimumDeclination(-60, 20), 50);
    });
  });

  test('total integration: longer when brighter, short on a tripod', () {
    int total(TrackingMode mode, int bortle, [int visible = 0]) =>
        ImagingCalculator.suggestedTotalMinutes(
          trackingMode: mode,
          bortleClass: bortle,
          visibleMinutes: visible,
        );
    expect(total(TrackingMode.untracked, 9), 15);
    expect(total(TrackingMode.equatorialMount, 4), 60);
    expect(total(TrackingMode.guidedEquatorial, 6), 120);
    expect(total(TrackingMode.guidedEquatorial, 7), 180);
    expect(total(TrackingMode.guidedEquatorial, 7, 40), 40);
  });

  group('ExposureRecommendation', () {
    test('untracked tripod is capped by star trailing (NPF)', () {
      final NpfResult npf = NpfResult.compute(
        focalRatio: 5.0,
        focalLengthMm: 250,
        pixelSizeUm: 2.9,
      );
      final ExposureRecommendation rec = ExposureRecommendation.suggest(
        focalRatio: 5.0,
        focalLengthMm: 250,
        trackingMode: TrackingMode.untracked,
        npf: npf,
      );
      expect(rec.limitReason, ExposureLimitReason.starTrailing);
      expect(rec.recommendedSubSec, closeTo(npf.fullSeconds, 1e-6));
      expect(rec.maxSubSec, closeTo(npf.relaxedSeconds, 1e-6));
      expect(rec.suggestedSubCount(totalMinutes: 1), greaterThan(1));
    });

    test(
      'guided equatorial scales with Bortle class and narrowband filter',
      () {
        final ExposureRecommendation dark = ExposureRecommendation.suggest(
          focalRatio: 4.0,
          focalLengthMm: 480,
          trackingMode: TrackingMode.guidedEquatorial,
          bortleClass: 2,
        );
        final ExposureRecommendation city = ExposureRecommendation.suggest(
          focalRatio: 4.0,
          focalLengthMm: 480,
          trackingMode: TrackingMode.guidedEquatorial,
          bortleClass: 8,
        );
        final ExposureRecommendation cityNarrowband =
            ExposureRecommendation.suggest(
              focalRatio: 4.0,
              focalLengthMm: 480,
              trackingMode: TrackingMode.guidedEquatorial,
              bortleClass: 8,
              filters: const <ObservingFilter>{ObservingFilter.dualBand},
            );

        expect(dark.recommendedSubSec, greaterThan(city.recommendedSubSec));
        expect(
          cityNarrowband.recommendedSubSec,
          greaterThan(city.recommendedSubSec),
        );
        expect(cityNarrowband.usesNarrowband, isTrue);
        expect(cityNarrowband.limitReason, ExposureLimitReason.filterPassband);
      },
    );

    test('unguided equatorial shrinks ceiling with longer focal length', () {
      final ExposureRecommendation shortFl = ExposureRecommendation.suggest(
        focalRatio: 5.0,
        focalLengthMm: 250,
        trackingMode: TrackingMode.equatorialMount,
        bortleClass: 3,
      );
      final ExposureRecommendation longFl = ExposureRecommendation.suggest(
        focalRatio: 5.0,
        focalLengthMm: 1200,
        trackingMode: TrackingMode.equatorialMount,
        bortleClass: 3,
      );
      expect(longFl.recommendedSubSec, lessThan(shortFl.recommendedSubSec));
      expect(longFl.limitReason, ExposureLimitReason.trackingDrift);
    });

    test(
      'maintains 0 < min <= recommended <= max across all modes and extremes',
      () {
        const List<double> focalRatios = <double>[1.4, 2.0, 4.0, 10.0];
        const List<int> bortles = <int>[1, 5, 9];
        const List<Set<ObservingFilter>> filterSets = <Set<ObservingFilter>>[
          <ObservingFilter>{},
          <ObservingFilter>{ObservingFilter.dualBand},
        ];

        for (final TrackingMode mode in TrackingMode.values) {
          for (final double fRatio in focalRatios) {
            const double fl = 135.0;
            final NpfResult npf = NpfResult.compute(
              focalRatio: fRatio,
              focalLengthMm: fl,
              pixelSizeUm: 3.76,
            );
            for (final int bortle in bortles) {
              for (final Set<ObservingFilter> filters in filterSets) {
                final ExposureRecommendation rec =
                    ExposureRecommendation.suggest(
                      focalRatio: fRatio,
                      focalLengthMm: fl,
                      trackingMode: mode,
                      npf: npf,
                      bortleClass: bortle,
                      filters: filters,
                    );
                expect(
                  rec.minSubSec,
                  greaterThan(0),
                  reason: '$mode f/$fRatio B$bortle $filters',
                );
                expect(
                  rec.minSubSec,
                  lessThanOrEqualTo(rec.recommendedSubSec),
                  reason: '$mode f/$fRatio B$bortle $filters',
                );
                expect(
                  rec.recommendedSubSec,
                  lessThanOrEqualTo(rec.maxSubSec),
                  reason: '$mode f/$fRatio B$bortle $filters',
                );
              }
            }
          }
        }

        // Fast lens on unguided tracker under heavy light pollution:
        // skyCapSec = 12 * (2/4)^2 = 3.0 s (< 5 s floor).
        final ExposureRecommendation fastCity = ExposureRecommendation.suggest(
          focalRatio: 2.0,
          focalLengthMm: 135,
          trackingMode: TrackingMode.equatorialMount,
          bortleClass: 9,
        );
        expect(fastCity.recommendedSubSec, closeTo(3.0, 1e-6));
        expect(
          fastCity.minSubSec,
          lessThanOrEqualTo(fastCity.recommendedSubSec),
        );
        expect(fastCity.maxSubSec, closeTo(3.0, 1e-6));
      },
    );
  });

  group('ImagingCalculator with EquipmentProfile', () {
    test('handles naked eye and binoculars as missingOptics', () {
      final EquipmentProfile eye = EquipmentPresets.nakedEye.toProfile(
        profileId: 'eye',
        name: 'Eyes',
      );
      final ImagingPlan eyePlan = ImagingCalculator.analyze(eye);
      expect(eyePlan.readiness, ImagingReadiness.missingOptics);
      expect(eyePlan.fov, isNull);
      expect(eyePlan.npf, isNull);
      expect(eyePlan.exposure, isNull);

      final EquipmentProfile bino = EquipmentPresets.bino10x50.toProfile(
        profileId: 'bino',
        name: '10x50',
      );
      final ImagingPlan binoPlan = ImagingCalculator.analyze(bino);
      expect(binoPlan.readiness, ImagingReadiness.missingOptics);
    });

    test('handles telescope without camera as missingCamera', () {
      final EquipmentProfile scope = EquipmentPresets.refractor80Ed.toProfile(
        profileId: '80ed',
        name: '80ED',
      );
      final ImagingPlan plan = ImagingCalculator.analyze(scope);
      expect(plan.readiness, ImagingReadiness.missingCamera);
      expect(plan.fov, isNull);
      expect(plan.npf, isNull);
      expect(plan.exposure, isNotNull);
    });

    test('computes full plan and infers tracking mode from profile flags', () {
      final EquipmentProfile rig = EquipmentProfile(
        id: 'rig1',
        name: '80ED Guided',
        opticsKind: OpticsKind.telescope,
        apertureMm: 80,
        focalLengthMm: 480,
        camera: CameraSpec(
          sensorWidthMm: 23.5,
          sensorHeightMm: 15.6,
          pixelSizeUm: 3.76,
        ),
        hasEquatorialMount: true,
        hasGuider: true,
        filters: const <ObservingFilter>{ObservingFilter.dualBand},
      );

      final ImagingPlan plan = ImagingCalculator.analyze(
        rig,
        declinationDeg: 30,
        bortleClass: 6,
      );
      expect(plan.readiness, ImagingReadiness.ready);
      expect(plan.canComputeCameraFov, isTrue);
      expect(plan.canComputeNpf, isTrue);
      expect(plan.trackingMode, TrackingMode.guidedEquatorial);
      expect(plan.exposure!.usesNarrowband, isTrue);
      // The NPF rule takes the lowest declination in the frame, not its centre.
      expect(
        plan.npf!.declinationDeg,
        closeTo(30 - plan.fov!.diagonalDeg / 2, 1e-9),
      );

      final EquipmentProfile unguided = rig.copyWith(hasGuider: false);
      expect(
        ImagingCalculator.trackingModeFor(unguided),
        TrackingMode.equatorialMount,
      );
      final EquipmentProfile tripod = rig.copyWith(
        hasEquatorialMount: false,
        hasGuider: false,
      );
      expect(ImagingCalculator.trackingModeFor(tripod), TrackingMode.untracked);
    });

    test('derives crop factor from APS-C sensor diagonal when omitted', () {
      final EquipmentProfile apscRig = EquipmentProfile(
        id: 'apsc',
        name: '80ED APS-C',
        opticsKind: OpticsKind.telescope,
        apertureMm: 80,
        focalLengthMm: 480,
        camera: CameraSpec(
          sensorWidthMm: 23.5,
          sensorHeightMm: 15.6,
          pixelSizeUm: 3.76,
        ),
      );

      final ImagingPlan autoCrop = ImagingCalculator.analyze(apscRig);
      expect(autoCrop.npf!.rule500Seconds, closeTo(500 / (480 * 1.53), 0.02));

      final ImagingPlan explicitFullFrame = ImagingCalculator.analyze(
        apscRig,
        cropFactor: 1.0,
      );
      expect(explicitFullFrame.npf!.rule500Seconds, closeTo(500 / 480, 1e-6));
    });
  });
}
