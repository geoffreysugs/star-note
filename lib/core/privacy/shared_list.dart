// Shareable observing list model, JSON + readable CSV codecs, file reader,
// and local store for imported shared lists.
//
// Pure Dart; zero Flutter dependencies.
// Privacy guarantee: observing sites are private by default. When
// [ShareLocationPrivacy.omit] is selected, no site name, coordinates,
// elevation, or time zone is written to either JSON or CSV.

import 'dart:convert' show JsonEncoder, jsonDecode, jsonEncode, utf8;
import 'dart:io';
import 'dart:typed_data';

import '../export/csv_exporter.dart';
import '../export/export_models.dart';
import '../geo/observing_site.dart';
import '../store/preference_store.dart';
import '../store/user_database.dart' show PreferenceKeys;
import 'coordinate_fuzz.dart';
import 'privacy_settings.dart';

/// Optional location metadata embedded in a [SharedObservingList].
///
/// Absent (`null`) when [SharedObservingList.locationPrivacy] is
/// [ShareLocationPrivacy.omit].
class SharedListSite {
  SharedListSite({
    required this.latitudeDeg,
    required this.longitudeDeg,
    required this.precision,
    this.label,
    this.elevationM,
    this.timeZoneId,
  }) {
    if (!latitudeDeg.isFinite || latitudeDeg.abs() > 90) {
      throw ArgumentError('invalid latitudeDeg: $latitudeDeg');
    }
    if (!longitudeDeg.isFinite || longitudeDeg.abs() > 180) {
      throw ArgumentError('invalid longitudeDeg: $longitudeDeg');
    }
    if (elevationM != null &&
        (!elevationM!.isFinite ||
            elevationM! < ObservingSite.minElevationM ||
            elevationM! > ObservingSite.maxElevationM)) {
      throw ArgumentError('invalid elevationM: $elevationM');
    }
  }

  factory SharedListSite.fromObservingSite(
    ObservingSite site,
    CoordinatePrecision precision, {
    bool includeLabel = false,
  }) {
    final FuzzedCoordinates fuzzed = CoordinateFuzzer.fuzz(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
      precision: precision,
    );
    return SharedListSite(
      label: includeLabel ? site.name : null,
      latitudeDeg: fuzzed.latitudeDeg,
      longitudeDeg: fuzzed.longitudeDeg,
      elevationM: fuzzed.elevationM,
      timeZoneId: site.timeZoneId,
      precision: precision,
    );
  }

  factory SharedListSite.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('shared list site is not an object');
    }
    final Object? rawLat = json['latitudeDeg'];
    final Object? rawLon = json['longitudeDeg'];
    if (rawLat is! num || rawLon is! num) {
      throw const FormatException('shared list site coordinates are invalid');
    }
    final double lat = rawLat.toDouble();
    final double lon = rawLon.toDouble();
    if (!lat.isFinite || lat.abs() > 90 || !lon.isFinite || lon.abs() > 180) {
      throw const FormatException('shared list site coordinates out of range');
    }
    final Object? rawElev = json['elevationM'];
    double? elevation;
    if (rawElev != null) {
      if (rawElev is! num ||
          !rawElev.toDouble().isFinite ||
          rawElev.toDouble() < ObservingSite.minElevationM ||
          rawElev.toDouble() > ObservingSite.maxElevationM) {
        throw const FormatException('shared list site elevation is invalid');
      }
      elevation = rawElev.toDouble();
    }
    final Object? rawLabel = json['label'];
    if (rawLabel != null && rawLabel is! String) {
      throw const FormatException('shared list site label is mistyped');
    }
    final Object? rawTz = json['timeZoneId'];
    if (rawTz != null && rawTz is! String) {
      throw const FormatException('shared list site timeZoneId is mistyped');
    }
    final CoordinatePrecision precision =
        CoordinatePrecision.tryParse(json['precision'] as String?) ??
        (json['isFuzzed'] == true
            ? CoordinatePrecision.approx10km
            : CoordinatePrecision.exact);
    final String? cleanLabel = (rawLabel as String?)?.trim();
    final String? cleanTz = (rawTz as String?)?.trim();
    return SharedListSite(
      label: (cleanLabel == null || cleanLabel.isEmpty) ? null : cleanLabel,
      latitudeDeg: lat,
      longitudeDeg: lon,
      elevationM: elevation,
      timeZoneId: (cleanTz == null || cleanTz.isEmpty) ? null : cleanTz,
      precision: precision,
    );
  }

  final String? label;
  final double latitudeDeg;
  final double longitudeDeg;
  final double? elevationM;
  final String? timeZoneId;
  final CoordinatePrecision precision;

  bool get isFuzzed => precision.isFuzzed;

  Map<String, Object?> toJson() => <String, Object?>{
    if (label != null && label!.isNotEmpty) 'label': label,
    'latitudeDeg': latitudeDeg,
    'longitudeDeg': longitudeDeg,
    if (elevationM != null) 'elevationM': elevationM,
    if (timeZoneId != null && timeZoneId!.isNotEmpty) 'timeZoneId': timeZoneId,
    'precision': precision.name,
    'isFuzzed': isFuzzed,
  };

  @override
  bool operator ==(Object other) =>
      other is SharedListSite &&
      other.label == label &&
      other.latitudeDeg == latitudeDeg &&
      other.longitudeDeg == longitudeDeg &&
      other.elevationM == elevationM &&
      other.timeZoneId == timeZoneId &&
      other.precision == precision;

  @override
  int get hashCode => Object.hash(
    label,
    latitudeDeg,
    longitudeDeg,
    elevationM,
    timeZoneId,
    precision,
  );
}

