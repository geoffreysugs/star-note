// SkySafari Observing List (`.skylist`) plain-text exporter.
//
// Reference: Simulation Curriculum SkySafari Observing List v3.0 format
// (`SkySafariObservingListVersion=3.0`, `SkyObject=BeginObject` /
// `EndObject=SkyObject`, `ObjectID=<type>,-1,-1` where type 1 = Solar System,
// 2 = Star, 4 = Deep Sky Object). There is no published specification; field
// use follows lists SkySafari itself wrote:
// - Bayer stars are spelled with a Greek-letter code (`$a Cyg`), next to
//   `HR 7924`:
//   https://github.com/bakerjd99/jackshacks/blob/main/testdata/Navigation_Stars.skylist
// - solar system names are `CommonName`; `CatalogNumber` only holds a number:
//   https://github.com/beschne/nachtlotse/blob/main/tests/fixtures/skysafari_reference.skylist

import 'dart:convert' show utf8;
import 'dart:typed_data';

import 'export_models.dart';

/// Exports an [ObservingSheetData] as a SkySafari `.skylist` file.
abstract final class SkySafariExporter {
  static final RegExp _compactCatalog = RegExp(r'^(M|NGC|IC|C)(\d+)$');
  static final RegExp _lineBreak = RegExp(r'[\r\n]+');
  static final RegExp _moonWord = RegExp(r'\bmoon\b');
  static final RegExp _bayer = RegExp(
    r'^([A-Za-z]{2,3})\.?(?:[- ]?(\d))? ([A-Z][A-Za-z]{2})$',
  );
  static final RegExp _numberedAsteroid = RegExp(r'^\((\d+)\)\s*(.+)$');

  /// SkySafari's letter codes for the Greek letters seen in its own lists.
  /// Other letters are left as they are rather than guessed.
  static const Map<String, String> _greekCodes = <String, String>{
    'alp': 'a',
    'alf': 'a',
    'bet': 'b',
    'gam': 'g',
    'eps': 'e',
    'eta': 'h',
    'the': 'q',
    'tet': 'q',
    'lam': 'l',
    'sig': 's',
  };
  static const Set<String> _solarSystemNames = <String>{
    'sun',
    'moon',
    'mercury',
    'venus',
    'mars',
    'jupiter',
    'saturn',
    'uranus',
    'neptune',
    'pluto',
    '太陽',
    '月球',
  };
  static const Map<String, String> _solarSymbolNames = <String, String>{
    '☿': 'Mercury',
    '♀': 'Venus',
    '♂': 'Mars',
    '♃': 'Jupiter',
    '♄': 'Saturn',
    '♅': 'Uranus',
    '♆': 'Neptune',
    '♇': 'Pluto',
    '☉': 'Sun',
    '☽': 'Moon',
  };

  /// Encodes [data] as UTF-8 bytes ready to write to a `.skylist` file.
  static Uint8List encodeBytes(ObservingSheetData data) =>
      Uint8List.fromList(utf8.encode(encodeString(data)));

  /// Encodes [data] as a SkySafari Observing List v3.0 string using LF line
  /// endings (`\n`).
  static String encodeString(ObservingSheetData data) {
    final StringBuffer buf = StringBuffer()
      ..writeln('SkySafariObservingListVersion=3.0')
      ..writeln('SortedBy=Default Order');

    for (int i = 0; i < data.rows.length; i++) {
      final ExportTargetRow row = data.rows[i];
      final String comment = _singleLine(row.note ?? '');
      final ({List<String> catalogNumbers, List<String> commonNames}) ids =
          _identifiers(row);

      buf
        ..writeln('SkyObject=BeginObject')
        ..writeln('  ObjectID=${objectTypeCode(row)},-1,-1');
      for (final String number in ids.catalogNumbers) {
        buf.writeln('  CatalogNumber=$number');
      }
      for (final String name in ids.commonNames) {
        buf.writeln('  CommonName=$name');
      }
      if (comment.isNotEmpty) {
        buf.writeln('  Comment=$comment');
      }
      buf
        ..writeln('  DefaultIndex=$i')
        ..writeln('EndObject=SkyObject');
    }

    return buf.toString();
  }

