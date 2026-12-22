import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../core/content/glossary.dart';
import '../../core/content/tutorial.dart';
import '../../core/content/tutorial_library.dart';

/// Snapshot of the tutorial centre browse and filter state.
class TutorialsState {
  const TutorialsState({
    this.loading = false,
    this.library,
    this.error,
    this.searchQuery = '',
    this.category,
    this.software,
    this.level,
  });

  final bool loading;
  final TutorialLibrary? library;
  final Object? error;
  final String searchQuery;
  final TutorialCategory? category;
  final String? software;
  final TutorialLevel? level;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      category != null ||
      software != null ||
      level != null;

  /// Distinct software names across the catalogue, sorted alphabetically.
  List<String> get availableSoftware {
    final TutorialLibrary? lib = library;
    if (lib == null) {
      return const <String>[];
    }
    final Set<String> names = <String>{};
    for (final TutorialEntry entry in lib.tutorials) {
      for (final SoftwareRef ref in entry.software) {
        names.add(ref.name);
      }
    }
    final List<String> sorted = names.toList()..sort();
    return List<String>.unmodifiable(sorted);
  }

  /// Distinct categories present in the catalogue, preserving enum order.
  List<TutorialCategory> get availableCategories {
    final TutorialLibrary? lib = library;
    if (lib == null) {
      return const <TutorialCategory>[];
    }
    final Set<TutorialCategory> present = <TutorialCategory>{
      for (final TutorialEntry e in lib.tutorials) e.category,
    };
    return List<TutorialCategory>.unmodifiable(<TutorialCategory>[
      for (final TutorialCategory c in TutorialCategory.values)
        if (present.contains(c)) c,
    ]);
  }

  /// Tutorials matching active search query, category, software, and level.
  List<TutorialEntry> filtered(ContentLang lang) {
    final TutorialLibrary? lib = library;
    if (lib == null) {
      return const <TutorialEntry>[];
    }
    final String q = searchQuery.trim().toLowerCase();
    return List<TutorialEntry>.unmodifiable(<TutorialEntry>[
      for (final TutorialEntry entry in lib.tutorials)
        if (_matches(entry, lang, q)) entry,
    ]);
  }

  bool _matches(TutorialEntry entry, ContentLang lang, String q) {
    if (category != null && entry.category != category) {
      return false;
    }
    if (level != null && entry.level != level) {
      return false;
    }
    if (software != null &&
        !entry.software.any((SoftwareRef s) => s.name == software)) {
      return false;
    }
    if (q.isEmpty) {
      return true;
    }
    final String haystack = <String>[
      entry.id,
      entry.title.of(lang),
      entry.title.of(ContentLang.en),
      entry.title.of(ContentLang.zhTW),
      entry.summary.of(lang),
      entry.summary.of(ContentLang.en),
      entry.summary.of(ContentLang.zhTW),
      entry.category.key,
      for (final SoftwareRef s in entry.software) '${s.name} ${s.version}',
    ].join(' ').toLowerCase();
    return haystack.contains(q);
  }

  TutorialsState copyWith({
    bool? loading,
    TutorialLibrary? library,
    Object? error = _sentinel,
    String? searchQuery,
    Object? category = _sentinel,
    Object? software = _sentinel,
    Object? level = _sentinel,
  }) => TutorialsState(
    loading: loading ?? this.loading,
    library: library ?? this.library,
    error: identical(error, _sentinel) ? this.error : error,
    searchQuery: searchQuery ?? this.searchQuery,
    category: identical(category, _sentinel)
        ? this.category
        : category as TutorialCategory?,
    software: identical(software, _sentinel)
        ? this.software
        : software as String?,
    level: identical(level, _sentinel) ? this.level : level as TutorialLevel?,
  );
}

const Object _sentinel = Object();

/// Loads and caches the offline [TutorialLibrary] and its Markdown documents,
/// and manages browse/filter state for [TutorialsPage].
class TutorialsController extends ValueNotifier<TutorialsState> {
  TutorialsController({ContentReader? contentReader})
    : _contentReader = contentReader ?? rootBundle.loadString,
      super(const TutorialsState());

  final ContentReader _contentReader;
  final Map<String, String> _documentCache = <String, String>{};
  Future<void>? _loadFuture;
  bool _disposed = false;

  ContentReader get contentReader => _contentReader;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() {
    if (value.library != null) {
      return Future<void>.value();
    }
    return _loadFuture ??= _doLoad();
  }

  Future<void> _doLoad() async {
    if (_disposed) {
      return;
    }
    value = value.copyWith(loading: true, error: null);
    try {
      final TutorialLibrary lib = await TutorialLibrary.load(_contentReader);
      if (!_disposed) {
        value = value.copyWith(loading: false, library: lib, error: null);
      }
    } catch (e) {
      if (!_disposed) {
        value = value.copyWith(loading: false, error: e);
      }
    } finally {
      _loadFuture = null;
    }
  }

  Glossary? _glossary;

  /// The bundled glossary, parsed once.
  Future<Glossary> loadGlossary() async =>
      _glossary ??= await Glossary.load(_contentReader);

  Future<String> loadDocument(String id, ContentLang lang) async {
    final String cacheKey = '$id:${lang.code}';
    final String? cached = _documentCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    if (value.library == null) {
      await load();
    }
    final TutorialLibrary? lib = value.library;
    if (lib == null) {
      throw StateError('Tutorial library failed to load');
    }
    final String doc = await lib.document(id, lang);
    _documentCache[cacheKey] = doc;
    return doc;
  }

  void setSearchQuery(String query) {
    if (query == value.searchQuery) {
      return;
    }
    value = value.copyWith(searchQuery: query);
  }

  void setCategory(TutorialCategory? category) {
    if (category == value.category) {
      return;
    }
    value = value.copyWith(category: category);
  }

  void setSoftware(String? software) {
    if (software == value.software) {
      return;
    }
    value = value.copyWith(software: software);
  }

  void setLevel(TutorialLevel? level) {
    if (level == value.level) {
      return;
    }
    value = value.copyWith(level: level);
  }

  void clearFilters() {
    if (!value.hasActiveFilters) {
      return;
    }
    value = value.copyWith(
      searchQuery: '',
      category: null,
      software: null,
      level: null,
    );
  }
}
