// The light-pollution reader must decode the format build_skyglow.py writes,
// and the bundled grid must agree with the full-resolution Falchi atlas at
// known sites (test/fixtures/skyglow_reference.json, written by the same
// script) and with independently measured dark and bright sites.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/data/sky_glow_atlas.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

/// Writes a grid in the skyglow.bin layout. [cells] maps (row from south,
/// column from 180°W) to a quantized value; every other cell is 0.
Uint8List _encode({
  required int cpd,
  required int tileDeg,
  required int south,
  required int north,
  Map<(int, int), int> cells = const <(int, int), int>{},
  int version = SkyGlowAtlas.formatVersion,
}) {
  final int n = tileDeg * cpd;
  final int tileRows = (north - south) ~/ tileDeg;
  final int tileCols = 360 ~/ tileDeg;
  final List<List<int>> payloads = <List<int>>[];
  for (int tr = 0; tr < tileRows; tr++) {
    for (int tc = 0; tc < tileCols; tc++) {
      final Uint8List tile = Uint8List(n * n);
      bool any = false;
      cells.forEach(((int, int) rc, int q) {
        final (int r, int c) = rc;
        if (r ~/ n == tr && c ~/ n == tc) {
          tile[r % n * n + c % n] = q;
          any = true;
        }
      });
      payloads.add(any ? ZLibCodec().encode(tile) : <int>[]);
    }
  }
  final int count = payloads.length;
  final BytesBuilder out = BytesBuilder();
  final ByteData h = ByteData(28 + 4 * (count + 1));
  h.setUint8(0, 0x53); // S
  h.setUint8(1, 0x4e); // N
  h.setUint8(2, 0x53); // S
  h.setUint8(3, 0x47); // G
  h.setUint16(4, version, Endian.little);
  h.setUint16(6, cpd, Endian.little);
  h.setUint16(8, tileDeg, Endian.little);
  h.setInt16(10, south, Endian.little);
  h.setInt16(12, north, Endian.little);
  h.setFloat32(16, 40, Endian.little);
  h.setFloat32(20, -3, Endian.little);
  h.setUint32(24, count, Endian.little);
  int offset = h.lengthInBytes;
  for (int i = 0; i <= count; i++) {
    h.setUint32(28 + 4 * i, offset, Endian.little);
    if (i < count) offset += payloads[i].length;
  }
  out.add(h.buffer.asUint8List());
  for (final List<int> p in payloads) {
    out.add(p);
  }
  return out.toBytes();
}

