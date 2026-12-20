// Coordinate fuzzing for cloud sync and shared observing lists.
//
// Pure Dart; zero Flutter dependencies. Snaps coordinates onto a deterministic
// degree grid so repeated syncs of the same site produce identical fuzzed
// values (no random jitter that would cause spurious sync conflicts).

import '../geo/observing_site.dart';

/// Selectable coordinate precision when fuzzing observing locations for sync
/// or sharing.
enum CoordinatePrecision {
  /// No fuzzing: keep exact coordinates and elevation.
  exact(stepDeg: 0, decimals: 4, elevationStepM: 0, approxKm: 0),

  /// Coarse 0.01° grid (~1.1 km at the equator); elevation rounded to 50 m.
  approx1km(stepDeg: 0.01, decimals: 2, elevationStepM: 50, approxKm: 1),

  /// Coarse 0.1° grid (~11 km at the equator); elevation rounded to 100 m.
  approx10km(stepDeg: 0.1, decimals: 1, elevationStepM: 100, approxKm: 10),

  /// Coarse 0.5° grid (~55 km at the equator); elevation rounded to 200 m.
  approx50km(stepDeg: 0.5, decimals: 1, elevationStepM: 200, approxKm: 50);

  const CoordinatePrecision({
    required this.stepDeg,
    required this.decimals,
    required this.elevationStepM,
    required this.approxKm,
  });

  /// Grid spacing in degrees (`0` when exact).
  final double stepDeg;

  /// Decimal places to preserve after rounding.
  final int decimals;

  /// Elevation rounding step in metres (`0` when exact).
  final double elevationStepM;

  /// Approximate equatorial resolution in kilometres (`0` when exact).
  final int approxKm;

  bool get isFuzzed => this != CoordinatePrecision.exact;

  /// Returns `true` when this precision is strictly coarser (more private)
  /// than [other].
  bool isCoarserThan(CoordinatePrecision other) => approxKm > other.approxKm;

  static CoordinatePrecision? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final CoordinatePrecision value in CoordinatePrecision.values) {
      if (value.name == raw) {
        return value;
      }
    }
    return null;
  }
}

/// Fuzzed coordinates paired with the precision that produced them.
class FuzzedCoordinates {
  const FuzzedCoordinates({
    required this.latitudeDeg,
    required this.longitudeDeg,
    required this.elevationM,
    required this.precision,
  });

  final double latitudeDeg;
  final double longitudeDeg;
  final double elevationM;
  final CoordinatePrecision precision;

  bool get isFuzzed => precision.isFuzzed;

  @override
  bool operator ==(Object other) =>
      other is FuzzedCoordinates &&
      other.latitudeDeg == latitudeDeg &&
      other.longitudeDeg == longitudeDeg &&
      other.elevationM == elevationM &&
      other.precision == precision;

  @override
  int get hashCode =>
      Object.hash(latitudeDeg, longitudeDeg, elevationM, precision);

  @override
  String toString() =>
      'FuzzedCoordinates($latitudeDeg, $longitudeDeg, '
      '${elevationM}m, ${precision.name})';
}

/// Deterministic coordinate fuzzing onto a latitude/longitude grid.
abstract final class CoordinateFuzzer {
  /// Snaps [latitudeDeg] onto [precision]'s grid, clamped to `[-90, 90]`.
  static double fuzzLatitude(
    double latitudeDeg,
    CoordinatePrecision precision,
  ) {
    if (!latitudeDeg.isFinite) {
      throw ArgumentError('latitudeDeg must be finite: $latitudeDeg');
    }
    if (!precision.isFuzzed) {
      return _normalizeZero(latitudeDeg.clamp(-90.0, 90.0));
    }
    final double snapped = _snap(
      latitudeDeg,
      precision.stepDeg,
      precision.decimals,
    ).clamp(-90.0, 90.0);
    return _normalizeZero(snapped);
  }

  /// Snaps [longitudeDeg] onto [precision]'s grid, clamped to `[-180, 180]`.
  static double fuzzLongitude(
    double longitudeDeg,
    CoordinatePrecision precision,
  ) {
    if (!longitudeDeg.isFinite) {
      throw ArgumentError('longitudeDeg must be finite: $longitudeDeg');
    }
    if (!precision.isFuzzed) {
      return _normalizeZero(longitudeDeg.clamp(-180.0, 180.0));
    }
    final double snapped = _snap(
      longitudeDeg,
      precision.stepDeg,
      precision.decimals,
    ).clamp(-180.0, 180.0);
    return _normalizeZero(snapped);
  }

