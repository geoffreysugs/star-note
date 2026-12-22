/// Pre-generated observing notes for celestial targets (`assets/data/target_notes.json`).
///
/// Notes are authored offline, proofread in both Traditional Chinese (`zh_TW`)
/// and English (`en`), and written at two depths (`beginner` and `advanced`).
/// They describe intrinsic nature and general observing expectations only;
/// live altitude, timing, and sky conditions always come from the ephemeris
/// engine and observability model.
library;

import 'dart:convert';

import 'tutorial.dart';
import 'tutorial_library.dart';

/// Bundled asset path for pre-generated target notes.
const String targetNotesAssetPath = 'assets/data/target_notes.json';

/// Current schema version of `target_notes.json`.
const int targetNotesFormatVersion = 1;

/// Broad catalogue group a pre-generated note belongs to.
enum TargetNoteKind {
  messier('messier'),
  dso('dso'),
  spectral('spectral'),

  /// The Moon and the planets (`body:<name>` ids).
  solarSystem('solarSystem'),
  doubleStar('double'),
  variableStar('variable');

  const TargetNoteKind(this.key);

  /// JSON discriminator value.
  final String key;

  static TargetNoteKind? fromKey(String key) {
    for (final TargetNoteKind kind in TargetNoteKind.values) {
      if (kind.key == key) return kind;
    }
    return null;
  }
}

/// Depth of explanation matching beginner vs advanced observing mode.
enum TargetNoteDepth {
  beginner('beginner'),
  advanced('advanced');

  const TargetNoteDepth(this.key);

  /// JSON key for this depth block.
  final String key;
}

/// Structured copy for one language and one depth.
class TargetNoteCopy {
  const TargetNoteCopy({required this.summary, required this.observing});

  /// Intrinsic description of what the object is (1-2 concise sentences).
  final String summary;

  /// General visual, filter, or imaging expectations without live timing.
  final String observing;
}

/// Bilingual copy pair for one depth.
class LocalizedTargetNoteCopy {
  const LocalizedTargetNoteCopy(this.values);

  final Map<ContentLang, TargetNoteCopy> values;

  TargetNoteCopy of(ContentLang lang) => values[lang]!;
}

/// One target entry in `target_notes.json`.
class TargetNote {
  const TargetNote({
    required this.id,
    required this.kind,
    required this.beginner,
    required this.advanced,
    this.catalogId,
    this.messier,
    this.aliases = const <String>[],
    this.story,
  });

  /// Canonical note identifier, e.g. `M42`, `NGC0869`, `HYG91262`.
  final String id;

  /// Optional catalog identifier when different from [id], e.g. `NGC1976`.
  final String? catalogId;

  /// Optional additional lookup keys (normalized on lookup).
  final List<String> aliases;

  final TargetNoteKind kind;

  /// Messier number (`1..110`) when [kind] is [TargetNoteKind.messier].
  final int? messier;

  final LocalizedTargetNoteCopy beginner;
  final LocalizedTargetNoteCopy advanced;

  /// One true story or fact, the same at both depths; only some notes have one.
  final Map<ContentLang, String>? story;

  /// Returns the copy for [lang] and [depth].
  TargetNoteCopy copyFor({
    required ContentLang lang,
    required TargetNoteDepth depth,
  }) => switch (depth) {
    TargetNoteDepth.beginner => beginner.of(lang),
    TargetNoteDepth.advanced => advanced.of(lang),
  };
}

/// Thrown when `target_notes.json` is malformed or has an unsupported version.
class TargetNoteFormatException extends FormatException {
  const TargetNoteFormatException(super.message);
}

/// In-memory index of pre-generated target notes.
class TargetNotesLibrary {
  TargetNotesLibrary._({
    required this.formatVersion,
    required this.updated,
    required List<TargetNote> notes,
  }) : notes = List<TargetNote>.unmodifiable(notes),
       _byKey = _buildKeyIndex(notes),
       _byMessier = _buildMessierIndex(notes);

