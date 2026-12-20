import '../plan/tonight_plan.dart' show LocalDate, TargetCategory;
import 'journal_entry.dart';

/// Entries and nights in one calendar month of observing evenings.
class MonthlyCount {
  const MonthlyCount({
    required this.year,
    required this.month,
    required this.entries,
    required this.nights,
  });

  final int year;
  final int month;

  /// Journal entries whose observing evening falls in the month.
  final int entries;

  /// Distinct non-solar observing evenings in the month.
  final int nights;
}

/// How often one target appears in the journal.
class TargetCount {
  const TargetCount({
    required this.target,
    required this.entries,
    required this.nights,
    required this.firstObservedAtUtc,
    required this.lastObservedAtUtc,
  });

  /// The target as recorded in its most recent entry.
  final JournalTarget target;
  final int entries;

  /// Distinct observing evenings with this target.
  final int nights;
  final DateTime firstObservedAtUtc;
  final DateTime lastObservedAtUtc;
}

/// Summary numbers for the journal, recomputed from its entries.
class JournalStatistics {
  const JournalStatistics({
    required this.totalEntries,
    required this.distinctTargets,
    required this.observingNights,
    required this.distinctSites,
    required this.entriesWithPhotos,
    required this.longestNightStreak,
    required this.targetsByCategory,
    required this.entriesByKind,
    required this.monthly,
    required this.mostObserved,
    this.firstNight,
    this.lastNight,
    this.averageSeeing,
    this.averageTransparency,
    this.darkestSkyMpsas,
    this.darkestSkyEntryId,
  });

  /// Builds the statistics from [entries], deduplicated by id (last wins).
  ///
  /// [topTargets] limits [mostObserved]; targets seen on more nights rank
  /// first, then more entries, then the one first observed earlier.
  factory JournalStatistics.compute(
    Iterable<JournalEntry> entries, {
    int topTargets = 5,
  }) {
    if (topTargets < 0) {
      throw ArgumentError.value(topTargets, 'topTargets', 'must be >= 0');
    }
    final Map<String, JournalEntry> byId = <String, JournalEntry>{
      for (final JournalEntry e in entries) e.id: e,
    };
    if (byId.isEmpty) {
      return empty;
    }
    final List<JournalEntry> ordered = byId.values.toList()
      ..sort((JournalEntry a, JournalEntry b) {
        final int t = a.observedAtUtc.compareTo(b.observedAtUtc);
        return t != 0 ? t : a.id.compareTo(b.id);
      });

    final Set<LocalDate> nights = <LocalDate>{};
    final Set<LocalDate> darkNights = <LocalDate>{};
    final Set<String> sites = <String>{};
    final Map<JournalObservationKind, int> byKind =
        <JournalObservationKind, int>{};
    final Map<String, _TargetTally> targets = <String, _TargetTally>{};
    final Map<int, _MonthTally> months = <int, _MonthTally>{};
    int withPhotos = 0;
    int seeingSum = 0;
    int seeingN = 0;
    int transparencySum = 0;
    int transparencyN = 0;
    double? darkest;
    String? darkestId;

    for (final JournalEntry e in ordered) {
      nights.add(e.observingDate);
      if (e.target.observationKind != JournalObservationKind.solar) {
        darkNights.add(e.observingDate);
      }
      sites.add(_siteKey(e.site));
      byKind[e.target.observationKind] =
          (byKind[e.target.observationKind] ?? 0) + 1;
      targets.putIfAbsent(e.target.id, _TargetTally.new).add(e);
      final int monthKey =
          e.observingDate.year * 12 + e.observingDate.month - 1;
      months.putIfAbsent(monthKey, _MonthTally.new).add(e);
      if (e.photos.isNotEmpty) {
        withPhotos++;
      }
      if (e.seeingRating != null) {
        seeingSum += e.seeingRating!;
        seeingN++;
      }
      if (e.transparencyRating != null) {
        transparencySum += e.transparencyRating!;
        transparencyN++;
      }
      final double? sky = e.skyMpsas;
      // Larger mag/arcsec² is darker; the earliest entry keeps a tie.
      if (sky != null && (darkest == null || sky > darkest)) {
        darkest = sky;
        darkestId = e.id;
      }
    }

    final Map<TargetCategory?, int> byCategory = <TargetCategory?, int>{};
    for (final _TargetTally t in targets.values) {
      final TargetCategory? c = t.latest!.target.category;
      byCategory[c] = (byCategory[c] ?? 0) + 1;
    }

    final List<TargetCount> ranked = <TargetCount>[
      for (final _TargetTally t in targets.values) t.toCount(),
    ]..sort(_rankTargets);

    final List<int> monthKeys = months.keys.toList()..sort();
    final List<LocalDate> sortedNights = nights.toList()..sort(_compareDates);
    final List<LocalDate> sortedDarkNights = darkNights.toList()
      ..sort(_compareDates);

    return JournalStatistics(
      totalEntries: ordered.length,
      distinctTargets: targets.length,
      observingNights: darkNights.length,
      distinctSites: sites.length,
      entriesWithPhotos: withPhotos,
      longestNightStreak: _longestRun(sortedDarkNights),
      targetsByCategory: Map<TargetCategory?, int>.unmodifiable(byCategory),
      entriesByKind: Map<JournalObservationKind, int>.unmodifiable(byKind),
      monthly: List<MonthlyCount>.unmodifiable(<MonthlyCount>[
        for (final int k in monthKeys)
          MonthlyCount(
            year: k ~/ 12,
            month: k % 12 + 1,
            entries: months[k]!.entries,
            nights: months[k]!.nights.length,
          ),
      ]),
      mostObserved: List<TargetCount>.unmodifiable(ranked.take(topTargets)),
      firstNight: sortedNights.first,
      lastNight: sortedNights.last,
      averageSeeing: seeingN == 0 ? null : seeingSum / seeingN,
      averageTransparency: transparencyN == 0
          ? null
          : transparencySum / transparencyN,
      darkestSkyMpsas: darkest,
      darkestSkyEntryId: darkestId,
    );
  }

