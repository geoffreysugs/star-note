import 'dart:math' as math;

/// Kind of solar-system minor body tracked from MPC orbital elements.
enum MinorBodyKind { comet, asteroid }

/// Osculating orbital elements for a comet in MPC `Soft00Cmt.txt` /
/// `CometEls.txt` format (J2000 ecliptic, heliocentric).
final class CometElements {
  const CometElements({
    required this.id,
    required this.designation,
    required this.name,
    required this.perihelionJdTt,
    required this.perihelionDistanceAu,
    required this.eccentricity,
    required this.argOfPerihelionDeg,
    required this.ascendingNodeDeg,
    required this.inclinationDeg,
    required this.absMagnitude,
    required this.slopeParameter,
    this.epochJdTt,
  });

  factory CometElements.fromJson(Map<String, Object?> json) {
    final String id = _requireString(json, 'id');
    final String designation = _requireString(json, 'designation');
    final String name = _requireString(json, 'name');
    final double perihelionJdTt = _requireDouble(json, 'perihelionJdTt');
    final double q = _requireDouble(json, 'perihelionDistanceAu');
    final double e = _requireDouble(json, 'eccentricity');
    if (q <= 0 || e < 0) {
      throw const FormatException('Comet elements have invalid q or e');
    }
    return CometElements(
      id: id,
      designation: designation,
      name: name,
      perihelionJdTt: perihelionJdTt,
      perihelionDistanceAu: q,
      eccentricity: e,
      argOfPerihelionDeg: _requireDouble(json, 'argOfPerihelionDeg'),
      ascendingNodeDeg: _requireDouble(json, 'ascendingNodeDeg'),
      inclinationDeg: _requireDouble(json, 'inclinationDeg'),
      absMagnitude: _requireDouble(json, 'absMagnitude'),
      slopeParameter: _requireDouble(json, 'slopeParameter'),
      epochJdTt: _optionalDouble(json, 'epochJdTt'),
    );
  }

  /// Stable identifier, e.g. `comet:12P` or `comet:C/2023 A3`.
  final String id;

  /// Short MPC designation, e.g. `12P`, `C/2023 A3`.
  final String designation;

  /// Full display name, e.g. `12P/Pons-Brooks`, `C/2023 A3 (Tsuchinshan-ATLAS)`.
  final String name;

  /// Time of perihelion passage T (Julian Date, Terrestrial Time).
  final double perihelionJdTt;

  /// Perihelion distance q in AU (> 0).
  final double perihelionDistanceAu;

  /// Orbital eccentricity e (>= 0; <1 elliptical, ==1 parabolic, >1 hyperbolic).
  final double eccentricity;

  /// Argument of perihelion ω (degrees, J2000 ecliptic).
  final double argOfPerihelionDeg;

  /// Longitude of the ascending node Ω (degrees, J2000 ecliptic).
  final double ascendingNodeDeg;

  /// Orbital inclination i (degrees, J2000 ecliptic).
  final double inclinationDeg;

  /// Absolute total magnitude H (m0) in the MPC formula
  /// `m = H + 5*log10(Delta) + 2.5*K*log10(r)`.
  final double absMagnitude;

  /// Activity slope parameter K (typically 4.0 for standard comets).
  final double slopeParameter;

  /// Optional epoch of the osculating elements (JD TT).
  final double? epochJdTt;

  /// Orbital period in years for elliptical orbits, or `null` for
  /// parabolic/hyperbolic orbits.
  double? get periodYears {
    if (eccentricity >= 1.0) {
      return null;
    }
    final double a = perihelionDistanceAu / (1.0 - eccentricity);
    return math.pow(a, 1.5).toDouble();
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'comet',
    'id': id,
    'designation': designation,
    'name': name,
    'perihelionJdTt': perihelionJdTt,
    'perihelionDistanceAu': perihelionDistanceAu,
    'eccentricity': eccentricity,
    'argOfPerihelionDeg': argOfPerihelionDeg,
    'ascendingNodeDeg': ascendingNodeDeg,
    'inclinationDeg': inclinationDeg,
    'absMagnitude': absMagnitude,
    'slopeParameter': slopeParameter,
    if (epochJdTt != null) 'epochJdTt': epochJdTt,
  };