  /// Parses `target_notes.json` strictly, rejecting unknown keys or wrong types.
  factory TargetNotesLibrary.parse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      throw TargetNoteFormatException('invalid JSON: ${e.message}');
    }
    final Map<String, Object?> root = _asObject(decoded, 'root');
    _checkKeys(root, const <String>{
      'formatVersion',
      'updated',
      'notes',
    }, 'root');

    final int version = _asInt(root['formatVersion'], 'formatVersion');
    if (version != targetNotesFormatVersion) {
      throw TargetNoteFormatException(
        'unsupported formatVersion $version '
        '(expected $targetNotesFormatVersion)',
      );
    }

    final String updated = _asNonEmptyString(root['updated'], 'updated');
    if (!_datePattern.hasMatch(updated)) {
      throw TargetNoteFormatException(
        'updated must be YYYY-MM-DD, got "$updated"',
      );
    }

    final List<Object?> rawNotes = _asList(root['notes'], 'notes');
    final List<TargetNote> parsed = <TargetNote>[];
    for (int i = 0; i < rawNotes.length; i++) {
      parsed.add(_parseNote(rawNotes[i], 'notes[$i]'));
    }

    return TargetNotesLibrary._(
      formatVersion: version,
      updated: updated,
      notes: parsed,
    );
  }

  /// Loads and parses `target_notes.json` through [read].
  static Future<TargetNotesLibrary> load(
    ContentReader read, {
    String path = targetNotesAssetPath,
  }) async {
    final String source = await read(path);
    return TargetNotesLibrary.parse(source);
  }

  final int formatVersion;
  final String updated;
  final List<TargetNote> notes;
  final Map<String, TargetNote> _byKey;
  final Map<int, TargetNote> _byMessier;

  /// Looks up a note by canonical id, catalogId, or alias (case- and
  /// whitespace-insensitive).
  TargetNote? byId(String id) {
    final String key = normalizeTargetNoteKey(id);
    if (key.isEmpty) return null;
    return _byKey[key];
  }

  /// Looks up a Messier note by number (`1..110`).
  TargetNote? byMessier(int number) => _byMessier[number];

  /// Convenience lookup trying [messierNumber], then [id], then [designation].
  TargetNote? lookup({String? id, String? designation, int? messierNumber}) {
    if (messierNumber != null) {
      final TargetNote? m = byMessier(messierNumber);
      if (m != null) return m;
    }
    if (id != null) {
      final TargetNote? byCatalog = byId(id);
      if (byCatalog != null) return byCatalog;
    }
    if (designation != null) {
      final TargetNote? byDes = byId(designation);
      if (byDes != null) return byDes;
    }
    return null;
  }

  /// All notes matching [kind] in file order.
  List<TargetNote> byKind(TargetNoteKind kind) => <TargetNote>[
    for (final TargetNote n in notes)
      if (n.kind == kind) n,
  ];

  static Map<String, TargetNote> _buildKeyIndex(List<TargetNote> notes) {
    final Map<String, TargetNote> map = <String, TargetNote>{};
    for (final TargetNote n in notes) {
      map.putIfAbsent(normalizeTargetNoteKey(n.id), () => n);
      if (n.catalogId != null && n.catalogId!.isNotEmpty) {
        map.putIfAbsent(normalizeTargetNoteKey(n.catalogId!), () => n);
      }
      for (final String alias in n.aliases) {
        final String key = normalizeTargetNoteKey(alias);
        if (key.isNotEmpty) {
          map.putIfAbsent(key, () => n);
        }
      }
    }
    return Map<String, TargetNote>.unmodifiable(map);
  }

  static Map<int, TargetNote> _buildMessierIndex(List<TargetNote> notes) {
    final Map<int, TargetNote> map = <int, TargetNote>{};
    for (final TargetNote n in notes) {
      if (n.messier != null) {
        map.putIfAbsent(n.messier!, () => n);
      }
    }
    return Map<int, TargetNote>.unmodifiable(map);
  }
}

/// Normalizes target identifiers so `M 42`, `M42`, `m42`, `NGC 1976`, and
/// `NGC1976` resolve consistently.
String normalizeTargetNoteKey(String raw) =>
    raw.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();

