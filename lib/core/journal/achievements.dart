import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart' show LocalDate;
import '../spectrum/spectral_lines.dart';
import 'herschel_400.dart';
import 'journal_entry.dart';

/// Observing achievements derived from the journal (PROJECT_PLAN §4.13).
///
/// Nothing here is stored: [AchievementReport.compute] rebuilds every
/// achievement from the journal entries, so editing or deleting an entry (or
/// syncing entries from another device) is reflected the next time it runs.
enum AchievementKind {
  /// All 110 Messier objects.
  messier,

  /// All 109 Caldwell objects.
  caldwell,

  /// The 400 rows of the Herschel 400 list ([Herschel400]).
  herschel400,

  /// One star of each Morgan–Keenan class O, B, A, F, G, K, M.
  spectralClasses,

  /// Consecutive days with a solar observation.
  solarStreak,
}

/// Which catalogue items a journal target counts for.
///
/// Prefers the structured fields that [JournalTarget.fromCandidate] fills in,
/// and falls back to reading the designations so that entries typed by hand
/// (`M 31`, `NGC 891`) or imported from elsewhere still count.
abstract final class AchievementMatcher {
  static final RegExp _messier = RegExp(
    r'^M\s?(\d{1,3})$',
    caseSensitive: false,
  );
  static final RegExp _caldwell = RegExp(
    r'^C\s?(\d{1,3})$',
    caseSensitive: false,
  );
  static final RegExp _ngcId = RegExp(r'^NGC(\d{4})$');
  static final RegExp _ngcDesignation = RegExp(
    r'^NGC\s?(\d{1,4})$',
    caseSensitive: false,
  );

  /// Target id the planner gives the Sun ([CatalogCandidate.fromBody]).
  static const String sunTargetId = 'body:sun';

  /// Messier number 1..110, or `null`.
  static int? messierNumber(JournalTarget target) =>
      target.messierNumber ??
      _numberFromDesignations(target, _messier, min: 1, max: 110);

  /// Caldwell number 1..109, or `null`.
  static int? caldwellNumber(JournalTarget target) =>
      target.caldwellNumber ??
      _numberFromDesignations(target, _caldwell, min: 1, max: 109);

  /// NGC number of the target, or `null` when it is not an NGC object.
  ///
  /// Catalogue ids are zero-padded (`NGC0040`); ids with a component suffix
  /// (`NGC5194A`) are separate objects and do not count.
  static int? ngcNumber(JournalTarget target) {
    final RegExpMatch? m = _ngcId.firstMatch(target.id);
    if (m != null) {
      final int n = int.parse(m.group(1)!);
      return n >= 1 ? n : null;
    }
    return _numberFromDesignations(target, _ngcDesignation, min: 1, max: 7840);
  }

  /// Primary spectral class of a star, or `null` for non-OBAFGKM types.
  static SpectralClass? spectralClass(JournalTarget target) =>
      SpectralTypeParser.primaryClass(target.spectralType);

  /// Whether [entry] is a solar observation (Sun as target, or logged from
  /// the solar module).
  static bool isSolar(JournalEntry entry) =>
      entry.target.observationKind == JournalObservationKind.solar ||
      entry.target.id == sunTargetId;

  /// Local calendar date of a solar observation at the observing site.
  ///
  /// Unlike [JournalEntry.observingDate] there is no 06:00 cut-off: solar
  /// sessions happen in daytime, and an early-morning look at the Sun belongs
  /// to that day. Unknown time zones fall back to mean solar time from the
  /// site longitude.
  static LocalDate solarDate(JournalEntry entry) {
    final DateTime utc = entry.observedAtUtc;
    final Duration offset = TimeZoneRules.isKnown(entry.site.timeZoneId)
        ? TimeZoneRules.offsetAt(entry.site.timeZoneId, utc)
        : Duration(minutes: (entry.site.longitudeDeg * 4).round());
    final DateTime local = utc.add(offset);
    return LocalDate(local.year, local.month, local.day);
  }

  static int? _numberFromDesignations(
    JournalTarget target,
    RegExp pattern, {
    required int min,
    required int max,
  }) {
    for (final String? d in <String?>[
      target.designation,
      target.secondaryDesignation,
    ]) {
      if (d == null) {
        continue;
      }
      final RegExpMatch? m = pattern.firstMatch(d.trim());
      if (m == null) {
        continue;
      }
      final int n = int.parse(m.group(1)!);
      if (n >= min && n <= max) {
        return n;
      }
    }
    return null;
  }
}

/// One collectible item of a catalogue achievement (e.g. `M42`).
class AchievementItem {
  const AchievementItem({
    required this.key,
    required this.label,
    this.observationCount = 0,
    this.firstEntryId,
    this.firstObservedAtUtc,
    this.firstObservingDate,
  });

