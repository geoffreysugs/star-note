import 'dart:math' as math;

/// A parsed Two-Line Element set (TLE) for an Earth-orbiting satellite.
///
/// Orbital angles are stored in degrees (matching the TLE text); [epochUtc] is
/// always UTC, and ([epochJd], [epochJdFrac]) preserves sub-second precision
/// for SGP4 propagation.
final class Tle {
  const Tle({
    required this.name,
    required this.line1,
    required this.line2,
    required this.noradId,
    required this.classification,
    required this.intlDesignator,
    required this.epochYear,
    required this.epochDay,
    required this.epochUtc,
    required this.epochJd,
    required this.epochJdFrac,
    required this.ndot,
    required this.nddot,
    required this.bstar,
    required this.ephemerisType,
    required this.elementSetNumber,
    required this.inclinationDeg,
    required this.raanDeg,
    required this.eccentricity,
    required this.argPerigeeDeg,
    required this.meanAnomalyDeg,
    required this.meanMotionRevPerDay,
    required this.revNumberAtEpoch,
  });

  /// Re-parses a serialized TLE map. Throws [FormatException] on invalid data.
  factory Tle.fromJson(Map<String, Object?> json) {
    final Object? name = json['name'];
    final Object? l1 = json['line1'];
    final Object? l2 = json['line2'];
    if (name is! String || l1 is! String || l2 is! String) {
      throw const FormatException('TLE JSON missing name/line1/line2');
    }
    return TleParser.parse(l1, l2, name: name);
  }

  final String name;
  final String line1;
  final String line2;
  final int noradId;
  final String classification;
  final String intlDesignator;

  /// Full four-digit epoch year (57–99 → 1957–1999, 00–56 → 2000–2056).
  final int epochYear;

  /// Day of year (1.0 = Jan 1 00:00:00 UTC) including fractional day.
  final double epochDay;

  /// Epoch timestamp in UTC.
  final DateTime epochUtc;

  /// Integer-plus-half Julian Date part of the epoch (matches Vallado SGP4).
  final double epochJd;

  /// Fractional day part of the epoch Julian Date.
  final double epochJdFrac;

  /// First time derivative of mean motion (rev/day²), as stored in TLE.
  final double ndot;

  /// Second time derivative of mean motion (rev/day³).
  final double nddot;

  /// B* drag term (1 / Earth-radii).
  final double bstar;

  final int ephemerisType;
  final int elementSetNumber;
  final double inclinationDeg;
  final double raanDeg;
  final double eccentricity;
  final double argPerigeeDeg;
  final double meanAnomalyDeg;
  final double meanMotionRevPerDay;
  final int revNumberAtEpoch;

  /// Approximate orbital period in minutes (`1440 / meanMotion`).
  double get periodMinutes =>
      meanMotionRevPerDay > 0 ? 1440.0 / meanMotionRevPerDay : double.infinity;

  /// Whether the satellite has a near-Earth orbit (`period < 225 min`).
  bool get isNearEarth => periodMinutes < 225.0;

  /// Age of this TLE relative to [atUtc], in fractional days.
  double ageDaysAt(DateTime atUtc) =>
      atUtc.toUtc().difference(epochUtc).inMicroseconds / 86400e6;

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'line1': line1,
    'line2': line2,
  };
}

/// Curated metadata for well-known bright naked-eye satellites.
final class BrightSatelliteMeta {
  const BrightSatelliteMeta({
    required this.noradId,
    required this.standardMag,
    this.isStation = false,
  });

  final int noradId;

  /// Intrinsic visual magnitude at 1000 km range and 50% solar illumination
  /// (standard McCants / Heavens-Above convention).
  final double standardMag;

  /// Whether this object is a crewed space station (ISS, Tiangong CSS).
  final bool isStation;
}

/// Known bright satellites and their standard visual magnitudes.
///
/// Unlisted satellites from CelesTrak's `visual` list fall back to
/// [defaultVisualStandardMag].
abstract final class BrightSatelliteCatalog {
  /// Default standard magnitude (at 1000 km, 50% phase) for unlisted bright
  /// satellites in CelesTrak's `visual` group.
  static const double defaultVisualStandardMag = 3.0;

