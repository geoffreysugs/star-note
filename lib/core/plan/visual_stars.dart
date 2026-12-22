// Turns the double-star and variable-star catalogues into nightly candidates,
// merging them with the bright stars so one star is listed only once.

import 'dart:math' as math;

import '../data/catalog_database.dart';
import '../sky/double_star.dart';
import '../sky/observability.dart' show Instrument, TargetPhotometry;
import 'tonight_plan.dart';

/// One measured pair of a double or multiple star (WDS).
class DoublePair {
  const DoublePair({
    required this.disc,
    required this.mag1,
    required this.mag2,
    required this.separationArcsec,
    this.component,
    this.positionAngleDeg,
    this.year,
    this.spectralType,
  });

  factory DoublePair.fromRow(DoubleStarRow row) => DoublePair(
    disc: row.disc,
    component: row.comp,
    mag1: row.mag1,
    mag2: row.mag2,
    separationArcsec: row.sep,
    positionAngleDeg: row.pa,
    year: row.year,
    spectralType: row.sp,
  );

  /// Discoverer code, e.g. `STF 205`.
  final String disc;

  /// Component letters, e.g. `AB`.
  final String? component;
  final double mag1;
  final double mag2;
  final double separationArcsec;

  /// Degrees East of North.
  final double? positionAngleDeg;

  /// Year of the measurement.
  final int? year;

  /// WDS spectral type; names both components only when written `A+B`.
  final String? spectralType;

  double get deltaMagnitude => (mag2 - mag1).abs();
}

/// Catalogued light range of a variable star (AAVSO VSX).
class VariableInfo {
  const VariableInfo({
    required this.name,
    required this.type,
    required this.maxMagnitude,
    required this.minMagnitude,
    this.periodDays,
    this.epochJulian,
  });

  factory VariableInfo.fromRow(VariableStarRow row) => VariableInfo(
    name: row.name,
    type: row.type,
    maxMagnitude: row.maxMag,
    minMagnitude: row.minMag,
    periodDays: row.period,
    epochJulian: row.epoch,
  );

  final String name;

  /// VSX variability type, e.g. `M`, `DCEP`, `EA/SD`.
  final String type;
  final double maxMagnitude;
  final double minMagnitude;
  final double? periodDays;
  final double? epochJulian;
}

/// Merges catalogue stars for the nightly plan.
abstract final class VisualStars {
  /// Two catalogue entries closer than this are the same star.
  static const double matchRadiusArcsec = 60;

  /// The pair of [pairs] that [instrument] shows best: the most comfortably
  /// split, then the most evenly matched, then the brightest companion.
  static DoublePair bestPair(List<DoublePair> pairs, Instrument instrument) {
    double factor(DoublePair p) => DoubleStarResolution.factor(
      separationArcsec: p.separationArcsec,
      deltaMagnitude: p.deltaMagnitude,
      instrument: instrument,
    );
    return pairs.reduce((DoublePair a, DoublePair b) {
      int cmp = factor(a).compareTo(factor(b));
      if (cmp == 0) cmp = b.deltaMagnitude.compareTo(a.deltaMagnitude);
      if (cmp == 0) cmp = b.mag2.compareTo(a.mag2);
      return cmp >= 0 ? a : b;
    });
  }

  /// Returns [brightStars] (companions folded into their primary) with double
  /// and variable data attached, followed by one new candidate for every other
  /// catalogued system.
  ///
  /// [brightStars] must be sorted brightest first.
  /// [namingStars] only lends names and constellations to new candidates.
  static List<CatalogCandidate> merge({
    required List<CatalogCandidate> brightStars,
    required List<DoubleStarRow> doubles,
    required List<VariableStarRow> variables,
    List<CatalogCandidate> namingStars = const <CatalogCandidate>[],
  }) {
    final List<CatalogCandidate> bright = _withoutCompanions(brightStars);
    final List<CatalogCandidate> added = <CatalogCandidate>[];
    final _DecIndex brightIndex = _DecIndex(bright);
    final _DecIndex nameIndex = _DecIndex(namingStars);
    final _DecIndex addedIndex = _DecIndex(const <CatalogCandidate>[]);

    final Map<String, List<DoubleStarRow>> systems =
        <String, List<DoubleStarRow>>{};
    for (final DoubleStarRow row in doubles) {
      (systems[row.wds] ??= <DoubleStarRow>[]).add(row);
    }
    for (final MapEntry<String, List<DoubleStarRow>> system
        in systems.entries) {
      // The brightest primary speaks for the system.
      final DoubleStarRow lead = system.value.reduce(
        (DoubleStarRow a, DoubleStarRow b) => b.mag1 < a.mag1 ? b : a,
      );
      final List<DoublePair> pairs = <DoublePair>[
        for (final DoubleStarRow row in system.value) DoublePair.fromRow(row),
      ];
      final int? match = brightIndex.nearest(
        lead.ra / 15,
        lead.dec,
        (CatalogCandidate c) =>
            c.doublePairs.isEmpty &&
            (c.photometry!.magnitude - lead.mag1).abs() <= 1,
      );
      if (match != null) {
        bright[match] = bright[match].copyWith(doublePairs: pairs);
        continue;
      }
      final CatalogCandidate? named = _named(
        nameIndex,
        lead.ra / 15,
        lead.dec,
        (double mag) => (mag - lead.mag1).abs() <= 1,
      );
      final CatalogCandidate candidate = CatalogCandidate(
        id: 'WDS${system.key}',
        designation: named?.designation ?? lead.disc,
        secondaryDesignation: named != null ? lead.disc : 'WDS ${system.key}',
        englishName: named?.englishName,
        chineseName: named?.chineseName,
        constellation: named?.constellation,
        spectralType: lead.sp,
        category: TargetCategory.doubleStar,
        raHours: lead.ra / 15,
        decDeg: lead.dec,
        photometry: TargetPhotometry(magnitude: lead.mag1),
        doublePairs: pairs,
      );
      addedIndex.add(added.length, candidate);
      added.add(candidate);
    }

    for (final VariableStarRow row in variables) {
      final VariableInfo info = VariableInfo.fromRow(row);
      bool fits(double mag) => mag >= row.maxMag - 1 && mag <= row.minMag + 1;
      bool free(CatalogCandidate c) =>
          c.variable == null && fits(c.photometry!.magnitude);
      final double ra = row.ra / 15;
      final int? brightMatch = brightIndex.nearest(ra, row.dec, free);
      if (brightMatch != null) {
        bright[brightMatch] = bright[brightMatch].copyWith(variable: info);
        continue;
      }
      final int? doubleMatch = addedIndex.nearest(ra, row.dec, free);
      if (doubleMatch != null) {
        added[doubleMatch] = added[doubleMatch].copyWith(variable: info);
        continue;
      }
      final CatalogCandidate? named = _named(nameIndex, ra, row.dec, fits);
      final String name = greekName(row.name);
      added.add(
        CatalogCandidate(
          id: row.id,
          designation: name,
          englishName: named?.englishName,
          chineseName: named?.chineseName,
          constellation: named?.constellation,
          spectralType: row.sp,
          category: TargetCategory.variableStar,
          raHours: ra,
          decDeg: row.dec,
          photometry: TargetPhotometry(
            magnitude: (row.maxMag + row.minMag) / 2,
          ),
          variable: info,
        ),
      );
    }
    return <CatalogCandidate>[...bright, ...added];
  }

