import 'journal_entry.dart';
import 'journal_query.dart';

/// Persistence boundary for observation journal entries.
abstract interface class JournalStore {
  /// Returns active entries matching [query], ordered by [JournalQuery.sortOrder].
  Future<List<JournalEntry>> query([JournalQuery query = const JournalQuery()]);

  /// Returns the active entry with [id], or `null` if absent or deleted.
  Future<JournalEntry?> findById(String id);

  /// Inserts or updates [entry].
  Future<void> save(JournalEntry entry);

  /// Soft-deletes the entry with [id]. Returns `true` if an active entry was
  /// removed, `false` if no active entry existed.
  Future<bool> delete(String id);

  /// Counts active entries matching [query] (ignoring `limit` and `offset`).
  Future<int> count([JournalQuery query = const JournalQuery()]);

  /// Returns the distinct [JournalTarget.id] values across active entries
  /// matching [filter].
  Future<Set<String>> observedTargetIds({
    JournalQuery filter = const JournalQuery(),
  });
}

/// In-memory [JournalStore] for unit and widget tests.
class MemoryJournalStore implements JournalStore {
  MemoryJournalStore([
    Iterable<JournalEntry> initial = const <JournalEntry>[],
  ]) {
    for (final JournalEntry entry in initial) {
      _entries[entry.id] = entry;
    }
  }

  final Map<String, JournalEntry> _entries = <String, JournalEntry>{};

  @override
  Future<List<JournalEntry>> query([
    JournalQuery query = const JournalQuery(),
  ]) async {
    final List<JournalEntry> matched = <JournalEntry>[
      for (final JournalEntry e in _entries.values)
        if (query.matches(e)) e,
    ]..sort(query.compare);
    if (query.offset >= matched.length) {
      return const <JournalEntry>[];
    }
    final Iterable<JournalEntry> sliced = matched.skip(query.offset);
    if (query.limit != null) {
      return sliced.take(query.limit!).toList(growable: false);
    }
    return sliced.toList(growable: false);
  }

  @override
  Future<JournalEntry?> findById(String id) async => _entries[id];

  @override
  Future<void> save(JournalEntry entry) async {
    _entries[entry.id] = entry;
  }

  @override
  Future<bool> delete(String id) async => _entries.remove(id) != null;

  @override
  Future<int> count([JournalQuery query = const JournalQuery()]) async {
    int total = 0;
    for (final JournalEntry e in _entries.values) {
      if (query.matches(e)) {
        total++;
      }
    }
    return total;
  }

  @override
  Future<Set<String>> observedTargetIds({
    JournalQuery filter = const JournalQuery(),
  }) async {
    final Set<String> ids = <String>{};
    for (final JournalEntry e in _entries.values) {
      if (filter.matches(e)) {
        ids.add(e.target.id);
      }
    }
    return ids;
  }
}
