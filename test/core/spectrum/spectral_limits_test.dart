import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/spectrum/spectral_limits.dart';

void main() {
  final SkyBrightness darkSky = SkyBrightness.fromSqm(21.5);
  final SkyBrightness urbanSky = SkyBrightness.fromSqm(18.0);

  EquipmentProfile scope({
    required double apertureMm,
    required SpectrographKind spectrograph,
  }) => EquipmentProfile(
    id: 'scope-${apertureMm.round()}-${spectrograph.name}',
    name: '${apertureMm.round()}mm',
    opticsKind: OpticsKind.telescope,
    apertureMm: apertureMm,
    spectrograph: spectrograph,
  );

  group('SpectralLimitModel', () {
    test('anchor values for 200mm grating and high-res under dark sky', () {
      final SpectralLimits grating = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 200,
          spectrograph: SpectrographKind.transmissionGrating,
        ),
        darkSky: darkSky,
      );
      expect(grating.isEstimatedWithDefaultGrating, isFalse);
      expect(grating.isEstimatedAperture, isFalse);
      expect(grating.approximateResolvingPower, 100);
      expect(grating.zenithContinuumLimitMag, closeTo(9.5, 0.01));
      expect(grating.zenithEmissionLimitMag, closeTo(11.0, 0.01));
      expect(grating.skyPenaltyMag, 0.0);

      final SpectralLimits highRes = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 200,
          spectrograph: SpectrographKind.highResSpectrograph,
        ),
        darkSky: darkSky,
      );
      expect(highRes.approximateResolvingPower, 1000);
      expect(highRes.zenithContinuumLimitMag, closeTo(7.5, 0.01));
      expect(highRes.zenithEmissionLimitMag, closeTo(9.0, 0.01));
    });

    test('monotonicity across aperture, resolution, sky, and altitude', () {
      final SpectralLimits small = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 80,
          spectrograph: SpectrographKind.transmissionGrating,
        ),
        darkSky: darkSky,
      );
      final SpectralLimits large = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 250,
          spectrograph: SpectrographKind.transmissionGrating,
        ),
        darkSky: darkSky,
      );
      final SpectralLimits urban = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 250,
          spectrograph: SpectrographKind.transmissionGrating,
        ),
        darkSky: urbanSky,
      );
      final SpectralLimits highRes = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 250,
          spectrograph: SpectrographKind.highResSpectrograph,
        ),
        darkSky: darkSky,
      );

      expect(
        large.zenithContinuumLimitMag,
        greaterThan(small.zenithContinuumLimitMag),
      );
      expect(
        large.zenithContinuumLimitMag,
        greaterThan(urban.zenithContinuumLimitMag),
      );
      expect(
        large.zenithContinuumLimitMag,
        greaterThan(highRes.zenithContinuumLimitMag),
      );

      final double alt60 = large.limitAtAltitude(
        altitudeDeg: 60,
        isEmissionNebula: false,
      );
      final double alt20 = large.limitAtAltitude(
        altitudeDeg: 20,
        isEmissionNebula: false,
      );
      final double horizon = large.limitAtAltitude(
        altitudeDeg: 0,
        isEmissionNebula: false,
      );
      expect(alt60, greaterThan(alt20));
      expect(horizon, double.negativeInfinity);
    });

    test('falls back to starter grating when spectrograph is none or null', () {
      final SpectralLimits noProfile = SpectralLimitModel.forEquipment(
        darkSky: darkSky,
      );
      expect(noProfile.isEstimatedWithDefaultGrating, isTrue);
      expect(noProfile.isEstimatedAperture, isTrue);
      expect(
        noProfile.effectiveSpectrograph,
        SpectrographKind.transmissionGrating,
      );
      expect(
        noProfile.effectiveApertureMm,
        SpectralLimitModel.defaultStarterApertureMm,
      );

      final SpectralLimits telescopeWithoutSpec =
          SpectralLimitModel.forEquipment(
            equipment: scope(
              apertureMm: 150,
              spectrograph: SpectrographKind.none,
            ),
            darkSky: darkSky,
          );
      expect(telescopeWithoutSpec.isEstimatedWithDefaultGrating, isTrue);
      expect(telescopeWithoutSpec.isEstimatedAperture, isFalse);
      expect(telescopeWithoutSpec.effectiveApertureMm, 150);
      expect(telescopeWithoutSpec.isTooExtendedForSlitless(65.0), isTrue);
      expect(telescopeWithoutSpec.isTooExtendedForSlitless(0.5), isFalse);
      expect(telescopeWithoutSpec.isTooExtendedForSlitless(null), isFalse);
    });

    test('slitless extent check applies only to transmission gratings', () {
      final SpectralLimits grating = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 200,
          spectrograph: SpectrographKind.transmissionGrating,
        ),
        darkSky: darkSky,
      );
      final SpectralLimits highRes = SpectralLimitModel.forEquipment(
        equipment: scope(
          apertureMm: 200,
          spectrograph: SpectrographKind.highResSpectrograph,
        ),
        darkSky: darkSky,
      );

      expect(
        grating.isTooExtendedForSlitless(
          SpectralLimitModel.slitlessMaxExtentArcmin,
        ),
        isFalse,
      );
      expect(
        grating.isTooExtendedForSlitless(
          SpectralLimitModel.slitlessMaxExtentArcmin + 0.1,
        ),
        isTrue,
      );
      expect(highRes.isTooExtendedForSlitless(90.0), isFalse);
    });
  });
}
