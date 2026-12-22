// Rule-based personalised target recommendations grounded in the user's
// observing journal and optional category preferences.

import '../journal/achievements.dart';
import '../journal/journal_entry.dart';
import 'tonight_plan.dart';

/// User-controlled preferences for [TargetRecommender].
class RecommendationPreferences {
  const RecommendationPreferences({
    this.preferredCategories = const <TargetCategory>{},
    this.excludeObserved = false,
    this.preferMessier = false,
    this.maxCount = 5,
  });

  /// Categories explicitly favoured by the user. When empty, the recommender
  /// derives soft affinities from the observing journal instead.
  final Set<TargetCategory> preferredCategories;

  /// When `true`, targets already present in the journal are excluded.
  final bool excludeObserved;

  /// When `true`, unobserved Messier objects receive an extra boost even if
  /// the user has not logged a Messier target yet.
  final bool preferMessier;

  /// Maximum number of recommendations to return.
  final int maxCount;

  RecommendationPreferences copyWith({
    Set<TargetCategory>? preferredCategories,
    bool? excludeObserved,
    bool? preferMessier,
    int? maxCount,
  }) => RecommendationPreferences(
    preferredCategories: preferredCategories ?? this.preferredCategories,
    excludeObserved: excludeObserved ?? this.excludeObserved,
    preferMessier: preferMessier ?? this.preferMessier,
    maxCount: maxCount ?? this.maxCount,
  );
}

/// Concrete reason explaining why a target was recommended.
enum RecommendationReasonKind {
  /// Target has not yet been recorded in the observing journal.
  unobserved,

  /// Advances the user's Messier 110 collection.
  messierChallenge,

  /// Advances the user's Caldwell 109 collection.
  caldwellChallenge,

  /// Matches the user's selected or frequently logged target category.
  favoriteCategory,

  /// Scores highly under tonight's sky and equipment conditions.
  highScore,

  /// Reaches a comfortable peak altitude during the observing window.
  optimalAltitude,

  /// Already observed before, but stands out strongly tonight.
  worthRevisiting,
}

/// One ranked target recommendation with structured reasons and an optional
/// AI-written rationale.
class TargetRecommendation {
  const TargetRecommendation({
    required this.target,
    required this.rankScore,
    required this.isObserved,
    required this.observationCount,
    required this.reasons,
    this.favoriteCategory,
    this.aiRationale,
  });

  final PlannedTarget target;

  /// Composite recommendation ranking score (not the raw observability score).
  final double rankScore;

  final bool isObserved;
  final int observationCount;
  final List<RecommendationReasonKind> reasons;

  /// Populated when [RecommendationReasonKind.favoriteCategory] applies.
  final TargetCategory? favoriteCategory;

  /// Optional plain-language rationale written by AI when an API key is set.
  final String? aiRationale;

  TargetRecommendation copyWithAiRationale(String? rationale) =>
      TargetRecommendation(
        target: target,
        rankScore: rankScore,
        isObserved: isObserved,
        observationCount: observationCount,
        reasons: reasons,
        favoriteCategory: favoriteCategory,
        aiRationale: rationale,
      );
}

/// Deterministic, offline-capable recommender combining [TonightPlan] scores,
/// observing journal history, and [RecommendationPreferences].
abstract final class TargetRecommender {
  static const double _unobservedBonus = 14.0;
  static const double _observedPenalty = -6.0;
  static const double _explicitCategoryBonus = 10.0;
  static const double _maxJournalCategoryBonus = 8.0;
  static const double _messierBonus = 10.0;
  static const double _caldwellBonus = 6.0;
  static const double _highAltitudeBonus = 4.0;
  static const double _highScoreThreshold = 75.0;
  static const double _highAltitudeThresholdDeg = 50.0;

