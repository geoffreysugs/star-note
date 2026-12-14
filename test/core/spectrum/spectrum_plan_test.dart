import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart' show LocalDate;
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/spectrum/spectrum.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late CatalogDatabase db;
  late SpectrumCatalogData catalogData;

  final ObservingSite taipei = ObservingSite(
    id: 'taipei',
    name: 'Taipei',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
    timeZoneId: 'Asia/Taipei',
  );

  final ObservingSite sydney = ObservingSite(
    id: 'sydney',
    name: 'Sydney',
    latitudeDeg: -33.8688,
    longitudeDeg: 151.2093,
    elevationM: 20,
    timeZoneId: 'Australia/Sydney',
  );

  final ObservingSite tromso = ObservingSite(
    id: 'tromso',
    name: 'Tromsø',
    latitudeDeg: 69.649,
    longitudeDeg: 18.956,
    elevationM: 10,
    timeZoneId: 'Europe/Berlin',
  );

  final EquipmentProfile scope200Grating = EquipmentProfile(
    id: 'c8-sa100',
    name: '200mm + SA100',
    opticsKind: OpticsKind.telescope,
    apertureMm: 200,
    spectrograph: SpectrographKind.transmissionGrating,
  );

  final EquipmentProfile scope80HighRes = EquipmentProfile(
    id: 'ed80-hires',
    name: '80mm + R1000',
    opticsKind: OpticsKind.telescope,
    apertureMm: 80,
    spectrograph: SpectrographKind.highResSpectrograph,
  );

  final SkyBrightness ruralSky = SkyBrightness.fromSqm(21.2);

  setUpAll(() async {
    final Uint8List bytes = await File('assets/data/catalog.sqlite')
        .readAsBytes();
    db = CatalogDatabase.fromBytes(bytes);
    catalogData = await SpectrumPlanner.loadCatalogData(db);
  });

  tearDownAll(() async {
    await db.close();
  });

  group('SpectralCatalog integrity', () {
    test(
      'curated special stars and emission nebulae have unique valid specs',
      () {
        final List<SpectralTargetSpec> all = <SpectralTargetSpec>[
          ...SpectralCatalog.specialStars,
          ...SpectralCatalog.emissionNebulae,
        ];
        final Set<String> ids = <String>{};
        for (final SpectralTargetSpec s in all) {
          expect(ids.add(s.id), isTrue, reason: 'duplicate id ${s.id}');
          expect(s.raHours, inInclusiveRange(0.0, 24.0), reason: s.id);
          expect(s.decDeg, inInclusiveRange(-90.0, 90.0), reason: s.id);
          expect(s.keyLines, isNotEmpty, reason: s.id);
        }
        expect(SpectralCatalog.beStars, isNotEmpty);
        expect(SpectralCatalog.carbonStars, isNotEmpty);
        expect(SpectralCatalog.wolfRayetStars, isNotEmpty);
        expect(SpectralCatalog.mTypeStars, isNotEmpty);
        expect(SpectralCatalog.planetaryNebulae, isNotEmpty);
        expect(SpectralCatalog.hiiRegions, isNotEmpty);
      },
    );

    test('loadCatalogData populates all 7 MK classes and A0V standards', () {
      for (final SpectralClass cls in SpectralClass.values) {
        expect(
          catalogData.tourCandidatesByClass[cls],
          isNotEmpty,
          reason: 'missing HYG candidates for ${cls.letter}',
        );
      }
      expect(catalogData.a0vStandards.length, greaterThan(30));
      for (final SpectralTargetSpec std in catalogData.a0vStandards) {
        expect(SpectralTypeParser.isA0VStandard(std.spectralType), isTrue);
      }
    });
  });

  group('SpectrumPlanner', () {
    test(
      'builds full OBAFGKM tour and special/emission lists for Taipei winter',
      () {
        final SpectrumPlan plan = SpectrumPlanner.build(
          site: taipei,
          eveningDate: const LocalDate(2026, 1, 15),
          equipment: scope200Grating,
          darkSky: ruralSky,
          catalog: catalogData,
        );

        expect(plan.limits.isEstimatedWithDefaultGrating, isFalse);
        expect(plan.missingTourClasses, isEmpty);
        expect(plan.obafgkmTour.length, 7);
        expect(<SpectralClass?>[
          for (final PlannedSpectrumTarget t in plan.obafgkmTour)
            t.target.spectralClass,
        ], SpectralClass.values);

        for (final PlannedSpectrumTarget t in plan.allTargets) {
          expect(t.isFeasible, isTrue, reason: t.target.id);
          expect(
            t.bestPosition.altitudeDeg,
            greaterThanOrEqualTo(SpectrumPlanner.defaultMinAltitudeDeg),
            reason: t.target.id,
          );
          expect(t.marginMag, greaterThanOrEqualTo(0.0), reason: t.target.id);
          expect(t.observableSpans, isNotEmpty, reason: t.target.id);
          expect(t.altitudesDeg.length, plan.grid.count);

          final CalibrationStandardMatch? std = t.calibrationStandard;
          expect(
            std,
            isNotNull,
            reason: 'expected A0V standard for ${t.target.id}',
          );
          expect(std!.star.id, isNot(t.target.id));
          expect(
            std.position.altitudeDeg,
            greaterThanOrEqualTo(SpectrumPlanner.defaultMinAltitudeDeg),
          );
          expect(
            SpectralTypeParser.isA0VStandard(std.star.spectralType),
            isTrue,
          );
          expect(std.altitudeDiffDeg, lessThan(15.0));
        }

        // Winter sky from Taipei should include Betelgeuse, Orion Nebula, etc.
        final Set<String> specialIds = <String>{
          for (final PlannedSpectrumTarget t in plan.specialTargets)
            t.target.id,
        };
        final Set<String> emissionIds = <String>{
          for (final PlannedSpectrumTarget t in plan.emissionTargets)
            t.target.id,
        };
        expect(specialIds, contains('HYG27919')); // Betelgeuse (M-type)
        expect(specialIds, contains('HYG26386')); // Zeta Tau (Be)
        expect(emissionIds, contains('NGC1976')); // M42 (H II)
      },
    );

    test('Southern Hemisphere (Sydney) finds southern WR and H II targets', () {
      final SpectrumPlan plan = SpectrumPlanner.build(
        site: sydney,
        eveningDate: const LocalDate(2026, 3, 15),
        equipment: scope200Grating,
        darkSky: ruralSky,
        catalog: catalogData,
      );

      expect(plan.obafgkmTour.length, 7);
      final Set<String> specialIds = <String>{
        for (final PlannedSpectrumTarget t in plan.specialTargets) t.target.id,
      };
      final Set<String> emissionIds = <String>{
        for (final PlannedSpectrumTarget t in plan.emissionTargets) t.target.id,
      };
      expect(specialIds, contains('HYG39840')); // Gamma2 Vel (WR)
      expect(emissionIds, contains('NGC3372')); // Carina Nebula (H II)
    });

    test(
      'equipment limit filters out faint targets for smaller/higher-res setup',
      () {
        // August evening in Taipei: Cygnus (WR 140 mag 6.85, WR 137 mag 7.91,
        // M57 mag 8.80, NGC 7027 mag 8.50) is high overhead.
        final SpectrumPlan gratingPlan = SpectrumPlanner.build(
          site: taipei,
          eveningDate: const LocalDate(2026, 8, 15),
          equipment: scope200Grating,
          darkSky: ruralSky,
          catalog: catalogData,
        );
        final SpectrumPlan highResSmallPlan = SpectrumPlanner.build(
          site: taipei,
          eveningDate: const LocalDate(2026, 8, 15),
          equipment: scope80HighRes,
          darkSky: ruralSky,
          catalog: catalogData,
        );
        final SpectrumPlan highResAll = SpectrumPlanner.build(
          site: taipei,
          eveningDate: const LocalDate(2026, 8, 15),
          equipment: scope80HighRes,
          darkSky: ruralSky,
          catalog: catalogData,
          includeInfeasible: true,
        );

        final Set<String> gratingSpecialIds = <String>{
          for (final PlannedSpectrumTarget t in gratingPlan.specialTargets)
            t.target.id,
        };
        final Set<String> smallSpecialIds = <String>{
          for (final PlannedSpectrumTarget t in highResSmallPlan.specialTargets)
            t.target.id,
        };
        expect(gratingSpecialIds, contains('WR140'));
        expect(smallSpecialIds, isNot(contains('WR140')));
        expect(
          highResSmallPlan.filteredOutCount,
          greaterThan(gratingPlan.filteredOutCount),
        );

        final PlannedSpectrumTarget wr140 = highResAll.specialTargets
            .firstWhere((PlannedSpectrumTarget t) => t.target.id == 'WR140');
        expect(wr140.isFeasible, isFalse);
        expect(wr140.infeasibleReason, SpectrumInfeasibleReason.tooFaint);
      },
    );

    test('works with default grating estimate when no spectrograph is set', () {
      final SpectrumPlan plan = SpectrumPlanner.build(
        site: taipei,
        eveningDate: const LocalDate(2026, 1, 15),
        darkSky: ruralSky,
        catalog: catalogData,
      );
      expect(plan.limits.isEstimatedWithDefaultGrating, isTrue);
      expect(plan.obafgkmTour, isNotEmpty);
    });

    test('handles polar day gracefully with empty feasible lists', () {
      final SpectrumPlan plan = SpectrumPlanner.build(
        site: tromso,
        eveningDate: const LocalDate(2026, 6, 21),
        equipment: scope200Grating,
        darkSky: ruralSky,
        catalog: catalogData,
      );
      expect(plan.night.darkness, Darkness.polarDay);
      expect(plan.obafgkmTour, isEmpty);
      expect(plan.missingTourClasses, SpectralClass.values);
      expect(plan.specialTargets, isEmpty);
      expect(plan.emissionTargets, isEmpty);
    });
  });

  group('StandardStarMatcher', () {
    test('picks the A0V standard closest in altitude and never self-pairs', () {
      final Observer obs = Observer(
        latitudeDeg: taipei.latitudeDeg,
        longitudeDeg: taipei.longitudeDeg,
        elevationM: taipei.elevationM,
      );
      final DateTime time = DateTime.utc(2026, 1, 15, 14);

      // Compute exact altitudes of all A0V standards at this instant to pick
      // a reference target and verify StandardStarMatcher picks the true
      // minimum |alt_std - alt_target|.
      final List<SpectralTargetSpec> stds = catalogData.a0vStandards;
      final SpectralTargetSpec target = stds.first; // Vega or brightest A0V
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
          AstroEngine.fixedHorizon(
            Float64List.fromList(<double>[target.raHours]),
            Float64List.fromList(<double>[target.decDeg]),
            time,
            obs,
          );
      final double targetAlt = h.altitudeDeg.first > 20
          ? h.altitudeDeg.first
          : 45.0;

      final CalibrationStandardMatch? match = StandardStarMatcher.match(
        standards: stds,
        observer: obs,
        time: time,
        targetRaHours: target.raHours,
        targetDecDeg: target.decDeg,
        targetAltitudeDeg: targetAlt,
        excludeId: target.id,
      );
      expect(match, isNotNull);
      expect(match!.star.id, isNot(target.id));

      // Brute-force check that no other valid A0V standard is strictly closer
      // in altitude.
      final Float64List raArr = Float64List.fromList(<double>[
        for (final SpectralTargetSpec s in stds) s.raHours,
      ]);
      final Float64List decArr = Float64List.fromList(<double>[
        for (final SpectralTargetSpec s in stds) s.decDeg,
      ]);
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) allH =
          AstroEngine.fixedHorizon(raArr, decArr, time, obs);
      double minDiff = double.infinity;
      for (int i = 0; i < stds.length; i++) {
        if (stds[i].id == target.id || stds[i].magnitude > 5.5) {
          continue;
        }
        final double alt = allH.altitudeDeg[i];
        if (alt < StandardStarMatcher.defaultMinAltitudeDeg) {
          continue;
        }
        final double diff = (alt - targetAlt).abs();
        if (diff < minDiff) {
          minDiff = diff;
        }
      }
      expect(match.altitudeDiffDeg, closeTo(minDiff, 1e-9));
    });
  });
}
