import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/coordinate_input.dart';

void main() {
  group('latitude', () {
    test('decimal, signed and hemisphere forms', () {
      expect(CoordinateInput.latitude('25.033'), 25.033);
      expect(CoordinateInput.latitude(' -33.868 '), -33.868);
      expect(CoordinateInput.latitude('−33.868'), -33.868);
      expect(CoordinateInput.latitude('+69.649'), 69.649);
      expect(CoordinateInput.latitude('33.868S'), -33.868);
      expect(CoordinateInput.latitude('s 33.868'), -33.868);
      expect(CoordinateInput.latitude('N25.033'), 25.033);
      expect(CoordinateInput.latitude('.5'), 0.5);
    });

    test('degrees, minutes and seconds', () {
      expect(
        CoordinateInput.latitude('24°08′13″N'),
        closeTo(24 + 8 / 60 + 13 / 3600, 1e-12),
      );
      expect(
        CoordinateInput.latitude('33°52\'04.8"S'),
        closeTo(-(33 + 52 / 60 + 4.8 / 3600), 1e-12),
      );
      expect(CoordinateInput.latitude('24 8.5'), closeTo(24 + 8.5 / 60, 1e-12));
      expect(CoordinateInput.latitude('-24:30'), -24.5);
      expect(CoordinateInput.latitude('24º30'), 24.5);
    });

    test('edges of the range', () {
      expect(CoordinateInput.latitude('90'), 90);
      expect(CoordinateInput.latitude('90S'), -90);
      expect(CoordinateInput.latitude('-0'), 0);
      expect(CoordinateInput.latitude('90.0001'), isNull);
      expect(CoordinateInput.latitude('89 60'), isNull);
    });

    test('rejects what it cannot read', () {
      for (final String bad in <String>[
        '',
        '   ',
        'N',
        'abc',
        '25.0.3',
        '-25N',
        '25NS',
        '25 30.5 10',
        '1 2 3 4',
        '25E',
        '1e3',
        '25,03',
      ]) {
        expect(CoordinateInput.latitude(bad), isNull, reason: bad);
      }
    });
  });

  group('longitude', () {
    test('east positive, west negative', () {
      expect(CoordinateInput.longitude('121.565'), 121.565);
      expect(CoordinateInput.longitude('121.565E'), 121.565);
      expect(CoordinateInput.longitude('W 70.7'), -70.7);
      expect(
        CoordinateInput.longitude('111°35′56″W'),
        closeTo(-(111 + 35 / 60 + 56 / 3600), 1e-12),
      );
      expect(CoordinateInput.longitude('180'), 180);
      expect(CoordinateInput.longitude('-180'), -180);
    });

    test('out of range or wrong hemisphere letter', () {
      expect(CoordinateInput.longitude('180.5'), isNull);
      expect(CoordinateInput.longitude('25N'), isNull);
    });
  });

  test('elevation', () {
    expect(CoordinateInput.elevation(''), 0);
    expect(CoordinateInput.elevation('3275'), 3275);
    expect(CoordinateInput.elevation('3275 m'), 3275);
    expect(CoordinateInput.elevation('-430'), -430);
    expect(CoordinateInput.elevation('−430'), -430);
    expect(CoordinateInput.elevation('12.5'), 12.5);
    expect(CoordinateInput.elevation('tall'), isNull);
    expect(CoordinateInput.elevation('1 000'), isNull);
  });

  test('plain puts a stored value back into a field', () {
    expect(CoordinateInput.plain(25.033), '25.033');
    expect(CoordinateInput.plain(-33.8680004), '-33.868');
    expect(CoordinateInput.plain(121), '121');
    expect(CoordinateInput.plain(-0.0000001), '0');
    for (final double v in <double>[25.033, -33.868, 0.000001, 179.999999]) {
      expect(CoordinateInput.longitude(CoordinateInput.plain(v)), v);
    }
  });
}
