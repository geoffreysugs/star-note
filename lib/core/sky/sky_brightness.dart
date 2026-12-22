// Zenith sky brightness at an observing site, and the scales observers use
// for it: mag/arcsec² (what a Sky Quality Meter reads), the Bortle class, and
// the naked-eye limiting magnitude.
//
// Only the moonless, astronomically dark sky is described here; moonlight and
// twilight are added by the scoring model (T1.6).

import 'dart:math' as math;

/// Where a [SkyBrightness] value came from. User-entered values win over the
/// atlas estimate, and the UI says which one it is showing.
enum SkyBrightnessSource {
  /// Looked up in the bundled light-pollution atlas for the site.
  atlas,

  /// The user picked a Bortle class.
  userBortle,

  /// The user entered a Sky Quality Meter reading.
  userSqm,
}

/// Brightness of the dark (moonless, after twilight) zenith sky.
class SkyBrightness {
  const SkyBrightness._(this.mpsas, this.source);

  /// From the ratio of artificial to natural zenith luminance, as stored in
  /// the light-pollution atlas (0 means no artificial glow).
  factory SkyBrightness.fromArtificialRatio(
    double ratio, {
    SkyBrightnessSource source = SkyBrightnessSource.atlas,
  }) {
    if (ratio.isNaN || ratio < 0) {
      throw ArgumentError.value(ratio, 'ratio', 'must be >= 0');
    }
    return SkyBrightness._(
      naturalMpsas - 2.5 * math.log(1 + ratio) / math.ln10,
      source,
    );
  }

  /// From a Sky Quality Meter reading in mag/arcsec².
  factory SkyBrightness.fromSqm(double mpsas) {
    if (!(mpsas > 10 && mpsas < 23)) {
      throw ArgumentError.value(mpsas, 'mpsas', 'outside 10..23 mag/arcsec²');
    }
    return SkyBrightness._(mpsas, SkyBrightnessSource.userSqm);
  }

  /// From a Bortle class the user picked; uses the middle of the class range.
  factory SkyBrightness.fromBortle(int bortleClass) {
    if (bortleClass < 1 || bortleClass > 9) {
      throw RangeError.range(bortleClass, 1, 9, 'bortleClass');
    }
    return SkyBrightness._(
      _bortleTypicalMpsas[bortleClass - 1],
      SkyBrightnessSource.userBortle,
    );
  }

  /// Reads a value written by [userStorage]; null for anything else.
  static SkyBrightness? tryParseUser(String? stored) {
    if (stored == null) return null;
    final int colon = stored.indexOf(':');
    if (colon < 0) return null;
    final String kind = stored.substring(0, colon);
    final double? v = double.tryParse(stored.substring(colon + 1));
    if (v == null || !v.isFinite) return null;
    if (kind == 'bortle' && v == v.roundToDouble() && v >= 1 && v <= 9) {
      return SkyBrightness.fromBortle(v.round());
    }
    if (kind == 'sqm' && v > 10 && v < 23) return SkyBrightness.fromSqm(v);
    return null;
  }

  /// How a value the user entered is saved; null for atlas values.
  String? get userStorage => switch (source) {
    SkyBrightnessSource.atlas => null,
    SkyBrightnessSource.userBortle => 'bortle:$bortle',
    SkyBrightnessSource.userSqm => 'sqm:$mpsas',
  };

  /// Natural zenith sky brightness with no light pollution, mag/arcsec².
  /// The reference level of the Falchi et al. (2016) atlas.
  static const double naturalMpsas = 22.0;

  /// Zenith sky brightness, mag/arcsec² (larger is darker).
  final double mpsas;

  final SkyBrightnessSource source;

  /// Total zenith luminance, mcd/m².
  double get luminanceMcd => mpsasToMcd(mpsas);

  /// Artificial luminance as a multiple of the natural sky's.
  double get artificialRatio =>
      math.max(0, mpsasToMcd(mpsas) / mpsasToMcd(naturalMpsas) - 1);

  /// Bortle class 1 (excellent dark site) .. 9 (inner city).
  int get bortle {
    for (int i = 0; i < _bortleLowerMpsas.length; i++) {
      if (mpsas >= _bortleLowerMpsas[i]) return i + 1;
    }
    return 9;
  }

  /// Faintest star visible to the naked eye at the zenith for a typical
  /// dark-adapted observer.
  double get nakedEyeLimitingMagnitude => nelmFromMpsas(mpsas);

  /// mag/arcsec² → mcd/m², with L = 10.8×10⁴ · 10^(−0.4 m) cd/m²
  /// (Garstang 1986; Cinzano, Falchi & Elvidge 2001).
  static double mpsasToMcd(double mpsas) =>
      10.8e7 * math.pow(10, -0.4 * mpsas).toDouble();

  /// mcd/m² → mag/arcsec²; inverse of [mpsasToMcd].
  static double mcdToMpsas(double mcd) =>
      -2.5 * math.log(mcd / 10.8e7) / math.ln10;

  /// Naked-eye limiting magnitude from sky brightness, the Schaefer-based fit
  /// Unihedron publishes for Sky Quality Meters:
  /// NELM = 7.93 − 5·log10(10^(4.316 − m/5) + 1).
  static double nelmFromMpsas(double mpsas) =>
      7.93 -
      5 * math.log(math.pow(10, 4.316 - mpsas / 5).toDouble() + 1) / math.ln10;

  // Lower edge of Bortle classes 1..8 in mag/arcsec², the SQM ranges listed
  // with the Bortle scale (Bortle 2001, Sky & Telescope; SQM equivalents as
  // tabulated on Wikipedia "Bortle scale"). The SQM cannot tell class 8 from
  // 9; below 17.80 is called 9 here, a project convention.
  static const List<double> _bortleLowerMpsas = <double>[
    21.99,
    21.89,
    21.69,
    20.49,
    19.50,
    18.94,
    18.38,
    17.80,
  ];

  // Value used when the user picks a class: the middle of its range
  // (class 1 and 9 are open-ended; 22.0 is the natural sky).
  static const List<double> _bortleTypicalMpsas = <double>[
    22.0,
    21.94,
    21.79,
    21.09,
    20.0,
    19.22,
    18.66,
    18.09,
    17.5,
  ];

  @override
  bool operator ==(Object other) =>
      other is SkyBrightness && other.mpsas == mpsas && other.source == source;

  @override
  int get hashCode => Object.hash(mpsas, source);

  @override
  String toString() =>
      'SkyBrightness(${mpsas.toStringAsFixed(2)} mag/arcsec², '
      'Bortle $bortle, ${source.name})';
}
