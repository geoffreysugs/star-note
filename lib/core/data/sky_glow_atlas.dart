// Light-pollution lookup from the bundled assets/data/skyglow.bin.
//
// The file is built by tool/skyglow/build_skyglow.py from the Falchi et al.
// (2016) World Atlas of Artificial Night Sky Brightness; the byte layout is
// documented there and must match [SkyGlowAtlas.fromBytes]. Tiles are zlib
// streams decoded on first use, so a lookup touches ~10 KB, not the whole map.

import 'dart:io' show ZLibCodec;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../sky/sky_brightness.dart';

/// The bundled light-pollution file is not one this code can read.
class SkyGlowFormatException implements Exception {
  const SkyGlowFormatException(this.message);

  final String message;

  @override
  String toString() => 'SkyGlowFormatException: $message';
}

/// One atlas lookup.
class SkyGlowSample {
  const SkyGlowSample({required this.artificialRatio, required this.covered});

  /// Artificial zenith luminance as a multiple of the natural sky's; the
  /// median over the atlas cell containing the site. 0 = no measurable glow.
  final double artificialRatio;

  /// False north or south of the atlas grid (polar regions), where the value
  /// is assumed, not looked up.
  final bool covered;

  SkyBrightness get brightness =>
      SkyBrightness.fromArtificialRatio(artificialRatio);
}

class SkyGlowAtlas {
  SkyGlowAtlas._(
    this._bytes,
    this.cellsPerDegree,
    this.tileDegrees,
    this.latSouth,
    this.latNorth,
    this._qPerDex,
    this._logRatioAtQ0,
    this._offsets,
  );

  /// Parses the header and tile index; tiles are decoded lazily.
  factory SkyGlowAtlas.fromBytes(Uint8List bytes) {
    if (bytes.length < _headerLength) {
      throw const SkyGlowFormatException('file too short');
    }
    final ByteData d = ByteData.sublistView(bytes);
    if (String.fromCharCodes(bytes, 0, 4) != _magic) {
      throw const SkyGlowFormatException('bad magic');
    }
    final int version = d.getUint16(4, Endian.little);
    if (version != formatVersion) {
      throw SkyGlowFormatException('format $version, app reads $formatVersion');
    }
    final int cpd = d.getUint16(6, Endian.little);
    final int tileDeg = d.getUint16(8, Endian.little);
    final int south = d.getInt16(10, Endian.little);
    final int north = d.getInt16(12, Endian.little);
    final double qPerDex = d.getFloat32(16, Endian.little);
    final double logAtQ0 = d.getFloat32(20, Endian.little);
    final int count = d.getUint32(24, Endian.little);
    if (cpd == 0 ||
        tileDeg == 0 ||
        north <= south ||
        (north - south) % tileDeg != 0 ||
        360 % tileDeg != 0 ||
        count != (north - south) ~/ tileDeg * (360 ~/ tileDeg) ||
        bytes.length < _headerLength + 4 * (count + 1)) {
      throw const SkyGlowFormatException('inconsistent header');
    }
    final Uint32List offsets = Uint32List(count + 1);
    for (int i = 0; i <= count; i++) {
      offsets[i] = d.getUint32(_headerLength + 4 * i, Endian.little);
      if (offsets[i] > bytes.length || (i > 0 && offsets[i] < offsets[i - 1])) {
        throw const SkyGlowFormatException('bad tile index');
      }
    }
    return SkyGlowAtlas._(
      bytes,
      cpd,
      tileDeg,
      south,
      north,
      qPerDex,
      logAtQ0,
      offsets,
    );
  }

  /// Bumped together with FORMAT_VERSION in tool/skyglow/build_skyglow.py.
  static const int formatVersion = 1;
  static const String assetPath = 'assets/data/skyglow.bin';
  static const String _magic = 'SNSG';
  static const int _headerLength = 28;
  static const int _cacheSize = 8;

  final Uint8List _bytes;
  final int cellsPerDegree;
  final int tileDegrees;

  /// Latitude range of the grid, degrees.
  final int latSouth;
  final int latNorth;
  final double _qPerDex;
  final double _logRatioAtQ0;
  final Uint32List _offsets;

  // Recently decoded tiles, most recent last. Lookups cluster around a few
  // sites, so a handful is plenty.
  final Map<int, Uint8List?> _tiles = <int, Uint8List?>{};

