import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/recommendations.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/plan/visual_stars.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/tonight/tonight_format.dart';
import 'package:star_note/l10n/generated/app_localizations_en.dart';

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

  TonightPlan plan(
    Instrument instrument, {
    int month = 10,
    int bortle = 3,
    List<CatalogCandidate>? stars,
  }) => TonightPlanner.build(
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
    darkSky: SkyBrightness.fromBortle(bortle),
    candidates: stars ?? candidates,
  );

  final Instrument telescope = Instrument.telescope(apertureMm: 200);
  final Instrument binoculars = Instrument.binoculars(
    apertureMm: 50,
    magnification: 10,
  );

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

  test('a companion HYG lists on its own is folded into its primary', () {
    final Set<String> ids = <String>{
      for (final CatalogCandidate c in candidates) c.id,
    };
    // Capella, Castor and Alpha Centauri with their B components.
    expect(ids, containsAll(<String>['HYG24549', 'HYG36744', 'HYG71456']));
    for (final String companion in <String>[
      'HYG118360',
      'HYG118485',
      'HYG71453',
    ]) {
      expect(ids, isNot(contains(companion)));
    }
    expect(named('Castor').doublePairs, isNotEmpty);
    expect(named('Rigil Kentaurus').doublePairs, isNotEmpty);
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
    expect(VisualStars.greekName('khi Cyg'), 'χ Cyg');
    expect(VisualStars.greekName('psi 1 Aur'), 'ψ¹ Aur');
    expect(VisualStars.greekName('u. Her'), 'u Her');
    expect(VisualStars.greekName('L2 Pup'), 'L2 Pup');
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

  test('a wide pair whose companion is too faint is not reported as split', () {
    PlannedTarget star(Instrument instrument, int bortle) => plan(
      instrument,
      month: 12,
      bortle: bortle,
      stars: const <CatalogCandidate>[
        CatalogCandidate(
          id: 'HYG1',
          designation: 'HYG1',
          category: TargetCategory.star,
          raHours: 5.588,
          decDeg: -5.39,
          photometry: TargetPhotometry(magnitude: 2.9),
          doublePairs: <DoublePair>[
            DoublePair(
              disc: 'STF 1',
              mag1: 2.9,
              mag2: 9.5,
              separationArcsec: 250,
            ),
          ],
        ),
      ],
    ).targets.single;
    final PlannedTarget city = star(binoculars, 9);
    expect(city.isVisible, isTrue);
    expect(city.splitsDoublePair, isTrue);
    expect(city.showsDoublePair, isFalse);
    expect(city.candidate.category, TargetCategory.star);
    expect(star(telescope, 3).showsDoublePair, isTrue);
  });

  test('a visible close pair beats a wide one with a faint companion', () {
    // 61 Cygni: a 32″ pair of 5th and 6th magnitude, plus 10th-magnitude
    // stars further out that binoculars do not show under city skies.
    final PlannedTarget cygni = plan(binoculars, bortle: 8).targets.singleWhere(
      (PlannedTarget t) => t.candidate.designation == 'HR 8085',
    );
    expect(cygni.candidate.doublePairs.length, greaterThan(1));
    expect(cygni.doublePair!.mag2, lessThan(6.5));
    expect(cygni.showsDoublePair, isTrue);
  });

  test('only magnitudes taken from the light curve count as estimated', () {
    PlannedTarget build({
      required String id,
      required String type,
      List<DoublePair> pairs = const <DoublePair>[],
    }) => plan(
      telescope,
      month: 12,
      stars: <CatalogCandidate>[
        CatalogCandidate(
          id: id,
          designation: id,
          category: TargetCategory.star,
          raHours: 5.588,
          decDeg: -5.39,
          photometry: const TargetPhotometry(magnitude: 3.1),
          doublePairs: pairs,
          variable: VariableInfo(
            name: id,
            type: type,
            maxMagnitude: 3,
            minMagnitude: 5,
            periodDays: 332,
            epochJulian: 2460000,
          ),
        ),
      ],
    ).targets.single;
    const List<DoublePair> pairs = <DoublePair>[
      DoublePair(disc: 'STF 1', mag1: 3.1, mag2: 4.7, separationArcsec: 34),
    ];

    // A pair outside the bright-star list shows its primary's magnitude.
    final PlannedTarget pair = build(id: 'WDS1', type: 'M', pairs: pairs);
    expect(pair.candidate.category, TargetCategory.doubleStar);
    expect(pair.magnitude, 3.1);
    expect(pair.magnitudeEstimated, isFalse);

    final PlannedTarget brightPair = build(id: 'HYG1', type: 'M', pairs: pairs);
    expect(brightPair.magnitude, brightPair.variableEstimate!.magnitude);
    expect(brightPair.magnitudeEstimated, isTrue);

    // Without a usable cycle a bright star keeps its catalogue magnitude.
    final PlannedTarget irregular = build(id: 'HYG2', type: 'SRC');
    expect(irregular.magnitude, 3.1);
    expect(irregular.magnitudeEstimated, isFalse);
    expect(build(id: 'VSX1', type: 'SRC').magnitudeEstimated, isTrue);

    final AppLocalizationsEn en = AppLocalizationsEn();
    expect(TonightFormat.magnitudeText(pair, en), '3.0 to 5.0 mag');
    expect(TonightFormat.magnitudeText(irregular, en), '3.0 to 5.0 mag');
    expect(
      TonightFormat.magnitudeText(brightPair, en),
      allOf(startsWith('about '), endsWith('(estimated)')),
    );
  });

  test('preferring stars or variables also matches bright doubles', () {
    final TonightPlan p = plan(telescope, month: 8);
    final PlannedTarget vega = p.targets.singleWhere(
      (PlannedTarget t) => t.candidate.englishName == 'Vega',
    );
    expect(vega.candidate.category, TargetCategory.doubleStar);
    final List<TargetRecommendation> recs = TargetRecommender.recommend(
      plan: p,
      journalEntries: const <JournalEntry>[],
      preferences: const RecommendationPreferences(
        preferredCategories: <TargetCategory>{TargetCategory.star},
        maxCount: 5000,
      ),
    );
    expect(
      recs
          .singleWhere(
            (TargetRecommendation r) =>
                r.target.candidate.id == vega.candidate.id,
          )
          .favoriteCategory,
      TargetCategory.star,
    );
  });
}
