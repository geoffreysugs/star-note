import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/core/plan/recommendations.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

PlannedTarget _plannedTarget({
  required String id,
  required String designation,
  required TargetCategory category,
  required double bestScore,
  double peakAltitudeDeg = 55,
  double magnitude = 5.0,
  int? messierNumber,
  int? caldwellNumber,
  String? englishName,
  String? chineseName,
}) {
  final DateTime best = DateTime.utc(2026, 12, 20, 14);
  return PlannedTarget(
    candidate: CatalogCandidate(
      id: id,
      designation: designation,
      category: category,
      englishName: englishName,
      chineseName: chineseName,
      messierNumber: messierNumber,
      caldwellNumber: caldwellNumber,
    ),
    raHours: 5.5,
    decDeg: 0.0,
    magnitude: magnitude,
    bestScore: bestScore,
    bestTime: best,
    bestPosition: Horizontal(peakAltitudeDeg, 180),
    bestLimitingFactor: LimitingFactor.none,
    peakAltitudeDeg: peakAltitudeDeg,
    peakTime: best,
    visibleSpans: <TimeSpan>[
      TimeSpan(
        best.subtract(const Duration(hours: 2)),
        best.add(const Duration(hours: 2)),
      ),
    ],
    track: TargetTrack(
      id: id,
      positions: <Horizontal>[
        Horizontal(peakAltitudeDeg, 180),
        Horizontal(peakAltitudeDeg, 180),
      ],
      scores: <double>[bestScore, bestScore],
    ),
  );
}

TonightPlan _buildPlan(List<PlannedTarget> targets) {
  final DateTime start = DateTime.utc(2026, 12, 20, 10);
  final DateTime end = DateTime.utc(2026, 12, 20, 22);
  final TimeSpan span = TimeSpan(start, end);
  final ObservingSite site = ObservingSite(
    id: 'site-1',
    name: 'Private Backyard',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 100,
    timeZoneId: 'Asia/Taipei',
  );
  return TonightPlan(
    site: site,
    eveningDate: const LocalDate(2026, 12, 20),
    night: NightWindow(
      start: start,
      end: end,
      solarMidnight: DateTime.utc(2026, 12, 20, 16),
      sunAltitudeAtMidnightDeg: -45,
      darkness: Darkness.astronomical,
      sunset: start,
      sunrise: end,
    ),
    viewport: span,
    grid: NightGrid(start: start, step: const Duration(hours: 1), count: 2),
    darkSky: SkyBrightness.fromBortle(4),
    skyGlowCovered: true,
    instrument: const Instrument.nakedEye(),
    moon: const MoonNightSummary(
      phaseAngleDeg: 30,
      illuminatedFraction: 0.1,
      isWaxing: true,
      maxAltitudeDeg: -10,
      isUpDuringDark: false,
    ),
    suitabilityScore: 85,
    suitability: NightSuitability.excellent,
    schedule: const NightSchedule(
      entries: <ScheduledObservation>[],
      unscheduled: <String>[],
      value: 0,
    ),
    targets: targets,
    topRecommendations: targets.take(3).toList(),
    visibleCount: targets.where((PlannedTarget t) => t.isVisible).length,
  );
}

JournalEntry _entry({
  required String id,
  required String targetId,
  required String designation,
  TargetCategory category = TargetCategory.nebula,
  int? messier,
  int? caldwell,
}) => JournalEntry(
  id: id,
  observedAtUtc: DateTime.utc(2026, 12, 1, 14),
  target: JournalTarget(
    id: targetId,
    designation: designation,
    category: category,
    messierNumber: messier,
    caldwellNumber: caldwell,
  ),
  site: JournalSiteSnapshot(
    siteId: 'site-1',
    name: 'Private Backyard',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 100,
    timeZoneId: 'Asia/Taipei',
  ),
  equipment: JournalEquipmentSnapshot(name: '80mm APO'),
  moon: JournalMoonSnapshot(
    phaseAngleDeg: 20,
    illuminatedFraction: 0.08,
    isWaxing: true,
  ),
);