  /// Stable key (`M42`, `C14`, `NGC 650/651`, `O`).
  final String key;

  /// Display label; catalogue designations need no translation.
  final String label;

  /// Journal entries that count for this item (repeat observations included).
  final int observationCount;

  /// The earliest entry for this item.
  final String? firstEntryId;
  final DateTime? firstObservedAtUtc;
  final LocalDate? firstObservingDate;

  bool get isObserved => observationCount > 0;
}

/// Progress through a catalogue achievement.
class CollectionProgress {
  CollectionProgress({required this.kind, required List<AchievementItem> items})
    : items = List<AchievementItem>.unmodifiable(items),
      observedCount = items.where((AchievementItem i) => i.isObserved).length;

  final AchievementKind kind;

  /// Every item in catalogue order.
  final List<AchievementItem> items;

  /// Items with at least one observation.
  final int observedCount;

  int get total => items.length;

  /// 0..1 share of items observed.
  double get fraction => total == 0 ? 0 : observedCount / total;

  bool get isComplete => total > 0 && observedCount == total;

  /// Items not yet observed, in catalogue order.
  List<AchievementItem> get missing => <AchievementItem>[
    for (final AchievementItem i in items)
      if (!i.isObserved) i,
  ];

  /// Observed items, most recently first observed first.
  List<AchievementItem> get recentlyObserved {
    final List<AchievementItem> observed = <AchievementItem>[
      for (final AchievementItem i in items)
        if (i.isObserved) i,
    ];
    observed.sort(
      (AchievementItem a, AchievementItem b) =>
          b.firstObservedAtUtc!.compareTo(a.firstObservedAtUtc!),
    );
    return observed;
  }

  /// The first observation that completed the collection, or `null` when
  /// incomplete.
  AchievementItem? get completingItem {
    if (!isComplete) {
      return null;
    }
    AchievementItem? last;
    for (final AchievementItem i in items) {
      if (last == null ||
          i.firstObservedAtUtc!.isAfter(last.firstObservedAtUtc!)) {
        last = i;
      }
    }
    return last;
  }

  /// Observing evening on which the collection was completed.
  LocalDate? get completedOn => completingItem?.firstObservingDate;

  AchievementItem? item(String key) {
    for (final AchievementItem i in items) {
      if (i.key == key) {
        return i;
      }
    }
    return null;
  }
}

/// Consecutive days with a solar observation.
class SolarStreak {
  const SolarStreak({
    required this.totalDays,
    required this.longestDays,
    this.longestStart,
    this.longestEnd,
    this.currentDays = 0,
    this.lastDay,
  });

  /// Computes the streaks from the days in [days] (duplicates ignored).
  ///
  /// [today] is the observer's current local date; without it [currentDays]
  /// is 0.
  factory SolarStreak.fromDays(Iterable<LocalDate> days, {LocalDate? today}) {
    final List<int> sorted = <int>{
      for (final LocalDate d in days) _dayNumber(d),
    }.toList()..sort();
    if (sorted.isEmpty) {
      return none;
    }
    int bestLen = 1;
    int bestEnd = sorted.first;
    int runLen = 1;
    for (int i = 1; i < sorted.length; i++) {
      runLen = sorted[i] == sorted[i - 1] + 1 ? runLen + 1 : 1;
      if (runLen > bestLen) {
        bestLen = runLen;
        bestEnd = sorted[i];
      }
    }
    // `runLen` is now the length of the run ending on the latest day.
    final int last = sorted.last;
    int current = 0;
    if (today != null) {
      final int t = _dayNumber(today);
      if (last == t || last == t - 1) {
        current = runLen;
      }
    }
    return SolarStreak(
      totalDays: sorted.length,
      longestDays: bestLen,
      longestStart: _fromDayNumber(bestEnd - bestLen + 1),
      longestEnd: _fromDayNumber(bestEnd),
      currentDays: current,
      lastDay: _fromDayNumber(last),
    );
  }

  static const SolarStreak none = SolarStreak(totalDays: 0, longestDays: 0);

  /// Streak lengths (days) that mark a milestone.
  static const List<int> milestones = <int>[3, 7, 14, 30];

  /// Distinct days with at least one solar observation.
  final int totalDays;

  /// Longest run of consecutive days, and its first and last day.
  final int longestDays;
  final LocalDate? longestStart;
  final LocalDate? longestEnd;

  /// The run that ends on the latest solar day, when that day is today or
  /// yesterday (a streak stays alive until a whole day is missed); 0 otherwise
  /// or when no reference day was given.
  final int currentDays;

  /// Latest day with a solar observation.
  final LocalDate? lastDay;

  /// Milestones reached by the longest streak.
  List<int> get reachedMilestones => <int>[
    for (final int m in milestones)
      if (longestDays >= m) m,
  ];

