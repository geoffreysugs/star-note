import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/sky_glow_atlas.dart';
import '../../core/geo/map_tiles.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_grid.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'map_layer_controller.dart';
import 'site_controller.dart';
import 'sky_glow_layer.dart';

/// Lets the user tap an OpenStreetMap view to choose observing coordinates.
///
/// Returns the chosen [PickedCoordinates], or null if the user leaves without
/// confirming.
class MapPickerPage extends StatefulWidget {
  const MapPickerPage({
    super.key,
    this.initialLatitudeDeg,
    this.initialLongitudeDeg,
  });

  final double? initialLatitudeDeg;
  final double? initialLongitudeDeg;

  @override
  State<MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<MapPickerPage> {
  static const LatLng _worldCenter = LatLng(20, 0);
  static const double _worldZoom = 2;
  static const double _siteZoom = 10;
  static const double _pickedZoom = 13;

  final MapController _mapController = MapController();

  PickedCoordinates? _picked;
  TimeZoneGrid? _grid;
  TileProvider? _tileProvider;
  late MapLayerController _layers;

  /// Only when no scope provides one (the choice then lasts for this page).
  MapLayerController? _ownLayers;
  late LatLng _initialCenter;
  late double _initialZoom;
  bool _initialized = false;
  bool _tileError = false;

  @override
  void initState() {
    super.initState();
    final double? lat = widget.initialLatitudeDeg;
    final double? lon = widget.initialLongitudeDeg;
    if (lat != null && lon != null) {
      _picked = normalizeMapCoordinates(lat, lon);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final LocationScope scope = LocationScope.of(context);
      _tileProvider =
          scope.mapTileProviderBuilder?.call() ??
          OsmTilePolicy.defaultTileProvider();
      _layers = scope.mapLayers ?? (_ownLayers = MapLayerController());
      _layers.addListener(_onLayersChanged);
      unawaited(_layers.load());
      final PickedCoordinates? picked = _picked;
      final ObservingSite? currentSite = scope.sites.value.selected;
      if (picked != null) {
        _initialCenter = LatLng(picked.latitudeDeg, picked.longitudeDeg);
        _initialZoom = _pickedZoom;
      } else if (currentSite != null) {
        _initialCenter = LatLng(
          currentSite.latitudeDeg,
          currentSite.longitudeDeg,
        );
        _initialZoom = _siteZoom;
      } else {
        _initialCenter = _worldCenter;
        _initialZoom = _worldZoom;
      }
      unawaited(
        scope.timeZones.grid.then((TimeZoneGrid g) {
          if (mounted) {
            setState(() => _grid = g);
          }
        }),
      );
    }
  }

  @override
  void dispose() {
    _layers.removeListener(_onLayersChanged);
    _ownLayers?.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onLayersChanged() => setState(() {});

  void _onTap(TapPosition _, LatLng point) {
    setState(() {
      _picked = normalizeMapCoordinates(point.latitude, point.longitude);
    });
  }

  void _zoomBy(double delta) {
    final MapCamera camera = _mapController.camera;
    final double next = (camera.zoom + delta).clamp(
      OsmTilePolicy.minZoom,
      OsmTilePolicy.maxZoom,
    );
    _mapController.move(camera.center, next);
  }

  void _recenterOnPicked() {
    final PickedCoordinates? picked = _picked;
    if (picked == null) {
      return;
    }
    final double zoom = math.max(_mapController.camera.zoom, _siteZoom);
    _mapController.move(
      LatLng(picked.latitudeDeg, picked.longitudeDeg),
      zoom.clamp(OsmTilePolicy.minZoom, OsmTilePolicy.maxZoom),
    );
  }

  void _onTileError(TileImage _, Object _, StackTrace? _) {
    if (_tileError || !mounted) {
      return;
    }
    scheduleMicrotask(() {
      if (mounted && !_tileError) {
        setState(() => _tileError = true);
      }
    });
  }

  String? get _zoneLabel {
    final PickedCoordinates? picked = _picked;
    final TimeZoneGrid? grid = _grid;
    if (picked == null || grid == null) {
      return null;
    }
    return grid.zoneAt(
      latitudeDeg: picked.latitudeDeg,
      longitudeDeg: picked.longitudeDeg,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final ColorFilter? tileFilter = mapTileColorFilter(
      sn.appearance,
      redBrightness: sn.redBrightness,
    );
    final PickedCoordinates? picked = _picked;
    final String? zone = _zoneLabel;
    final bool skyGlow = _layers.skyGlow;
    final SkyGlowTileSource? glowSource = _layers.skyGlowSource;
    final SkyGlowSample? glow = skyGlow && picked != null
        ? glowSource?.sample(picked.latitudeDeg, picked.longitudeDeg)
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.mapPickTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              l10n.mapPickPrivacy,
              style: text.bodySmall?.copyWith(color: p.muted),
            ),
          ),
          Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) =>
                  Stack(
                    children: <Widget>[
                      FlutterMap(
                        key: const ValueKey<String>('osmMap'),
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _initialCenter,
                          initialZoom: _initialZoom,
                          minZoom: OsmTilePolicy.minZoom,
                          maxZoom: OsmTilePolicy.maxZoom,
                          backgroundColor: p.background,
                          interactionOptions: const InteractionOptions(
                            flags:
                                InteractiveFlag.all & ~InteractiveFlag.rotate,
                          ),
                          onTap: _onTap,
                        ),
                        children: <Widget>[
                          TileLayer(
                            urlTemplate: OsmTilePolicy.urlTemplate,
                            userAgentPackageName: OsmTilePolicy.packageName,
                            maxZoom: OsmTilePolicy.maxZoom,
                            minZoom: OsmTilePolicy.minZoom,
                            panBuffer: OsmTilePolicy.panBuffer,
                            tileProvider: _tileProvider,
                            errorTileCallback: _onTileError,
                            tileBuilder: tileFilter == null
                                ? null
                                : (
                                    BuildContext _,
                                    Widget tileWidget,
                                    TileImage _,
                                  ) => ColorFiltered(
                                    colorFilter: tileFilter,
                                    child: tileWidget,
                                  ),
                          ),
                          if (skyGlow && glowSource != null)
                            SkyGlowLayer(
                              key: const ValueKey<String>('skyGlowLayer'),
                              source: glowSource,
                            ),
                          if (picked != null)
                            MarkerLayer(
                              markers: <Marker>[
                                Marker(
                                  point: LatLng(
                                    picked.latitudeDeg,
                                    picked.longitudeDeg,
                                  ),
                                  width: 36,
                                  height: 36,
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      key: const ValueKey<String>('mapReticle'),
                                      painter: _ReticlePainter(
                                        stroke: p.accent,
                                        halo: p.background,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _MapControlButton(
                              key: const ValueKey<String>('mapZoomIn'),
                              tooltip: l10n.mapZoomIn,
                              onPressed: () => _zoomBy(1),
                              child: Text('+', style: sn.figures(size: 17)),
                            ),
                            const SizedBox(height: 4),
                            _MapControlButton(
                              key: const ValueKey<String>('mapZoomOut'),
                              tooltip: l10n.mapZoomOut,
                              onPressed: () => _zoomBy(-1),
                              child: Text('−', style: sn.figures(size: 17)),
                            ),
                            const SizedBox(height: 8),
                            Semantics(
                              toggled: skyGlow,
                              child: _MapControlButton(
                                key: const ValueKey<String>('mapSkyGlowToggle'),
                                tooltip: l10n.mapSkyGlowToggle,
                                selected: skyGlow,
                                onPressed: () =>
                                    unawaited(_layers.setSkyGlow(!skyGlow)),
                                child: Icon(
                                  Icons.layers_outlined,
                                  size: 20,
                                  color: skyGlow ? p.accent : p.text,
                                ),
                              ),
                            ),
                            if (picked != null) ...<Widget>[
                              const SizedBox(height: 8),
                              _MapControlButton(
                                key: const ValueKey<String>('mapRecenter'),
                                tooltip: l10n.mapRecenter,
                                onPressed: _recenterOnPicked,
                                child: CustomPaint(
                                  size: const Size.square(18),
                                  painter: _ReticlePainter(
                                    stroke: p.text,
                                    halo: p.surface,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_tileError || skyGlow)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              if (skyGlow)
                                // Clear of the buttons; scrolls when text is large.
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    0,
                                    64,
                                    8,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: constraints.maxHeight * 0.5,
                                    ),
                                    child: SkyGlowLegend(
                                      failed: _layers.skyGlowFailed,
                                    ),
                                  ),
                                ),
                              if (_tileError)
                                Container(
                                  key: const ValueKey<String>('mapTileError'),
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    border: Border(
                                      top: BorderSide(color: p.rule),
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    l10n.mapTileError,
                                    style: text.bodySmall?.copyWith(
                                      color: p.signal,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
            ),
          ),
          Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final Widget summary = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (picked != null) ...<Widget>[
                      Text(
                        '${SkyFormat.latitude(picked.latitudeDeg)}  '
                        '${SkyFormat.longitude(picked.longitudeDeg)}',
                        key: const ValueKey<String>('mapPickedCoords'),
                        style: sn.figures(),
                      ),
                      if (zone != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          zone,
                          key: const ValueKey<String>('mapPickedZone'),
                          style: sn.figures(size: 12, muted: true),
                        ),
                      ],
                      if (glow != null && glow.covered) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          l10n.tonightSkyBortle(glow.brightness.bortle),
                          key: const ValueKey<String>('mapPickedBortle'),
                          style: sn.figures(size: 12, muted: true),
                        ),
                      ],
                    ] else
                      Text(
                        l10n.mapPickPrompt,
                        key: const ValueKey<String>('mapPickPrompt'),
                        style: text.bodyMedium?.copyWith(color: p.muted),
                      ),
                  ],
                );

                final Widget confirm = FilledButton(
                  key: const ValueKey<String>('mapConfirm'),
                  onPressed: picked == null
                      ? null
                      : () => Navigator.of(context).pop(picked),
                  child: Text(l10n.mapPickConfirm),
                );

                if (constraints.maxWidth < 460) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      summary,
                      const SizedBox(height: 10),
                      Align(alignment: Alignment.centerLeft, child: confirm),
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    Expanded(child: summary),
                    const SizedBox(width: 16),
                    confirm,
                  ],
                );
              },
            ),
          ),
          Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Text(
              l10n.mapTileAttribution,
              key: const ValueKey<String>('osmTileAttribution'),
              style: text.bodySmall?.copyWith(color: p.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hairline-bordered 44x44 map button with no elevation shadow.
class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.selected = false,
  });

  /// Outlines a toggle that is on.
  final bool selected;

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    const BorderRadius radius = BorderRadius.all(
      Radius.circular(AppTheme.radius),
    );
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? p.accent : p.rule),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: SizedBox(width: 44, height: 44, child: Center(child: child)),
        ),
      ),
    );
  }
}

