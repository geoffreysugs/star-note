// Checks the preprocessed catalogs (tool/catalog/build_catalog.py) for
// completeness and against independent J2000 positions from SIMBAD.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';

typedef _Rec = Map<String, Object?>;

({Map<String, Object?> meta, List<_Rec> objects}) _load(String path) {
  final Map<String, Object?> json =
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  return (
    meta: json['meta']! as Map<String, Object?>,
    objects: (json['objects']! as List<Object?>).cast<_Rec>(),
  );
}

double _num(_Rec r, String key) => (r[key]! as num).toDouble();

/// Angular distance between a catalog record and a reference position, in arcminutes.
double _offsetArcmin(_Rec r, double raDeg, double decDeg) =>
    angularSeparationDeg(
      Equatorial(_num(r, 'ra') / 15, _num(r, 'dec')),
      Equatorial(raDeg / 15, decDeg),
    ) *
    60;

double _hms(int h, int m, double s) => (h + m / 60 + s / 3600) * 15;
double _dms(int sign, int d, int m, double s) => sign * (d + m / 60 + s / 3600);

void main() {
  group('dso.json', () {
    final ({Map<String, Object?> meta, List<_Rec> objects}) dso = _load(
      'assets/data/dso.json',
    );
    final Map<int, _Rec> messier = <int, _Rec>{};
    final Map<int, _Rec> caldwell = <int, _Rec>{};
    final List<String> repeated = <String>[];
    for (final _Rec r in dso.objects) {
      if (r['m'] case final int m) {
        if (messier.containsKey(m)) repeated.add('M$m');
        messier[m] = r;
      }
      if (r['c'] case final int c) {
        if (caldwell.containsKey(c)) repeated.add('C$c');
        caldwell[c] = r;
      }
    }

    test('metadata names source and license', () {
      expect(dso.meta['source'], 'OpenNGC');
      expect(dso.meta['license'], 'CC BY-SA 4.0');
      expect(dso.meta['epoch'], 'J2000');
      expect(dso.meta['count'], dso.objects.length);
    });

    test('Messier 1–110 and Caldwell 1–109 are complete', () {
      expect(repeated, isEmpty);
      expect(messier.keys.toSet(), <int>{for (int i = 1; i <= 110; i++) i});
      expect(caldwell.keys.toSet(), <int>{for (int i = 1; i <= 109; i++) i});
      expect(messier[102]!['des'], 'NGC 5866');
      expect(caldwell[80]!['des'], 'NGC 5139');
      expect(caldwell[14]!['names'], contains('Double Cluster'));
    });

    test('NGC/IC coverage is substantial and ids are unique', () {
      expect(dso.objects.length, greaterThan(11000));
      final Set<String> ids = <String>{};
      for (final _Rec r in dso.objects) {
        expect(ids.add(r['id']! as String), isTrue, reason: '${r['id']}');
      }
    });

    test('every record has valid J2000 coordinates', () {
      for (final _Rec r in dso.objects) {
        final double ra = _num(r, 'ra'), dec = _num(r, 'dec');
        expect(ra >= 0 && ra < 360, isTrue, reason: '${r['id']} ra $ra');
        expect(dec >= -90 && dec <= 90, isTrue, reason: '${r['id']} dec $dec');
      }
    });

    test('positions match SIMBAD within 3′', () {
      // Extended objects: centres differ slightly between catalogues.
      final List<(_Rec, double, double)> refs = <(_Rec, double, double)>[
        (messier[31]!, _hms(0, 42, 44.33), _dms(1, 41, 16, 7.5)),
        (messier[42]!, _hms(5, 35, 17.3), _dms(-1, 5, 23, 28)),
        (messier[13]!, _hms(16, 41, 41.24), _dms(1, 36, 27, 35.5)),
        (messier[57]!, _hms(18, 53, 35.08), _dms(1, 33, 1, 45.0)),
        (caldwell[80]!, _hms(13, 26, 47.28), _dms(-1, 47, 28, 46.1)),
        (caldwell[106]!, _hms(0, 24, 5.36), _dms(-1, 72, 4, 53.2)),
      ];
      for (final (_Rec r, double ra, double dec) in refs) {
        expect(_offsetArcmin(r, ra, dec), lessThan(3), reason: '${r['des']}');
      }
    });

    test('Chinese names are attached and flagged until proofread', () {
      expect(messier[42]!['zh'], '獵戶座大星雲');
      final Iterable<_Rec> named = dso.objects.where(
        (_Rec r) => r['zh'] != null,
      );
      expect(named.length, greaterThan(60));
      for (final _Rec r in named) {
        expect((r['zh']! as String).trim(), isNotEmpty);
      }
    });
  });

  group('stars.json', () {
    final ({Map<String, Object?> meta, List<_Rec> objects}) stars = _load(
      'assets/data/stars.json',
    );
    _Rec byName(String name) =>
        stars.objects.firstWhere((_Rec r) => r['name'] == name);

    test('metadata and magnitude limit', () {
      expect(stars.meta['source'], 'HYG Database');
      expect(stars.meta['license'], 'CC BY-SA 4.0');
      expect(stars.meta['count'], stars.objects.length);
      expect(stars.objects.length, inInclusiveRange(8000, 10000));
      for (final _Rec r in stars.objects) {
        expect(_num(r, 'mag'), lessThanOrEqualTo(6.5));
      }
    });

    test('sorted brightest first, nearly all with spectral type', () {
      for (int i = 1; i < stars.objects.length; i++) {
        expect(
          _num(stars.objects[i], 'mag'),
          greaterThanOrEqualTo(_num(stars.objects[i - 1], 'mag')),
        );
      }
      final int withSp = stars.objects
          .where((_Rec r) => r['sp'] != null)
          .length;
      expect(withSp / stars.objects.length, greaterThan(0.99));
    });

    test('bright stars match SIMBAD position (< 1′), V mag, spectral class', () {
      final List<(String, double, double, double, String)> refs =
          <(String, double, double, double, String)>[
            ('Sirius', _hms(6, 45, 8.917), _dms(-1, 16, 42, 58.02), -1.46, 'A'),
            ('Vega', _hms(18, 36, 56.336), _dms(1, 38, 47, 1.28), 0.03, 'A'),
            (
              'Betelgeuse',
              _hms(5, 55, 10.305),
              _dms(1, 7, 24, 25.43),
              0.42,
              'M',
            ),
            ('Polaris', _hms(2, 31, 49.09), _dms(1, 89, 15, 50.8), 1.98, 'F'),
            ('Antares', _hms(16, 29, 24.46), _dms(-1, 26, 25, 55.2), 1.09, 'M'),
            ('Rigel', _hms(5, 14, 32.272), _dms(-1, 8, 12, 5.90), 0.13, 'B'),
          ];
      for (final (String name, double ra, double dec, double v, String cls)
          in refs) {
        final _Rec r = byName(name);
        expect(_offsetArcmin(r, ra, dec), lessThan(1), reason: name);
        // Variable stars (Betelgeuse, Antares) differ by epoch of measurement.
        expect(_num(r, 'mag'), closeTo(v, 0.3), reason: name);
        expect((r['sp']! as String).startsWith(cls), isTrue, reason: name);
      }
    });

    test('Chinese names attached by proper name', () {
      expect(byName('Sirius')['zh'], '天狼星');
      expect(byName('Vega')['zhAlt'], contains('織女一'));
      expect(byName('Vega')['zhDraft'], isNull);
    });

    test('bright double and variable stars have their asterism names', () {
      expect(byName('Porrima')['zh'], '太微左垣二');
      expect(byName('Porrima')['zhAlt'], contains('東上相'));
      expect(byName('Cih')['zh'], '策');
      expect(byName('Propus')['zh'], '鉞');
      expect(byName('Almach')['zh'], '天大將軍一');
    });
  });
}
