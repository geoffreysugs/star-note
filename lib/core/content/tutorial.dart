/// Tutorial catalogue model (教學中心).
///
/// Content lives under `assets/content/tutorials/`:
///
/// ```
/// index.json            catalogue: one entry per tutorial
/// <id>/zh_TW.md         Traditional Chinese text
/// <id>/en.md            English text
/// <id>/images/…         optional screenshots referenced from the Markdown
/// ```
///
/// The format is documented for writers in `docs/CONTENT_GUIDE.md`. This file
/// is pure Dart so the same parser can later read content downloaded at run
/// time (plan §4.10 "內容可線上更新").
library;

import 'dart:convert';

/// Languages every tutorial must be written in. The value is the Markdown
/// file stem inside the tutorial folder.
enum ContentLang {
  zhTW('zh_TW'),
  en('en');

  const ContentLang(this.code);

  /// File stem and JSON key, e.g. `zh_TW`.
  final String code;

  /// Maps an app language code to content: every Chinese variant reads the
  /// Traditional Chinese text (same rule as the UI locale resolution), any
  /// other language reads English.
  static ContentLang forLanguageCode(String languageCode) =>
      languageCode.toLowerCase() == 'zh' ? zhTW : en;
}

/// Broad shelf a tutorial sits on in the tutorial centre.
enum TutorialCategory {
  safety('safety'),
  capture('capture'),
  guiding('guiding'),
  automation('automation'),
  plateSolving('plate-solving'),
  planetaryProcessing('planetary-processing'),
  deepSkyProcessing('deep-sky-processing'),
  spectroscopy('spectroscopy'),
  workflow('workflow'),
  troubleshooting('troubleshooting');

  const TutorialCategory(this.key);

  /// Value used in `index.json`.
  final String key;
}

/// 新手 / 進階. Beginner tutorials teach "make it work"; advanced ones tune.
enum TutorialLevel {
  beginner('beginner'),
  advanced('advanced');

  const TutorialLevel(this.key);

  /// Value used in `index.json`.
  final String key;
}

/// Text written once per [ContentLang].
class LocalizedText {
  const LocalizedText(this.values);

  final Map<ContentLang, String> values;

  String of(ContentLang lang) => values[lang]!;
}

/// Software a tutorial covers, with the version the text was checked against.
class SoftwareRef {
  const SoftwareRef({required this.name, required this.version});

  /// Product name as the vendor writes it, e.g. `SharpCap`. Used only to
  /// identify the software, never as a logo.
  final String name;

  /// Version the steps and screenshots were checked against, e.g. `4.1`.
  final String version;
}

/// A link to an official site or manual.
class TutorialLink {
  const TutorialLink({required this.url, required this.title});

  final Uri url;
  final LocalizedText title;
}

/// One entry of `index.json`.
class TutorialEntry {
  const TutorialEntry({
    required this.id,
    required this.title,
    required this.summary,
    required this.category,
    required this.level,
    required this.estimatedMinutes,
    required this.software,
    required this.requires,
    required this.links,
    required this.updated,
    required this.solar,
  });

  /// Folder name and stable key, lowercase kebab-case.
  final String id;
  final LocalizedText title;

  /// One or two sentences shown in the catalogue list.
  final LocalizedText summary;
  final TutorialCategory category;
  final TutorialLevel level;

  /// Rough reading-and-doing time.
  final int estimatedMinutes;

  /// Empty for software-independent tutorials such as the solar safety guide.
  final List<SoftwareRef> software;

  /// Ids of tutorials the reader should finish first.
  final List<String> requires;

  /// Official sites, manuals and downloads.
  final List<TutorialLink> links;

  /// Date the text was last checked (UTC calendar date).
  final DateTime updated;

  /// True if the tutorial involves pointing anything at the Sun. Such
  /// tutorials must require [solarSafetyId] (CLAUDE.md rule 13).
  final bool solar;

  /// Asset path of the Markdown file for [lang].
  String documentPath(ContentLang lang) => '$tutorialsRoot/$id/${lang.code}.md';
}

/// Root folder of tutorial assets.
const String tutorialsRoot = 'assets/content/tutorials';

/// Path of the catalogue.
const String tutorialIndexPath = '$tutorialsRoot/index.json';

/// Id of the solar safety guide every solar tutorial depends on.
const String solarSafetyId = 'solar-safety';

/// Format version this code reads. Bump when `index.json` changes shape.
const int tutorialFormatVersion = 1;

/// Thrown when `index.json` is malformed. [path] points at the bad field,
/// e.g. `tutorials[2].level`, so writers can find it.
class TutorialFormatException implements Exception {
  const TutorialFormatException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => 'TutorialFormatException at $path: $message';
}

/// The parsed catalogue, in file order.
class TutorialIndex {
  const TutorialIndex(this.tutorials);

  /// Parses `index.json`. Shape errors throw [TutorialFormatException];
  /// cross-entry rules (unique ids, dependencies) are checked separately by
  /// `validateIndex` so all problems can be reported together.
  factory TutorialIndex.parse(String source) {
    final Object? root;
    try {
      root = jsonDecode(source);
    } on FormatException catch (e) {
      throw TutorialFormatException(r'$', 'not valid JSON: ${e.message}');
    }
    final _Obj obj = _Obj.from(root, r'$');
    final int version = obj.integer('formatVersion');
    if (version != tutorialFormatVersion) {
      throw TutorialFormatException(
        r'$.formatVersion',
        'expected $tutorialFormatVersion, found $version',
      );
    }
    final List<Object?> list = obj.list('tutorials');
    return TutorialIndex(
      List<TutorialEntry>.unmodifiable(<TutorialEntry>[
        for (int i = 0; i < list.length; i++)
          _parseEntry(_Obj.from(list[i], 'tutorials[$i]')),
      ]),
    );
  }

