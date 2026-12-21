// N.I.N.A. (Nighttime Imaging 'N' Astronomy) target and sequence exporter.
//
// Supports both formats documented by N.I.N.A.:
// 1. Legacy target list XML (`ArrayOfCaptureSequenceViewModel` /
//    `CaptureSequenceViewModel`).
// 2. Advanced Sequencer JSON (`SequentialContainer` containing one
//    `DeepSkyObjectContainer` per target).

import 'dart:convert' show JsonEncoder, utf8;
import 'dart:typed_data';

import 'export_models.dart';

/// Sexagesimal J2000 coordinates formatted for N.I.N.A.'s coordinate models.
class NinaCoordinates {
  const NinaCoordinates({
    required this.raHours,
    required this.raMinutes,
    required this.raSeconds,
    required this.decDegrees,
    required this.decMinutes,
    required this.decSeconds,
    required this.negativeDec,
  });

  /// Converts decimal J2000 [raDeg] (0..360) and [decDeg] (-90..+90) into
  /// rounded sexagesimal components with carry-over so seconds/minutes never
  /// equal `60`.
  factory NinaCoordinates.fromDegrees({
    required double raDeg,
    required double decDeg,
  }) {
    double wrappedRaHours = (raDeg / 15.0) % 24.0;
    if (wrappedRaHours < 0) {
      wrappedRaHours += 24.0;
    }
    int raCentisec = (wrappedRaHours * 360000.0).round();
    raCentisec %= 24 * 360000;
    final int raHours = raCentisec ~/ 360000;
    final int raMinutes = (raCentisec % 360000) ~/ 6000;
    final double raSeconds = (raCentisec % 6000) / 100.0;

    final bool negativeDec = decDeg < 0;
    final double clampedAbsDec = decDeg.abs().clamp(0.0, 90.0);
    final int decTenths = (clampedAbsDec * 36000.0).round();
    final int decDegrees = decTenths ~/ 36000;
    final int decMinutes = (decTenths % 36000) ~/ 600;
    final double decSeconds = (decTenths % 600) / 10.0;

    return NinaCoordinates(
      raHours: raHours,
      raMinutes: raMinutes,
      raSeconds: raSeconds,
      decDegrees: decDegrees,
      decMinutes: decMinutes,
      decSeconds: decSeconds,
      negativeDec: negativeDec,
    );
  }

  /// Extracts coordinates from [row], preferring numeric `raDeg`/`decDeg` and
  /// falling back to parsing `raJ2000`/`decJ2000`.
  factory NinaCoordinates.fromRow(ExportTargetRow row) {
    if (row.raDeg != null && row.decDeg != null) {
      return NinaCoordinates.fromDegrees(
        raDeg: row.raDeg!,
        decDeg: row.decDeg!,
      );
    }
    double raHours = 0;
    final Match? raMatch = _raPattern.firstMatch(row.raJ2000);
    if (raMatch != null) {
      raHours =
          int.parse(raMatch.group(1)!) +
          int.parse(raMatch.group(2)!) / 60.0 +
          double.parse(raMatch.group(3)!) / 3600.0;
    }
    double decDeg = 0;
    final Match? decMatch = _decPattern.firstMatch(row.decJ2000);
    if (decMatch != null) {
      final String signStr = decMatch.group(1) ?? '';
      final bool isNeg = signStr == '-' || signStr == '−';
      final double mag =
          int.parse(decMatch.group(2)!) +
          int.parse(decMatch.group(3)!) / 60.0 +
          double.parse(decMatch.group(4)!) / 3600.0;
      decDeg = isNeg ? -mag : mag;
    }
    return NinaCoordinates.fromDegrees(raDeg: raHours * 15.0, decDeg: decDeg);
  }

  final int raHours;
  final int raMinutes;
  final double raSeconds;
  final int decDegrees;
  final int decMinutes;
  final double decSeconds;
  final bool negativeDec;

  static final RegExp _raPattern = RegExp(
    r'(\d+)\s*h\s*(\d+)\s*m\s*(\d+(?:\.\d+)?)\s*s',
    caseSensitive: false,
  );
  static final RegExp _decPattern = RegExp(
    r'([+-−]?)\s*(\d+)\s*[°d]\s*(\d+)\s*[′\x27m]\s*(\d+(?:\.\d+)?)\s*[″"s]?',
    caseSensitive: false,
  );
}

/// Exports an [ObservingSheetData] for N.I.N.A. in legacy XML or Advanced
/// Sequencer JSON format.
abstract final class NinaExporter {
  static const JsonEncoder _encoder = JsonEncoder.withIndent('  ');

  /// Encodes [data] as UTF-8 bytes of a N.I.N.A. target list `.xml` file.
  static Uint8List encodeTargetListXmlBytes(ObservingSheetData data) =>
      Uint8List.fromList(utf8.encode(encodeTargetListXml(data)));