/// Validates structural completeness, catalogue linkage, and DESIGN.md tone
/// rules across all entries in [library].
///
/// Returns human-readable problem strings (empty list means valid).
List<String> validateTargetNotes(
  TargetNotesLibrary library, {
  Set<String>? knownCatalogIds,
  Set<String>? knownSpectralIds,
  Set<String>? requiredIds,
  bool requireAllMessier = true,
}) {
  final List<String> problems = <String>[];
  final Map<String, String> claimedKeys = <String, String>{};
  final Set<int> seenMessier = <int>{};

  void claimKey(String rawKey, String ownerId, String field) {
    final String norm = normalizeTargetNoteKey(rawKey);
    if (norm.isEmpty) {
      problems.add('$ownerId.$field: key is empty');
      return;
    }
    final String? existing = claimedKeys[norm];
    if (existing != null && existing != ownerId) {
      problems.add(
        '$ownerId.$field: "$rawKey" collides with "$existing" (normalized $norm)',
      );
    } else {
      claimedKeys[norm] = ownerId;
    }
  }

  for (final TargetNote n in library.notes) {
    claimKey(n.id, n.id, 'id');
    if (n.kind == TargetNoteKind.spectral &&
        knownSpectralIds != null &&
        !knownSpectralIds.contains(n.id)) {
      problems.add(
        '${n.id}: spectral id "${n.id}" not found in star catalogue',
      );
    }
    if (n.catalogId != null) {
      claimKey(n.catalogId!, n.id, 'catalogId');
      if (knownCatalogIds != null &&
          (n.kind == TargetNoteKind.messier || n.kind == TargetNoteKind.dso) &&
          !knownCatalogIds.contains(n.catalogId)) {
        problems.add(
          '${n.id}: catalogId "${n.catalogId}" not found in catalogue',
        );
      }
    }
    for (final String alias in n.aliases) {
      claimKey(alias, n.id, 'aliases');
    }

    if (n.kind == TargetNoteKind.messier) {
      final int? m = n.messier;
      if (m == null || m < 1 || m > 110) {
        problems.add('${n.id}: messier entry must have messier in 1..110');
      } else {
        if (!seenMessier.add(m)) {
          problems.add('${n.id}: duplicate messier number $m');
        }
        if (n.id != 'M$m') {
          problems.add('${n.id}: messier $m must use canonical id "M$m"');
        }
      }
      if (n.catalogId == null || n.catalogId!.isEmpty) {
        problems.add('${n.id}: messier entry must specify catalogId');
      }
    } else if (n.messier != null) {
      problems.add('${n.id}: non-messier entry must not set messier number');
    }

    for (final ContentLang lang in ContentLang.values) {
      final TargetNoteCopy beg = n.beginner.of(lang);
      final TargetNoteCopy adv = n.advanced.of(lang);

      _validateCopy(
        problems,
        where: '${n.id}.beginner.${lang.code}',
        lang: lang,
        copy: beg,
      );
      _validateCopy(
        problems,
        where: '${n.id}.advanced.${lang.code}',
        lang: lang,
        copy: adv,
      );

      if (beg.summary == adv.summary) {
        problems.add(
          '${n.id}.${lang.code}: beginner and advanced summary must differ',
        );
      }
      if (beg.observing == adv.observing) {
        problems.add(
          '${n.id}.${lang.code}: beginner and advanced observing must differ',
        );
      }
    }
    final Map<ContentLang, String>? story = n.story;
    if (story != null) {
      for (final ContentLang lang in ContentLang.values) {
        _validateField(
          problems,
          where: '${n.id}.story.${lang.code}',
          lang: lang,
          text: story[lang]!,
        );
      }
    }
  }

  if (requireAllMessier) {
    for (int m = 1; m <= 110; m++) {
      if (!seenMessier.contains(m)) {
        problems.add('missing Messier entry M$m');
      }
    }
  }

  if (requiredIds != null) {
    for (final String req in requiredIds) {
      if (library.byId(req) == null) {
        problems.add('missing required entry $req');
      }
    }
  }

  return problems;
}

void _validateCopy(
  List<String> problems, {
  required String where,
  required ContentLang lang,
  required TargetNoteCopy copy,
}) {
  _validateField(
    problems,
    where: '$where.summary',
    lang: lang,
    text: copy.summary,
  );
  _validateField(
    problems,
    where: '$where.observing',
    lang: lang,
    text: copy.observing,
  );
}