  /// Drops every star within the match radius of a brighter one: HYG lists
  /// bright companions such as Capella B as stars of their own, but they are
  /// one target in the sky. [stars] must be sorted brightest first.
  static List<CatalogCandidate> _withoutCompanions(
    List<CatalogCandidate> stars,
  ) {
    final List<CatalogCandidate> kept = <CatalogCandidate>[];
    final _DecIndex index = _DecIndex(const <CatalogCandidate>[]);
    for (final CatalogCandidate star in stars) {
      if (index.nearest(star.raHours!, star.decDeg!, (_) => true) == null) {
        index.add(kept.length, star);
        kept.add(star);
      }
    }
    return kept;
  }

  static CatalogCandidate? _named(
    _DecIndex index,
    double raHours,
    double decDeg,
    bool Function(double magnitude) fits,
  ) {
    final int? i = index.nearest(
      raHours,
      decDeg,
      (CatalogCandidate c) => fits(c.photometry!.magnitude),
    );
    return i == null ? null : index.items[i];
  }

  static const Map<String, String> _greek = <String, String>{
    'alf': 'α', 'bet': 'β', 'gam': 'γ', 'del': 'δ', 'eps': 'ε', 'zet': 'ζ', //
    'eta': 'η', 'tet': 'θ', 'iot': 'ι', 'kap': 'κ', 'lam': 'λ', 'mu': 'μ',
    'nu': 'ν', 'ksi': 'ξ', 'omi': 'ο', 'pi': 'π', 'rho': 'ρ', 'sig': 'σ',
    'tau': 'τ', 'ups': 'υ', 'phi': 'φ', 'chi': 'χ', 'psi': 'ψ', 'ome': 'ω',
    'khi': 'χ', // VSX spells chi this way.
  };

  /// Rewrites a VSX Bayer name such as `alf Ori` or `psi 1 Aur` as `α Ori` or
  /// `ψ¹ Aur`, and drops the padding dot of `u. Her`. Other names are returned
  /// unchanged.
  static String greekName(String name) {
    final RegExpMatch? m = RegExp(r'^([a-z]+)\.?(?: ?0?(\d))? (\w+)$')
        .firstMatch(name);
    final String? letter = m == null ? null : _greek[m.group(1)];
    if (letter == null) return name.replaceFirst('. ', ' ');
    const String digits = '⁰¹²³⁴⁵⁶⁷⁸⁹';
    final String? n = m!.group(2);
    return '$letter${n == null ? '' : digits[int.parse(n)]} ${m.group(3)}';
  }
}

/// Positional lookup over candidates, bucketed by whole degrees of
/// declination.
class _DecIndex {
  _DecIndex(List<CatalogCandidate> candidates) {
    for (int i = 0; i < candidates.length; i++) {
      add(i, candidates[i]);
    }
  }

  final Map<int, CatalogCandidate> items = <int, CatalogCandidate>{};
  final Map<int, List<int>> _bands = <int, List<int>>{};

  void add(int index, CatalogCandidate c) {
    items[index] = c;
    (_bands[c.decDeg!.floor()] ??= <int>[]).add(index);
  }

  /// Index of the closest candidate within the match radius that [accept]s.
  int? nearest(
    double raHours,
    double decDeg,
    bool Function(CatalogCandidate candidate) accept,
  ) {
    int? best;
    double bestArcsec = VisualStars.matchRadiusArcsec;
    final double cosDec = math.cos(decDeg * math.pi / 180);
    for (int band = decDeg.floor() - 1; band <= decDeg.floor() + 1; band++) {
      for (final int i in _bands[band] ?? const <int>[]) {
        final CatalogCandidate c = items[i]!;
        double dRa = (c.raHours! - raHours).abs() * 15;
        if (dRa > 180) dRa = 360 - dRa;
        final double arcsec =
            3600 *
            math.sqrt(
              math.pow(dRa * cosDec, 2) + math.pow(c.decDeg! - decDeg, 2),
            );
        if (arcsec <= bestArcsec && accept(c)) {
          best = i;
          bestArcsec = arcsec;
        }
      }
    }
    return best;
  }
}