  /// Next milestone above the longest streak, or `null` when all are reached.
  int? get nextMilestone {
    for (final int m in milestones) {
      if (longestDays < m) {
        return m;
      }
    }
    return null;
  }

  static int _dayNumber(LocalDate d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  static LocalDate _fromDayNumber(int n) {
    final DateTime t = DateTime.fromMillisecondsSinceEpoch(
      n * Duration.millisecondsPerDay,
      isUtc: true,
    );
    return LocalDate(t.year, t.month, t.day);
  }
}

/// Every achievement, recomputed from journal entries.
class AchievementReport {
  const AchievementReport({
    required this.messier,
    required this.caldwell,
    required this.herschel400,
    required this.spectralClasses,
    required this.solarStreak,
  });

  /// Builds the report from [entries].
  ///
  /// Entries are deduplicated by id (the last one wins, as when an edited
  /// entry is passed after its older copy). Repeat observations of an item
  /// add to its [AchievementItem.observationCount] but count once towards
  /// progress; the earliest observation is the "first" one, ties broken by
  /// entry id so the result does not depend on input order. [today] is the
  /// observer's local date for [SolarStreak.currentDays].
  factory AchievementReport.compute(
    Iterable<JournalEntry> entries, {
    LocalDate? today,
  }) {
    final Map<String, JournalEntry> byId = <String, JournalEntry>{
      for (final JournalEntry e in entries) e.id: e,
    };
    final List<JournalEntry> ordered = byId.values.toList()
      ..sort((JournalEntry a, JournalEntry b) {
        final int t = a.observedAtUtc.compareTo(b.observedAtUtc);
        return t != 0 ? t : a.id.compareTo(b.id);
      });

    final _Tally messier = _Tally();
    final _Tally caldwell = _Tally();
    final _Tally herschel = _Tally();
    final _Tally spectral = _Tally();
    final List<LocalDate> solarDays = <LocalDate>[];

    for (final JournalEntry e in ordered) {
      final JournalTarget t = e.target;
      final int? m = AchievementMatcher.messierNumber(t);
      if (m != null) {
        messier.add('M$m', e);
      }
      final int? c = AchievementMatcher.caldwellNumber(t);
      if (c != null) {
        caldwell.add('C$c', e);
      }
      final int? ngc = AchievementMatcher.ngcNumber(t);
      if (ngc != null) {
        for (final HerschelObject h in Herschel400.rowsForNgc(ngc)) {
          herschel.add(h.label, e);
        }
      }
      final SpectralClass? sp = AchievementMatcher.spectralClass(t);
      if (sp != null) {
        spectral.add(sp.letter, e);
      }
      if (AchievementMatcher.isSolar(e)) {
        solarDays.add(AchievementMatcher.solarDate(e));
      }
    }

    return AchievementReport(
      messier: CollectionProgress(
        kind: AchievementKind.messier,
        items: <AchievementItem>[
          for (int i = 1; i <= 110; i++) messier.item('M$i', 'M$i'),
        ],
      ),
      caldwell: CollectionProgress(
        kind: AchievementKind.caldwell,
        items: <AchievementItem>[
          for (int i = 1; i <= 109; i++) caldwell.item('C$i', 'C$i'),
        ],
      ),
      herschel400: CollectionProgress(
        kind: AchievementKind.herschel400,
        items: <AchievementItem>[
          for (final HerschelObject o in Herschel400.objects)
            herschel.item(o.label, o.label),
        ],
      ),
      spectralClasses: CollectionProgress(
        kind: AchievementKind.spectralClasses,
        items: <AchievementItem>[
          for (final SpectralClass s in SpectralClass.values)
            spectral.item(s.letter, s.letter),
        ],
      ),
      solarStreak: SolarStreak.fromDays(solarDays, today: today),
    );
  }

  final CollectionProgress messier;
  final CollectionProgress caldwell;
  final CollectionProgress herschel400;
  final CollectionProgress spectralClasses;
  final SolarStreak solarStreak;

  /// The catalogue achievements in display order.
  List<CollectionProgress> get collections => <CollectionProgress>[
    messier,
    caldwell,
    herschel400,
    spectralClasses,
  ];
}

class _Tally {
  final Map<String, int> _counts = <String, int>{};
  final Map<String, JournalEntry> _first = <String, JournalEntry>{};

  /// Entries must arrive in observation order, so the first one kept is the
  /// earliest.
  void add(String key, JournalEntry entry) {
    _counts[key] = (_counts[key] ?? 0) + 1;
    _first.putIfAbsent(key, () => entry);
  }

  AchievementItem item(String key, String label) {
    final JournalEntry? first = _first[key];
    return AchievementItem(
      key: key,
      label: label,
      observationCount: _counts[key] ?? 0,
      firstEntryId: first?.id,
      firstObservedAtUtc: first?.observedAtUtc,
      firstObservingDate: first?.observingDate,
    );
  }
}
