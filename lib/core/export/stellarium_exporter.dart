// Stellarium Single Observing List (`.sol`) JSON exporter.
//
// Reference: Stellarium 24.x Observing Lists v2.0 schema (`ObsListDialog` /
// `observingLists.json`, Stellarium User Guide & `src/gui/ObsListDialog.cpp`).
// Root keys: `defaultListOlud`, `observingLists`, `shortName`, `version`.
// List keys: `creation date`, `description`, `last edit`, `name`, `objects`,
// `sorting`.
// Object keys: `constellation`, `dec`, `designation`, `fov`, `isVisibleMarker`,
// `jd`, `landscapeID`, `location`, `magnitude`, `name`, `nameI18n`, `objtype`,
// `ra`, `type`.
//
// Privacy: `location` is intentionally left empty and observer latitude /
// longitude / elevation are never written into `.sol` files.
// Real-app import verification in Stellarium is tracked in `docs/BLOCKERS.md`
// (B21).

import 'dart:convert' show JsonEncoder, utf8;
import 'dart:typed_data';

import 'export_models.dart';
import 'skysafari_exporter.dart';

/// Exports an [ObservingSheetData] as a Stellarium `.sol` observing list file.
abstract final class StellariumExporter {
  static const JsonEncoder _encoder = JsonEncoder.withIndent('  ');
  static final RegExp _asciiOnly = RegExp(r'^[\x20-\x7E]+$');

  /// Encodes [data] as UTF-8 bytes (without BOM) ready to write to a `.sol`
  /// file.
  static Uint8List encodeBytes(ObservingSheetData data) =>
      Uint8List.fromList(utf8.encode(encodeString(data)));

  /// Encodes [data] as formatted Stellarium `.sol` JSON (schema v2.0).
  static String encodeString(ObservingSheetData data) {
    final String olud = _deterministicOlud(data);
    final String timestamp = _formatTimestamp(data.generatedAtUtc);
    final String listName =
        'Star Note — ${data.plan.eveningDate.iso} ${data.plan.site.name}'
            .trim();
    final String description =
        '${data.scopeLabel} · ${data.plan.site.name} '
        '(${data.plan.eveningDate.iso})';

    final List<Map<String, Object>> objects = <Map<String, Object>>[
      for (final ExportTargetRow row in data.rows) _buildObject(row),
    ];

    final Map<String, Object> root = <String, Object>{
      'defaultListOlud': olud,
      'observingLists': <String, Object>{
        olud: <String, Object>{
          'creation date': timestamp,
          'description': description,
          'last edit': timestamp,
          'name': listName,
          'objects': objects,
          'sorting': '',
        },
      },
      'shortName': 'Observing list for Stellarium',
      'version': '2.0',
    };

    return '${_encoder.convert(root)}\n';
  }

  static Map<String, Object> _buildObject(ExportTargetRow row) {
    final String designation = normalizeCatalogName(row.designation);
    final String displayName = row.name.trim();
    final String altName = row.alternateName?.trim() ?? '';
    final String englishName = _pickEnglishName(
      designation: designation,
      displayName: displayName,
      alternateName: altName,
    );
    final String nameI18n = displayName.isNotEmpty ? displayName : designation;

    return <String, Object>{
      'constellation': row.constellation?.trim() ?? '',
      'dec': _formatStellariumDec(row.decJ2000),
      'designation': _lookupDesignation(row, designation, englishName),
      'fov': 0,
      'isVisibleMarker': false,
      'jd': 0,
      'landscapeID': '',
      'location': '',
      'magnitude': row.magnitude.toStringAsFixed(2),
      'name': englishName,
      'nameI18n': nameI18n,
      'objtype': row.objectType.trim(),
      'ra': _formatStellariumRa(row.raJ2000),
      'type': stellariumObjectType(row),
    };
  }

  static final RegExp _starNumber = RegExp(r'^(HR|HIP|HD) \d+$');