  final List<TutorialEntry> tutorials;

  TutorialEntry? byId(String id) {
    for (final TutorialEntry t in tutorials) {
      if (t.id == id) return t;
    }
    return null;
  }
}

const Set<String> _entryKeys = <String>{
  'id',
  'title',
  'summary',
  'category',
  'level',
  'estimatedMinutes',
  'software',
  'requires',
  'links',
  'updated',
  'solar',
};

TutorialEntry _parseEntry(_Obj o) {
  o.rejectUnknown(_entryKeys);
  final int minutes = o.integer('estimatedMinutes');
  if (minutes <= 0) {
    throw TutorialFormatException(
      '${o.path}.estimatedMinutes',
      'must be positive',
    );
  }
  final List<Object?> software = o.list('software');
  final List<Object?> links = o.list('links');
  final List<Object?> requires = o.list('requires');
  return TutorialEntry(
    id: o.string('id'),
    title: o.localized('title'),
    summary: o.localized('summary'),
    category: o.enumValue('category', TutorialCategory.values, (c) => c.key),
    level: o.enumValue('level', TutorialLevel.values, (l) => l.key),
    estimatedMinutes: minutes,
    software: List<SoftwareRef>.unmodifiable(<SoftwareRef>[
      for (int i = 0; i < software.length; i++)
        _parseSoftware(_Obj.from(software[i], '${o.path}.software[$i]')),
    ]),
    requires: List<String>.unmodifiable(<String>[
      for (int i = 0; i < requires.length; i++)
        _str(requires[i], '${o.path}.requires[$i]'),
    ]),
    links: List<TutorialLink>.unmodifiable(<TutorialLink>[
      for (int i = 0; i < links.length; i++)
        _parseLink(_Obj.from(links[i], '${o.path}.links[$i]')),
    ]),
    updated: o.date('updated'),
    solar: o.boolean('solar'),
  );
}

SoftwareRef _parseSoftware(_Obj o) {
  o.rejectUnknown(const <String>{'name', 'version'});
  return SoftwareRef(name: o.string('name'), version: o.string('version'));
}

TutorialLink _parseLink(_Obj o) {
  o.rejectUnknown(const <String>{'url', 'title'});
  final String raw = o.string('url');
  final Uri? url = Uri.tryParse(raw);
  if (url == null ||
      url.scheme != 'https' ||
      url.host.isEmpty ||
      !url.host.contains('.') ||
      raw.contains(' ')) {
    throw TutorialFormatException(
      '${o.path}.url',
      'must be an absolute https URL, found "$raw"',
    );
  }
  return TutorialLink(url: url, title: o.localized('title'));
}

String _str(Object? v, String path) {
  if (v is! String || v.trim().isEmpty) {
    throw TutorialFormatException(path, 'must be a non-empty string');
  }
  return v;
}

/// Small typed view of a JSON object that reports the field path on error.
class _Obj {
  _Obj(this.map, this.path);

  factory _Obj.from(Object? v, String path) {
    if (v is! Map<String, Object?>) {
      throw TutorialFormatException(path, 'must be an object');
    }
    return _Obj(v, path);
  }

  final Map<String, Object?> map;
  final String path;

  Object? _req(String key) {
    if (!map.containsKey(key)) {
      throw TutorialFormatException('$path.$key', 'is missing');
    }
    return map[key];
  }

  void rejectUnknown(Set<String> allowed) {
    for (final String key in map.keys) {
      if (!allowed.contains(key)) {
        throw TutorialFormatException('$path.$key', 'unknown field');
      }
    }
  }

  String string(String key) => _str(_req(key), '$path.$key');

  int integer(String key) {
    final Object? v = _req(key);
    if (v is! int) {
      throw TutorialFormatException('$path.$key', 'must be an integer');
    }
    return v;
  }

  bool boolean(String key) {
    final Object? v = _req(key);
    if (v is! bool) {
      throw TutorialFormatException('$path.$key', 'must be true or false');
    }
    return v;
  }

  List<Object?> list(String key) {
    final Object? v = _req(key);
    if (v is! List<Object?>) {
      throw TutorialFormatException('$path.$key', 'must be a list');
    }
    return v;
  }

  T enumValue<T>(String key, List<T> values, String Function(T) keyOf) {
    final String raw = string(key);
    for (final T v in values) {
      if (keyOf(v) == raw) return v;
    }
    throw TutorialFormatException(
      '$path.$key',
      '"$raw" is not one of ${values.map(keyOf).join(', ')}',
    );
  }

  DateTime date(String key) {
    final String raw = string(key);
    final RegExpMatch? m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
    if (m != null) {
      final int y = int.parse(m[1]!);
      final int mo = int.parse(m[2]!);
      final int d = int.parse(m[3]!);
      final DateTime t = DateTime.utc(y, mo, d);
      if (t.year == y && t.month == mo && t.day == d) return t;
    }
    throw TutorialFormatException(
      '$path.$key',
      'must be a real date written YYYY-MM-DD, found "$raw"',
    );
  }

  LocalizedText localized(String key) {
    final _Obj o = _Obj.from(_req(key), '$path.$key');
    o.rejectUnknown(<String>{
      for (final ContentLang l in ContentLang.values) l.code,
    });
    return LocalizedText(
      Map<ContentLang, String>.unmodifiable(<ContentLang, String>{
        for (final ContentLang l in ContentLang.values) l: o.string(l.code),
      }),
    );
  }
}