/// One target entry in a [SharedObservingList].
class SharedListItem {
  SharedListItem({
    required this.designation,
    required this.name,
    this.order,
    this.secondaryDesignation,
    this.objectType,
    this.constellation,
    this.magnitude,
    this.raDeg,
    this.decDeg,
    this.scheduledWindow,
    this.bestTime,
    this.score,
    this.note,
  }) {
    if (designation.trim().isEmpty) {
      throw ArgumentError('shared list item designation must not be empty');
    }
    if (raDeg != null && (!raDeg!.isFinite || raDeg! < 0 || raDeg! > 360)) {
      throw ArgumentError('invalid raDeg: $raDeg');
    }
    if (decDeg != null && (!decDeg!.isFinite || decDeg!.abs() > 90)) {
      throw ArgumentError('invalid decDeg: $decDeg');
    }
    if (magnitude != null && !magnitude!.isFinite) {
      throw ArgumentError('invalid magnitude: $magnitude');
    }
  }

  factory SharedListItem.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('shared list item is not an object');
    }
    final Object? rawDesig = json['designation'];
    if (rawDesig is! String || rawDesig.trim().isEmpty) {
      throw const FormatException('shared list item "designation" is invalid');
    }
    final String designation = rawDesig.trim();
    final Object? rawName = json['name'];
    final String name = (rawName is String && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : designation;

    int? optInt(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is int) {
        return v;
      }
      throw FormatException('shared list item "$key" is not an integer');
    }

    double? optDouble(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is num && v.toDouble().isFinite) {
        return v.toDouble();
      }
      throw FormatException('shared list item "$key" is not a number');
    }

    String? optString(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is! String) {
        throw FormatException('shared list item "$key" is not a string');
      }
      final String trimmed = v.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final double? ra = optDouble('raDeg');
    final double? dec = optDouble('decDeg');
    if (ra != null && (ra < 0 || ra > 360)) {
      throw const FormatException('shared list item "raDeg" out of range');
    }
    if (dec != null && dec.abs() > 90) {
      throw const FormatException('shared list item "decDeg" out of range');
    }

    return SharedListItem(
      order: optInt('order'),
      designation: designation,
      secondaryDesignation: optString('secondaryDesignation'),
      name: name,
      objectType: optString('objectType'),
      constellation: optString('constellation'),
      magnitude: optDouble('magnitude'),
      raDeg: ra,
      decDeg: dec,
      scheduledWindow: optString('scheduledWindow'),
      bestTime: optString('bestTime'),
      score: optInt('score'),
      note: optString('note'),
    );
  }

  final int? order;
  final String designation;
  final String? secondaryDesignation;
  final String name;
  final String? objectType;
  final String? constellation;
  final double? magnitude;
  final double? raDeg;
  final double? decDeg;
  final String? scheduledWindow;
  final String? bestTime;
  final int? score;
  final String? note;

  Map<String, Object?> toJson() => <String, Object?>{
    if (order != null) 'order': order,
    'designation': designation,
    if (secondaryDesignation != null)
      'secondaryDesignation': secondaryDesignation,
    'name': name,
    if (objectType != null) 'objectType': objectType,
    if (constellation != null) 'constellation': constellation,
    if (magnitude != null) 'magnitude': magnitude,
    if (raDeg != null) 'raDeg': raDeg,
    if (decDeg != null) 'decDeg': decDeg,
    if (scheduledWindow != null) 'scheduledWindow': scheduledWindow,
    if (bestTime != null) 'bestTime': bestTime,
    if (score != null) 'score': score,
    if (note != null) 'note': note,
  };

  @override
  bool operator ==(Object other) =>
      other is SharedListItem &&
      other.order == order &&
      other.designation == designation &&
      other.secondaryDesignation == secondaryDesignation &&
      other.name == name &&
      other.objectType == objectType &&
      other.constellation == constellation &&
      other.magnitude == magnitude &&
      other.raDeg == raDeg &&
      other.decDeg == decDeg &&
      other.scheduledWindow == scheduledWindow &&
      other.bestTime == bestTime &&
      other.score == score &&
      other.note == note;

  @override
  int get hashCode => Object.hash(
    order,
    designation,
    secondaryDesignation,
    name,
    objectType,
    constellation,
    magnitude,
    raDeg,
    decDeg,
    scheduledWindow,
    bestTime,
    score,
    note,
  );
}

