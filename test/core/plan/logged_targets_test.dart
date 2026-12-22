import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/recommendations.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

CatalogCandidate _dso(
  String id,
  double raHours,
  double decDeg, {
  int? messier,
}) => CatalogCandidate(
  id: id,
  designation: messier == null ? id : 'M$messier',
  category: TargetCategory.cluster,
  dsoType: 'OCl',
  raHours: raHours,
  decDeg: decDeg,
  photometry: const TargetPhotometry(
    magnitude: 3,
    majorArcmin: 60,
    minorArcmin: 60,
  ),
  messierNumber: messier,
);

JournalEntry _entry(String targetId, {String? designation, int? messier}) =>
    JournalEntry(
      id: 'e-$targetId',
      observedAtUtc: DateTime.utc(2026, 11, 1, 14),
      target: JournalTarget(
        id: targetId,
        designation: designation ?? targetId,
        messierNumber: messier,
      ),
      site: JournalSiteSnapshot(
        siteId: 's',
        name: 'Site',
        latitudeDeg: 24,
        longitudeDeg: 121,
        elevationM: 100,
        timeZoneId: 'Asia/Taipei',
      ),
      equipment: JournalEquipmentSnapshot(name: 'eye'),
      moon: JournalMoonSnapshot(
        phaseAngleDeg: 20,
        illuminatedFraction: 0.08,
        isWaxing: true,
      ),
    );

void main() {
  final List<CatalogCandidate> candidates = <CatalogCandidate>[
    ...TonightPlanner.solarSystemCandidates(),
    _dso('NGC1432', 3.79, 24.1, messier: 45),
    _dso('NGC2632', 8.67, 19.7, messier: 44),
    _dso('NGC0869', 2.33, 57.1),
    _dso('NGC1976', 5.588, -5.39, messier: 42),
  ];

  TonightPlan build(List<CatalogCandidate> list) => TonightPlanner.build(
    site: ObservingSite(
      id: 'hehuan',
      name: 'Hehuanshan',
      latitudeDeg: 24.142,
      longitudeDeg: 121.275,
      elevationM: 3275,
      timeZoneId: 'Asia/Taipei',
    ),
    eveningDate: const LocalDate(2026, 12, 14),
    instrument: const Instrument.nakedEye(),
    darkSky: SkyBrightness.fromBortle(3),
    candidates: list,
  );

  test('logged ids match by id or Messier number, never Moon or planets', () {
    final TonightPlan plan = build(candidates);
    final Set<String> ids = TargetRecommender.observedTargetIds(
      plan.targets,
      <JournalEntry>[
        _entry('ngc0869'),
        _entry('hand-typed', designation: 'M 45', messier: 45),
        for (final Body b in <Body>[Body.moon, Body.jupiter, Body.saturn])
          _entry('body:${b.name}'),
      ],
    );
    expect(ids, <String>{'NGC0869', 'NGC1432'});
  });

  test('without() matches a plan built without those targets', () {
    final TonightPlan plan = build(candidates);
    const Set<String> hidden = <String>{'NGC1432', 'NGC0869'};
    final TonightPlan shown = plan.without(hidden);
    final TonightPlan expected = build(<CatalogCandidate>[
      for (final CatalogCandidate c in candidates)
        if (!hidden.contains(c.id)) c,
    ]);

    List<String> ids(Iterable<PlannedTarget> list) => <String>[
      for (final PlannedTarget t in list) t.candidate.id,
    ];
    expect(ids(shown.targets), ids(expected.targets));
    expect(ids(shown.query()), ids(expected.query()));
    expect(ids(shown.topRecommendations), ids(expected.topRecommendations));
    expect(
      <String>[for (final e in shown.schedule.entries) '${e.id} ${e.start}'],
      <String>[for (final e in expected.schedule.entries) '${e.id} ${e.start}'],
    );
    expect(shown.visibleCount, expected.visibleCount);
  });

  test('hiding nothing returns the same plan', () {
    final TonightPlan plan = build(candidates);
    expect(identical(plan.without(const <String>{}), plan), isTrue);
    expect(identical(plan.without(const <String>{'none'}), plan), isTrue);
  });
}