  /// Rounds [elevationM] to [precision.elevationStepM], clamped to valid
  /// [ObservingSite] bounds.
  static double fuzzElevation(
    double elevationM,
    CoordinatePrecision precision,
  ) {
    if (!elevationM.isFinite) {
      throw ArgumentError('elevationM must be finite: $elevationM');
    }
    if (!precision.isFuzzed || precision.elevationStepM <= 0) {
      return _normalizeZero(
        elevationM.clamp(
          ObservingSite.minElevationM,
          ObservingSite.maxElevationM,
        ),
      );
    }
    final double step = precision.elevationStepM;
    final double snapped = ((elevationM / step).round() * step).clamp(
      ObservingSite.minElevationM,
      ObservingSite.maxElevationM,
    );
    return _normalizeZero(snapped);
  }

  /// All non-empty precision chains ordered from finer to coarser.
  ///
  /// Because coarser grid steps are integer multiples of finer ones, any
  /// sequence of fuzzing operations across multiple devices reduces to one of
  /// these 7 chains.
  static const List<List<CoordinatePrecision>> _coarseningChains =
      <List<CoordinatePrecision>>[
        <CoordinatePrecision>[CoordinatePrecision.approx1km],
        <CoordinatePrecision>[CoordinatePrecision.approx10km],
        <CoordinatePrecision>[CoordinatePrecision.approx50km],
        <CoordinatePrecision>[
          CoordinatePrecision.approx1km,
          CoordinatePrecision.approx10km,
        ],
        <CoordinatePrecision>[
          CoordinatePrecision.approx1km,
          CoordinatePrecision.approx50km,
        ],
        <CoordinatePrecision>[
          CoordinatePrecision.approx10km,
          CoordinatePrecision.approx50km,
        ],
        <CoordinatePrecision>[
          CoordinatePrecision.approx1km,
          CoordinatePrecision.approx10km,
          CoordinatePrecision.approx50km,
        ],
      ];

  /// Returns all distinct fuzzed `(latitudeDeg, longitudeDeg, elevationM)`
  /// tuples reachable from exact coordinates via one or more fuzzing passes
  /// across devices using any combination of [CoordinatePrecision] levels.
  ///
  /// Throws [ArgumentError] if any provided coordinate or elevation is not
  /// finite.
  static Iterable<(double, double, double?)> possibleFuzzedForms(
    double latitudeDeg,
    double longitudeDeg,
    double? elevationM,
  ) {
    if (!latitudeDeg.isFinite) {
      throw ArgumentError('latitudeDeg must be finite: $latitudeDeg');
    }
    if (!longitudeDeg.isFinite) {
      throw ArgumentError('longitudeDeg must be finite: $longitudeDeg');
    }
    if (elevationM != null && !elevationM.isFinite) {
      throw ArgumentError('elevationM must be finite: $elevationM');
    }

    final Set<(double, double, double?)> forms = <(double, double, double?)>{};
    for (final List<CoordinatePrecision> chain in _coarseningChains) {
      double lat = latitudeDeg;
      double lon = longitudeDeg;
      double? elev = elevationM;
      for (final CoordinatePrecision precision in chain) {
        lat = fuzzLatitude(lat, precision);
        lon = fuzzLongitude(lon, precision);
        if (elev != null) {
          elev = fuzzElevation(elev, precision);
        }
      }
      forms.add((lat, lon, elev));
    }
    return forms;
  }

  /// Fuzzes latitude, longitude, and elevation together.
  static FuzzedCoordinates fuzz({
    required double latitudeDeg,
    required double longitudeDeg,
    required double elevationM,
    required CoordinatePrecision precision,
  }) => FuzzedCoordinates(
    latitudeDeg: fuzzLatitude(latitudeDeg, precision),
    longitudeDeg: fuzzLongitude(longitudeDeg, precision),
    elevationM: fuzzElevation(elevationM, precision),
    precision: precision,
  );

  /// Returns a copy of [site] with coordinates and elevation fuzzed at
  /// [precision]. When [precision] is [CoordinatePrecision.exact], returns
  /// [site] unchanged.
  static ObservingSite fuzzSite(
    ObservingSite site,
    CoordinatePrecision precision,
  ) {
    if (!precision.isFuzzed) {
      return site;
    }
    return site.copyWith(
      latitudeDeg: fuzzLatitude(site.latitudeDeg, precision),
      longitudeDeg: fuzzLongitude(site.longitudeDeg, precision),
      elevationM: fuzzElevation(site.elevationM, precision),
    );
  }

  static double _snap(double value, double step, int decimals) {
    final double rounded = (value / step).round() * step;
    // Eliminate binary floating-point artifacts like 25.100000000000001.
    return double.parse(rounded.toStringAsFixed(decimals));
  }

  static double _normalizeZero(double value) => value == 0.0 ? 0.0 : value;
}
