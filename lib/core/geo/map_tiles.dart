import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/theme/palette.dart';
import 'place_search.dart';
import 'tile_cache.dart';

/// Coordinates chosen on the map, normalized to standard WGS84 bounds.
@immutable
class PickedCoordinates {
  const PickedCoordinates({
    required this.latitudeDeg,
    required this.longitudeDeg,
  });

  final double latitudeDeg;
  final double longitudeDeg;

  @override
  bool operator ==(Object other) =>
      other is PickedCoordinates &&
      other.latitudeDeg == latitudeDeg &&
      other.longitudeDeg == longitudeDeg;

  @override
  int get hashCode => Object.hash(latitudeDeg, longitudeDeg);

  @override
  String toString() =>
      'PickedCoordinates(lat: $latitudeDeg, lon: $longitudeDeg)';
}

/// Configuration following OpenStreetMap's Tile Usage Policy
/// (https://operations.osmfoundation.org/policies/tiles/).
///
/// - Uses the single canonical HTTPS host (no deprecated `{s}` subdomains).
/// - Sends a clear application User-Agent rather than a generic library string.
/// - Caches tiles on disk following HTTP `Cache-Control` / `Expires` / `ETag`
///   headers and aborts stale in-flight requests.
/// - Respects zoom limits (2..19, native max 19) and disables prefetching pan
///   buffers (`panBuffer = 0`).
abstract final class OsmTilePolicy {
  /// Standard OSM raster tile endpoint.
  static const String urlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Application package identifier passed to [TileLayer.userAgentPackageName].
  static const String packageName = 'io.starnote';

  /// Identifying User-Agent shared with Nominatim requests; carries no user
  /// data.
  static const String userAgent = NominatimPlaceSearch.defaultUserAgent;

  static const double minZoom = 2;
  static const double maxZoom = 19;
  static const int maxNativeZoom = 19;

  /// Do not prefetch tiles outside the visible viewport.
  static const int panBuffer = 0;

  /// Creates a fresh [CachedNetworkTileProvider] carrying the required
  /// User-Agent, HTTP disk cache (when [cacheDirectory] is provided), and
  /// request cancellation support.
  ///
  /// [TileLayer] disposes its provider when unmounted, so each map instance
  /// must receive its own provider rather than sharing one.
  static TileProvider defaultTileProvider({Directory? cacheDirectory}) =>
      CachedNetworkTileProvider(
        headers: <String, String>{'User-Agent': userAgent},
        cacheDirectory: cacheDirectory,
      );
}

/// Normalizes a map tap position into valid WGS84 degrees rounded to 5 decimal
/// places (~1.1 m at the equator), wrapping longitudes across the antimeridian.
PickedCoordinates normalizeMapCoordinates(
  double latitudeDeg,
  double longitudeDeg,
) {
  final double clampedLat = latitudeDeg.clamp(-90.0, 90.0);
  double wrappedLon = ((longitudeDeg + 180.0) % 360.0 + 360.0) % 360.0 - 180.0;
  // Preserve +180° when the input was +180° (or an odd multiple like +540°).
  if (wrappedLon == -180.0 && longitudeDeg > 0) {
    wrappedLon = 180.0;
  }
  return PickedCoordinates(
    latitudeDeg: _round5(clampedLat),
    longitudeDeg: _round5(wrappedLon),
  );
}

double _round5(double value) {
  final double r = (value * 100000).roundToDouble() / 100000;
  return r == 0 ? 0.0 : r;
}

/// 4x5 color matrix applied to raster map tiles for [appearance], or null when
/// tiles should be drawn unmodified (daylight paper theme).
///
/// - [Appearance.night]: inverted and dimmed into a low-glare warm ink palette
///   so bright OSM road maps do not spoil night vision.
/// - [Appearance.red]: inverted luminance mapped strictly onto the red channel
///   with zero green and zero blue output, matching DESIGN.md's red-light rule.
List<double>? mapTileColorMatrix(
  Appearance appearance, {
  double redBrightness = Palette.maxRedBrightness,
}) {
  switch (appearance) {
    case Appearance.day:
      return null;
    case Appearance.night:
      // Invert and compress brightness so white land maps to near-ink
      // (#1B1F22) and dark roads/labels map to warm paper-dim (#CEC7B8).
      return const <double>[
        -0.702,
        0,
        0,
        0,
        206,
        0,
        -0.659,
        0,
        0,
        199,
        0,
        0,
        -0.588,
        0,
        184,
        0,
        0,
        0,
        1,
        0,
      ];
    case Appearance.red:
      // Compute inverted Rec.709 luminance into R only, scaled by
      // redBrightness; G and B rows are all zero so no green or blue light can
      // ever be emitted by a map tile.
      final double b = redBrightness.isFinite
          ? redBrightness.clamp(
              Palette.minRedBrightness,
              Palette.maxRedBrightness,
            )
          : Palette.maxRedBrightness;
      return <double>[
        -0.1913 * b,
        -0.6437 * b,
        -0.0650 * b,
        0,
        230 * b,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ];
  }
}

/// Builds a [ColorFilter] for raster tiles under [appearance], or null for day.
ColorFilter? mapTileColorFilter(
  Appearance appearance, {
  double redBrightness = Palette.maxRedBrightness,
}) {
  final List<double>? matrix = mapTileColorMatrix(
    appearance,
    redBrightness: redBrightness,
  );
  return matrix == null ? null : ColorFilter.matrix(matrix);
}

/// Evaluates a 4x5 [ColorFilter.matrix] on an 8-bit RGB colour (0..255),
/// returning clamped (r, g, b) values. Exposed for testing colour guarantees.
({int r, int g, int b}) applyColorMatrix(
  List<double> matrix,
  int r,
  int g,
  int b, {
  int a = 255,
}) {
  int channel(int row) {
    final int o = row * 5;
    final double v =
        matrix[o] * r +
        matrix[o + 1] * g +
        matrix[o + 2] * b +
        matrix[o + 3] * a +
        matrix[o + 4];
    return math.max(0, math.min(255, v.round()));
  }

  return (r: channel(0), g: channel(1), b: channel(2));
}
