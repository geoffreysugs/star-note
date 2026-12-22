/// Astronomy glossary (天文名詞小辭典): `assets/content/glossary.json`.
///
/// Tutorials link a word to its entry with `[label](term:<id>)`. The format is
/// documented in `docs/CONTENT_GUIDE.md`. Pure Dart, like `tutorial.dart`.
library;

import 'dart:convert';

import 'tutorial.dart';
import 'tutorial_library.dart';

/// Asset path of the glossary.
const String glossaryPath = 'assets/content/glossary.json';

/// Format version this code reads.
const int glossaryFormatVersion = 1;

/// One term with its explanation in every content language.
class GlossaryTerm {
  const GlossaryTerm({
    required this.id,
    required this.term,
    required this.definition,
    required this.related,
  });

  /// Stable lowercase kebab-case key used by `term:<id>` links.
  final String id;
  final LocalizedText term;
  final LocalizedText definition;

  /// Ids of other terms worth reading next.
  final List<String> related;

  /// True if [query] (any case) appears in a name or definition in either
  /// language, so an English word finds its Chinese entry and back.
  bool matches(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return <String>[
      id,
      ...term.values.values,
      ...definition.values.values,
    ].any((String s) => s.toLowerCase().contains(q));
  }
}

/// The parsed glossary, in file order.
class Glossary {
  const Glossary(this.terms);

  /// Parses `glossary.json`. Throws [FormatException] for a malformed file,
  /// including duplicate ids and unknown or self references.
  factory Glossary.parse(String source) {
    final Object? root = jsonDecode(source);
    if (root is! Map<String, Object?> ||
        root['formatVersion'] != glossaryFormatVersion) {
      throw const FormatException(
        'glossary: expected formatVersion $glossaryFormatVersion',
      );
    }
    final Object? list = root['terms'];
    if (list is! List<Object?>) {
      throw const FormatException('glossary: "terms" must be a list');
    }
    final List<GlossaryTerm> terms = <GlossaryTerm>[
      for (final Object? e in list) _parseTerm(e),
    ];
    final Set<String> ids = <String>{};
    for (final GlossaryTerm t in terms) {
      if (!ids.add(t.id)) {
        throw FormatException('glossary: id "${t.id}" is used twice');
      }
    }
    for (final GlossaryTerm t in terms) {
      for (final String r in t.related) {
        if (r == t.id || !ids.contains(r)) {
          throw FormatException('glossary: ${t.id} has bad related id "$r"');
        }
      }
    }
    return Glossary(List<GlossaryTerm>.unmodifiable(terms));
  }

  static Future<Glossary> load(ContentReader read) async =>
      Glossary.parse(await read(glossaryPath));

  final List<GlossaryTerm> terms;

  GlossaryTerm? byId(String id) {
    for (final GlossaryTerm t in terms) {
      if (t.id == id) return t;
    }
    return null;
  }
}

final RegExp _idPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');
const Set<String> _termKeys = <String>{'id', 'term', 'definition', 'related'};

GlossaryTerm _parseTerm(Object? e) {
  if (e is! Map<String, Object?> || !e.keys.every(_termKeys.contains)) {
    throw FormatException('glossary: bad entry $e');
  }
  final Object? id = e['id'];
  final Object? related = e['related'];
  if (id is! String || !_idPattern.hasMatch(id)) {
    throw FormatException('glossary: bad id "$id"');
  }
  if (related is! List<Object?> || !related.every((Object? r) => r is String)) {
    throw FormatException('glossary: $id "related" must be a list of ids');
  }
  return GlossaryTerm(
    id: id,
    term: _localized(e['term'], '$id.term'),
    definition: _localized(e['definition'], '$id.definition'),
    related: List<String>.unmodifiable(related.cast<String>()),
  );
}

LocalizedText _localized(Object? v, String where) {
  if (v is! Map<String, Object?> || v.length != ContentLang.values.length) {
    throw FormatException('glossary: $where needs zh_TW and en');
  }
  return LocalizedText(<ContentLang, String>{
    for (final ContentLang l in ContentLang.values)
      l: switch (v[l.code]) {
        final String s when s.trim().isNotEmpty => s,
        _ => throw FormatException('glossary: $where.${l.code} is empty'),
      },
  });
}
