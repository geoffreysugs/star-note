// N.I.N.A. (Nighttime Imaging 'N' Astronomy) Advanced Sequencer JSON exporter.
//
// Reference: N.I.N.A. 2.x/3.x Advanced Sequencer Newtonsoft.Json serialization
// (`PreserveReferencesHandling = All`, `TypeNameHandling = All`):
// - Root: `NINA.Sequencer.Container.SequentialContainer, NINA.Sequencer`
// - Target item: `NINA.Sequencer.Container.DeepSkyObjectContainer, NINA.Sequencer`
// - Strategy: `NINA.Sequencer.Container.ExecutionStrategy.SequentialStrategy, NINA.Sequencer`
// - Collections (`Items`, `Conditions`, `Triggers`): wrapped in
//   `System.Collections.ObjectModel.ObservableCollection`1[[...]], System.ObjectModel`
//   with `$values`
// - Target coordinates: `NINA.Astrometry.InputTarget, NINA.Astrometry` /
//   `NINA.Astrometry.InputCoordinates, NINA.Astrometry` with `NegativeDec`
//   serialized before signed `DecDegrees` (-90..+90; `-0°xx′` uses
//   `NegativeDec: true, DecDegrees: 0`), `DecMinutes`, `DecSeconds`.
//
// Legacy simple-sequencer XML export was intentionally omitted because N.I.N.A.
// 2.x/3.x standardizes on Advanced Sequencer JSON. Real-app import verification
// in N.I.N.A. is tracked in `docs/BLOCKERS.md` (B21).

import 'dart:convert' show JsonEncoder, utf8;
import 'dart:typed_data';

import 'export_models.dart';

/// Sexagesimal J2000 coordinates formatted for N.I.N.A.'s `InputCoordinates`.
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
  /// equal `60`. [decDegrees] is always unsigned (0..90); sign is carried by
  /// [negativeDec].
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

/// Exports an [ObservingSheetData] for N.I.N.A. in Advanced Sequencer JSON
/// format.
abstract final class NinaExporter {
  static const JsonEncoder _encoder = JsonEncoder.withIndent('  ');

  static const String _sequentialContainerType =
      'NINA.Sequencer.Container.SequentialContainer, NINA.Sequencer';
  static const String _dsoContainerType =
      'NINA.Sequencer.Container.DeepSkyObjectContainer, NINA.Sequencer';
  static const String _sequentialStrategyType =
      'NINA.Sequencer.Container.ExecutionStrategy.SequentialStrategy, NINA.Sequencer';
  static const String _conditionsCollectionType =
      r'System.Collections.ObjectModel.ObservableCollection`1[[NINA.Sequencer.Conditions.ISequenceCondition, NINA.Sequencer]], System.ObjectModel';
  static const String _itemsCollectionType =
      r'System.Collections.ObjectModel.ObservableCollection`1[[NINA.Sequencer.SequenceItem.ISequenceItem, NINA.Sequencer]], System.ObjectModel';
  static const String _triggersCollectionType =
      r'System.Collections.ObjectModel.ObservableCollection`1[[NINA.Sequencer.Trigger.ISequenceTrigger, NINA.Sequencer]], System.ObjectModel';
  static const String _inputTargetType =
      'NINA.Astrometry.InputTarget, NINA.Astrometry';
  static const String _inputCoordinatesType =
      'NINA.Astrometry.InputCoordinates, NINA.Astrometry';

  /// Encodes [data] as UTF-8 bytes of a N.I.N.A. Advanced Sequencer `.json`
  /// template.
  static Uint8List encodeSequenceJsonBytes(ObservingSheetData data) =>
      Uint8List.fromList(utf8.encode(encodeSequenceJson(data)));

  /// Encodes [data] as a N.I.N.A. Advanced Sequencer `SequentialContainer`
  /// JSON string with one `DeepSkyObjectContainer` per target.
  static String encodeSequenceJson(ObservingSheetData data) {
    final _IdAllocator ids = _IdAllocator();
    final String rootId = ids.next();

    final Map<String, Object?> root = <String, Object?>{
      r'$id': rootId,
      r'$type': _sequentialContainerType,
      'Strategy': <String, Object>{
        r'$id': ids.next(),
        r'$type': _sequentialStrategyType,
      },
      'Name': 'Star Note — ${data.plan.eveningDate.iso}',
      'Conditions': _observableCollection(
        ids: ids,
        type: _conditionsCollectionType,
        values: const <Object>[],
      ),
      'IsExpanded': true,
      'Items': _observableCollection(
        ids: ids,
        type: _itemsCollectionType,
        values: <Object>[
          for (final ExportTargetRow row in data.rows)
            _buildDsoContainer(row, ids: ids, parentId: rootId),
        ],
      ),
      'Triggers': _observableCollection(
        ids: ids,
        type: _triggersCollectionType,
        values: const <Object>[],
      ),
      'Parent': null,
      'ErrorBehavior': 0,
      'Attempts': 1,
    };

    return '${_encoder.convert(root)}\n';
  }

  static Map<String, Object> _observableCollection({
    required _IdAllocator ids,
    required String type,
    required List<Object> values,
  }) => <String, Object>{
    r'$id': ids.next(),
    r'$type': type,
    r'$values': values,
  };

  static Map<String, Object> _buildDsoContainer(
    ExportTargetRow row, {
    required _IdAllocator ids,
    required String parentId,
  }) {
    final NinaCoordinates coords = NinaCoordinates.fromRow(row);
    final String targetName = _targetDisplayName(row);
    final String containerId = ids.next();
    return <String, Object>{
      r'$id': containerId,
      r'$type': _dsoContainerType,
      'Target': <String, Object>{
        r'$id': ids.next(),
        r'$type': _inputTargetType,
        'Expanded': true,
        'TargetName': row.designation.trim(),
        'PositionAngle': 0.0,
        'InputCoordinates': <String, Object>{
          r'$id': ids.next(),
          r'$type': _inputCoordinatesType,
          'RAHours': coords.raHours,
          'RAMinutes': coords.raMinutes,
          'RASeconds': coords.raSeconds,
          // NegativeDec precedes signed DecDegrees so N.I.N.A.'s
          // InputCoordinates deserialization preserves sign for both <= -1°
          // (signed DecDegrees, e.g. -5) and -0°xx′ (NegativeDec: true,
          // DecDegrees: 0).
          'NegativeDec': coords.negativeDec,
          'DecDegrees': coords.negativeDec
              ? -coords.decDegrees
              : coords.decDegrees,
          'DecMinutes': coords.decMinutes,
          'DecSeconds': coords.decSeconds,
        },
      },
      'Strategy': <String, Object>{
        r'$id': ids.next(),
        r'$type': _sequentialStrategyType,
      },
      'Name': targetName,
      'Conditions': _observableCollection(
        ids: ids,
        type: _conditionsCollectionType,
        values: const <Object>[],
      ),
      'IsExpanded': true,
      'Items': _observableCollection(
        ids: ids,
        type: _itemsCollectionType,
        values: const <Object>[],
      ),
      'Triggers': _observableCollection(
        ids: ids,
        type: _triggersCollectionType,
        values: const <Object>[],
      ),
      'Parent': <String, Object>{r'$ref': parentId},
      'ErrorBehavior': 0,
      'Attempts': 1,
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
}

class _IdAllocator {
  int _next = 1;

  String next() => (_next++).toString();
}