  @override
  bool operator ==(Object other) =>
      other is CometElements &&
      other.id == id &&
      other.designation == designation &&
      other.name == name &&
      other.perihelionJdTt == perihelionJdTt &&
      other.perihelionDistanceAu == perihelionDistanceAu &&
      other.eccentricity == eccentricity &&
      other.argOfPerihelionDeg == argOfPerihelionDeg &&
      other.ascendingNodeDeg == ascendingNodeDeg &&
      other.inclinationDeg == inclinationDeg &&
      other.absMagnitude == absMagnitude &&
      other.slopeParameter == slopeParameter &&
      other.epochJdTt == epochJdTt;

  @override
  int get hashCode => Object.hash(
    id,
    designation,
    name,
    perihelionJdTt,
    perihelionDistanceAu,
    eccentricity,
    argOfPerihelionDeg,
    ascendingNodeDeg,
    inclinationDeg,
    absMagnitude,
    slopeParameter,
    epochJdTt,
  );
}

/// Osculating orbital elements for a minor planet / asteroid in MPC
/// `MPCORB.DAT` / `Soft00Bright.txt` format (J2000 ecliptic, heliocentric).
final class AsteroidElements {
  const AsteroidElements({
    required this.id,
    required this.designation,
    required this.name,
    required this.epochJdTt,
    required this.meanAnomalyDeg,
    required this.argOfPerihelionDeg,
    required this.ascendingNodeDeg,
    required this.inclinationDeg,
    required this.eccentricity,
    required this.semiMajorAxisAu,
    required this.absMagnitudeH,
    this.slopeG = 0.15,
  });

  factory AsteroidElements.fromJson(Map<String, Object?> json) {
    final String id = _requireString(json, 'id');
    final String designation = _requireString(json, 'designation');
    final String name = _requireString(json, 'name');
    final double a = _requireDouble(json, 'semiMajorAxisAu');
    final double e = _requireDouble(json, 'eccentricity');
    if (a <= 0 || e < 0 || e >= 1.0) {
      throw const FormatException('Asteroid elements have invalid a or e');
    }
    return AsteroidElements(
      id: id,
      designation: designation,
      name: name,
      epochJdTt: _requireDouble(json, 'epochJdTt'),
      meanAnomalyDeg: _requireDouble(json, 'meanAnomalyDeg'),
      argOfPerihelionDeg: _requireDouble(json, 'argOfPerihelionDeg'),
      ascendingNodeDeg: _requireDouble(json, 'ascendingNodeDeg'),
      inclinationDeg: _requireDouble(json, 'inclinationDeg'),
      eccentricity: e,
      semiMajorAxisAu: a,
      absMagnitudeH: _requireDouble(json, 'absMagnitudeH'),
      slopeG: _optionalDouble(json, 'slopeG') ?? 0.15,
    );
  }

  /// Stable identifier, e.g. `asteroid:1` or `asteroid:2024 YR4`.
  final String id;

  /// Readable designation, e.g. `(1) Ceres` or `2024 YR4`.
  final String designation;

  /// Display name, e.g. `Ceres`, `Vesta`, or provisional designation.
  final String name;

  /// Epoch of osculating elements (Julian Date, Terrestrial Time).
  final double epochJdTt;

  /// Mean anomaly M at [epochJdTt] (degrees).
  final double meanAnomalyDeg;

  /// Argument of perihelion ω (degrees, J2000 ecliptic).
  final double argOfPerihelionDeg;

  /// Longitude of the ascending node Ω (degrees, J2000 ecliptic).
  final double ascendingNodeDeg;

  /// Orbital inclination i (degrees, J2000 ecliptic).
  final double inclinationDeg;

  /// Orbital eccentricity e (0 <= e < 1).
  final double eccentricity;

  /// Semi-major axis a in AU (> 0).
  final double semiMajorAxisAu;

  /// Absolute magnitude H (IAU H-G magnitude system).
  final double absMagnitudeH;

  /// Slope parameter G (IAU H-G system, default 0.15).
  final double slopeG;

