import 'dart:convert' show ascii;
import 'dart:typed_data';

/// Offline lookup from coordinates to an IANA time zone id.
///
/// Reads `assets/geo/timezones.bin`, built by `tool/geo/build_tz_grid.py`
/// from timezone-boundary-builder (ODbL, see `assets/geo/ATTRIBUTION.md`).
/// The file is a quadtree over 7.5° root tiles; near a border the answer is
/// exact to one leaf (7.5° / 2^depth, about 1.6 km at depth 9). Open sea
/// resolves to the nautical zone for the longitude (`Etc/GMT±N`).
class TimeZoneGrid {
  TimeZoneGrid._(this.release, this.depth, this.zones, this._nodes);

  /// Parses the file produced by the build script.
  ///
  /// Throws [FormatException] if [bytes] is not a version-1 grid.
  factory TimeZoneGrid.parse(Uint8List bytes) {
    final ByteData data = ByteData.sublistView(bytes);
    int pos = 0;

    void need(int n) {
      if (pos + n > bytes.length) {
        throw const FormatException('time zone grid is truncated');
      }
    }

    String shortString() {
      need(1);
      final int length = bytes[pos];
      pos += 1;
      need(length);
      final String s = ascii.decode(bytes.sublist(pos, pos + length));
      pos += length;
      return s;
    }

    need(8);
    if (ascii.decode(bytes.sublist(0, 4), allowInvalid: true) != 'SNTZ') {
      throw const FormatException('not a time zone grid');
    }
    final int version = data.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('unsupported time zone grid version $version');
    }
    final int depth = data.getUint16(6, Endian.little);
    pos = 8;
    final String release = shortString();
    need(2);
    final int zoneCount = data.getUint16(pos, Endian.little);
    pos += 2;
    final List<String> zones = <String>[
      for (int i = 0; i < zoneCount; i++) shortString(),
    ];
    pos += (4 - pos % 4) % 4;
    need(4);
    final int nodeCount = data.getUint32(pos, Endian.little);
    pos += 4;
    need(nodeCount * 4);
    if (nodeCount < _cols * _rows) {
      throw const FormatException('time zone grid has no root tiles');
    }
    final Uint32List nodes = Uint32List(nodeCount);
    for (int i = 0; i < nodeCount; i++) {
      final int v = data.getUint32(pos + i * 4, Endian.little);
      final bool bad = (v & _leaf) != 0
          ? (v & 0xFFFF) != _ocean && (v & 0xFFFF) >= zoneCount
          : v <= i || v + 3 >= nodeCount;
      if (bad) {
        throw FormatException('time zone grid node $i is invalid');
      }
      nodes[i] = v;
    }
    return TimeZoneGrid._(
      release,
      depth,
      List<String>.unmodifiable(zones),
      nodes,
    );
  }

  static const int _cols = 48;
  static const int _rows = 24;
  static const double _tileDeg = 7.5;
  static const int _leaf = 0x80000000;
  static const int _ocean = 0xFFFF;

  /// timezone-boundary-builder release the grid was built from, e.g. `2026f`.
  final String release;

  /// Maximum quadtree depth below a root tile.
  final int depth;

  /// Every zone id that can appear on land, sorted.
  final List<String> zones;

  final Uint32List _nodes;

  /// IANA zone id at the given point. Latitude is clamped to ±90°, longitude
  /// is wrapped into [−180°, 180°).
  String zoneAt({required double latitudeDeg, required double longitudeDeg}) {
    if (!latitudeDeg.isFinite || !longitudeDeg.isFinite) {
      throw ArgumentError('coordinates must be finite');
    }
    final double lon = _wrapLongitude(longitudeDeg);
    final double lat = latitudeDeg.clamp(-90.0, 90.0);

    double fx = (lon + 180) / _tileDeg;
    double fy = (90 - lat) / _tileDeg;
    final int col = fx.floor().clamp(0, _cols - 1);
    final int row = fy.floor().clamp(0, _rows - 1);
    // Position inside the tile, in [0, 1].
    fx -= col;
    fy -= row;

    int node = _nodes[row * _cols + col];
    while (node & _leaf == 0) {
      fx *= 2;
      fy *= 2;
      int quadrant = 0;
      if (fx >= 1) {
        quadrant += 1;
        fx -= 1;
      }
      if (fy >= 1) {
        quadrant += 2;
        fy -= 1;
      }
      node = _nodes[node + quadrant];
    }
    final int zone = node & 0xFFFF;
    return zone == _ocean ? nauticalZone(lon) : zones[zone];
  }

  /// Nautical time zone for open sea: whole hours from the longitude, in the
  /// tz database's inverted-sign naming (UTC+9 is `Etc/GMT-9`).
  static String nauticalZone(double longitudeDeg) {
    final int hours = (_wrapLongitude(longitudeDeg) / 15).round();
    if (hours == 0) {
      return 'Etc/GMT';
    }
    return hours > 0 ? 'Etc/GMT-$hours' : 'Etc/GMT+${-hours}';
  }

  static double _wrapLongitude(double lon) {
    final double w = (lon + 180) % 360 - 180;
    return w;
  }
}