  int get _tileCells => tileDegrees * cellsPerDegree;
  int get _tileColumns => 360 ~/ tileDegrees;

  static Future<SkyGlowAtlas> openAsset([AssetBundle? bundle]) async {
    final ByteData data = await (bundle ?? rootBundle).load(assetPath);
    return SkyGlowAtlas.fromBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }

  /// Artificial sky glow at [latitude], [longitude] (degrees, WGS84).
  SkyGlowSample sample(double latitude, double longitude) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 360) {
      throw ArgumentError('invalid position $latitude, $longitude');
    }
    if (latitude < latSouth || latitude > latNorth) {
      // Outside the atlas: polar regions with essentially no settlements.
      return const SkyGlowSample(artificialRatio: 0, covered: false);
    }
    final int rows = (latNorth - latSouth) * cellsPerDegree;
    final int cols = 360 * cellsPerDegree;
    final int row = math.min(
      ((latitude - latSouth) * cellsPerDegree).floor(),
      rows - 1,
    );
    final int col = ((longitude + 180) * cellsPerDegree).floor() % cols;
    final Uint8List? tile = _tile(
      row ~/ _tileCells * _tileColumns + col ~/ _tileCells,
    );
    final int q = tile == null
        ? 0
        : tile[row % _tileCells * _tileCells + col % _tileCells];
    return SkyGlowSample(artificialRatio: _ratio(q), covered: true);
  }

  /// Stored levels for every combination of [latitudes] and [longitudes]
  /// (degrees), row-major in the order given; -1 where the grid has no data.
  /// Turn a level into a ratio with [ratioForLevel].
  ///
  /// Meant for drawing: neighbouring points share a decoded tile, so a
  /// monotonic run of latitudes and longitudes decodes each tile only once.
  Int16List levelGrid(Float64List latitudes, Float64List longitudes) {
    final int cols = 360 * cellsPerDegree;
    final int rows = (latNorth - latSouth) * cellsPerDegree;
    final Int32List columnCells = Int32List(longitudes.length);
    for (int x = 0; x < longitudes.length; x++) {
      columnCells[x] = ((longitudes[x] + 180) * cellsPerDegree).floor() % cols;
    }
    final Int16List out = Int16List(latitudes.length * longitudes.length);
    final Map<int, Uint8List?> band = <int, Uint8List?>{};
    int bandRow = -1;
    for (int y = 0; y < latitudes.length; y++) {
      final double lat = latitudes[y];
      final int offset = y * longitudes.length;
      if (!(lat >= latSouth && lat <= latNorth)) {
        out.fillRange(offset, offset + longitudes.length, -1);
        continue;
      }
      final int row = math.min(
        ((lat - latSouth) * cellsPerDegree).floor(),
        rows - 1,
      );
      if (row ~/ _tileCells != bandRow) {
        bandRow = row ~/ _tileCells;
        band.clear();
      }
      final int inRow = row % _tileCells * _tileCells;
      for (int x = 0; x < columnCells.length; x++) {
        final int column = columnCells[x] ~/ _tileCells;
        final Uint8List? tile = band.putIfAbsent(
          column,
          () => _tile(bandRow * _tileColumns + column),
        );
        out[offset + x] = tile == null
            ? 0
            : tile[inRow + columnCells[x] % _tileCells];
      }
    }
    return out;
  }

  /// Artificial/natural luminance ratio a stored level stands for.
  double ratioForLevel(int level) => _ratio(level);

  double _ratio(int q) =>
      q == 0 ? 0 : math.pow(10, q / _qPerDex + _logRatioAtQ0).toDouble();

  Uint8List? _tile(int index) {
    if (_tiles.containsKey(index)) {
      final Uint8List? hit = _tiles.remove(index);
      return _tiles[index] = hit;
    }
    final int start = _offsets[index];
    final int end = _offsets[index + 1];
    Uint8List? tile;
    if (end > start) {
      final List<int> raw = ZLibCodec().decode(
        Uint8List.sublistView(_bytes, start, end),
      );
      if (raw.length != _tileCells * _tileCells) {
        throw SkyGlowFormatException('tile $index has ${raw.length} bytes');
      }
      tile = Uint8List.fromList(raw);
    }
    if (_tiles.length >= _cacheSize) _tiles.remove(_tiles.keys.first);
    return _tiles[index] = tile;
  }
}