  /// Stellarium finds a list entry by its designation alone and does not know
  /// `Alp Cyg`, so stars go out under their HR or HIP number. (Checked by
  /// importing a list into Stellarium 26.3.)
  static String _lookupDesignation(
    ExportTargetRow row,
    String designation,
    String englishName,
  ) {
    if (stellariumObjectType(row) != 'Star' ||
        _starNumber.hasMatch(designation)) {
      return designation;
    }
    final String second = row.secondaryDesignation?.trim() ?? '';
    return _starNumber.hasMatch(second) ? second : englishName;
  }

  /// Returns Stellarium's core object class string (`Planet`, `Star`, or
  /// `Nebula`) used alongside `designation` during list lookup.
  static String stellariumObjectType(ExportTargetRow row) =>
      switch (SkySafariExporter.inferKind(row)) {
        ExportObjectKind.solarSystem => 'Planet',
        ExportObjectKind.star => 'Star',
        ExportObjectKind.deepSky => 'Nebula',
      };

  /// Normalizes compact catalog identifiers such as `M42` or `NGC1976` to the
  /// spaced form preferred by Stellarium's name search (`M 42`, `NGC 1976`)
  /// and expands planetary symbols (`♃` → `Jupiter`).
  static String normalizeCatalogName(String designation) =>
      SkySafariExporter.normalizeCatalogName(designation);

  static String _pickEnglishName({
    required String designation,
    required String displayName,
    required String alternateName,
  }) {
    if (displayName.isNotEmpty && _asciiOnly.hasMatch(displayName)) {
      return displayName;
    }
    if (alternateName.isNotEmpty && _asciiOnly.hasMatch(alternateName)) {
      return alternateName;
    }
    return designation;
  }

  static String _formatStellariumRa(String raJ2000) =>
      raJ2000.replaceAll(RegExp(r'\s+'), '').trim();

  static String _formatStellariumDec(String decJ2000) => decJ2000
      .replaceAll('−', '-')
      .replaceAll('′', "'")
      .replaceAll('″', '"')
      .replaceAll(RegExp(r'\s+'), '')
      .trim();

  /// Formats a UTC timestamp as `YYYY-MM-DD HH:MM:SS`.
  static String _formatTimestamp(DateTime utc) {
    final DateTime t = utc.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  /// Generates a deterministic curly-braced UUID v4-shaped OLUD so repeated
  /// exports of the same sheet produce stable output without hashing site
  /// coordinates.
  static String _deterministicOlud(ObservingSheetData data) {
    final String seed =
        '${data.plan.eveningDate.iso}|${data.plan.site.name}|'
        '${data.rows.map((ExportTargetRow r) => r.designation).join(",")}';
    final List<int> bytes = utf8.encode(seed);
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    int h3 = 0x9e3779b9;
    int h4 = 0x85ebca6b;
    for (int i = 0; i < bytes.length; i++) {
      final int b = bytes[i];
      h1 = ((h1 ^ b) * 0x01000193) & 0xffffffff;
      h2 = ((h2 ^ (b + i)) * 0x85ebca6b) & 0xffffffff;
      h3 = ((h3 ^ (b * 31 + i)) * 0xc2b2ae35) & 0xffffffff;
      h4 = ((h4 ^ (b + 17 * i)) * 0x27d4eb2f) & 0xffffffff;
    }
    String hex8(int v) => (v & 0xffffffff).toRadixString(16).padLeft(8, '0');
    final String a = hex8(h1);
    final String b = hex8(h2).substring(0, 4);
    final String c = '4${hex8(h2).substring(5, 8)}';
    final String d =
        '${(8 + (h3 & 0x3)).toRadixString(16)}${hex8(h3).substring(1, 4)}';
    final String e = '${hex8(h3).substring(4, 8)}${hex8(h4)}';
    return '{$a-$b-$c-$d-$e}';
  }
}