  /// Builds the set of observed target counts keyed by id, Messier number, and
  /// Caldwell number so hand-typed journal entries (e.g. `M 31`) still match.
  static _JournalHistory _buildHistory(Iterable<JournalEntry> entries) {
    final Map<String, int> idCounts = <String, int>{};
    final Map<int, int> messierCounts = <int, int>{};
    final Map<int, int> caldwellCounts = <int, int>{};
    final Map<TargetCategory, int> categoryCounts = <TargetCategory, int>{};
    int totalEntries = 0;

    for (final JournalEntry entry in entries) {
      totalEntries++;
      final JournalTarget t = entry.target;
      idCounts[t.id] = (idCounts[t.id] ?? 0) + 1;

      final int? m = AchievementMatcher.messierNumber(t);
      if (m != null) {
        messierCounts[m] = (messierCounts[m] ?? 0) + 1;
      }
      final int? c = AchievementMatcher.caldwellNumber(t);
      if (c != null) {
        caldwellCounts[c] = (caldwellCounts[c] ?? 0) + 1;
      }
      final TargetCategory? cat = t.category;
      if (cat != null) {
        categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
      }
    }

    return _JournalHistory(
      totalEntries: totalEntries,
      idCounts: idCounts,
      messierCounts: messierCounts,
      caldwellCounts: caldwellCounts,
      categoryCounts: categoryCounts,
    );
  }

  /// Ids of the fixed [targets] that already have a journal entry, matched by
  /// id, Messier number or Caldwell number. The Moon and planets look
  /// different every night, so they are never listed.
  static Set<String> observedTargetIds(
    Iterable<PlannedTarget> targets,
    Iterable<JournalEntry> entries,
  ) {
    final _JournalHistory history = _buildHistory(entries);
    final Set<String> loggedIds = <String>{
      for (final String id in history.idCounts.keys) id.toLowerCase(),
    };
    return <String>{
      for (final PlannedTarget t in targets)
        if (!t.candidate.isSolarSystem &&
            (loggedIds.contains(t.candidate.id.toLowerCase()) ||
                history.countFor(t.candidate) > 0))
          t.candidate.id,
    };
  }

  /// Returns how many times each [TargetCategory] appears in [entries].
  static Map<TargetCategory, int> categoryAffinities(
    Iterable<JournalEntry> entries,
  ) => Map<TargetCategory, int>.unmodifiable(
    _buildHistory(entries).categoryCounts,
  );