  /// Orbital period in years.
  double get periodYears => math.pow(semiMajorAxisAu, 1.5).toDouble();

  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'asteroid',
    'id': id,
    'designation': designation,
    'name': name,
    'epochJdTt': epochJdTt,
    'meanAnomalyDeg': meanAnomalyDeg,
    'argOfPerihelionDeg': argOfPerihelionDeg,
    'ascendingNodeDeg': ascendingNodeDeg,
    'inclinationDeg': inclinationDeg,
    'eccentricity': eccentricity,
    'semiMajorAxisAu': semiMajorAxisAu,
    'absMagnitudeH': absMagnitudeH,
    'slopeG': slopeG,
  };

  @override
  bool operator ==(Object other) =>
      other is AsteroidElements &&
      other.id == id &&
      other.designation == designation &&
      other.name == name &&
      other.epochJdTt == epochJdTt &&
      other.meanAnomalyDeg == meanAnomalyDeg &&
      other.argOfPerihelionDeg == argOfPerihelionDeg &&
      other.ascendingNodeDeg == ascendingNodeDeg &&
      other.inclinationDeg == inclinationDeg &&
      other.eccentricity == eccentricity &&
      other.semiMajorAxisAu == semiMajorAxisAu &&
      other.absMagnitudeH == absMagnitudeH &&
      other.slopeG == slopeG;

  @override
  int get hashCode => Object.hash(
    id,
    designation,
    name,
    epochJdTt,
    meanAnomalyDeg,
    argOfPerihelionDeg,
    ascendingNodeDeg,
    inclinationDeg,
    eccentricity,
    semiMajorAxisAu,
    absMagnitudeH,
    slopeG,
  );
}

/// Unified wrapper for either a comet or an asteroid so lists, pinning, and
/// Tonight plan integration can treat minor bodies uniformly.
final class MinorBodyEntry {
  const MinorBodyEntry.comet(CometElements this.comet)
    : asteroid = null,
      kind = MinorBodyKind.comet;

  const MinorBodyEntry.asteroid(AsteroidElements this.asteroid)
    : comet = null,
      kind = MinorBodyKind.asteroid;

  factory MinorBodyEntry.fromJson(Map<String, Object?> json) {
    final Object? rawKind = json['kind'];
    if (rawKind == 'comet') {
      return MinorBodyEntry.comet(CometElements.fromJson(json));
    }
    if (rawKind == 'asteroid') {
      return MinorBodyEntry.asteroid(AsteroidElements.fromJson(json));
    }
    throw FormatException('Unknown minor body kind: $rawKind');
  }

  final MinorBodyKind kind;
  final CometElements? comet;
  final AsteroidElements? asteroid;

  String get id => comet?.id ?? asteroid!.id;
  String get designation => comet?.designation ?? asteroid!.designation;
  String get name => comet?.name ?? asteroid!.name;

  Map<String, Object?> toJson() =>
      comet != null ? comet!.toJson() : asteroid!.toJson();

  @override
  bool operator ==(Object other) =>
      other is MinorBodyEntry &&
      other.kind == kind &&
      other.comet == comet &&
      other.asteroid == asteroid;

  @override
  int get hashCode => Object.hash(kind, comet, asteroid);
}

/// Parsers for Minor Planet Center (MPC) orbital-element text files.
abstract final class MpcParser {
  /// Parses MPC `Soft00Cmt.txt` / `CometEls.txt` comet orbital elements.
  ///
  /// Malformed or blank lines are skipped so a single unusual entry never
  /// invalidates the rest of the feed.
  static List<CometElements> parseComets(String text) {
    final List<CometElements> out = <CometElements>[];
    final Set<String> seenIds = <String>{};
    for (final String rawLine in text.split('\n')) {
      final String line = rawLine.endsWith('\r')
          ? rawLine.substring(0, rawLine.length - 1)
          : rawLine;
      if (line.trim().isEmpty || line.length < 102) {
        continue;
      }
      final CometElements? parsed = _parseCometLine(line);
      if (parsed != null && seenIds.add(parsed.id)) {
        out.add(parsed);
      }
    }
    return out;
  }

