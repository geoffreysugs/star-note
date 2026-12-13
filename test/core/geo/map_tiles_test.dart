import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/map_tiles.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  group('OsmTilePolicy', () {
    test('uses the canonical HTTPS OSM tile host without subdomains', () {
      expect(
        OsmTilePolicy.urlTemplate,
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      );
      expect(OsmTilePolicy.urlTemplate, isNot(contains('{s}')));
    });

    test('sets an identifying app User-Agent and valid zoom bounds', () {
      expect(OsmTilePolicy.userAgent, contains('StarNote'));
      expect(OsmTilePolicy.userAgent, contains('io.starnote'));
      expect(OsmTilePolicy.packageName, 'io.starnote');
      expect(OsmTilePolicy.minZoom, greaterThanOrEqualTo(0));
      expect(OsmTilePolicy.maxNativeZoom, 19);
      expect(OsmTilePolicy.maxZoom, lessThanOrEqualTo(19));

      final provider = OsmTilePolicy.defaultTileProvider();
      addTearDown(provider.dispose);
      expect(provider.headers['User-Agent'], OsmTilePolicy.userAgent);
    });
  });

  group('normalizeMapCoordinates', () {
    test('rounds to 5 decimal places and strips negative zero', () {
      final PickedCoordinates p = normalizeMapCoordinates(
        24.1370149,
        121.2756481,
      );
      expect(p.latitudeDeg, 24.13701);
      expect(p.longitudeDeg, 121.27565);

      final PickedCoordinates zero = normalizeMapCoordinates(-0.000001, -0.0);
      expect(zero.latitudeDeg.isNegative, isFalse);
      expect(zero.longitudeDeg.isNegative, isFalse);
    });

    test('clamps latitude to [-90, 90]', () {
      expect(normalizeMapCoordinates(95.4, 10).latitudeDeg, 90);
      expect(normalizeMapCoordinates(-91.2, 10).latitudeDeg, -90);
    });

    test('wraps longitudes across the antimeridian into [-180, 180]', () {
      expect(normalizeMapCoordinates(0, 181.5).longitudeDeg, -178.5);
      expect(normalizeMapCoordinates(0, -181.5).longitudeDeg, 178.5);
      expect(normalizeMapCoordinates(0, 540).longitudeDeg, 180);
      expect(normalizeMapCoordinates(0, 180).longitudeDeg, 180);
      expect(normalizeMapCoordinates(0, -180).longitudeDeg, -180);
      expect(normalizeMapCoordinates(0, -360).longitudeDeg, 0);
    });
  });

  group('mapTileColorMatrix', () {
    test('day appearance leaves tiles unmodified', () {
      expect(mapTileColorMatrix(Appearance.day), isNull);
      expect(mapTileColorFilter(Appearance.day), isNull);
    });

    test('night appearance inverts bright land to low-glare ink tones', () {
      final List<double> m = mapTileColorMatrix(Appearance.night)!;
      expect(m, hasLength(20));
      final ({int r, int g, int b}) white = applyColorMatrix(m, 255, 255, 255);
      final ({int r, int g, int b}) black = applyColorMatrix(m, 0, 0, 0);
      expect(white.r, lessThan(40));
      expect(white.g, lessThan(40));
      expect(white.b, lessThan(40));
      expect(black.r, greaterThan(180));
      expect(black.g, greaterThan(180));
      expect(black.b, greaterThan(170));
    });

    test('red-light appearance emits strictly zero green and zero blue', () {
      final List<double> m = mapTileColorMatrix(Appearance.red)!;
      expect(m, hasLength(20));

      // Verify G and B rows are identically zero.
      for (int i = 5; i < 15; i++) {
        expect(m[i], 0, reason: 'matrix[$i] must be 0 in red-light mode');
      }

      // Sweep representative RGB colours including pure white, pure green,
      // pure blue, cyan, yellow, and dark roads.
      const List<(int, int, int)> samples = <(int, int, int)>[
        (255, 255, 255),
        (0, 0, 0),
        (255, 0, 0),
        (0, 255, 0),
        (0, 0, 255),
        (0, 255, 255),
        (255, 255, 0),
        (128, 128, 128),
        (170, 211, 223), // OSM water blue
        (200, 250, 204), // OSM park green
      ];
      for (final (int r, int g, int b) in samples) {
        final ({int r, int g, int b}) out = applyColorMatrix(m, r, g, b);
        expect(out.g, 0, reason: 'green leaked for ($r,$g,$b)');
        expect(out.b, 0, reason: 'blue leaked for ($r,$g,$b)');
      }

      // White land becomes near-black while dark features stay legible red.
      final ({int r, int g, int b}) land = applyColorMatrix(m, 255, 255, 255);
      final ({int r, int g, int b}) road = applyColorMatrix(m, 0, 0, 0);
      expect(land.r, lessThan(10));
      expect(road.r, greaterThan(200));
    });
  });
}
