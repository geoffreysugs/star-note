import '../plan/tonight_plan.dart';
import 'journal_entry.dart';

/// Ordering for queried [JournalEntry] results.
enum JournalSortOrder { newestFirst, oldestFirst }

/// Filter and ordering criteria for querying [JournalStore].
///
/// All supplied fields are combined with logical AND.
class JournalQuery {
  const JournalQuery({
    this.targetId,
    this.targetIds,
    this.category,
    this.observationKind,
    this.siteId,
    this.observingDate,
    this.fromObservingDate,
    this.toObservingDate,
    this.fromUtc,
    this.toUtc,
    this.searchText,
    this.hasAttachments,
    this.sortOrder = JournalSortOrder.newestFirst,
    this.limit,
    this.offset = 0,
  }) : assert(limit == null || limit >= 0, 'limit must be >= 0'),
       assert(offset >= 0, 'offset must be >= 0');

  /// Exact target ID filter (case-insensitive).
  final String? targetId;

  /// Matches any entry whose target ID is in this set (case-insensitive).
  final Set<String>? targetIds;

  final TargetCategory? category;
  final JournalObservationKind? observationKind;

  /// Exact observing site ID filter.
  final String? siteId;

  /// Exact observing evening date (`LocalDate`).
  final LocalDate? observingDate;

  /// Inclusive lower bound on observing evening date.
  final LocalDate? fromObservingDate;

  /// Inclusive upper bound on observing evening date.
  final LocalDate? toObservingDate;

  /// Inclusive lower bound on [JournalEntry.observedAtUtc].
  final DateTime? fromUtc;

  /// Inclusive upper bound on [JournalEntry.observedAtUtc].
  final DateTime? toUtc;

  /// Case-insensitive substring filter across target names/codes, site name,
  /// equipment name, and observer notes.
  final String? searchText;

  /// When non-null, requires entries to have (`true`) or lack (`false`)
  /// photo/sketch attachments.
  final bool? hasAttachments;

  final JournalSortOrder sortOrder;
  final int? limit;
  final int offset;

  /// Returns whether [entry] satisfies every non-null criterion in this query.
  bool matches(JournalEntry entry) {
    if (targetId != null &&
        entry.target.id.toLowerCase() != targetId!.toLowerCase()) {
      return false;
    }
    if (targetIds != null) {
      final String idLower = entry.target.id.toLowerCase();
      bool found = false;
      for (final String candidate in targetIds!) {
        if (candidate.toLowerCase() == idLower) {
          found = true;
          break;
        }
      }
      if (!found) {
        return false;
      }
    }
    if (category != null && entry.target.category != category) {
      return false;
    }
    if (observationKind != null &&
        entry.target.observationKind != observationKind) {
      return false;
    }
    if (siteId != null && entry.site.siteId != siteId) {
      return false;
    }
    if (observingDate != null && entry.observingDate != observingDate) {
      return false;
    }
    if (fromObservingDate != null &&
        entry.observingDate.iso.compareTo(fromObservingDate!.iso) < 0) {
      return false;
    }
    if (toObservingDate != null &&
        entry.observingDate.iso.compareTo(toObservingDate!.iso) > 0) {
      return false;
    }
    if (fromUtc != null && entry.observedAtUtc.isBefore(fromUtc!.toUtc())) {
      return false;
    }
    if (toUtc != null && entry.observedAtUtc.isAfter(toUtc!.toUtc())) {
      return false;
    }
    if (hasAttachments != null &&
        entry.attachments.isNotEmpty != hasAttachments) {
      return false;
    }
    final String? needle = searchText?.trim().toLowerCase();
    if (needle != null && needle.isNotEmpty && !_matchesSearch(entry, needle)) {
      return false;
    }
    return true;
  }

  /// Compares two entries according to [sortOrder], breaking ties by `id`.
  int compare(JournalEntry a, JournalEntry b) {
    final int timeCmp = switch (sortOrder) {
      JournalSortOrder.newestFirst => b.observedAtUtc.compareTo(
        a.observedAtUtc,
      ),
      JournalSortOrder.oldestFirst => a.observedAtUtc.compareTo(
        b.observedAtUtc,
      ),
    };
    if (timeCmp != 0) {
      return timeCmp;
    }
    return switch (sortOrder) {
      JournalSortOrder.newestFirst => b.id.compareTo(a.id),
      JournalSortOrder.oldestFirst => a.id.compareTo(b.id),
    };
  }

  static bool _matchesSearch(JournalEntry entry, String needle) {
    bool contains(String? text) =>
        text != null && text.toLowerCase().contains(needle);
    return contains(entry.target.id) ||
        contains(entry.target.designation) ||
        contains(entry.target.secondaryDesignation) ||
        contains(entry.target.englishName) ||
        contains(entry.target.chineseName) ||
        contains(entry.site.name) ||
        contains(entry.equipment.name) ||
        contains(entry.notes);
  }
}
