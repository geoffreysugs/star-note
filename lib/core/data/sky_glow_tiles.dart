// Draws the light-pollution grid as Web Mercator map tiles. Pure computation:
// no Flutter imports, so it can run on another isolate.

import 'dart:math' as math;
import 'dart:typed_data';

import '../sky/sky_brightness.dart';
import 'sky_glow_atlas.dart';

/// Edge length of a rendered tile in pixels.
const int kSkyGlowTileSize = 256;

/// Deepest tile zoom worth rendering: the atlas has 3' cells, already about
/// nine pixels wide at this zoom. Closer views stretch these tiles.
const int kSkyGlowMaxNativeZoom = 8;

/// One entry of the map legend: a run of Bortle classes drawn alike.
enum SkyGlowBand {
  class1to2(1, 2),
  class3(3, 3),
  class4(4, 4),
  class5(5, 5),
  class6to7(6, 7),
  class8to9(8, 9);

  const SkyGlowBand(this.lowestBortle, this.highestBortle);

  final int lowestBortle;
  final int highestBortle;

  static SkyGlowBand ofBortle(int bortle) =>
      values.firstWhere((SkyGlowBand b) => bortle <= b.highestBortle);
}

/// Colours of one overlay, as opaque 0xAARRGGBB. The map layer as a whole is
/// made see-through; see-through tiles would darken wherever a tile from
/// another zoom level is still underneath.
class SkyGlowPalette {
  const SkyGlowPalette({
    required this.bands,
    required this.hatch,
    required this.hatchGap,
  });

  /// The same order in red only, scaled by the red-light [brightness].
  factory SkyGlowPalette.red(double brightness) {
    int red(int level) =>
        0xFF000000 | (level * brightness).round().clamp(0, 255) << 16;
    return SkyGlowPalette(
      bands: <int>[
        red(0x14),
        red(0x38),
        red(0x60),
        red(0x8C),
        red(0xBE),
        red(0xFA),
      ],
      hatch: red(0x8B),
      hatchGap: red(0x26),
    );
  }

  /// One colour per [SkyGlowBand], darkest sky first.
  final List<int> bands;

  /// Stripes and the space between them where the grid has no data, so that
  /// "unknown" never looks like a dark sky.
  final int hatch;
  final int hatchGap;

  /// Darker means a darker sky. A single warm hue whose brightness rises with
  /// every class, so the order survives greyscale and colour blindness.
  static const SkyGlowPalette colour = SkyGlowPalette(
    bands: <int>[
      0xFF140F0C,
      0xFF402A18,
      0xFF6E4A1E,
      0xFF9F6E28,
      0xFFD0903C,
      0xFFF8DC9C,
    ],
    hatch: 0xFF8A8579,
    hatchGap: 0xFF34322E,
  );

  @override
  bool operator ==(Object other) =>
      other is SkyGlowPalette &&
      other.hatch == hatch &&
      other.hatchGap == hatchGap &&
      _listEquals(other.bands, bands);

  @override
  int get hashCode => Object.hash(Object.hashAll(bands), hatch, hatchGap);

  static bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Longitude of the centre of pixel column [px] in tile column [x] at [zoom].
double tilePixelLongitude(
  int zoom,
  int x,
  int px, [
  int size = kSkyGlowTileSize,
]) => (x + (px + 0.5) / size) / (1 << zoom) * 360 - 180;

/// Latitude of the centre of pixel row [py] in tile row [y] at [zoom], inverse
/// Web Mercator (EPSG:3857).
double tilePixelLatitude(
  int zoom,
  int y,
  int py, [
  int size = kSkyGlowTileSize,
]) {
  final double n = math.pi * (1 - 2 * (y + (py + 0.5) / size) / (1 << zoom));
  return math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi;
}

/// Opaque RGBA pixels of map tile [zoom]/[x]/[y].
Uint8List renderSkyGlowTile(
  SkyGlowAtlas atlas, {
  required int zoom,
  required int x,
  required int y,
  required SkyGlowPalette palette,
  int size = kSkyGlowTileSize,
}) {
  final Float64List latitudes = Float64List(size);
  final Float64List longitudes = Float64List(size);
  for (int i = 0; i < size; i++) {
    latitudes[i] = tilePixelLatitude(zoom, y, i, size);
    longitudes[i] = tilePixelLongitude(zoom, x, i, size);
  }
  final Int16List levels = atlas.levelGrid(latitudes, longitudes);
  final Uint32List byLevel = Uint32List(256);
  for (int level = 0; level < 256; level++) {
    final int bortle = SkyBrightness.fromArtificialRatio(
      atlas.ratioForLevel(level),
    ).bortle;
    byLevel[level] = _rgba(palette.bands[SkyGlowBand.ofBortle(bortle).index]);
  }
  final int hatch = _rgba(palette.hatch);
  final int hatchGap = _rgba(palette.hatchGap);
  final ByteData out = ByteData(size * size * 4);
  for (int py = 0; py < size; py++) {
    for (int px = 0; px < size; px++) {
      final int i = py * size + px;
      final int level = levels[i];
      out.setUint32(
        i * 4,
        level >= 0 ? byLevel[level] : ((px + py) % 16 < 3 ? hatch : hatchGap),
      );
    }
  }
  return out.buffer.asUint8List();
}

/// 0xAARRGGBB to big-endian R, G, B, A.
int _rgba(int argb) => (argb << 8 | argb >>> 24) & 0xFFFFFFFF;