/// A portable, privacy-aware observing list that can be exported as JSON
/// and/or readable CSV and re-imported by another Star Note user.
class SharedObservingList {
  SharedObservingList({
    required this.title,
    required DateTime createdAtUtc,
    required this.locationPrivacy,
    required List<SharedListItem> items,
    this.eveningDateIso,
    this.site,
    this.equipmentSummary,
    this.note,
  }) : createdAtUtc = createdAtUtc.toUtc(),
       items = List<SharedListItem>.unmodifiable(items) {
    if (title.trim().isEmpty) {
      throw ArgumentError('shared list title must not be empty');
    }
    if (locationPrivacy == ShareLocationPrivacy.omit && site != null) {
      throw ArgumentError('site must be null when locationPrivacy is omit');
    }
  }

  /// Builds a [SharedObservingList] from an [ObservingSheetData] snapshot,
  /// applying [locationPrivacy] to either omit or fuzz the site coordinates.
  factory SharedObservingList.fromSheetData(
    ObservingSheetData sheet, {
    required ShareLocationPrivacy locationPrivacy,
    String? title,
    String? note,
    bool includeSiteLabelWhenExact = true,
  }) {
    final CoordinatePrecision? precision = locationPrivacy.coordinatePrecision;
    final SharedListSite? sharedSite = precision == null
        ? null
        : SharedListSite.fromObservingSite(
            sheet.plan.site,
            precision,
            includeLabel:
                includeSiteLabelWhenExact &&
                locationPrivacy == ShareLocationPrivacy.exact,
          );
    final String resolvedTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : 'Star Note ${sheet.plan.eveningDate.iso}';
    final String? cleanNote = note?.trim();

    return SharedObservingList(
      title: resolvedTitle,
      eveningDateIso: sheet.plan.eveningDate.iso,
      createdAtUtc: sheet.generatedAtUtc,
      locationPrivacy: locationPrivacy,
      site: sharedSite,
      equipmentSummary: sheet.equipmentLabel,
      note: (cleanNote == null || cleanNote.isEmpty) ? null : cleanNote,
      items: <SharedListItem>[
        for (final ExportTargetRow r in sheet.rows)
          SharedListItem(
            order: r.scheduleOrder,
            designation: r.designation,
            secondaryDesignation: r.secondaryDesignation,
            name: r.name,
            objectType: r.objectType,
            constellation: r.constellation,
            magnitude: r.magnitude,
            raDeg: r.raDeg,
            decDeg: r.decDeg,
            scheduledWindow: r.scheduledWindow,
            bestTime: r.bestTime,
            score: r.score,
            note: r.note,
          ),
      ],
    );
  }

  static const String formatId = 'starnote.observing_list';
  static const int currentFormatVersion = 1;

  /// Hard upper bound for imported shared-list payloads (4 MiB).
  static const int maxImportBytes = 4 * 1024 * 1024;