  static const int issNoradId = 25544;
  static const int cssNoradId = 48274;
  static const int hstNoradId = 20580;

  static const Map<int, BrightSatelliteMeta> known = <int, BrightSatelliteMeta>{
    25544: BrightSatelliteMeta(
      noradId: 25544,
      standardMag: -1.8,
      isStation: true,
    ), // ISS (ZARYA)
    48274: BrightSatelliteMeta(
      noradId: 48274,
      standardMag: -0.5,
      isStation: true,
    ), // CSS (TIANHE)
    20580: BrightSatelliteMeta(noradId: 20580, standardMag: 1.5), // HST
    27386: BrightSatelliteMeta(noradId: 27386, standardMag: 1.8), // ENVISAT
    16908: BrightSatelliteMeta(noradId: 16908, standardMag: 2.0), // AJISAI
    25994: BrightSatelliteMeta(noradId: 25994, standardMag: 2.8), // TERRA
    27424: BrightSatelliteMeta(noradId: 27424, standardMag: 2.8), // AQUA
    33591: BrightSatelliteMeta(noradId: 33591, standardMag: 3.2), // NOAA 19
    28654: BrightSatelliteMeta(noradId: 28654, standardMag: 3.2), // NOAA 18
    25338: BrightSatelliteMeta(noradId: 25338, standardMag: 3.3), // NOAA 15
    39084: BrightSatelliteMeta(noradId: 39084, standardMag: 2.8), // LANDSAT 8
    40697: BrightSatelliteMeta(noradId: 40697, standardMag: 2.8), // SENTINEL-2A
    42063: BrightSatelliteMeta(noradId: 42063, standardMag: 2.8), // SENTINEL-2B
    43013: BrightSatelliteMeta(noradId: 43013, standardMag: 2.9), // NOAA 20
    37849: BrightSatelliteMeta(noradId: 37849, standardMag: 2.8), // SUOMI NPP
  };

  static double standardMagFor(int noradId) =>
      known[noradId]?.standardMag ?? defaultVisualStandardMag;

  static bool isStation(int noradId) => known[noradId]?.isStation ?? false;
}

