import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/plan/visual_stars.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

void main() {
  late List<CatalogCandidate> candidates;

  setUpAll(() async {
    final CatalogDatabase db = CatalogDatabase.fromBytes(
      File(CatalogDatabase.assetPath).readAsBytesSync(),
    );
    candidates = await TonightPlanner.loadCandidates(db);
    await db.close();
  });

  CatalogCandidate named(String english) =>
      candidates.singleWhere((CatalogCandidate c) => c.englishName == english);

  TonightPlan plan(Instrument instrument, {int month = 10}) =>
      TonightPlanner.build(
        site: ObservingSite(
          id: 'taipei',
          name: 'Taipei',
          latitudeDeg: 25.03,
          longitudeDeg: 121.56,
          elevationM: 10,
          timeZoneId: 'Asia/Taipei',
        ),
        eveningDate: LocalDate(2026, month, 10),
        instrument: instrument,
        darkSky: SkyBrightness.fromBortle(3),
        candidates: candidates,
      );

  final Instrument telescope = Instrument.telescope(apertureMm: 200);

  test('a bright double or variable star is listed once', () {
    final CatalogCandidate vega = named('Vega');
    expect(vega.doublePairs, isNotEmpty);
    expect(vega.id, startsWith('HYG'));
    final CatalogCandidate algol = named('Algol');
    expect(algol.variable, isNotNull);
    // No second candidate sits on the same position.
    for (final CatalogCandidate star in <CatalogCandidate>[vega, algol]) {
      final Iterable<CatalogCandidate> there = candidates.where(
        (CatalogCandidate c) =>
            c.raHours != null &&
            c.dsoType == null &&
            (c.raHours! - star.raHours!).abs() < 0.0005 &&
            (c.decDeg! - star.decDeg!).abs() < 0.005,
      );
      expect(there, hasLength(1));
    }
  });

  test('ids are unique', () {
    final Set<String> ids = <String>{
      for (final CatalogCandidate c in candidates) c.id,
    };
    expect(ids, hasLength(candidates.length));
  });

  test('VSX Bayer names are written with Greek letters', () {
    expect(VisualStars.greekName('alf Ori'), 'α Ori');
    expect(VisualStars.greekName('mu. Cep'), 'μ Cep');
    expect(VisualStars.greekName('gam02 Vel'), 'γ² Vel');
    expect(VisualStars.greekName('R Leo'), 'R Leo');
    expect(VisualStars.greekName('V0335 Sgr'), 'V0335 Sgr');
  });

  test('doubles and variables are scored and filtered by category', () {
    final TonightPlan p = plan(telescope);
    final List<PlannedTarget> doubles = p.query(
      category: TargetCategory.doubleStar,
    );
    final List<PlannedTarget> variables = p.query(
      category: TargetCategory.variableStar,
    );
    expect(doubles, isNotEmpty);
    expect(variables, isNotEmpty);
    expect(doubles.every((PlannedTarget t) => t.doublePair != null), isTrue);
    expect(
      variables.every((PlannedTarget t) => t.variableEstimate != null),
      isTrue,
    );
    // Albireo splits in this telescope.
    final PlannedTarget albireo = doubles.firstWhere(
      (PlannedTarget t) => t.candidate.englishName == 'Albireo',
    );
    expect(albireo.splitsDoublePair, isTrue);
    expect(albireo.doublePair!.separationArcsec, greaterThan(30));
  });

  test('faint entries stay out of the unfiltered list and the schedule', () {
    final TonightPlan p = plan(telescope);
    final List<PlannedTarget> all = p.query();
    expect(all.where((PlannedTarget t) => !t.isListedUnderAll), isEmpty);
    int scheduled(TargetCategory c) => p.targets
        .where((PlannedTarget t) => t.isScheduled && t.candidate.category == c)
        .length;
    expect(
      scheduled(TargetCategory.doubleStar),
      lessThanOrEqualTo(TonightPlanner.maxScheduledDoubles),
    );
    expect(
      scheduled(TargetCategory.variableStar),
      lessThanOrEqualTo(TonightPlanner.maxScheduledVariables),
    );
    expect(p.visibleCount, all.length);
  });

  test('a bright star the eye cannot split stays a plain star', () {
    final PlannedTarget vega = plan(const Instrument.nakedEye(), month: 8)
        .targets
        .singleWhere((PlannedTarget t) => t.candidate.englishName == 'Vega');
    expect(vega.splitsDoublePair, isFalse);
    expect(vega.candidate.category, isNot(TargetCategory.doubleStar));
    expect(vega.isVisible, isTrue);
  });
}