  final String title;
  final String? eveningDateIso;
  final DateTime createdAtUtc;
  final ShareLocationPrivacy locationPrivacy;
  final SharedListSite? site;
  final String? equipmentSummary;
  final String? note;
  final List<SharedListItem> items;

  /// Suggests a privacy-safe base filename (without extension).
  ///
  /// When [locationPrivacy] is not [ShareLocationPrivacy.exact], the site name
  /// is intentionally excluded from the filename so private site names do not
  /// leak through the filename either.
  String suggestFileStem() {
    final String datePart =
        eveningDateIso ?? createdAtUtc.toIso8601String().substring(0, 10);
    if (locationPrivacy == ShareLocationPrivacy.exact &&
        site?.label != null &&
        site!.label!.isNotEmpty) {
      final String sitePart = ExportFileNamer.sanitizeSegment(site!.label!);
      if (sitePart.isNotEmpty) {
        return 'star-note_share_${datePart}_$sitePart';
      }
    }
    return 'star-note_share_$datePart';
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'format': formatId,
    'formatVersion': currentFormatVersion,
    'title': title,
    if (eveningDateIso != null) 'eveningDate': eveningDateIso,
    'createdAtUtc': createdAtUtc.toIso8601String(),
    'locationPrivacy': locationPrivacy.name,
    if (site != null) 'site': site!.toJson(),
    if (equipmentSummary != null && equipmentSummary!.isNotEmpty)
      'equipmentSummary': equipmentSummary,
    if (note != null && note!.isNotEmpty) 'note': note,
    'items': <Map<String, Object?>>[
      for (final SharedListItem item in items) item.toJson(),
    ],
  };

  @override
  bool operator ==(Object other) =>
      other is SharedObservingList &&
      other.title == title &&
      other.eveningDateIso == eveningDateIso &&
      other.createdAtUtc == createdAtUtc &&
      other.locationPrivacy == locationPrivacy &&
      other.site == site &&
      other.equipmentSummary == equipmentSummary &&
      other.note == note &&
      _listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(
    title,
    eveningDateIso,
    createdAtUtc,
    locationPrivacy,
    site,
    equipmentSummary,
    note,
    Object.hashAll(items),
  );
}

/// Strict JSON encoder/decoder for [SharedObservingList].
abstract final class SharedListJsonCodec {
  static String encodeString(SharedObservingList list) =>
      const JsonEncoder.withIndent('  ').convert(list.toJson());

  static Uint8List encodeBytes(SharedObservingList list) =>
      Uint8List.fromList(utf8.encode(encodeString(list)));

  static SharedObservingList decodeString(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      throw FormatException('invalid JSON: ${e.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('shared list JSON root is not an object');
    }
    final Object? format = decoded['format'];
    if (format != SharedObservingList.formatId) {
      throw FormatException('unsupported shared list format: $format');
    }
    final Object? version = decoded['formatVersion'];
    if (version is! int ||
        version < 1 ||
        version > SharedObservingList.currentFormatVersion) {
      throw FormatException('unsupported shared list version: $version');
    }
    final Object? rawTitle = decoded['title'];
    if (rawTitle is! String || rawTitle.trim().isEmpty) {
      throw const FormatException('shared list "title" is missing');
    }
    final Object? rawCreated = decoded['createdAtUtc'];
    final DateTime createdAtUtc = rawCreated is String
        ? (DateTime.tryParse(rawCreated)?.toUtc() ??
              (throw const FormatException('invalid "createdAtUtc"')))
        : (throw const FormatException('missing "createdAtUtc"'));

    final ShareLocationPrivacy privacy =
        ShareLocationPrivacy.tryParse(decoded['locationPrivacy'] as String?) ??
        (decoded['site'] == null
            ? ShareLocationPrivacy.omit
            : ShareLocationPrivacy.exact);

    final Object? rawSite = decoded['site'];
    SharedListSite? site;
    if (rawSite != null) {
      site = SharedListSite.fromJson(rawSite);
    }
    final ShareLocationPrivacy normalizedPrivacy = site == null
        ? ShareLocationPrivacy.omit
        : privacy;

    final Object? rawItems = decoded['items'];
    if (rawItems is! List<Object?>) {
      throw const FormatException('shared list "items" must be an array');
    }
    final List<SharedListItem> items = <SharedListItem>[
      for (final Object? raw in rawItems) SharedListItem.fromJson(raw),
    ];

    final Map<String, Object?> map = decoded;
    String? optStr(String key) {
      final Object? v = map[key];
      if (v == null) {
        return null;
      }
      if (v is! String) {
        throw FormatException('shared list "$key" is not a string');
      }
      final String trimmed = v.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    return SharedObservingList(
      title: rawTitle.trim(),
      eveningDateIso: optStr('eveningDate'),
      createdAtUtc: createdAtUtc,
      locationPrivacy: normalizedPrivacy,
      site: site,
      equipmentSummary: optStr('equipmentSummary'),
      note: optStr('note'),
      items: items,
    );
  }

  static SharedObservingList decodeBytes(Uint8List bytes) {
    if (bytes.length > SharedObservingList.maxImportBytes) {
      throw const SharedListTooLargeException();
    }
    String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException('shared list file is not valid UTF-8');
    }
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    return decodeString(text);
  }
}

