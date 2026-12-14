// RFC 4180 CSV exporter with UTF-8 BOM so Microsoft Excel on Windows opens
// Traditional Chinese and astronomical symbols without mojibake.

import 'dart:convert' show utf8;
import 'dart:typed_data';

import 'export_models.dart';

/// Exports an [ObservingSheetData] to UTF-8 CSV (with BOM for Excel).
abstract final class ObservingCsvExporter {
  /// UTF-8 Byte Order Mark (`0xEF 0xBB 0xBF`).
  static const List<int> utf8Bom = <int>[0xEF, 0xBB, 0xBF];

  /// Encodes [data] as UTF-8 bytes prefixed with [utf8Bom] and CRLF line
  /// endings (`\r\n`), ready to write directly to a `.csv` file.
  static Uint8List encodeBytes(ObservingSheetData data) {
    final List<int> body = utf8.encode(encodeString(data));
    final Uint8List out = Uint8List(utf8Bom.length + body.length);
    out.setRange(0, utf8Bom.length, utf8Bom);
    out.setRange(utf8Bom.length, out.length, body);
    return out;
  }

  /// Encodes [data] as an RFC 4180 CSV string (without BOM) using CRLF line
  /// endings.
  ///
  /// Text cells pass through [neutralizeFormula] so spreadsheet applications
  /// (such as Excel) do not interpret strings starting with `+`, `-`, `=`, `@`,
  /// `\t`, or `\r` (for example `+22° 00′ 52″` declination) as formulas, while
  /// dedicated numeric columns (`RA (deg)`, `Dec (deg)`, `Magnitude`, etc.)
  /// stay plain numbers for sorting.
  static String encodeString(ObservingSheetData data) {
    final ExportLabels l = data.labels;
    final StringBuffer buf = StringBuffer();

    _writeRow(
      buf,
      <String>[
        l.colOrder,
        l.colDesignation,
        l.colSecondaryDesignation,
        l.colName,
        l.colType,
        l.colConstellation,
        l.colMagnitude,
        l.colSurfaceBrightness,
        l.colAngularSize,
        l.colRaJ2000,
        l.colDecJ2000,
        l.colRaDeg,
        l.colDecDeg,
        l.colScheduledWindow,
        l.colBestTime,
        l.colAltitudeDeg,
        l.colAzimuthDeg,
        l.colDirection,
        l.colPeakAltitudeDeg,
        l.colPeakTime,
        l.colAirmass,
        l.colScore,
        l.colVisibleWindows,
        l.colLimitingFactor,
        l.colNotes,
      ].map(neutralizeFormula).toList(growable: false),
    );

    for (final ExportTargetRow r in data.rows) {
      _writeRow(buf, <String>[
        r.scheduleOrder?.toString() ?? '',
        neutralizeFormula(r.designation),
        neutralizeFormula(r.secondaryDesignation ?? ''),
        neutralizeFormula(r.name),
        neutralizeFormula(r.objectType),
        neutralizeFormula(r.constellation ?? ''),
        _decimal(r.magnitude, 1),
        r.surfaceBrightness == null ? '' : _decimal(r.surfaceBrightness!, 1),
        neutralizeFormula(r.angularSize ?? ''),
        neutralizeFormula(r.raJ2000),
        neutralizeFormula(r.decJ2000),
        r.raDeg == null ? '' : _decimal(r.raDeg!, 4),
        r.decDeg == null ? '' : _decimal(r.decDeg!, 4),
        neutralizeFormula(r.scheduledWindow ?? ''),
        neutralizeFormula(r.bestTime),
        _decimal(r.altitudeDeg, 1),
        _decimal(r.azimuthDeg, 1),
        neutralizeFormula(r.compass),
        _decimal(r.peakAltitudeDeg, 1),
        neutralizeFormula(r.peakTime ?? ''),
        r.airmass == null ? '' : _decimal(r.airmass!, 2),
        r.score.toString(),
        neutralizeFormula(r.visibleWindows ?? ''),
        neutralizeFormula(r.limitingFactor ?? ''),
        neutralizeFormula(r.note ?? ''),
      ]);
    }

    return buf.toString();
  }

  /// Neutralizes leading characters (`=`, `+`, `-`, `@`, `\t`, `\r`) that
  /// spreadsheet applications treat as formula prefixes (OWASP CSV injection
  /// guidance).
  static String neutralizeFormula(String value) {
    if (value.isEmpty) {
      return value;
    }
    final int first = value.codeUnitAt(0);
    if (first == 0x3D /* = */ ||
        first == 0x2B /* + */ ||
        first == 0x2D /* - */ ||
        first == 0x40 /* @ */ ||
        first == 0x09 /* \t */ ||
        first == 0x0D /* \r */ ) {
      return "'$value";
    }
    return value;
  }

  /// Escapes a single cell according to RFC 4180.
  static String escapeField(String value) {
    final bool needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) {
      return value;
    }
    final String doubled = value.replaceAll('"', '""');
    return '"$doubled"';
  }

  static void _writeRow(StringBuffer buf, List<String> fields) {
    for (int i = 0; i < fields.length; i++) {
      if (i > 0) {
        buf.write(',');
      }
      buf.write(escapeField(fields[i]));
    }
    buf.write('\r\n');
  }

  static String _decimal(double value, int digits) {
    final String text = value.toStringAsFixed(digits);
    // Avoid "-0.0" for values that round to zero.
    if (text == '-0.${'0' * digits}') {
      return '0.${'0' * digits}';
    }
    return text;
  }
}