/// Parser for NORAD 2-line and 3-line element sets (TLE / 3LE).
abstract final class TleParser {
  /// Parses a single TLE pair ([line1], [line2]) with optional [name].
  ///
  /// Throws [FormatException] when line format, NORAD IDs, or (when
  /// [verifyChecksums] is true) modulo-10 checksums are invalid.
  static Tle parse(
    String line1,
    String line2, {
    String? name,
    bool verifyChecksums = true,
  }) {
    final String l1 = line1.trimRight();
    final String l2 = line2.trimRight();
    if (l1.length < 68 || l2.length < 68) {
      throw const FormatException('TLE line shorter than 68 characters');
    }
    if (!l1.startsWith('1 ') || !l2.startsWith('2 ')) {
      throw const FormatException('TLE lines must begin with "1 " and "2 "');
    }
    if (verifyChecksums) {
      if (l1.length >= 69 && !verifyChecksum(l1)) {
        throw const FormatException('TLE line 1 checksum mismatch');
      }
      if (l2.length >= 69 && !verifyChecksum(l2)) {
        throw const FormatException('TLE line 2 checksum mismatch');
      }
    }

    final int norad1 = _parseInt(l1.substring(2, 7), 'line1 noradId');
    final int norad2 = _parseInt(l2.substring(2, 7), 'line2 noradId');
    if (norad1 != norad2) {
      throw FormatException('TLE NORAD ID mismatch: $norad1 vs $norad2');
    }

    final String classification = l1.substring(7, 8).trim();
    final String intlDesignator = l1.substring(9, 17).trim();
    final int yr2 = _parseInt(l1.substring(18, 20), 'epochYear');
    final int epochYear = yr2 < 57 ? 2000 + yr2 : 1900 + yr2;
    final double epochDay = _parseDouble(l1.substring(20, 32), 'epochDay');
    if (epochDay < 0.0 || epochDay >= 367.0) {
      throw FormatException('Invalid TLE epochDay: $epochDay');
    }

    final double ndot = _parseDouble(l1.substring(33, 43), 'ndot');
    final double nddot = parseExponentField(l1.substring(44, 52));
    final double bstar = parseExponentField(l1.substring(53, 61));
    final int ephemerisType = int.tryParse(l1.substring(62, 63).trim()) ?? 0;
    final int elementSetNumber = int.tryParse(l1.substring(64, 68).trim()) ?? 0;

    final double inclinationDeg = _parseDouble(l2.substring(8, 16), 'incl');
    final double raanDeg = _parseDouble(l2.substring(17, 25), 'raan');
    final double eccentricity = _parseDouble(
      '0.${l2.substring(26, 33).trim()}',
      'eccentricity',
    );
    final double argPerigeeDeg = _parseDouble(l2.substring(34, 42), 'argp');
    final double meanAnomalyDeg = _parseDouble(l2.substring(43, 51), 'ma');
    final double meanMotion = _parseDouble(l2.substring(52, 63), 'meanMotion');
    if (meanMotion <= 0 || !meanMotion.isFinite) {
      throw FormatException('Invalid TLE mean motion: $meanMotion');
    }
    final int revNumber = int.tryParse(l2.substring(63, 68).trim()) ?? 0;

    final ({double jd, double jdFrac, DateTime utc}) epoch = _epochFromYearDay(
      epochYear,
      epochDay,
    );

    final String cleanName = (name == null || name.trim().isEmpty)
        ? 'SAT $norad1'
        : name.trim();

    return Tle(
      name: cleanName,
      line1: l1,
      line2: l2,
      noradId: norad1,
      classification: classification.isEmpty ? 'U' : classification,
      intlDesignator: intlDesignator,
      epochYear: epochYear,
      epochDay: epochDay,
      epochUtc: epoch.utc,
      epochJd: epoch.jd,
      epochJdFrac: epoch.jdFrac,
      ndot: ndot,
      nddot: nddot,
      bstar: bstar,
      ephemerisType: ephemerisType,
      elementSetNumber: elementSetNumber,
      inclinationDeg: inclinationDeg,
      raanDeg: raanDeg,
      eccentricity: eccentricity,
      argPerigeeDeg: argPerigeeDeg,
      meanAnomalyDeg: meanAnomalyDeg,
      meanMotionRevPerDay: meanMotion,
      revNumberAtEpoch: revNumber,
    );
  }

  /// Parses a multi-satellite 3LE or 2LE catalog text.
  ///
  /// Malformed entries are skipped so one bad record in a remote feed never
  /// invalidates the rest of the catalog.
  static List<Tle> parseCatalog(String text, {bool verifyChecksums = true}) {
    final List<String> lines = text
        .split(RegExp(r'\r?\n'))
        .map((String s) => s.trimRight())
        .where((String s) => s.trim().isNotEmpty)
        .toList();

    final List<Tle> out = <Tle>[];
    String? pendingName;
    int i = 0;
    while (i < lines.length) {
      final String line = lines[i];
      if (line.startsWith('1 ') &&
          i + 1 < lines.length &&
          lines[i + 1].startsWith('2 ')) {
        try {
          out.add(
            parse(
              line,
              lines[i + 1],
              name: pendingName,
              verifyChecksums: verifyChecksums,
            ),
          );
        } on FormatException {
          // Skip invalid entry.
        }
        pendingName = null;
        i += 2;
      } else {
        // Treat as a 3LE name line (strip optional leading "0 " used in 3LE).
        pendingName = line.startsWith('0 ')
            ? line.substring(2).trim()
            : line.trim();
        i += 1;
      }
    }
    return out;
  }