  static CometElements? _parseCometLine(String line) {
    final int? year = int.tryParse(_slice(line, 14, 18).trim());
    final int? month = int.tryParse(_slice(line, 19, 21).trim());
    final double? day = double.tryParse(_slice(line, 22, 29).trim());
    final double? q = double.tryParse(_slice(line, 30, 39).trim());
    final double? e = double.tryParse(_slice(line, 41, 49).trim());
    final double? argPeri = double.tryParse(_slice(line, 51, 59).trim());
    final double? node = double.tryParse(_slice(line, 61, 69).trim());
    final double? inc = double.tryParse(_slice(line, 71, 79).trim());
    final double? absMag = double.tryParse(_slice(line, 91, 95).trim());
    final double? slope = double.tryParse(_slice(line, 96, 100).trim());

    if (year == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        day == null ||
        day < 1 ||
        day >= 33 ||
        q == null ||
        q <= 0 ||
        e == null ||
        e < 0 ||
        argPeri == null ||
        node == null ||
        inc == null ||
        absMag == null ||
        slope == null) {
      return null;
    }

    final double perihelionJd = calendarToJd(year, month, day);
    double? epochJd;
    final String epochRaw = _slice(line, 81, 89).trim();
    if (epochRaw.length == 8) {
      final int? ey = int.tryParse(epochRaw.substring(0, 4));
      final int? em = int.tryParse(epochRaw.substring(4, 6));
      final int? ed = int.tryParse(epochRaw.substring(6, 8));
      if (ey != null && em != null && ed != null) {
        epochJd = calendarToJd(ey, em, ed.toDouble());
      }
    }

    final String fullName = _slice(
      line,
      102,
      math.min(line.length, 158),
    ).trim();
    final String packedDes = _slice(line, 0, 12).trim();
    final String designation = _extractCometDesignation(fullName, packedDes);
    if (designation.isEmpty) {
      return null;
    }
    final String displayName = fullName.isNotEmpty ? fullName : designation;
    return CometElements(
      id: 'comet:$designation',
      designation: designation,
      name: displayName,
      perihelionJdTt: perihelionJd,
      perihelionDistanceAu: q,
      eccentricity: e,
      argOfPerihelionDeg: argPeri,
      ascendingNodeDeg: node,
      inclinationDeg: inc,
      absMagnitude: absMag,
      slopeParameter: slope,
      epochJdTt: epochJd,
    );
  }

  static String _extractCometDesignation(String fullName, String packedDes) {
    if (fullName.isNotEmpty) {
      // Examples:
      //   "12P/Pons-Brooks" -> "12P"
      //   "C/2023 A3 (Tsuchinshan-ATLAS)" -> "C/2023 A3"
      //   "P/2010 H2 (Vales)" -> "P/2010 H2"
      final int paren = fullName.indexOf('(');
      if (paren > 0) {
        final String before = fullName.substring(0, paren).trim();
        if (before.isNotEmpty) {
          return before;
        }
      }
      final RegExpMatch? numbered = RegExp(r'^(\d+[PD])/').firstMatch(fullName);
      if (numbered != null) {
        return numbered.group(1)!;
      }
      return fullName;
    }
    return packedDes;
  }

  /// Parses MPC `MPCORB.DAT` / `Soft00Bright.txt` minor-planet elements.
  static List<AsteroidElements> parseAsteroids(String text) {
    final List<AsteroidElements> out = <AsteroidElements>[];
    final Set<String> seenIds = <String>{};
    for (final String rawLine in text.split('\n')) {
      final String line = rawLine.endsWith('\r')
          ? rawLine.substring(0, rawLine.length - 1)
          : rawLine;
      if (line.trim().isEmpty || line.length < 103) {
        continue;
      }
      final AsteroidElements? parsed = _parseAsteroidLine(line);
      if (parsed != null && seenIds.add(parsed.id)) {
        out.add(parsed);
      }
    }
    return out;
  }

  static AsteroidElements? _parseAsteroidLine(String line) {
    final String packedId = _slice(line, 0, 7).trim();
    if (packedId.isEmpty) {
      return null;
    }
    final double? h = double.tryParse(_slice(line, 8, 13).trim());
    final double g = double.tryParse(_slice(line, 14, 19).trim()) ?? 0.15;
    final double? epochJd = parsePackedEpoch(_slice(line, 20, 25).trim());
    final double? meanAnomaly = double.tryParse(_slice(line, 26, 35).trim());
    final double? argPeri = double.tryParse(_slice(line, 37, 46).trim());
    final double? node = double.tryParse(_slice(line, 48, 57).trim());
    final double? inc = double.tryParse(_slice(line, 59, 68).trim());
    final double? e = double.tryParse(_slice(line, 70, 79).trim());
    final double? a = double.tryParse(_slice(line, 92, 103).trim());

    if (h == null ||
        epochJd == null ||
        meanAnomaly == null ||
        argPeri == null ||
        node == null ||
        inc == null ||
        e == null ||
        e < 0 ||
        e >= 1.0 ||
        a == null ||
        a <= 0) {
      return null;
    }

    final String readable = line.length >= 167
        ? _slice(line, 166, math.min(line.length, 194)).trim()
        : '';
    final int? number = parsePackedNumber(packedId);
    final String designation = readable.isNotEmpty
        ? readable
        : (number != null ? '($number)' : packedId);
    final String name = _extractAsteroidName(readable, designation);
    final String id = number != null
        ? 'asteroid:$number'
        : 'asteroid:$designation';

    return AsteroidElements(
      id: id,
      designation: designation,
      name: name,
      epochJdTt: epochJd,
      meanAnomalyDeg: meanAnomaly,
      argOfPerihelionDeg: argPeri,
      ascendingNodeDeg: node,
      inclinationDeg: inc,
      eccentricity: e,
      semiMajorAxisAu: a,
      absMagnitudeH: h,
      slopeG: g,
    );
  }