  /// Encodes [data] as a N.I.N.A. legacy `ArrayOfCaptureSequenceViewModel`
  /// XML string.
  static String encodeTargetListXml(ObservingSheetData data) {
    final StringBuffer buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="utf-8"?>')
      ..writeln(
        '<ArrayOfCaptureSequenceViewModel '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xmlns:xsd="http://www.w3.org/2001/XMLSchema">',
      );

    for (final ExportTargetRow row in data.rows) {
      final NinaCoordinates coords = NinaCoordinates.fromRow(row);
      final String targetName = _targetDisplayName(row);
      buf
        ..writeln('  <CaptureSequenceViewModel>')
        ..writeln('    <Active>true</Active>')
        ..writeln('    <TargetName>${escapeXml(targetName)}</TargetName>')
        ..writeln('    <Coordinates>')
        ..writeln('      <RAHours>${coords.raHours}</RAHours>')
        ..writeln('      <RAMinutes>${coords.raMinutes}</RAMinutes>')
        ..writeln(
          '      <RASeconds>${_trimDecimal(coords.raSeconds)}</RASeconds>',
        )
        ..writeln('      <DecDegrees>${coords.decDegrees}</DecDegrees>')
        ..writeln('      <DecMinutes>${coords.decMinutes}</DecMinutes>')
        ..writeln(
          '      <DecSeconds>${_trimDecimal(coords.decSeconds)}</DecSeconds>',
        )
        ..writeln('      <NegativeDec>${coords.negativeDec}</NegativeDec>')
        ..writeln('    </Coordinates>')
        ..writeln('    <RotatorAngle>0</RotatorAngle>')
        ..writeln('    <UseRotator>false</UseRotator>')
        ..writeln('    <Exposures />')
        ..writeln('  </CaptureSequenceViewModel>');
    }

    buf.writeln('</ArrayOfCaptureSequenceViewModel>');
    return buf.toString();
  }

  /// Encodes [data] as UTF-8 bytes of a N.I.N.A. Advanced Sequencer `.json`
  /// template.
  static Uint8List encodeSequenceJsonBytes(ObservingSheetData data) =>
      Uint8List.fromList(utf8.encode(encodeSequenceJson(data)));

  /// Encodes [data] as a N.I.N.A. Advanced Sequencer `SequentialContainer`
  /// JSON string with one `DeepSkyObjectContainer` per target.
  static String encodeSequenceJson(ObservingSheetData data) {
    final List<Map<String, Object>> items = <Map<String, Object>>[
      for (final ExportTargetRow row in data.rows) _buildDsoContainer(row),
    ];

    final Map<String, Object> root = <String, Object>{
      r'$type': 'NINA.Sequencer.Container.SequentialContainer, NINA.Sequencer',
      'Name': 'Star Note — ${data.plan.eveningDate.iso}',
      'IsExpanded': true,
      'IsEnabled': true,
      'Conditions': <Object>[],
      'Triggers': <Object>[],
      'Items': items,
    };

    return '${_encoder.convert(root)}\n';
  }

  static Map<String, Object> _buildDsoContainer(ExportTargetRow row) {
    final NinaCoordinates coords = NinaCoordinates.fromRow(row);
    final String targetName = _targetDisplayName(row);
    return <String, Object>{
      r'$type':
          'NINA.Sequencer.Container.DeepSkyObjectContainer, NINA.Sequencer',
      'Name': targetName,
      'IsExpanded': true,
      'IsEnabled': true,
      'Conditions': <Object>[],
      'Triggers': <Object>[],
      'Items': <Object>[],
      'Target': <String, Object>{
        r'$type': 'NINA.Astrometry.InputTarget, NINA.Astrometry',
        'TargetName': row.designation.trim(),
        'PositionAngle': 0.0,
        'InputCoordinates': <String, Object>{
          r'$type': 'NINA.Astrometry.InputCoordinates, NINA.Astrometry',
          'RAHours': coords.raHours,
          'RAMinutes': coords.raMinutes,
          'RASeconds': coords.raSeconds,
          'DecDegrees': coords.negativeDec
              ? -coords.decDegrees
              : coords.decDegrees,
          'DecMinutes': coords.decMinutes,
          'DecSeconds': coords.decSeconds,
          'NegativeDec': coords.negativeDec,
          'Epoch': 'J2000',
        },
      },
    };
  }

  static String _targetDisplayName(ExportTargetRow row) {
    final String designation = row.designation.trim();
    final String name = row.name.trim();
    if (name.isEmpty || name.toUpperCase() == designation.toUpperCase()) {
      return designation;
    }
    return '$designation - $name';
  }

  /// Escapes XML special characters for safe element text output.
  static String escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _trimDecimal(double value) {
    final String fixed = value.toStringAsFixed(2);
    if (fixed.endsWith('.00')) {
      return fixed.substring(0, fixed.length - 3);
    }
    if (fixed.endsWith('0')) {
      return fixed.substring(0, fixed.length - 1);
    }
    return fixed;
  }
}
