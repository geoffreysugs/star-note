// SkySafari Observing List (`.skylist`) plain-text exporter.
//
// Format follows SkySafari's version 3.0 observing list specification:
// `SkySafariObservingListVersion=3.0` header followed by
// `SkyObject=BeginObject` / `EndObject=SkyObject` blocks.

import 'dart:convert' show utf8;
import 'dart:typed_data';

import 'export_models.dart';

/// Exports an [ObservingSheetData] as a SkySafari `.skylist` file.
abstract final class SkySafariExporter {
  static final RegExp _compactCatalog = RegExp(r'^(M|NGC|IC|C)(\d+)$');
  static final RegExp _lineBreak = RegExp(r'[\r\n]+');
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
  /// - `1` for solar system bodies
  /// - `2` for stars / spectral stars
  /// - `4` for deep-sky objects
  static int objectTypeCode(ExportTargetRow row) {
    final String lowerDesignation = row.designation.trim().toLowerCase();
    final String lowerType = row.objectType.trim().toLowerCase();
    if (_solarSystemNames.contains(lowerDesignation) ||
        lowerType.contains('planet') ||
        lowerType.contains('行星')) {
      return 1;
    }
    if (lowerType.contains('star') ||
        lowerType.contains('雙星') ||
        lowerType.contains('變星') ||
        lowerType.contains('恆星')) {
      return 2;
    }
    return 4;
  }

  /// Normalizes compact catalog identifiers (`M42` → `M 42`, `C20` → `C 20`).
  static String normalizeCatalogName(String designation) {
    final String trimmed = designation.trim();
    final Match? m = _compactCatalog.firstMatch(trimmed.toUpperCase());
    if (m != null) {
      return '${m.group(1)} ${m.group(2)}';
    }
    return trimmed;
  }

  static String _singleLine(String input) =>
      input.replaceAll(_lineBreak, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}
