import 'tutorial.dart';

/// Reads a text asset by path, e.g. `rootBundle.loadString` in the app or a
/// file read in tests. Kept as a function so `core/` stays free of Flutter.
typedef ContentReader = Future<String> Function(String path);

/// Loads the tutorial catalogue and documents through a [ContentReader].
class TutorialLibrary {
  TutorialLibrary._(this.index, this._read);

  /// Reads and parses `index.json`. Throws [TutorialFormatException] if the
  /// catalogue is malformed.
  static Future<TutorialLibrary> load(ContentReader read) async {
    final String source = await read(tutorialIndexPath);
    return TutorialLibrary._(TutorialIndex.parse(source), read);
  }

  final TutorialIndex index;
  final ContentReader _read;

  List<TutorialEntry> get tutorials => index.tutorials;

  /// Markdown text of [id] in [lang]. Throws [ArgumentError] for an id that
  /// is not in the catalogue.
  Future<String> document(String id, ContentLang lang) {
    final TutorialEntry? entry = index.byId(id);
    if (entry == null) {
      throw ArgumentError.value(id, 'id', 'not in the tutorial catalogue');
    }
    return _read(entry.documentPath(lang));
  }

  /// Tutorials that must be read before [id], deepest first, without
  /// duplicates. Assumes a catalogue that passed `validateIndex`.
  List<TutorialEntry> prerequisitesOf(String id) {
    final List<TutorialEntry> out = <TutorialEntry>[];
    final Set<String> seen = <String>{id};
    void walk(String current) {
      for (final String dep
          in index.byId(current)?.requires ?? const <String>[]) {
        if (!seen.add(dep)) continue;
        walk(dep);
        final TutorialEntry? e = index.byId(dep);
        if (e != null) out.add(e);
      }
    }

    walk(id);
    return out;
  }
}
