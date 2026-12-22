import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart' show LocalDate;
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/spectrum/spectrum.dart';

void main() {
  final ObservingSite site = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );
  final SpectrumCatalogData empty = SpectrumCatalogData(
    tourCandidatesByClass: const <SpectralClass, List<SpectralTargetSpec>>{},
    a0vStandards: const <SpectralTargetSpec>[],
  );

  SpectrumPlan build(LocalDate date, {EquipmentProfile? equipment}) =>
      SpectrumPlanner.build(
        site: site,
        eveningDate: date,
        darkSky: SkyBrightness.fromBortle(3),
        catalog: empty,
        equipment: equipment,
      );

  test('lists the Moon and the four giant planets, never the Sun', () {
    final SpectrumPlan plan = build(const LocalDate(2026, 12, 22));
    expect(
      <Body?>[for (final t in plan.solarSystemTargets) t.target.body],
      <Body>[Body.moon, Body.jupiter, Body.saturn, Body.uranus, Body.neptune],
    );
  });

  test('a slitless grating cannot take the Moon', () {
    final SpectrumPlan plan = build(const LocalDate(2026, 12, 22));
    final PlannedSpectrumTarget moon = plan.solarSystemTargets.first;
    expect(
      moon.infeasibleReason,
      SpectrumInfeasibleReason.tooExtendedForSlitless,
    );
  });

  test('reflected light is only taken while the Sun is down', () {
    final Observer observer = Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    );
    // Every week for a year covers each phase and planet season.
    LocalDate date = const LocalDate(2026, 1, 1);
    for (int week = 0; week < 52; week++) {
      for (final PlannedSpectrumTarget t in build(date).solarSystemTargets) {
        if (!t.isFeasible) continue;
        expect(
          AstroEngine.position(
            Body.sun,
            t.bestTime,
            observer,
            refraction: false,
          ).horizontal.altitudeDeg,
          lessThan(0),
        );
        expect(t.bestPosition.altitudeDeg, greaterThanOrEqualTo(15));
      }
      date = date.addDays(7);
    }
  });

  test('methane bands are on the planets and not on the Moon', () {
    final SpectrumPlan plan = build(const LocalDate(2026, 12, 22));
    for (final PlannedSpectrumTarget t in plan.solarSystemTargets) {
      final List<double> methane = <double>[
        for (final SpectralLine l in t.target.keyLines)
          if (l.label == 'CH₄') l.wavelengthNm,
      ];
      expect(methane, switch (t.target.body) {
        Body.moon => isEmpty,
        Body.jupiter || Body.saturn => <double>[619.0, 726.6],
        _ => <double>[541.4, 576.0, 619.0, 666.3, 726.6],
      });
    }
  });
}