void main() {
  group('TargetRecommender', () {
    test('ranks by observability score and altitude when journal is empty', () {
      final TonightPlan plan = _buildPlan(<PlannedTarget>[
        _plannedTarget(
          id: 'low',
          designation: 'NGC 1000',
          category: TargetCategory.galaxy,
          bestScore: 70,
          peakAltitudeDeg: 35,
        ),
        _plannedTarget(
          id: 'high',
          designation: 'M42',
          category: TargetCategory.nebula,
          bestScore: 88,
          peakAltitudeDeg: 62,
          messierNumber: 42,
        ),
      ]);

      final List<TargetRecommendation> recs = TargetRecommender.recommend(
        plan: plan,
        journalEntries: const <JournalEntry>[],
      );

      expect(
        recs.map((TargetRecommendation r) => r.target.candidate.id),
        <String>['high', 'low'],
      );
      expect(recs.first.reasons, contains(RecommendationReasonKind.highScore));
      expect(
        recs.first.reasons,
        contains(RecommendationReasonKind.optimalAltitude),
      );
      expect(recs.first.isObserved, isFalse);
    });

    test('deprioritizes observed targets and boosts unobserved ones', () {
      final TonightPlan plan = _buildPlan(<PlannedTarget>[
        _plannedTarget(
          id: 'NGC1976',
          designation: 'M42',
          category: TargetCategory.nebula,
          bestScore: 90,
          messierNumber: 42,
        ),
        _plannedTarget(
          id: 'NGC0224',
          designation: 'M31',
          category: TargetCategory.galaxy,
          bestScore: 82,
          messierNumber: 31,
        ),
      ]);

      final List<JournalEntry> journal = <JournalEntry>[
        _entry(id: 'j1', targetId: 'NGC1976', designation: 'M42', messier: 42),
      ];

      final List<TargetRecommendation> recs = TargetRecommender.recommend(
        plan: plan,
        journalEntries: journal,
      );

      expect(recs.first.target.candidate.id, 'NGC0224');
      expect(recs.first.reasons, contains(RecommendationReasonKind.unobserved));
      expect(recs.last.target.candidate.id, 'NGC1976');
      expect(recs.last.isObserved, isTrue);
      expect(recs.last.observationCount, 1);
    });

    test(
      'excludeObserved removes matches including hand-typed Messier codes',
      () {
        final TonightPlan plan = _buildPlan(<PlannedTarget>[
          _plannedTarget(
            id: 'NGC0224',
            designation: 'M31',
            category: TargetCategory.galaxy,
            bestScore: 92,
            messierNumber: 31,
          ),
          _plannedTarget(
            id: 'NGC7000',
            designation: 'C20',
            category: TargetCategory.nebula,
            bestScore: 78,
            caldwellNumber: 20,
          ),
        ]);

        // Hand-typed entry with a different id and spaced designation "M 31".
        final List<JournalEntry> journal = <JournalEntry>[
          _entry(
            id: 'j-manual',
            targetId: 'custom-andromeda',
            designation: 'M 31',
            category: TargetCategory.galaxy,
          ),
        ];

        final List<TargetRecommendation> recs = TargetRecommender.recommend(
          plan: plan,
          journalEntries: journal,
          preferences: const RecommendationPreferences(excludeObserved: true),
        );

        expect(recs.length, 1);
        expect(recs.single.target.candidate.id, 'NGC7000');
      },
    );

    test('explicit preferredCategories boosts matching category', () {
      final TonightPlan plan = _buildPlan(<PlannedTarget>[
        _plannedTarget(
          id: 'neb',
          designation: 'NGC 1976',
          category: TargetCategory.nebula,
          bestScore: 84,
        ),
        _plannedTarget(
          id: 'gal',
          designation: 'NGC 224',
          category: TargetCategory.galaxy,
          bestScore: 80,
        ),
      ]);

      final List<TargetRecommendation> recs = TargetRecommender.recommend(
        plan: plan,
        journalEntries: const <JournalEntry>[],
        preferences: const RecommendationPreferences(
          preferredCategories: <TargetCategory>{TargetCategory.galaxy},
        ),
      );

      expect(recs.first.target.candidate.id, 'gal');
      expect(
        recs.first.reasons,
        contains(RecommendationReasonKind.favoriteCategory),
      );
      expect(recs.first.favoriteCategory, TargetCategory.galaxy);
    });

    test(
      'boosts unobserved Messier and Caldwell targets when collections started',
      () {
        final TonightPlan plan = _buildPlan(<PlannedTarget>[
          _plannedTarget(
            id: 'plain',
            designation: 'NGC 100',
            category: TargetCategory.galaxy,
            bestScore: 80,
          ),
          _plannedTarget(
            id: 'm1',
            designation: 'M1',
            category: TargetCategory.nebula,
            bestScore: 76,
            messierNumber: 1,
          ),
          _plannedTarget(
            id: 'c1',
            designation: 'C1',
            category: TargetCategory.cluster,
            bestScore: 76,
            caldwellNumber: 1,
          ),
        ]);

        final List<JournalEntry> journal = <JournalEntry>[
          _entry(id: 'j1', targetId: 'm42-id', designation: 'M42', messier: 42),
          _entry(
            id: 'j2',
            targetId: 'c14-id',
            designation: 'C14',
            caldwell: 14,
          ),
        ];

        final List<TargetRecommendation> recs = TargetRecommender.recommend(
          plan: plan,
          journalEntries: journal,
        );

        expect(
          recs.map((TargetRecommendation r) => r.target.candidate.id),
          <String>['m1', 'c1', 'plain'],
        );
        expect(
          recs[0].reasons,
          contains(RecommendationReasonKind.messierChallenge),
        );
        expect(
          recs[1].reasons,
          contains(RecommendationReasonKind.caldwellChallenge),
        );
      },
    );

    test('honours maxCount and returns empty when maxCount is zero', () {
      final TonightPlan plan = _buildPlan(<PlannedTarget>[
        _plannedTarget(
          id: 'a',
          designation: 'M1',
          category: TargetCategory.nebula,
          bestScore: 80,
        ),
        _plannedTarget(
          id: 'b',
          designation: 'M2',
          category: TargetCategory.cluster,
          bestScore: 79,
        ),
        _plannedTarget(
          id: 'c',
          designation: 'M3',
          category: TargetCategory.cluster,
          bestScore: 78,
        ),
      ]);

      expect(
        TargetRecommender.recommend(
          plan: plan,
          journalEntries: const <JournalEntry>[],
          preferences: const RecommendationPreferences(maxCount: 2),
        ).length,
        2,
      );
      expect(
        TargetRecommender.recommend(
          plan: plan,
          journalEntries: const <JournalEntry>[],
          preferences: const RecommendationPreferences(maxCount: 0),
        ),
        isEmpty,
      );
    });

    test('returns empty list when no targets clear visibility threshold', () {
      final TonightPlan plan = _buildPlan(<PlannedTarget>[
        _plannedTarget(
          id: 'dim1',
          designation: 'NGC 1001',
          category: TargetCategory.galaxy,
          bestScore: TonightPlanner.visibleThreshold - 5,
          peakAltitudeDeg: 25,
        ),
        _plannedTarget(
          id: 'dim2',
          designation: 'NGC 1002',
          category: TargetCategory.nebula,
          bestScore: 10,
          peakAltitudeDeg: 18,
        ),
      ]);

      final List<TargetRecommendation> recs = TargetRecommender.recommend(
        plan: plan,
        journalEntries: const <JournalEntry>[],
      );

      expect(recs, isEmpty);
    });

    test('does not attach highScore reason to modest visible target without journal', () {
      final TonightPlan plan = _buildPlan(<PlannedTarget>[
        _plannedTarget(
          id: 'modest',
          designation: 'NGC 2000',
          category: TargetCategory.cluster,
          bestScore: 40,
          peakAltitudeDeg: 30,
        ),
      ]);

      final List<TargetRecommendation> recs = TargetRecommender.recommend(
        plan: plan,
        journalEntries: const <JournalEntry>[],
      );

      expect(recs.length, 1);
      expect(
        recs.single.reasons,
        isNot(contains(RecommendationReasonKind.highScore)),
      );
      expect(recs.single.reasons, isEmpty);
    });
  });
}
