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

  final EquipmentProfile scope200HighRes = EquipmentProfile(
    id: 'c8-hires',
    name: '200mm + R1000',
    opticsKind: OpticsKind.telescope,
    apertureMm: 200,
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
        for (final SpectralTargetSpec star in SpectralCatalog.specialStars) {
          expect(star.sizeArcmin, isNull, reason: star.id);
        }
        for (final SpectralTargetSpec neb in SpectralCatalog.emissionNebulae) {
          expect(neb.sizeArcmin, isNotNull, reason: neb.id);
          expect(neb.sizeArcmin!, greaterThan(0.0), reason: neb.id);
        }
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

        // Winter sky from Taipei with a slitless grating should include
        // Betelgeuse, Zeta Tau, and compact PNs (e.g. NGC 7662 / IC 418),
        // while excluding extended nebulae such as M42.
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
        expect(emissionIds, contains('NGC7662')); // Blue Snowball (compact PN)
        expect(emissionIds, isNot(contains('NGC1976'))); // M42 too extended
      },
    );

    test(
      'slitless grating excludes extended M42 while keeping compact PNs',
      () {
        final SpectrumPlan gratingFeasible = SpectrumPlanner.build(
          site: taipei,
          eveningDate: const LocalDate(2026, 1, 15),
          equipment: scope200Grating,
          darkSky: ruralSky,
          catalog: catalogData,
        );
        final SpectrumPlan gratingAll = SpectrumPlanner.build(
          site: taipei,
          eveningDate: const LocalDate(2026, 1, 15),
          equipment: scope200Grating,
          darkSky: ruralSky,
          catalog: catalogData,
          includeInfeasible: true,
        );
        final SpectrumPlan defaultGratingAll = SpectrumPlanner.build(
          site: taipei,
          eveningDate: const LocalDate(2026, 1, 15),
          darkSky: ruralSky,
          catalog: catalogData,
          includeInfeasible: true,
        );

        final Set<String> feasibleEmissionIds = <String>{
          for (final PlannedSpectrumTarget t in gratingFeasible.emissionTargets)
            t.target.id,
        };
        expect(feasibleEmissionIds, contains('NGC7662'));
        expect(feasibleEmissionIds, isNot(contains('NGC1976')));

        final PlannedSpectrumTarget m42 = gratingAll.emissionTargets.firstWhere(
          (PlannedSpectrumTarget t) => t.target.id == 'NGC1976',
        );
        expect(m42.isFeasible, isFalse);
        expect(
          m42.infeasibleReason,
          SpectrumInfeasibleReason.tooExtendedForSlitless,
        );
        expect(m42.observableSpans, isEmpty);

        // Fallback default grating (no spectrograph configured) applies the
        // same slitless extent check.
        final PlannedSpectrumTarget defaultM42 = defaultGratingAll
            .emissionTargets
            .firstWhere((PlannedSpectrumTarget t) => t.target.id == 'NGC1976');
        expect(defaultM42.isFeasible, isFalse);
        expect(
          defaultM42.infeasibleReason,
          SpectrumInfeasibleReason.tooExtendedForSlitless,
        );
      },
    );

    test('high-res slit spectrograph keeps extended M42 feasible', () {
      final SpectrumPlan highResPlan = SpectrumPlanner.build(
        site: taipei,
        eveningDate: const LocalDate(2026, 1, 15),
        equipment: scope200HighRes,
        darkSky: ruralSky,
        catalog: catalogData,
      );

      final Set<String> emissionIds = <String>{
        for (final PlannedSpectrumTarget t in highResPlan.emissionTargets)
          t.target.id,
      };
      expect(emissionIds, contains('NGC1976')); // M42 feasible with slit
    });

    test(
      'Southern Hemisphere (Sydney) finds southern WR and nebula targets',
      () {
        final SpectrumPlan gratingPlan = SpectrumPlanner.build(
          site: sydney,
          eveningDate: const LocalDate(2026, 3, 15),
          equipment: scope200Grating,
          darkSky: ruralSky,
          catalog: catalogData,
        );
        final SpectrumPlan highResPlan = SpectrumPlanner.build(
          site: sydney,
          eveningDate: const LocalDate(2026, 3, 15),
          equipment: scope200HighRes,
          darkSky: ruralSky,
          catalog: catalogData,
        );

        expect(gratingPlan.obafgkmTour.length, 7);
        final Set<String> specialIds = <String>{
          for (final PlannedSpectrumTarget t in gratingPlan.specialTargets)
            t.target.id,
        };
        final Set<String> gratingEmissionIds = <String>{
          for (final PlannedSpectrumTarget t in gratingPlan.emissionTargets)
            t.target.id,
        };
        final Set<String> highResEmissionIds = <String>{
          for (final PlannedSpectrumTarget t in highResPlan.emissionTargets)
            t.target.id,
        };
        expect(specialIds, contains('HYG39840')); // Gamma2 Vel (WR)
        expect(gratingEmissionIds, contains('NGC3132')); // Compact southern PN
        expect(
          gratingEmissionIds,
          isNot(contains('NGC3372')),
        ); // Carina extended
        expect(
          highResEmissionIds,
          contains('NGC3372'),
        ); // Carina feasible w/ slit
      },
    );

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
    test('picks smallest angular separation within 2° of min altitude diff and never self-pairs', () {
      final Observer obs = Observer(
        latitudeDeg: taipei.latitudeDeg,
        longitudeDeg: taipei.longitudeDeg,
        elevationM: taipei.elevationM,
      );
      final DateTime time = DateTime.utc(2026, 1, 15, 14);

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

      // Brute-force check of the two-stage rule:
      // 1. altitudeDiffDeg <= minDiff + altitudeToleranceDeg
      // 2. Within that band, angularSeparationDeg is the minimum.
      final Float64List raArr = Float64List.fromList(<double>[
        for (final SpectralTargetSpec s in stds) s.raHours,
      ]);
      final Float64List decArr = Float64List.fromList(<double>[
        for (final SpectralTargetSpec s in stds) s.decDeg,
      ]);
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) allH =
          AstroEngine.fixedHorizon(raArr, decArr, time, obs);
      final Equatorial targetEq = Equatorial(target.raHours, target.decDeg);

      double minDiff = double.infinity;
      final List<({double diff, double sep})> valid =
          <({double diff, double sep})>[];
      for (int i = 0; i < stds.length; i++) {
        if (stds[i].id == target.id || stds[i].magnitude > 5.5) {
          continue;
        }
        final double alt = allH.altitudeDeg[i];
        if (alt < StandardStarMatcher.defaultMinAltitudeDeg) {
          continue;
        }
        final double diff = (alt - targetAlt).abs();
        final double sep = angularSeparationDeg(
          targetEq,
          Equatorial(stds[i].raHours, stds[i].decDeg),
        );
        if (diff < minDiff) {
          minDiff = diff;
        }
        valid.add((diff: diff, sep: sep));
      }

      final double altCeiling =
          minDiff + StandardStarMatcher.altitudeToleranceDeg;
      expect(match.altitudeDiffDeg, lessThanOrEqualTo(altCeiling + 1e-9));

      double minSepInBand = double.infinity;
      for (final ({double diff, double sep}) c in valid) {
        if (c.diff <= altCeiling && c.sep < minSepInBand) {
          minSepInBand = c.sep;
        }
      }
      expect(match.angularSeparationDeg, closeTo(minSepInBand, 1e-9));
    });

    test('prefers nearby star over opposite-sky star within 2° altitude band', () {
      // At the North Pole, altitude ≈ declination and RA maps directly to
      // azimuth, giving exact geometric control over altitudeDiff vs angular
      // separation.
      const Observer pole = Observer(latitudeDeg: 90.0, longitudeDeg: 0.0);
      final DateTime time = DateTime.utc(2026, 1, 15, 14);
      const double targetRa = 0.0;
      const double targetDec = 45.0;
      final double targetAlt = AstroEngine.fixedHorizon(
        Float64List.fromList(<double>[targetRa]),
        Float64List.fromList(<double>[targetDec]),
        time,
        pole,
      ).altitudeDeg.first;

      SpectralTargetSpec syntheticA0V({
        required String id,
        required double raHours,
        required double decDeg,
        double mag = 3.0,
      }) => SpectralTargetSpec(
        id: id,
        designation: id,
        category: SpectralTargetCategory.obafgkmTour,
        spectralClass: SpectralClass.a,
        spectralType: 'A0V',
        raHours: raHours,
        decDeg: decDeg,
        magnitude: mag,
        keyLines: const <SpectralLine>[],
      );

      // altDiff ≈ 0.3°, opposite side of sky (sep ≈ 90°).
      final SpectralTargetSpec closeAltFarSky = syntheticA0V(
        id: 'FAR_CLOSE_ALT',
        raHours: 12.0,
        decDeg: 45.3,
      );
      // altDiff ≈ 1.5° (within bestAltDiff + 2.0°), nearby (sep ≈ 5.5°).
      final SpectralTargetSpec withinTolNearSky = syntheticA0V(
        id: 'NEAR_WITHIN_TOL',
        raHours: 0.5,
        decDeg: 46.5,
      );
      // altDiff ≈ 3.0° (outside bestAltDiff + 2.0°), very nearby (sep ≈ 3.1°).
      final SpectralTargetSpec outsideTolNearSky = syntheticA0V(
        id: 'NEAR_OUTSIDE_TOL',
        raHours: 0.1,
        decDeg: 48.0,
      );

      // Within tolerance: nearby star beats opposite-sky star.
      final CalibrationStandardMatch? chosenWithin = StandardStarMatcher.match(
        standards: <SpectralTargetSpec>[closeAltFarSky, withinTolNearSky],
        observer: pole,
        time: time,
        targetRaHours: targetRa,
        targetDecDeg: targetDec,
        targetAltitudeDeg: targetAlt,
      );
      expect(chosenWithin, isNotNull);
      expect(chosenWithin!.star.id, withinTolNearSky.id);
      expect(chosenWithin.altitudeDiffDeg, lessThan(2.0));
      expect(chosenWithin.angularSeparationDeg, lessThan(10.0));

      // Outside tolerance: closer-altitude star wins even if farther in sky.
      final CalibrationStandardMatch? chosenOutside = StandardStarMatcher.match(
        standards: <SpectralTargetSpec>[closeAltFarSky, outsideTolNearSky],
        observer: pole,
        time: time,
        targetRaHours: targetRa,
        targetDecDeg: targetDec,
        targetAltitudeDeg: targetAlt,
      );
      expect(chosenOutside, isNotNull);
      expect(chosenOutside!.star.id, closeAltFarSky.id);
    });
  });
}