void _validateField(
  List<String> problems, {
  required String where,
  required ContentLang lang,
  required String text,
}) {
  if (text.trim() != text || text.isEmpty) {
    problems.add('$where: must be non-empty without leading/trailing spaces');
    return;
  }
  final int minLen = lang == ContentLang.zhTW ? 10 : 25;
  if (text.length < minLen) {
    problems.add('$where: too short (${text.length} < $minLen chars)');
  }
  if (text.length > 420) {
    problems.add('$where: too long (${text.length} > 420 chars)');
  }
  if (text.contains('!') || text.contains('！')) {
    problems.add('$where: exclamation marks are not allowed (DESIGN.md)');
  }
  if (_emojiPattern.hasMatch(text)) {
    problems.add('$where: emoji are not allowed (DESIGN.md)');
  }
  if (_liveClockPattern.hasMatch(text)) {
    problems.add('$where: must not contain fabricated clock times');
  }
  if (lang == ContentLang.zhTW) {
    if (!_cjkPattern.hasMatch(text)) {
      problems.add('$where: zh_TW text must contain Chinese characters');
    }
    for (final String banned in _bannedZhPhrases) {
      if (text.contains(banned)) {
        problems.add('$where: disallowed phrase "$banned"');
      }
    }
  } else {
    if (_cjkPattern.hasMatch(text)) {
      problems.add('$where: en text must not contain Chinese characters');
    }
    final String lower = text.toLowerCase();
    for (final RegExp pattern in _bannedEnPatterns) {
      final RegExpMatch? match = pattern.firstMatch(lower);
      if (match != null) {
        problems.add('$where: disallowed phrase "${match[0]}"');
      }
    }
  }
}

final RegExp _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _cjkPattern = RegExp(r'[\u4E00-\u9FFF]');
final RegExp _emojiPattern = RegExp(
  r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]',
  unicode: true,
);
final RegExp _liveClockPattern = RegExp(r'\b\d{1,2}:\d{2}\b');

const List<String> _bannedZhPhrases = <String>[
  '今晚',
  '明天',
  '明晚',
  '春季',
  '夏季',
  '秋季',
  '冬季',
  '春天',
  '夏天',
  '秋天',
  '冬天',
  '春日',
  '夏日',
  '秋日',
  '冬日',
  '春夜',
  '夏夜',
  '秋夜',
  '冬夜',
  '必看',
  '絕對不能錯過',
  '驚豔',
  '令人驚嘆',
  '震撼人心',
  'AI 為你推薦',
  '完美',
];

final List<RegExp> _bannedEnPatterns = <RegExp>[
  RegExp(r'\btonight\b'),
  RegExp(r'\btomorrow\b'),
  RegExp(r'\b(spring|summer|autumn|winter)\b'),
  RegExp(r'\bmust-see\b'),
  RegExp(r'\bbreathtaking\b'),
  RegExp(r'\bstunning\b'),
  RegExp(r'\bawe-inspiring\b'),
  RegExp(r'\bjaw-dropping\b'),
  RegExp(r'\bamazing\b'),
];

TargetNote _parseNote(Object? raw, String where) {
  final Map<String, Object?> obj = _asObject(raw, where);
  _checkKeys(
    obj,
    const <String>{
      'id',
      'catalogId',
      'aliases',
      'kind',
      'messier',
      'beginner',
      'advanced',
      'story',
    },
    where,
    requiredKeys: const <String>{'id', 'kind', 'beginner', 'advanced'},
  );

  final String id = _asNonEmptyString(obj['id'], '$where.id');
  final String? catalogId = obj['catalogId'] == null
      ? null
      : _asNonEmptyString(obj['catalogId'], '$where.catalogId');
  final List<String> aliases = obj['aliases'] == null
      ? const <String>[]
      : _asStringList(obj['aliases'], '$where.aliases');

  final String kindRaw = _asNonEmptyString(obj['kind'], '$where.kind');
  final TargetNoteKind? kind = TargetNoteKind.fromKey(kindRaw);
  if (kind == null) {
    throw TargetNoteFormatException('$where.kind: unknown kind "$kindRaw"');
  }

  final int? messier = obj['messier'] == null
      ? null
      : _asInt(obj['messier'], '$where.messier');

  final LocalizedTargetNoteCopy beginner = _parseLocalizedCopy(
    obj['beginner'],
    '$where.beginner',
  );
  final LocalizedTargetNoteCopy advanced = _parseLocalizedCopy(
    obj['advanced'],
    '$where.advanced',
  );

  final Map<ContentLang, String>? story = obj['story'] == null
      ? null
      : _parseStory(obj['story'], '$where.story');

  return TargetNote(
    story: story,
    id: id,
    catalogId: catalogId,
    aliases: aliases,
    kind: kind,
    messier: messier,
    beginner: beginner,
    advanced: advanced,
  );
}