void main() {
  group('reader', () {
    // 2 cells per degree, 10° tiles, grid from 60°S to 80°N.
    final SkyGlowAtlas atlas = SkyGlowAtlas.fromBytes(
      _encode(
        cpd: 2,
        tileDeg: 10,
        south: -60,
        north: 80,
        cells: <(int, int), int>{
          // 25.0..25.5°N, 121.5..122.0°E
          (170, 603): 200,
          // 60.0..59.5°S, 180.0..179.5°W (first cell of the file)
          (0, 0): 1,
          // 79.5..80.0°N, 179.5..180.0°E (last cell)
          (279, 719): 255,
        },
      ),
    );

    test('decodes a cell to its ratio', () {
      final SkyGlowSample s = atlas.sample(25.2, 121.7);
      expect(s.covered, isTrue);
      expect(s.artificialRatio, closeTo(math.pow(10, 200 / 40 - 3), 1e-6));
      expect(
        s.brightness.mpsas,
        closeTo(22 - 2.5 * math.log(101) / math.ln10, 1e-9),
      );
    });

    test('cell edges belong to the cell north / east of them', () {
      expect(atlas.sample(25.0, 121.5).artificialRatio, greaterThan(0));
      expect(atlas.sample(24.999, 121.7).artificialRatio, 0);
      expect(atlas.sample(25.5, 121.7).artificialRatio, 0);
      expect(atlas.sample(25.2, 122.0).artificialRatio, 0);
    });

    test('q = 0 and empty tiles mean no glow', () {
      expect(atlas.sample(0, 0).artificialRatio, 0);
      expect(atlas.sample(0, 0).covered, isTrue);
    });

    test('lowest and highest codes', () {
      expect(
        atlas.sample(-59.9, -179.9).artificialRatio,
        closeTo(1.0592e-3, 1e-7),
      );
      expect(atlas.sample(79.9, 179.9).artificialRatio, closeTo(2371.37, 0.01));
    });

    test('grid edges are inclusive; outside is uncovered and dark', () {
      expect(atlas.sample(-60, -179.9).artificialRatio, greaterThan(0));
      expect(atlas.sample(80, 179.9).artificialRatio, greaterThan(0));
      final SkyGlowSample polar = atlas.sample(-75, 0);
      expect(polar.covered, isFalse);
      expect(polar.artificialRatio, 0);
      expect(atlas.sample(85, 0).covered, isFalse);
    });

    test('longitude wraps around the antimeridian', () {
      final double v = atlas.sample(25.2, 121.7).artificialRatio;
      expect(atlas.sample(25.2, 121.7 - 360).artificialRatio, v);
      expect(atlas.sample(-59.9, 180.0).artificialRatio, greaterThan(0));
      expect(atlas.sample(-59.9, 180.1 + 0.0).artificialRatio, greaterThan(0));
      expect(
        atlas.sample(79.9, -180.1).artificialRatio,
        closeTo(2371.37, 0.01),
      );
    });

    test('rejects invalid positions', () {
      expect(() => atlas.sample(double.nan, 0), throwsArgumentError);
      expect(() => atlas.sample(91, 0), throwsArgumentError);
      expect(() => atlas.sample(0, double.infinity), throwsArgumentError);
    });

    test('repeated lookups across many tiles stay consistent', () {
      for (int i = 0; i < 3; i++) {
        for (int lon = -175; lon < 180; lon += 10) {
          expect(atlas.sample(0, lon.toDouble()).artificialRatio, 0);
        }
        expect(atlas.sample(25.2, 121.7).artificialRatio, greaterThan(0));
      }
    });
  });

  group('format checks', () {
    Uint8List good() => _encode(cpd: 2, tileDeg: 10, south: -60, north: 80);

    test('accepts a well-formed file', () {
      expect(() => SkyGlowAtlas.fromBytes(good()), returnsNormally);
    });

    test('rejects another format version', () {
      expect(
        () => SkyGlowAtlas.fromBytes(
          _encode(cpd: 2, tileDeg: 10, south: -60, north: 80, version: 2),
        ),
        throwsA(isA<SkyGlowFormatException>()),
      );
    });

    test('rejects bad magic, truncation and broken offsets', () {
      final Uint8List magic = good()..[0] = 0x58;
      expect(
        () => SkyGlowAtlas.fromBytes(magic),
        throwsA(isA<SkyGlowFormatException>()),
      );
      expect(
        () => SkyGlowAtlas.fromBytes(Uint8List.sublistView(good(), 0, 40)),
        throwsA(isA<SkyGlowFormatException>()),
      );
      final Uint8List offsets = good();
      ByteData.sublistView(offsets).setUint32(28 + 4, 0xffffff, Endian.little);
      expect(
        () => SkyGlowAtlas.fromBytes(offsets),
        throwsA(isA<SkyGlowFormatException>()),
      );
    });
  });

  group('bundled atlas', () {
    final SkyGlowAtlas atlas = SkyGlowAtlas.fromBytes(
      File(SkyGlowAtlas.assetPath).readAsBytesSync(),
    );
    final Map<String, Object?> ref = jsonDecode(
      File('test/fixtures/skyglow_reference.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final List<Map<String, Object?>> sites = (ref['sites']! as List<Object?>)
        .cast<Map<String, Object?>>();
    Map<String, Object?> site(String id) =>
        sites.firstWhere((Map<String, Object?> s) => s['site'] == id);
    SkyBrightness at(String id) {
      final Map<String, Object?> s = site(id);
      return atlas
          .sample((s['lat']! as num).toDouble(), (s['lon']! as num).toDouble())
          .brightness;
    }

    test('header matches the build settings', () {
      expect(atlas.cellsPerDegree, ref['cellsPerDegree']);
      expect(atlas.latSouth, -60);
      expect(atlas.latNorth, 90);
    });

    test('natural level matches the build script', () {
      expect(
        SkyBrightness.mpsasToMcd(SkyBrightness.naturalMpsas),
        closeTo((ref['naturalMcd']! as num).toDouble(), 1e-12),
      );
    });

    for (final Map<String, Object?> s in sites) {
      final String id = s['site']! as String;
      test('$id reads the cell value the build wrote', () {
        final SkyGlowSample got = atlas.sample(
          (s['lat']! as num).toDouble(),
          (s['lon']! as num).toDouble(),
        );
        expect(got.covered, isTrue);
        expect(
          got.artificialRatio,
          closeTo((s['cellRatio']! as num).toDouble(), 1e-6),
        );
      });

      test('$id cell is within 0.5 mag of the full-resolution atlas', () {
        // The median over a 3' cell blurs city cores, but must stay close to
        // the 30" pixel at the site itself.
        final double cell = SkyBrightness.fromArtificialRatio(
          (s['cellRatio']! as num).toDouble(),
        ).mpsas;
        final double pixel = SkyBrightness.fromArtificialRatio(
          (s['atlasRatio']! as num).toDouble(),
        ).mpsas;
        expect(cell, closeTo(pixel, 0.5));
      });
    }

    // Independent checks against what observers report for these sites.
    test('Taipei city centre is a Bortle 8–9 sky', () {
      expect(at('taipei_main_station').bortle, greaterThanOrEqualTo(8));
    });

    test('Hong Kong (Mong Kok) is a Bortle 8–9 sky', () {
      expect(at('hong_kong_mong_kok').bortle, greaterThanOrEqualTo(8));
    });

    test('Hehuanshan dark sky park is a dark rural sky (Bortle ≤ 3)', () {
      // IDA-certified International Dark Sky Park (2019).
      final SkyBrightness s = at('hehuanshan_dark_sky_park');
      expect(s.bortle, lessThanOrEqualTo(3));
      expect(s.mpsas, greaterThan(21.4));
    });

    test('Mauna Kea and Paranal are pristine (Bortle 1–2)', () {
      expect(at('mauna_kea_summit').bortle, lessThanOrEqualTo(2));
      expect(at('cerro_paranal').bortle, 1);
    });

    test('open ocean has no artificial glow', () {
      expect(at('pacific_ocean').artificialRatio, 0);
    });
  });
}
