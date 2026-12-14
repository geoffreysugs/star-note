import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/solar/solar_safety.dart';

void main() {
  EquipmentProfile makeTelescope({
    Set<ObservingFilter> filters = const <ObservingFilter>{},
  }) => EquipmentProfile(
    id: 'eq-1',
    name: '80mm Refractor',
    opticsKind: OpticsKind.telescope,
    apertureMm: 80,
    focalLengthMm: 480,
    filters: filters,
  );

  group('SolarSafetyGate', () {
    test('blocks recommendations when safety notice is not acknowledged', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: makeTelescope(
          filters: const <ObservingFilter>{ObservingFilter.solarWhiteLight},
        ),
        safetyAcknowledged: false,
      );

      expect(assessment.allowsTelescopeRecommendations, isFalse);
      expect(
        assessment.blockReason,
        SolarGateBlockReason.safetyNotAcknowledged,
      );
      expect(assessment.hasCertifiedSolarFilter, isTrue);
      expect(assessment.recommendedTargets, isEmpty);
    });

    test('blocks recommendations when no equipment profile is selected', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: null,
        safetyAcknowledged: true,
      );

      expect(assessment.allowsTelescopeRecommendations, isFalse);
      expect(assessment.blockReason, SolarGateBlockReason.noEquipmentProfile);
      expect(assessment.hasCertifiedSolarFilter, isFalse);
      expect(assessment.recommendedTargets, isEmpty);
    });

    test('blocks recommendations when equipment has no solar filter', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: makeTelescope(),
        safetyAcknowledged: true,
      );

      expect(assessment.allowsTelescopeRecommendations, isFalse);
      expect(
        assessment.blockReason,
        SolarGateBlockReason.noCertifiedSolarFilter,
      );
      expect(assessment.hasCertifiedSolarFilter, isFalse);
      expect(assessment.hasUnsafeNightHAlphaOnly, isFalse);
      expect(assessment.recommendedTargets, isEmpty);
    });

    test('rejects ALL nighttime filters including deep-sky H-alpha and flags confusion risk', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: makeTelescope(
          filters: const <ObservingFilter>{
            ObservingFilter.hAlpha,
            ObservingFilter.oiii,
            ObservingFilter.dualBand,
            ObservingFilter.uhc,
            ObservingFilter.lightPollution,
            ObservingFilter.sII,
          },
        ),
        safetyAcknowledged: true,
      );

      expect(assessment.allowsTelescopeRecommendations, isFalse);
      expect(
        assessment.blockReason,
        SolarGateBlockReason.noCertifiedSolarFilter,
      );
      expect(assessment.certifiedSolarFilters, isEmpty);
      expect(assessment.hasUnsafeNightHAlphaOnly, isTrue);
      expect(assessment.recommendedTargets, isEmpty);

      for (final ObservingFilter f in ObservingFilter.values) {
        if (!f.isSolar) {
          expect(SolarSafetyGate.targetsForFilter(f), isEmpty);
        }
      }
    });

    test('maps white-light solar filter to photospheric targets', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: makeTelescope(
          filters: const <ObservingFilter>{ObservingFilter.solarWhiteLight},
        ),
        safetyAcknowledged: true,
      );

      expect(assessment.allowsTelescopeRecommendations, isTrue);
      expect(assessment.blockReason, isNull);
      expect(
        assessment.recommendedTargets
            .map((SolarObservationTarget t) => t.feature)
            .toList(),
        containsAll(<SolarFeatureKind>[
          SolarFeatureKind.sunspots,
          SolarFeatureKind.faculae,
        ]),
      );
      expect(
        assessment.recommendedTargets.every(
          (SolarObservationTarget t) =>
              t.requiredFilter == ObservingFilter.solarWhiteLight &&
              !t.imagingOnly,
        ),
        isTrue,
      );
    });

    test('maps solar H-alpha filter to chromospheric targets', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: makeTelescope(
          filters: const <ObservingFilter>{ObservingFilter.solarHAlpha},
        ),
        safetyAcknowledged: true,
      );

      expect(assessment.allowsTelescopeRecommendations, isTrue);
      expect(assessment.hasUnsafeNightHAlphaOnly, isFalse);
      expect(
        assessment.recommendedTargets
            .map((SolarObservationTarget t) => t.feature)
            .toList(),
        containsAll(<SolarFeatureKind>[
          SolarFeatureKind.prominences,
          SolarFeatureKind.filaments,
          SolarFeatureKind.plages,
        ]),
      );
      expect(
        assessment.recommendedTargets.every(
          (SolarObservationTarget t) => !t.imagingOnly,
        ),
        isTrue,
      );
    });

    test('maps solar Ca-K filter to chromospheric network targets', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: makeTelescope(
          filters: const <ObservingFilter>{ObservingFilter.solarCaK},
        ),
        safetyAcknowledged: true,
      );

      expect(assessment.allowsTelescopeRecommendations, isTrue);
      expect(
        assessment.recommendedTargets
            .map((SolarObservationTarget t) => t.feature)
            .toList(),
        contains(SolarFeatureKind.chromosphericNetwork),
      );
      expect(
        assessment.recommendedTargets.every(
          (SolarObservationTarget t) => t.imagingOnly,
        ),
        isTrue,
      );
    });

    test('combines targets across multiple certified solar filters', () {
      final SolarSafetyAssessment assessment = SolarSafetyGate.evaluate(
        profile: makeTelescope(
          filters: const <ObservingFilter>{
            ObservingFilter.solarCaK,
            ObservingFilter.solarWhiteLight,
            ObservingFilter.solarHAlpha,
            ObservingFilter.uhc,
          },
        ),
        safetyAcknowledged: true,
      );

      expect(assessment.allowsTelescopeRecommendations, isTrue);
      expect(
        assessment.certifiedSolarFilters,
        equals(<ObservingFilter>{
          ObservingFilter.solarWhiteLight,
          ObservingFilter.solarHAlpha,
          ObservingFilter.solarCaK,
        }),
      );
      expect(
        assessment.recommendedTargets
            .map((SolarObservationTarget t) => t.requiredFilter)
            .toSet(),
        equals(certifiedSolarFilterKinds),
      );
    });
  });

  group('SolarSafetyRecord & FileSolarSafetyStore', () {
    test('round-trips JSON and validates current notice version', () {
      final DateTime now = DateTime.utc(2026, 12, 14, 3, 15);
      final SolarSafetyRecord confirmed = SolarSafetyRecord.confirm(now);
      expect(confirmed.isCurrentAcknowledged, isTrue);

      final SolarSafetyRecord parsed = SolarSafetyRecord.parse(
        confirmed.toJsonString(),
      );
      expect(parsed, confirmed);
      expect(parsed.isCurrentAcknowledged, isTrue);

      const SolarSafetyRecord outdated = SolarSafetyRecord(acknowledged: true);
      expect(outdated.isCurrentAcknowledged, isFalse);

      expect(
        () => SolarSafetyRecord.parse('{"formatVersion": 99}'),
        throwsFormatException,
      );
    });

    test(
      'persists atomically, handles BOM, and sets aside corrupt files',
      () async {
        final Directory tmp = await Directory.systemTemp.createTemp(
          'star_note_solar_safety_',
        );
        addTearDown(() => tmp.delete(recursive: true));

        final FileSolarSafetyStore store = FileSolarSafetyStore(tmp);
        expect((await store.load()).isCurrentAcknowledged, isFalse);

        final SolarSafetyRecord rec = SolarSafetyRecord.confirm(
          DateTime.utc(2026, 12, 14, 4),
        );
        await store.save(rec);
        expect(await store.load(), rec);

        // UTF-8 BOM tolerance.
        await store.file.writeAsString('\uFEFF${rec.toJsonString()}');
        expect(await store.load(), rec);

        // Corrupt file throws FormatException and can be set aside safely.
        await store.file.writeAsString('{broken');
        await expectLater(store.load(), throwsFormatException);
        final String? moved = await store.setAsideUnreadable();
        expect(moved, isNotNull);
        expect(File(moved!).existsSync(), isTrue);
        expect(store.file.existsSync(), isFalse);
        expect((await store.load()).isCurrentAcknowledged, isFalse);
      },
    );
  });
}