  /// Returns the ranked list of recommended targets for [plan].
  static List<TargetRecommendation> recommend({
    required TonightPlan plan,
    required Iterable<JournalEntry> journalEntries,
    RecommendationPreferences preferences = const RecommendationPreferences(),
  }) {
    if (preferences.maxCount <= 0) {
      return const <TargetRecommendation>[];
    }

    final _JournalHistory history = _buildHistory(journalEntries);
    final bool hasJournal = history.totalEntries > 0;
    final bool activeMessier =
        preferences.preferMessier ||
        (history.messierCounts.isNotEmpty &&
            history.messierCounts.length < 110);
    final bool activeCaldwell =
        history.caldwellCounts.isNotEmpty &&
        history.caldwellCounts.length < 109;

    int maxCategoryCount = 0;
    for (final int count in history.categoryCounts.values) {
      if (count > maxCategoryCount) {
        maxCategoryCount = count;
      }
    }

    // Only recommend targets that clear tonight's visibility threshold.
    final List<PlannedTarget> candidates = plan.targets
        .where(
          (PlannedTarget t) =>
              t.isVisible &&
              (t.isListedUnderAll ||
                  preferences.preferredCategories.any(
                    t.candidate.matchesCategory,
                  )),
        )
        .toList(growable: false);
    if (candidates.isEmpty) {
      return const <TargetRecommendation>[];
    }

    final List<TargetRecommendation> scored = <TargetRecommendation>[];
    for (final PlannedTarget target in candidates) {
      final int obsCount = history.countFor(target.candidate);
      final bool isObserved = obsCount > 0;
      if (preferences.excludeObserved && isObserved) {
        continue;
      }

      double rankScore = target.bestScore;
      final List<RecommendationReasonKind> reasons =
          <RecommendationReasonKind>[];
      TargetCategory? matchedFavoriteCategory;

      if (hasJournal) {
        if (!isObserved) {
          rankScore += _unobservedBonus;
          reasons.add(RecommendationReasonKind.unobserved);
        } else {
          rankScore += _observedPenalty;
        }
      }

      final TargetCategory cat = target.candidate.category;
      // A star can be bright, double and variable at the same time.
      final TargetCategory? preferred = preferences.preferredCategories
          .where(target.candidate.matchesCategory)
          .firstOrNull;
      if (preferred != null) {
        rankScore += _explicitCategoryBonus;
        matchedFavoriteCategory = preferred;
        reasons.add(RecommendationReasonKind.favoriteCategory);
      } else if (hasJournal && maxCategoryCount > 0) {
        final int catCount = history.categoryCounts[cat] ?? 0;
        if (catCount > 0) {
          rankScore += _maxJournalCategoryBonus * (catCount / maxCategoryCount);
          if (catCount == maxCategoryCount &&
              preferences.preferredCategories.isEmpty) {
            matchedFavoriteCategory = cat;
            reasons.add(RecommendationReasonKind.favoriteCategory);
          }
        }
      }

      final int? messier = target.candidate.messierNumber;
      if (!isObserved && activeMessier && messier != null) {
        rankScore += _messierBonus;
        reasons.add(RecommendationReasonKind.messierChallenge);
      }

      final int? caldwell = target.candidate.caldwellNumber;
      if (!isObserved && activeCaldwell && caldwell != null) {
        rankScore += _caldwellBonus;
        reasons.add(RecommendationReasonKind.caldwellChallenge);
      }

      if (target.peakAltitudeDeg >= _highAltitudeThresholdDeg) {
        rankScore += _highAltitudeBonus;
        reasons.add(RecommendationReasonKind.optimalAltitude);
      }

      if (target.bestScore >= _highScoreThreshold) {
        reasons.add(RecommendationReasonKind.highScore);
      }

      if (isObserved && target.bestScore >= _highScoreThreshold) {
        reasons.add(RecommendationReasonKind.worthRevisiting);
      }

      scored.add(
        TargetRecommendation(
          target: target,
          rankScore: rankScore,
          isObserved: isObserved,
          observationCount: obsCount,
          reasons: List<RecommendationReasonKind>.unmodifiable(reasons.take(3)),
          favoriteCategory: matchedFavoriteCategory,
        ),
      );
    }

    scored.sort(_compare);
    if (scored.length <= preferences.maxCount) {
      return scored;
    }
    return scored.sublist(0, preferences.maxCount);
  }

  static int _compare(TargetRecommendation a, TargetRecommendation b) {
    final int byRank = b.rankScore.compareTo(a.rankScore);
    if (byRank != 0) {
      return byRank;
    }
    final int byScore = b.target.bestScore.compareTo(a.target.bestScore);
    if (byScore != 0) {
      return byScore;
    }
    final int byAlt = b.target.peakAltitudeDeg.compareTo(
      a.target.peakAltitudeDeg,
    );
    if (byAlt != 0) {
      return byAlt;
    }
    final int byMag = a.target.magnitude.compareTo(b.target.magnitude);
    if (byMag != 0) {
      return byMag;
    }
    return a.target.candidate.id.compareTo(b.target.candidate.id);
  }
}

class _JournalHistory {
  const _JournalHistory({
    required this.totalEntries,
    required this.idCounts,
    required this.messierCounts,
    required this.caldwellCounts,
    required this.categoryCounts,
  });

  final int totalEntries;
  final Map<String, int> idCounts;
  final Map<int, int> messierCounts;
  final Map<int, int> caldwellCounts;
  final Map<TargetCategory, int> categoryCounts;

  int countFor(CatalogCandidate candidate) {
    int count = idCounts[candidate.id] ?? 0;
    final int? m = candidate.messierNumber;
    if (m != null) {
      final int mc = messierCounts[m] ?? 0;
      if (mc > count) {
        count = mc;
      }
    }
    final int? c = candidate.caldwellNumber;
    if (c != null) {
      final int cc = caldwellCounts[c] ?? 0;
      if (cc > count) {
        count = cc;
      }
    }
    return count;
  }
}