/// Readable RFC 4180 CSV encoder/decoder (UTF-8 with BOM + CRLF) for
/// [SharedObservingList].
///
/// Uses [ObservingCsvExporter.neutralizeFormula] on text columns so Excel
/// never treats target names or notes as formulas, and strips that single
/// leading apostrophe back on import.
abstract final class SharedListCsvCodec {
  static const List<String> canonicalHeaders = <String>[
    'Order',
    'Designation',
    'Secondary',
    'Name',
    'Type',
    'Constellation',
    'Magnitude',
    'RA (deg)',
    'Dec (deg)',
    'Window',
    'Best time',
    'Score',
    'Note',
  ];

  static Uint8List encodeBytes(SharedObservingList list) {
    final List<int> body = utf8.encode(encodeString(list));
    final Uint8List out = Uint8List(
      ObservingCsvExporter.utf8Bom.length + body.length,
    );
    out.setRange(
      0,
      ObservingCsvExporter.utf8Bom.length,
      ObservingCsvExporter.utf8Bom,
    );
    out.setRange(ObservingCsvExporter.utf8Bom.length, out.length, body);
    return out;
  }

  static String encodeString(SharedObservingList list) {
    final StringBuffer buf = StringBuffer();
    _writeRow(buf, canonicalHeaders);
    for (final SharedListItem item in list.items) {
      _writeRow(buf, <String>[
        item.order?.toString() ?? '',
        ObservingCsvExporter.neutralizeFormula(item.designation),
        ObservingCsvExporter.neutralizeFormula(item.secondaryDesignation ?? ''),
        ObservingCsvExporter.neutralizeFormula(item.name),
        ObservingCsvExporter.neutralizeFormula(item.objectType ?? ''),
        ObservingCsvExporter.neutralizeFormula(item.constellation ?? ''),
        item.magnitude == null ? '' : _decimal(item.magnitude!, 1),
        item.raDeg == null ? '' : _decimal(item.raDeg!, 4),
        item.decDeg == null ? '' : _decimal(item.decDeg!, 4),
        ObservingCsvExporter.neutralizeFormula(item.scheduledWindow ?? ''),
        ObservingCsvExporter.neutralizeFormula(item.bestTime ?? ''),
        item.score?.toString() ?? '',
        ObservingCsvExporter.neutralizeFormula(item.note ?? ''),
      ]);
    }
    return buf.toString();
  }

