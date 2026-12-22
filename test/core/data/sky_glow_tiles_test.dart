import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart' show Epsg3857;
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:star_note/core/data/sky_glow_atlas.dart';
import 'package:star_note/core/data/sky_glow_tiles.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

void main() {
  final SkyGlowAtlas atlas = SkyGlowAtlas.fromBytes(
    File('assets/data/skyglow.bin').readAsBytesSync(),
  );

  /// Tile and pixel flutter_map draws [at] in at [zoom].
  ({int x, int y, int px, int py}) locate(LatLng at, int zoom) {
    final (double gx, double gy) = const Epsg3857().latLngToXY(
      at,
      256.0 * (1 << zoom),
    );
    return (
      x: gx ~/ 256,
      y: gy ~/ 256,
      px: gx.floor() % 256,
      py: gy.floor() % 256,
    );
  }

  List<int> pixel(Uint8List rgba, int px, int py) =>
      rgba.sublist((py * 256 + px) * 4, (py * 256 + px) * 4 + 4);

  test('pixel centres match the Web Mercator projection of the map', () {
    for (final LatLng at in const <LatLng>[
      LatLng(25.0478, 121.5170),
      LatLng(-24.6275, -70.4044),
      LatLng(64.1466, -21.9426),
    ]) {
      for (final int zoom in <int>[2, 5, 8]) {
        final ({int x, int y, int px, int py}) t = locate(at, zoom);
        // Half a pixel either way at this zoom.
        final double tolerance = 360 / (256 << zoom);
        expect(
          tilePixelLongitude(zoom, t.x, t.px),
          closeTo(at.longitude, tolerance),
        );
        expect(
          tilePixelLatitude(zoom, t.y, t.py),
          closeTo(at.latitude, tolerance),
        );
      }
    }
  });

  test('a known city and a dark mountain get their own colours', () {
    const int zoom = 8;
    for (final LatLng at in const <LatLng>[
      LatLng(25.0478, 121.5170), // Taipei main station
      LatLng(24.144, 121.273), // Hehuanshan
      LatLng(-24.6275, -70.4044), // Cerro Paranal
    ]) {
      final ({int x, int y, int px, int py}) t = locate(at, zoom);
      final Uint8List rgba = renderSkyGlowTile(
        atlas,
        zoom: zoom,
        x: t.x,
        y: t.y,
        palette: SkyGlowPalette.colour,
      );
      final int bortle = SkyBrightness.fromArtificialRatio(
        atlas
            .sample(
              tilePixelLatitude(zoom, t.y, t.py),
              tilePixelLongitude(zoom, t.x, t.px),
            )
            .artificialRatio,
      ).bortle;
      final int argb =
          SkyGlowPalette.colour.bands[SkyGlowBand.ofBortle(bortle).index];
      expect(pixel(rgba, t.px, t.py), <int>[
        (argb >> 16) & 0xFF,
        (argb >> 8) & 0xFF,
        argb & 0xFF,
        255,
      ]);
    }
  });

  test('levelGrid agrees with sample, and marks what it does not cover', () {
    final Float64List lats = Float64List.fromList(<double>[
      75,
      25.0478,
      24.144,
      -59.9,
      -60.1,
      -80,
    ]);
    final Float64List lons = Float64List.fromList(<double>[
      -179.99,
      121.273,
      121.517,
      179.99,
    ]);
    final Int16List levels = atlas.levelGrid(lats, lons);
    for (int y = 0; y < lats.length; y++) {
      for (int x = 0; x < lons.length; x++) {
        final SkyGlowSample s = atlas.sample(lats[y], lons[x]);
        final int level = levels[y * lons.length + x];
        if (s.covered) {
          expect(atlas.ratioForLevel(level), s.artificialRatio);
        } else {
          expect(level, -1);
        }
      }
    }
  });

  test('south of the grid is hatched as no data, not painted as dark', () {
    // Zoom 3, bottom row: about 79° S to 85° S, all below the 60° S edge.
    final Uint8List rgba = renderSkyGlowTile(
      atlas,
      zoom: 3,
      x: 0,
      y: 7,
      palette: SkyGlowPalette.colour,
    );
    final Set<String> colours = <String>{
      for (int px = 0; px < 256; px++) pixel(rgba, px, 100).join(','),
    };
    expect(colours, hasLength(2), reason: 'stripes and gaps');
    final Uint8List dark = renderSkyGlowTile(
      atlas,
      zoom: 8,
      x: 0,
      y: 128,
      palette: SkyGlowPalette.colour,
    );
    expect(colours, isNot(contains(pixel(dark, 0, 0).join(','))));
  });

  test('red-light tiles hold no green or blue, at any brightness', () {
    for (final double brightness in <double>[0.35, 1]) {
      for (final (int zoom, int x, int y) in <(int, int, int)>[
        (2, 3, 1),
        (3, 0, 7),
        (8, 214, 109),
      ]) {
        final Uint8List rgba = renderSkyGlowTile(
          atlas,
          zoom: zoom,
          x: x,
          y: y,
          palette: SkyGlowPalette.red(brightness),
        );
        for (int i = 0; i < rgba.length; i += 4) {
          if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
            fail('green or blue at pixel ${i ~/ 4} of $zoom/$x/$y');
          }
        }
      }
    }
  });

  test('every Bortle class belongs to one band', () {
    expect(
      <SkyGlowBand>[for (int b = 1; b <= 9; b++) SkyGlowBand.ofBortle(b)],
      <SkyGlowBand>[
        SkyGlowBand.class1to2,
        SkyGlowBand.class1to2,
        SkyGlowBand.class3,
        SkyGlowBand.class4,
        SkyGlowBand.class5,
        SkyGlowBand.class6to7,
        SkyGlowBand.class6to7,
        SkyGlowBand.class8to9,
        SkyGlowBand.class8to9,
      ],
    );
  });
}