Map<ContentLang, String> _parseStory(Object? raw, String where) {
  final Map<String, Object?> obj = _asObject(raw, where);
  final Set<String> langKeys = <String>{
    for (final ContentLang lang in ContentLang.values) lang.code,
  };
  _checkKeys(obj, langKeys, where, requiredKeys: langKeys);
  return Map<ContentLang, String>.unmodifiable(<ContentLang, String>{
    for (final ContentLang lang in ContentLang.values)
      lang: _asNonEmptyString(obj[lang.code], '$where.${lang.code}'),
  });
}

LocalizedTargetNoteCopy _parseLocalizedCopy(Object? raw, String where) {
  final Map<String, Object?> obj = _asObject(raw, where);
  final Set<String> langKeys = <String>{
    for (final ContentLang lang in ContentLang.values) lang.code,
  };
  _checkKeys(obj, langKeys, where, requiredKeys: langKeys);
  return LocalizedTargetNoteCopy(
    Map<ContentLang, TargetNoteCopy>.unmodifiable(<ContentLang, TargetNoteCopy>{
      for (final ContentLang lang in ContentLang.values)
        lang: _parseCopy(obj[lang.code], '$where.${lang.code}'),
    }),
  );
}

TargetNoteCopy _parseCopy(Object? raw, String where) {
  final Map<String, Object?> obj = _asObject(raw, where);
  const Set<String> keys = <String>{'summary', 'observing'};
  _checkKeys(obj, keys, where, requiredKeys: keys);
  return TargetNoteCopy(
    summary: _asNonEmptyString(obj['summary'], '$where.summary'),
    observing: _asNonEmptyString(obj['observing'], '$where.observing'),
  );
}

Map<String, Object?> _asObject(Object? value, String where) {
  if (value is! Map<Object?, Object?>) {
    throw TargetNoteFormatException('$where: expected JSON object');
  }
  final Map<String, Object?> out = <String, Object?>{};
  for (final MapEntry<Object?, Object?> e in value.entries) {
    if (e.key is! String) {
      throw TargetNoteFormatException('$where: object key must be string');
    }
    out[e.key! as String] = e.value;
  }
  return out;
}

List<Object?> _asList(Object? value, String where) {
  if (value is! List<Object?>) {
    throw TargetNoteFormatException('$where: expected JSON array');
  }
  return value;
}

List<String> _asStringList(Object? value, String where) {
  final List<Object?> list = _asList(value, where);
  return List<String>.unmodifiable(<String>[
    for (int i = 0; i < list.length; i++)
      _asNonEmptyString(list[i], '$where[$i]'),
  ]);
}

String _asNonEmptyString(Object? value, String where) {
  if (value is! String || value.trim().isEmpty) {
    throw TargetNoteFormatException('$where: expected non-empty string');
  }
  return value;
}

int _asInt(Object? value, String where) {
  if (value is! int) {
    throw TargetNoteFormatException('$where: expected integer');
  }
  return value;
}

void _checkKeys(
  Map<String, Object?> obj,
  Set<String> allowedKeys,
  String where, {
  Set<String>? requiredKeys,
}) {
  final Set<String> required = requiredKeys ?? allowedKeys;
  for (final String key in required) {
    if (!obj.containsKey(key)) {
      throw TargetNoteFormatException('$where: missing required key "$key"');
    }
  }
  for (final String key in obj.keys) {
    if (!allowedKeys.contains(key)) {
      throw TargetNoteFormatException('$where: unknown key "$key"');
    }
  }
}