  /// Parses a readable CSV observing list (either produced by
  /// [SharedListCsvCodec] or by [ObservingCsvExporter]) into a
  /// [SharedObservingList].
  static SharedObservingList decodeString(
    String source, {
    String fallbackTitle = 'Imported list',
    DateTime? nowUtc,
  }) {
    String text = source;
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    final List<List<String>> rows = _parseRfc4180(text);
    if (rows.isEmpty) {
      throw const FormatException('CSV is empty');
    }
    final List<String> headers = rows.first;
    final Map<_CsvColumn, int> colMap = _mapHeaders(headers);
    final int? desigIdx = colMap[_CsvColumn.designation];
    if (desigIdx == null) {
      throw const FormatException(
        'CSV header is missing required "Designation" column',
      );
    }

    final List<SharedListItem> items = <SharedListItem>[];
    for (int r = 1; r < rows.length; r++) {
      final List<String> row = rows[r];
      if (row.every((String cell) => cell.trim().isEmpty)) {
        continue;
      }
      String cell(_CsvColumn col) {
        final int? idx = colMap[col];
        if (idx == null || idx >= row.length) {
          return '';
        }
        return _unneutralize(row[idx].trim());
      }

      final String designation = cell(_CsvColumn.designation);
      if (designation.isEmpty) {
        continue;
      }
      final String rawName = cell(_CsvColumn.name);
      final String name = rawName.isEmpty ? designation : rawName;

      final int? order = int.tryParse(cell(_CsvColumn.order));
      final double? mag = _parseFiniteDouble(cell(_CsvColumn.magnitude));
      final double? ra = _parseRangeDouble(cell(_CsvColumn.raDeg), 0, 360);
      final double? dec = _parseRangeDouble(cell(_CsvColumn.decDeg), -90, 90);
      final int? score = int.tryParse(cell(_CsvColumn.score));

      String? opt(_CsvColumn col) {
        final String v = cell(col);
        return v.isEmpty ? null : v;
      }

      items.add(
        SharedListItem(
          order: order,
          designation: designation,
          secondaryDesignation: opt(_CsvColumn.secondary),
          name: name,
          objectType: opt(_CsvColumn.type),
          constellation: opt(_CsvColumn.constellation),
          magnitude: mag,
          raDeg: ra,
          decDeg: dec,
          scheduledWindow: opt(_CsvColumn.window),
          bestTime: opt(_CsvColumn.bestTime),
          score: score,
          note: opt(_CsvColumn.note),
        ),
      );
    }

    if (items.isEmpty) {
      throw const FormatException('CSV contains no target rows');
    }

    return SharedObservingList(
      title: fallbackTitle.trim().isEmpty
          ? 'Imported list'
          : fallbackTitle.trim(),
      createdAtUtc: (nowUtc ?? DateTime.now()).toUtc(),
      locationPrivacy: ShareLocationPrivacy.omit,
      items: items,
    );
  }

