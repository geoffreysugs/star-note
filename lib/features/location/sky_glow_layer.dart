import 'dart:async';
import 'dart:collection';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/sky_glow_atlas.dart';
import '../../core/data/sky_glow_tiles.dart';
import '../../core/geo/map_tiles.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';

/// Produces the pixels of light-pollution tiles. Tests inject a synchronous one.
abstract interface class SkyGlowTileSource {
  Future<Uint8List> render(int zoom, int x, int y, SkyGlowPalette palette);

  /// The value at one point, to state in words what the colour shows.
  SkyGlowSample sample(double latitudeDeg, double longitudeDeg);
}

/// Renders from the bundled atlas on a short-lived isolate per tile, at most
/// two at a time, so decoding never blocks panning.
class IsolateSkyGlowTileSource implements SkyGlowTileSource {
  IsolateSkyGlowTileSource(this._bytes, this._atlas);

  /// Reads and checks the bundled file.
  static Future<SkyGlowTileSource> openAsset() async {
    final ByteData data = await rootBundle.load(SkyGlowAtlas.assetPath);
    final Uint8List bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    // Parsed here to fail now rather than tile by tile.
    return IsolateSkyGlowTileSource(bytes, SkyGlowAtlas.fromBytes(bytes));
  }

  static const int _concurrency = 2;

  final Uint8List _bytes;
  final SkyGlowAtlas _atlas;
  final Queue<Completer<void>> _waiting = Queue<Completer<void>>();
  int _running = 0;

  @override
  SkyGlowSample sample(double latitudeDeg, double longitudeDeg) =>
      _atlas.sample(latitudeDeg, longitudeDeg);

  @override
  Future<Uint8List> render(
    int zoom,
    int x,
    int y,
    SkyGlowPalette palette,
  ) async {
    if (_running >= _concurrency) {
      final Completer<void> turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    } else {
      _running++;
    }
    try {
      return await _renderOnIsolate(_bytes, zoom, x, y, palette);
    } finally {
      if (_waiting.isEmpty) {
        _running--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }
}

// Top level so the closure sent to the isolate captures only these values.
Future<Uint8List> _renderOnIsolate(
  Uint8List bytes,
  int zoom,
  int x,
  int y,
  SkyGlowPalette palette,
) => Isolate.run(
  () => renderSkyGlowTile(
    SkyGlowAtlas.fromBytes(bytes),
    zoom: zoom,
    x: x,
    y: y,
    palette: palette,
  ),
);

/// A tile image; equal keys share Flutter's image cache, so panning back to an
/// area does not render it again.
@immutable
class SkyGlowTileImage extends ImageProvider<SkyGlowTileImage> {
  const SkyGlowTileImage(this.source, this.zoom, this.x, this.y, this.palette);

  final SkyGlowTileSource source;
  final int zoom;
  final int x;
  final int y;
  final SkyGlowPalette palette;

  @override
  Future<SkyGlowTileImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<SkyGlowTileImage>(this);

  @override
  ImageStreamCompleter loadImage(
    SkyGlowTileImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_load());

  Future<ImageInfo> _load() async {
    final Uint8List pixels = await source.render(zoom, x, y, palette);
    final Completer<ui.Image> image = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      kSkyGlowTileSize,
      kSkyGlowTileSize,
      ui.PixelFormat.rgba8888,
      image.complete,
    );
    return ImageInfo(image: await image.future);
  }

  @override
  bool operator ==(Object other) =>
      other is SkyGlowTileImage &&
      other.source == source &&
      other.zoom == zoom &&
      other.x == x &&
      other.y == y &&
      other.palette == palette;

  @override
  int get hashCode => Object.hash(source, zoom, x, y, palette);
}

class _SkyGlowTileProvider extends TileProvider {
  _SkyGlowTileProvider(this.source, this.palette);

  final SkyGlowTileSource source;
  final SkyGlowPalette palette;

  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) {
    final int n = 1 << coordinates.z;
    return SkyGlowTileImage(
      source,
      coordinates.z,
      coordinates.x % n,
      coordinates.y,
      palette,
    );
  }
}

/// The overlay colours for [sn]: red only in red-light mode.
SkyGlowPalette skyGlowPaletteFor(StarNoteTheme sn) =>
    sn.appearance == Appearance.red
    ? SkyGlowPalette.red(sn.redBrightness)
    : SkyGlowPalette.colour;

/// How much of the map the overlay hides.
const double _opacity = 0.62;

/// The overlay itself. Only tiles in view are requested.
class SkyGlowLayer extends StatelessWidget {
  const SkyGlowLayer({super.key, required this.source});

  final SkyGlowTileSource source;

  @override
  Widget build(BuildContext context) {
    final SkyGlowPalette palette = skyGlowPaletteFor(StarNoteTheme.of(context));
    return Opacity(
      opacity: _opacity,
      child: TileLayer(
        // Tiles on screen keep their old colours unless the layer is new.
        key: ValueKey<SkyGlowPalette>(palette),
        tileProvider: _SkyGlowTileProvider(source, palette),
        maxNativeZoom: kSkyGlowMaxNativeZoom,
        minZoom: OsmTilePolicy.minZoom,
        maxZoom: OsmTilePolicy.maxZoom,
        panBuffer: 0,
      ),
    );
  }
}

/// Bortle legend and the atlas credit, shown over the map with the overlay.
class SkyGlowLegend extends StatelessWidget {
  const SkyGlowLegend({super.key, this.failed = false});

  /// The bundled grid could not be read.
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final SkyGlowPalette colours = skyGlowPaletteFor(sn);
    final TextStyle? small = text.bodySmall?.copyWith(color: p.muted);

    // As it looks on the map, not the raw tile colour.
    Color shown(int argb) =>
        Color.alphaBlend(Color(argb).withValues(alpha: _opacity), p.background);

    Widget entry(String label, int argb, {bool hatched = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        CustomPaint(
          size: const Size(14, 14),
          painter: _SwatchPainter(
            fill: shown(hatched ? colours.hatchGap : argb),
            stripe: hatched ? shown(argb) : null,
            border: p.muted,
          ),
        ),
        const SizedBox(width: 4),
        Flexible(child: Text(label, style: sn.figures(size: 12))),
      ],
    );

    return DecoratedBox(
      key: const ValueKey<String>('skyGlowLegend'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: failed
            ? Text(
                l10n.mapSkyGlowFailed,
                style: text.bodySmall?.copyWith(color: p.signal),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(l10n.mapSkyGlowLegendTitle, style: small),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final SkyGlowBand band in SkyGlowBand.values)
                        entry(
                          band.lowestBortle == band.highestBortle
                              ? '${band.lowestBortle}'
                              : '${band.lowestBortle}–${band.highestBortle}',
                          colours.bands[band.index],
                        ),
                      entry(
                        l10n.mapSkyGlowNoData,
                        colours.hatch,
                        hatched: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(l10n.mapSkyGlowCredit, style: small),
                ],
              ),
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter({
    required this.fill,
    required this.stripe,
    required this.border,
  });

  final Color fill;
  final Color? stripe;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = fill);
    final Color? stripes = stripe;
    if (stripes != null) {
      canvas.save();
      canvas.clipRect(rect);
      final Paint line = Paint()
        ..color = stripes
        ..strokeWidth = 1.5;
      for (double d = 3; d < size.width * 2; d += 5) {
        canvas.drawLine(
          Offset(d, 0),
          Offset(d - size.height, size.height),
          line,
        );
      }
      canvas.restore();
    }
    canvas.drawRect(
      rect.deflate(0.5),
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) =>
      old.fill != fill || old.stripe != stripe || old.border != border;
}