  static String _extractAsteroidName(String readable, String fallback) {
    if (readable.isEmpty) {
      return fallback;
    }
    // "(1) Ceres" -> "Ceres"; "(433) Eros" -> "Eros"; "2024 YR4" -> "2024 YR4"
    final RegExpMatch? m = RegExp(r'^\(\d+\)\s+(.+)$').firstMatch(readable);
    if (m != null) {
      return m.group(1)!.trim();
    }
    return readable;
  }

  /// Decodes an MPC 5-character packed epoch (e.g. `K265V` → 2026-05-31.0 TT)
  /// to a Julian Date, or returns `null` if invalid.
  static double? parsePackedEpoch(String packed) {
    if (packed.length != 5) {
      return null;
    }
    final int? century = _packedCentury(packed.codeUnitAt(0));
    final int? yy = int.tryParse(packed.substring(1, 3));
    final int? month = _packedBase62Digit(packed.codeUnitAt(3));
    final int? day = _packedBase62Digit(packed.codeUnitAt(4));
    if (century == null ||
        yy == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        day == null ||
        day < 1 ||
        day > 31) {
      return null;
    }
    return calendarToJd(century * 100 + yy, month, day.toDouble());
  }

  /// Decodes an MPC packed permanent minor-planet number (e.g. `00001` → 1,
  /// `A0001` → 100001) or returns `null` for provisional designations.
  static int? parsePackedNumber(String packed) {
    final String s = packed.trim();
    if (s.length != 5) {
      return null;
    }
    final int? tail = int.tryParse(s.substring(1));
    if (tail == null) {
      return null;
    }
    final int? head = _packedBase62Digit(s.codeUnitAt(0));
    if (head == null) {
      return null;
    }
    return head * 10000 + tail;
  }

  static int? _packedCentury(int codeUnit) {
    // 'I' = 18, 'J' = 19, 'K' = 20, 'L' = 21
    if (codeUnit >= 0x41 && codeUnit <= 0x5A) {
      return 10 + (codeUnit - 0x41);
    }
    return null;
  }

  static int? _packedBase62Digit(int codeUnit) {
    if (codeUnit >= 0x30 && codeUnit <= 0x39) {
      return codeUnit - 0x30;
    }
    if (codeUnit >= 0x41 && codeUnit <= 0x5A) {
      return 10 + (codeUnit - 0x41);
    }
    if (codeUnit >= 0x61 && codeUnit <= 0x7A) {
      return 36 + (codeUnit - 0x61);
    }
    return null;
  }

  /// Converts a Gregorian calendar date (with fractional day) to Julian Date.
  static double calendarToJd(int year, int month, double day) {
    int y = year;
    int m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final int a = y ~/ 100;
    final int b = 2 - a + (a ~/ 4);
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524.5;
  }

  /// Converts a UTC [DateTime] to Julian Date (TT), using ΔT ≈ 69.184 s
  /// (accurate for modern epochs 2017–2035 within ~1 second).
  static double dateTimeUtcToJdTt(DateTime utc) {
    final double jdUtc =
        2440587.5 + utc.toUtc().millisecondsSinceEpoch / 86400000.0;
    return jdUtc + 69.184 / 86400.0;
  }

  static String _slice(String s, int start, int end) {
    if (start >= s.length) {
      return '';
    }
    return s.substring(start, math.min(end, s.length));
  }
}

String _requireString(Map<String, Object?> json, String key) {
  final Object? v = json[key];
  if (v is! String || v.isEmpty) {
    throw FormatException('Missing or invalid string field "$key"');
  }
  return v;
}

double _requireDouble(Map<String, Object?> json, String key) {
  final Object? v = json[key];
  if (v is num && v.isFinite) {
    return v.toDouble();
  }
  throw FormatException('Missing or invalid numeric field "$key"');
}

double? _optionalDouble(Map<String, Object?> json, String key) {
  final Object? v = json[key];
  if (v == null) {
    return null;
  }
  if (v is num && v.isFinite) {
    return v.toDouble();
  }
  throw FormatException('Invalid numeric field "$key"');
}