  static SharedObservingList decodeBytes(
    Uint8List bytes, {
    String fallbackTitle = 'Imported list',
    DateTime? nowUtc,
  }) {
    if (bytes.length > SharedObservingList.maxImportBytes) {
      throw const SharedListTooLargeException();
    }
    String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException('shared list file is not valid UTF-8');
    }
    return decodeString(text, fallbackTitle: fallbackTitle, nowUtc: nowUtc);
  }

  static void _writeRow(StringBuffer buf, List<String> fields) {
    for (int i = 0; i < fields.length; i++) {
      if (i > 0) {
        buf.write(',');
      }
      buf.write(ObservingCsvExporter.escapeField(fields[i]));
    }
    buf.write('\r\n');
  }

  static String _decimal(double value, int digits) {
    final String text = value.toStringAsFixed(digits);
    if (text == '-0.${'0' * digits}') {
      return '0.${'0' * digits}';
    }
    return text;
  }

  /// Reverses [ObservingCsvExporter.neutralizeFormula] when the cell starts
  /// with `'` followed by a formula-trigger character.
  static String _unneutralize(String value) {
    if (value.length >= 2 && value.codeUnitAt(0) == 0x27 /* ' */ ) {
      final int second = value.codeUnitAt(1);
      if (second == 0x3D ||
          second == 0x2B ||
          second == 0x2D ||
          second == 0x40 ||
          second == 0x09 ||
          second == 0x0D) {
        return value.substring(1);
      }
    }
    return value;
  }

  static double? _parseFiniteDouble(String raw) {
    if (raw.isEmpty) {
      return null;
    }
    final double? v = double.tryParse(raw);
    return (v != null && v.isFinite) ? v : null;
  }

  static double? _parseRangeDouble(String raw, double min, double max) {
    final double? v = _parseFiniteDouble(raw);
    if (v == null || v < min || v > max) {
      return null;
    }
    return v;
  }

  static List<List<String>> _parseRfc4180(String input) {
    final List<List<String>> rows = <List<String>>[];
    List<String> row = <String>[];
    final StringBuffer field = StringBuffer();
    bool inQuotes = false;
    int i = 0;
    final int len = input.length;

    while (i < len) {
      final int ch = input.codeUnitAt(i);
      if (inQuotes) {
        if (ch == 0x22 /* " */ ) {
          if (i + 1 < len && input.codeUnitAt(i + 1) == 0x22) {
            field.write('"');
            i += 2;
          } else {
            inQuotes = false;
            i++;
          }
        } else {
          field.writeCharCode(ch);
          i++;
        }
      } else {
        if (ch == 0x22 /* " */ && field.isEmpty) {
          inQuotes = true;
          i++;
        } else if (ch == 0x2C /* , */ ) {
          row.add(field.toString());
          field.clear();
          i++;
        } else if (ch == 0x0D /* \r */ ) {
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
          i++;
          if (i < len && input.codeUnitAt(i) == 0x0A /* \n */ ) {
            i++;
          }
        } else if (ch == 0x0A /* \n */ ) {
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
          i++;
        } else {
          field.writeCharCode(ch);
          i++;
        }
      }
    }
    if (inQuotes) {
      throw const FormatException('unterminated quoted CSV field');
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows;
  }

  static Map<_CsvColumn, int> _mapHeaders(List<String> headers) {
    final Map<_CsvColumn, int> map = <_CsvColumn, int>{};
    for (int i = 0; i < headers.length; i++) {
      final String key = _unneutralize(headers[i]).trim().toLowerCase();
      final _CsvColumn? col = _headerAliases[key];
      if (col != null && !map.containsKey(col)) {
        map[col] = i;
      }
    }
    return map;
  }

  static const Map<String, _CsvColumn> _headerAliases = <String, _CsvColumn>{
    'order': _CsvColumn.order,
    '順序': _CsvColumn.order,
    '排程順序': _CsvColumn.order,
    'designation': _CsvColumn.designation,
    '編號': _CsvColumn.designation,
    'secondary': _CsvColumn.secondary,
    'secondary designation': _CsvColumn.secondary,
    'secondarydesignation': _CsvColumn.secondary,
    '次要編號': _CsvColumn.secondary,
    '其他編號': _CsvColumn.secondary,
    'name': _CsvColumn.name,
    '名稱': _CsvColumn.name,
    'type': _CsvColumn.type,
    '類型': _CsvColumn.type,
    'constellation': _CsvColumn.constellation,
    '星座': _CsvColumn.constellation,
    'magnitude': _CsvColumn.magnitude,
    'mag': _CsvColumn.magnitude,
    '星等': _CsvColumn.magnitude,
    'ra (deg)': _CsvColumn.raDeg,
    'ra_deg': _CsvColumn.raDeg,
    '赤經（度）': _CsvColumn.raDeg,
    '赤經(度)': _CsvColumn.raDeg,
    'dec (deg)': _CsvColumn.decDeg,
    'dec_deg': _CsvColumn.decDeg,
    '赤緯（度）': _CsvColumn.decDeg,
    '赤緯(度)': _CsvColumn.decDeg,
    'window': _CsvColumn.window,
    'scheduled window': _CsvColumn.window,
    '排定時段': _CsvColumn.window,
    'best time': _CsvColumn.bestTime,
    '最佳時間': _CsvColumn.bestTime,
    'score': _CsvColumn.score,
    '評分': _CsvColumn.score,
    'note': _CsvColumn.note,
    'notes': _CsvColumn.note,
    '備註': _CsvColumn.note,
    '筆記': _CsvColumn.note,
  };
}

enum _CsvColumn {
  order,
  designation,
  secondary,
  name,
  type,
  constellation,
  magnitude,
  raDeg,
  decDeg,
  window,
  bestTime,
  score,
  note,
}

/// Thrown when a shared observing list file exceeds
/// [SharedObservingList.maxImportBytes].
class SharedListTooLargeException extends FormatException {
  const SharedListTooLargeException()
    : super('shared list file exceeds maximum size');
}

/// Auto-detecting codec that accepts either Star Note JSON or readable CSV.
abstract final class SharedListCodec {
  static SharedObservingList decodeAutoString(
    String source, {
    String fallbackTitle = 'Imported list',
    DateTime? nowUtc,
  }) {
    String text = source;
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    final String trimmed = text.trimLeft();
    if (trimmed.isEmpty) {
      throw const FormatException('shared list input is empty');
    }
    if (trimmed.startsWith('{')) {
      return SharedListJsonCodec.decodeString(trimmed);
    }
    return SharedListCsvCodec.decodeString(
      text,
      fallbackTitle: fallbackTitle,
      nowUtc: nowUtc,
    );
  }

