// SkySafari Observing List (`.skylist`) plain-text exporter.
//
// Reference: Simulation Curriculum SkySafari Observing List v3.0 format
// (`SkySafariObservingListVersion=3.0`, `SkyObject=BeginObject` /
// `EndObject=SkyObject`, `ObjectID=<type>,-1,-1` where type 1 = Solar System,
// 2 = Star, 4 = Deep Sky Object).

import 'dart:convert' show utf8;
import 'dart:typed_data';

import 'export_models.dart';

/// Exports an [ObservingSheetData] as a SkySafari `.skylist` file.
abstract final class SkySafariExporter {
  static final RegExp _compactCatalog = RegExp(r'^(M|NGC|IC|C)(\d+)$');
  static final RegExp _lineBreak = RegExp(r'[\r\n]+');
  static final RegExp _moonWord = RegExp(r'\bmoon\b');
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
      final String primary = normalizeCatalogName(row.designation);
      final String? secondary = row.secondaryDesignation?.trim();
      final String normalizedSecondary = secondary == null || secondary.isEmpty
          ? ''
          : normalizeCatalogName(secondary);
      final String commonName = _singleLine(row.name);
      final String comment = _singleLine(row.note ?? '');

      buf
        ..writeln('SkyObject=BeginObject')
        ..writeln('  ObjectID=${objectTypeCode(row)},-1,-1')
        ..writeln('  CatalogNumber=$primary');
      if (normalizedSecondary.isNotEmpty &&
          normalizedSecondary.toUpperCase() != primary.toUpperCase()) {
        buf.writeln('  CatalogNumber=$normalizedSecondary');
      }
      if (commonName.isNotEmpty &&
          commonName.toUpperCase() != primary.toUpperCase()) {
        buf.writeln('  CommonName=$commonName');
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