  static const JournalStatistics empty = JournalStatistics(
    totalEntries: 0,
    distinctTargets: 0,
    observingNights: 0,
    distinctSites: 0,
    entriesWithPhotos: 0,
    longestNightStreak: 0,
    targetsByCategory: <TargetCategory?, int>{},
    entriesByKind: <JournalObservationKind, int>{},
    monthly: <MonthlyCount>[],
    mostObserved: <TargetCount>[],
  );

  final int totalEntries;
  final int distinctTargets;

  /// Distinct non-solar observing evenings.
  final int observingNights;

  /// Distinct sites, by saved site id or else by name and rounded position.
  final int distinctSites;
  final int entriesWithPhotos;

  /// Longest run of consecutive non-solar observing evenings (excludes daytime
  /// solar entries).
  final int longestNightStreak;

  /// Distinct targets per category (`null` for targets without one).
  final Map<TargetCategory?, int> targetsByCategory;
  final Map<JournalObservationKind, int> entriesByKind;

  /// Months with at least one entry, oldest first.
  final List<MonthlyCount> monthly;
  final List<TargetCount> mostObserved;
  final LocalDate? firstNight;
  final LocalDate? lastNight;

  /// Mean of the 1..5 ratings that were filled in.
  final double? averageSeeing;
  final double? averageTransparency;

  /// Darkest sky recorded (highest mag/arcsec²) and the entry it came from.
  final double? darkestSkyMpsas;
  final String? darkestSkyEntryId;

  bool get isEmpty => totalEntries == 0;

  static String _siteKey(JournalSiteSnapshot s) =>
      s.siteId ??
      '${s.name}|${s.latitudeDeg.toStringAsFixed(3)}|'
          '${s.longitudeDeg.toStringAsFixed(3)}';

  static int _compareDates(LocalDate a, LocalDate b) {
    if (a.year != b.year) {
      return a.year.compareTo(b.year);
    }
    if (a.month != b.month) {
      return a.month.compareTo(b.month);
    }
    return a.day.compareTo(b.day);
  }

  static int _longestRun(List<LocalDate> sortedDistinct) {
    int best = 0;
    int run = 0;
    LocalDate? previous;
    for (final LocalDate d in sortedDistinct) {
      run = previous != null && previous.addDays(1) == d ? run + 1 : 1;
      if (run > best) {
        best = run;
      }
      previous = d;
    }
    return best;
  }

  static int _rankTargets(TargetCount a, TargetCount b) {
    if (a.nights != b.nights) {
      return b.nights.compareTo(a.nights);
    }
    if (a.entries != b.entries) {
      return b.entries.compareTo(a.entries);
    }
    final int first = a.firstObservedAtUtc.compareTo(b.firstObservedAtUtc);
    return first != 0 ? first : a.target.id.compareTo(b.target.id);
  }
}

class _TargetTally {
  int entries = 0;
  final Set<LocalDate> nights = <LocalDate>{};
  JournalEntry? first;
  JournalEntry? latest;

  /// Entries arrive in observation order.
  void add(JournalEntry e) {
    entries++;
    nights.add(e.observingDate);
    first ??= e;
    latest = e;
  }

  TargetCount toCount() => TargetCount(
    target: latest!.target,
    entries: entries,
    nights: nights.length,
    firstObservedAtUtc: first!.observedAtUtc,
    lastObservedAtUtc: latest!.observedAtUtc,
  );
}

class _MonthTally {
  int entries = 0;
  final Set<LocalDate> nights = <LocalDate>{};

  void add(JournalEntry e) {
    entries++;
    if (e.target.observationKind != JournalObservationKind.solar) {
      nights.add(e.observingDate);
    }
  }
}