  static SharedObservingList decodeAutoBytes(
    Uint8List bytes, {
    String fallbackTitle = 'Imported list',
    DateTime? nowUtc,
  }) {
    if (bytes.length > SharedObservingList.maxImportBytes) {
      throw const SharedListTooLargeException();
    }
    String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException('shared list file is not valid UTF-8');
    }
    return decodeAutoString(text, fallbackTitle: fallbackTitle, nowUtc: nowUtc);
  }
}

/// Abstraction for reading a shared list file from disk (injectable in tests).
abstract interface class SharedListFileReader {
  Future<Uint8List> readBytes(String path);
}

/// Default [SharedListFileReader] backed by `dart:io` [File] with size cap.
class LocalSharedListFileReader implements SharedListFileReader {
  const LocalSharedListFileReader();

  @override
  Future<Uint8List> readBytes(String path) async {
    final File file = File(path.trim());
    if (!file.existsSync()) {
      throw FileSystemException('File not found', path);
    }
    final int length = file.lengthSync();
    if (length > SharedObservingList.maxImportBytes) {
      throw const SharedListTooLargeException();
    }
    return file.readAsBytes();
  }
}

/// In-memory [SharedListFileReader] for unit and widget tests.
class MemorySharedListFileReader implements SharedListFileReader {
  MemorySharedListFileReader([Map<String, Uint8List>? initial])
    : files = initial == null
          ? <String, Uint8List>{}
          : Map<String, Uint8List>.of(initial);

  final Map<String, Uint8List> files;

  @override
  Future<Uint8List> readBytes(String path) async {
    final Uint8List? bytes = files[path.trim()];
    if (bytes == null) {
      throw FileSystemException('File not found', path);
    }
    return Uint8List.fromList(bytes);
  }
}

/// A shared observing list saved locally after import.
class ImportedSharedList {
  ImportedSharedList({
    required this.id,
    required DateTime importedAtUtc,
    required this.list,
    this.sourceName,
  }) : importedAtUtc = importedAtUtc.toUtc() {
    if (id.trim().isEmpty) {
      throw ArgumentError('imported shared list id must not be empty');
    }
  }

  factory ImportedSharedList.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('imported shared list is not an object');
    }
    final Object? rawId = json['id'];
    final Object? rawImported = json['importedAtUtc'];
    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException('imported shared list "id" is invalid');
    }
    final DateTime importedAtUtc = rawImported is String
        ? (DateTime.tryParse(rawImported)?.toUtc() ??
              (throw const FormatException('invalid "importedAtUtc"')))
        : (throw const FormatException('missing "importedAtUtc"'));
    final Object? rawSource = json['sourceName'];
    if (rawSource != null && rawSource is! String) {
      throw const FormatException('imported shared list "sourceName" mistyped');
    }
    final SharedObservingList list = SharedListJsonCodec.decodeString(
      jsonEncode(json['list']),
    );
    return ImportedSharedList(
      id: rawId.trim(),
      importedAtUtc: importedAtUtc,
      sourceName: (rawSource as String?)?.trim(),
      list: list,
    );
  }

  final String id;
  final DateTime importedAtUtc;
  final String? sourceName;
  final SharedObservingList list;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'importedAtUtc': importedAtUtc.toIso8601String(),
    if (sourceName != null && sourceName!.isNotEmpty) 'sourceName': sourceName,
    'list': list.toJson(),
  };
}

/// Persists imported [SharedObservingList]s under a local-only preference key.
class SharedListStore {
  SharedListStore(this.preferences);

  static const String storageKey =
      '${PreferenceKeys.localPrefix}privacy.shared_lists_v1';

  final PreferenceStore preferences;

  Future<List<ImportedSharedList>> loadAll() async {
    final String? raw = await preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return const <ImportedSharedList>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return const <ImportedSharedList>[];
      }
      final List<ImportedSharedList> out = <ImportedSharedList>[];
      for (final Object? item in decoded) {
        try {
          out.add(ImportedSharedList.fromJson(item));
        } on FormatException {
          // Skip corrupted entries without losing remaining lists.
        }
      }
      return out;
    } on FormatException {
      return const <ImportedSharedList>[];
    }
  }

  Future<void> saveAll(List<ImportedSharedList> lists) => preferences.setString(
    storageKey,
    jsonEncode(<Map<String, Object?>>[
      for (final ImportedSharedList entry in lists) entry.toJson(),
    ]),
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