  /// Verifies the standard NORAD modulo-10 checksum on column 69 (index 68).
  static bool verifyChecksum(String line) {
    if (line.length < 69) {
      return false;
    }
    final int? expected = int.tryParse(line[68]);
    if (expected == null) {
      return false;
    }
    int sum = 0;
    for (int i = 0; i < 68; i++) {
      final int code = line.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        sum += code - 48;
      } else if (code == 45) {
        // '-' counts as 1
        sum += 1;
      }
    }
    return (sum % 10) == expected;
  }

  /// Parses a TLE implied-decimal exponential field such as `" 29980-3"` or
  /// `"-11606-4"` into `0.29980e-3` or `-0.11606e-4`.
  static double parseExponentField(String raw) {
    final String s = raw.trim();
    if (s.isEmpty) {
      return 0.0;
    }
    // Find the last '+' or '-' after index 0 (the exponent sign).
    int expIdx = -1;
    for (int i = s.length - 1; i > 0; i--) {
      if (s[i] == '+' || s[i] == '-') {
        expIdx = i;
        break;
      }
    }
    if (expIdx < 0) {
      return double.tryParse(s) ?? 0.0;
    }
    final String mantissaStr = s.substring(0, expIdx).trim();
    final String expStr = s.substring(expIdx).trim();
    final bool neg = mantissaStr.startsWith('-');
    final String digits = mantissaStr.replaceFirst(RegExp(r'^[+-]'), '');
    final double? mantissa = double.tryParse('0.$digits');
    final int? exp = int.tryParse(expStr);
    if (mantissa == null || exp == null) {
      throw FormatException('Invalid TLE exponent field: "$raw"');
    }
    final double value = mantissa * math.pow(10.0, exp);
    return neg ? -value : value;
  }

  static int _parseInt(String s, String field) {
    final int? v = int.tryParse(s.trim());
    if (v == null) {
      throw FormatException('Invalid integer for $field: "$s"');
    }
    return v;
  }

  static double _parseDouble(String s, String field) {
    final double? v = double.tryParse(s.trim());
    if (v == null || !v.isFinite) {
      throw FormatException('Invalid number for $field: "$s"');
    }
    return v;
  }

  /// Computes UTC [DateTime] and Vallado-style split Julian Date `(jd, jdFrac)`
  /// from TLE `(epochYear, epochDay)`.
  static ({double jd, double jdFrac, DateTime utc}) _epochFromYearDay(
    int year,
    double epochDay,
  ) {
    final int dayInt = epochDay.floor();
    final double dayFrac = epochDay - dayInt;

    // Julian Date of Jan 0, 00:00:00 UTC of [year] + [dayInt].
    // Matches Vallado's jday(year, month, day, 0, 0, 0) + dayFrac.
    final DateTime baseDayUtc = DateTime.utc(year)
        .add(Duration(days: dayInt - 1));
    final ({double jd, double jdFrac}) baseJd = julianDateSplit(baseDayUtc);
    double jd = baseJd.jd;
    double jdFrac = baseJd.jdFrac + dayFrac;
    if (jdFrac >= 1.0) {
      final int whole = jdFrac.floor();
      jd += whole;
      jdFrac -= whole;
    }

    final int micros = (dayFrac * 86400e6).round();
    final DateTime utc = baseDayUtc.add(Duration(microseconds: micros));
    return (jd: jd, jdFrac: jdFrac, utc: utc);
  }
}

/// Converts a UTC [DateTime] to a split Julian Date `(jd, jdFrac)` matching
/// Vallado's `jday()` convention (`jd` ends in `.5` at 00:00 UTC).
({double jd, double jdFrac}) julianDateSplit(DateTime utc) {
  final DateTime u = utc.toUtc();
  final int y = u.year;
  final int m = u.month;
  final int d = u.day;
  // Vallado jday formula for 00:00:00 UTC on (y, m, d):
  final int a = (7 * (y + ((m + 9) ~/ 12))) ~/ 4;
  final int b = (275 * m) ~/ 9;
  final double jd = 367.0 * y - a + b + d + 1721013.5;
  final double secOfDay =
      u.hour * 3600.0 +
      u.minute * 60.0 +
      u.second +
      u.millisecond * 1e-3 +
      u.microsecond * 1e-6;
  return (jd: jd, jdFrac: secOfDay / 86400.0);
}