  static ({List<String> catalogNumbers, List<String> commonNames}) _identifiers(
    ExportTargetRow row,
  ) {
    final ExportObjectKind kind = inferKind(row);
    final List<String> numbers = <String>[];
    final List<String> names = <String>[];

    void add(List<String> list, String value) {
      final String upper = value.toUpperCase();
      if (value.isNotEmpty &&
          !numbers
              .followedBy(names)
              .any((String v) => v.toUpperCase() == upper)) {
        list.add(value);
      }
    }

    for (final String raw in <String>[
      row.designation,
      row.secondaryDesignation ?? '',
    ]) {
      final String id = normalizeCatalogName(_singleLine(raw));
      switch (kind) {
        case ExportObjectKind.solarSystem:
          final Match? asteroid = _numberedAsteroid.firstMatch(id);
          if (asteroid != null) {
            add(numbers, asteroid.group(1)!);
          }
          add(names, asteroid?.group(2) ?? id);
        case ExportObjectKind.star:
          add(numbers, bayerCatalogNumber(id) ?? id);
        case ExportObjectKind.deepSky:
          add(numbers, id);
      }
    }
    add(names, _singleLine(row.name));
    return (catalogNumbers: numbers, commonNames: names);
  }

  /// Spells a Bayer designation the way SkySafari does (`Alp Cyg` → `$a Cyg`,
  /// `Alp-2 Lib` → `$a2 Lib`), or returns `null` when it is not one, or its
  /// Greek letter has no known code.
  static String? bayerCatalogNumber(String designation) {
    final Match? m = _bayer.firstMatch(designation.trim());
    final String? code = _greekCodes[m?.group(1)!.toLowerCase()];
    if (m == null || code == null) {
      return null;
    }
    return '\$$code${m.group(2) ?? ''} ${m.group(3)}';
  }

  /// Returns SkySafari's coarse object type code for `ObjectID`:
  /// - `1` for solar system bodies (planets, moons, comets, asteroids)
  /// - `2` for stars / spectral stars
  /// - `4` for deep-sky objects
  ///
  /// Uses [ExportTargetRow.kind] when available so output is independent of UI
  /// locale; falls back to string inspection only when `kind` is `null`.
  static int objectTypeCode(ExportTargetRow row) => switch (inferKind(row)) {
    ExportObjectKind.solarSystem => 1,
    ExportObjectKind.star => 2,
    ExportObjectKind.deepSky => 4,
  };

  /// Resolves the language-independent [ExportObjectKind] for [row].
  ///
  /// When [ExportTargetRow.kind] is `null`, applies a coarse string-based
  /// fallback intended only for external callers that omit `kind`.
  static ExportObjectKind inferKind(ExportTargetRow row) {
    if (row.kind != null) {
      return row.kind!;
    }
    final String trimmedDesignation = row.designation.trim();
    final String lowerDesignation = trimmedDesignation.toLowerCase();
    final String lowerType = row.objectType.trim().toLowerCase();

    // Exclude planetary nebulae before matching "planet" / "行星".
    if (lowerType.contains('planetary') || lowerType.contains('行星狀')) {
      return ExportObjectKind.deepSky;
    }

    if (_solarSystemNames.contains(lowerDesignation) ||
        _solarSymbolNames.containsKey(trimmedDesignation) ||
        lowerType.contains('planet') ||
        lowerType.contains('行星') ||
        lowerType.contains('comet') ||
        lowerType.contains('彗星') ||
        lowerType.contains('asteroid') ||
        lowerType.contains('小行星') ||
        lowerType.contains('minor') ||
        _moonWord.hasMatch(lowerType)) {
      return ExportObjectKind.solarSystem;
    }

    if (lowerType.contains('star') ||
        lowerType.contains('亮星') ||
        lowerType.contains('恆星') ||
        lowerType.contains('雙星') ||
        lowerType.contains('變星')) {
      return ExportObjectKind.star;
    }

    return ExportObjectKind.deepSky;
  }

  /// Normalizes compact catalog identifiers (`M42` → `M 42`, `C20` → `C 20`)
  /// and planetary symbols (`♃` → `Jupiter`).
  static String normalizeCatalogName(String designation) {
    final String trimmed = designation.trim();
    final String? solarName = _solarSymbolNames[trimmed];
    if (solarName != null) {
      return solarName;
    }
    final Match? m = _compactCatalog.firstMatch(trimmed.toUpperCase());
    if (m != null) {
      return '${m.group(1)} ${m.group(2)}';
    }
    return trimmed;
  }

  static String _singleLine(String input) =>
      input.replaceAll(_lineBreak, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}