/// Fine-line astronomical reticle centered exactly on the chosen coordinate.
class _ReticlePainter extends CustomPainter {
  const _ReticlePainter({required this.stroke, required this.halo});

  final Color stroke;
  final Color halo;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.shortestSide * 0.34;
    final double gap = size.shortestSide * 0.14;
    final double arm = size.shortestSide * 0.48;

    void drawLines(Paint paint) {
      canvas.drawCircle(c, r, paint);
      canvas.drawLine(
        Offset(c.dx - arm, c.dy),
        Offset(c.dx - gap, c.dy),
        paint,
      );
      canvas.drawLine(
        Offset(c.dx + gap, c.dy),
        Offset(c.dx + arm, c.dy),
        paint,
      );
      canvas.drawLine(
        Offset(c.dx, c.dy - arm),
        Offset(c.dx, c.dy - gap),
        paint,
      );
      canvas.drawLine(
        Offset(c.dx, c.dy + gap),
        Offset(c.dx, c.dy + arm),
        paint,
      );
    }

    // Subtle backing stroke so the 1.5px reticle stays legible over map lines.
    final Paint backing = Paint()
      ..color = halo
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    final Paint line = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    drawLines(backing);
    drawLines(line);
    canvas.drawCircle(c, 1.5, Paint()..color = stroke);
  }

  @override
  bool shouldRepaint(_ReticlePainter oldDelegate) =>
      oldDelegate.stroke != stroke || oldDelegate.halo != halo;
}
