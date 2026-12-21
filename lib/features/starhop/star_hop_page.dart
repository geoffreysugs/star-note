import 'dart:async' show unawaited;
import 'dart:typed_data' show Float64List;

import 'package:material_ui/material_ui.dart';

import '../../core/astro/astro_engine.dart';
import '../../core/astro/types.dart';
import '../../core/data/catalog_database.dart';
import '../../core/geo/observing_site.dart';
import '../../core/starhop/starhop.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/type_scale.dart';
import 'star_hop_canvas.dart';

/// Function that loads HYG catalog stars for [StarHopPage].
typedef StarHopStarsLoader = Future<List<HopStar>> Function();

/// Star-hopping route planner and finding-chart page.
class StarHopPage extends StatefulWidget {
  const StarHopPage({
    required this.targetLabel,
    required this.targetRaDeg,
    required this.targetDecDeg,
    super.key,
    this.initialFinderFovDeg = 5.0,
    this.site,
    this.referenceTime,
    this.starsLoader,
  });

  final String targetLabel;
  final double targetRaDeg;
  final double targetDecDeg;
  final double initialFinderFovDeg;

  /// Observing site used with [referenceTime] to avoid picking starting stars
  /// that are too low or below the horizon.
  final ObservingSite? site;

  /// Reference UTC time for evaluating candidate anchor star altitudes.
  final DateTime? referenceTime;

  /// Optional override for loading catalog stars (used in widget tests).
  final StarHopStarsLoader? starsLoader;

  @override
  State<StarHopPage> createState() => _StarHopPageState();
}

class _StarHopPageState extends State<StarHopPage> {
  static const List<double> _finderPresetsDeg = <double>[1.5, 5.0, 7.0];

  late double _finderFovDeg;
  bool _showFinderCircles = true;
  int? _selectedLegIndex;

  List<HopStar> _stars = const <HopStar>[];
  Map<int, double>? _starAltitudesDeg;
  StarHopRoute? _route;
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _finderFovDeg = widget.initialFinderFovDeg;
    unawaited(_loadAndPlan());
  }

  Future<void> _loadAndPlan() async {
    try {
      final List<HopStar> loaded;
      if (widget.starsLoader != null) {
        loaded = await widget.starsLoader!();
      } else {
        final CatalogDatabase db = await CatalogDatabase.openAsset();
        try {
          final List<StarRow> rows = await db.starsBrighterThan(6.5);
          loaded = <HopStar>[
            for (final StarRow row in rows) HopStar.fromStarRow(row),
          ];
        } finally {
          await db.close();
        }
      }
      if (!mounted) {
        return;
      }
      final Map<int, double>? altitudes = _computeAltitudes(loaded);
      final StarHopRoute? route = _computeRoute(
        loaded,
        _finderFovDeg,
        altitudes,
      );
      setState(() {
        _stars = loaded;
        _starAltitudesDeg = altitudes;
        _route = route;
        _selectedLegIndex = route != null && route.legs.isNotEmpty ? 0 : null;
        _loading = false;
        _loadFailed = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Map<int, double>? _computeAltitudes(List<HopStar> stars) {
    final ObservingSite? site = widget.site;
    final DateTime? referenceTime = widget.referenceTime;
    if (site == null || referenceTime == null || stars.isEmpty) {
      return null;
    }
    final Float64List raHours = Float64List(stars.length);
    final Float64List decDeg = Float64List(stars.length);
    for (int i = 0; i < stars.length; i++) {
      raHours[i] = stars[i].raDeg / 15.0;
      decDeg[i] = stars[i].decDeg;
    }
    final ({Float64List azimuthDeg, Float64List altitudeDeg}) horizon =
        AstroEngine.fixedHorizon(
          raHours,
          decDeg,
          referenceTime,
          Observer(
            latitudeDeg: site.latitudeDeg,
            longitudeDeg: site.longitudeDeg,
            elevationM: site.elevationM,
          ),
        );
    return <int, double>{
      for (int i = 0; i < stars.length; i++)
        stars[i].id: horizon.altitudeDeg[i],
    };
  }

  StarHopRoute? _computeRoute(
    List<HopStar> stars,
    double finderFovDeg,
    Map<int, double>? altitudes,
  ) => StarHopPlanner.plan(
    targetLabel: widget.targetLabel,
    targetRaDeg: widget.targetRaDeg,
    targetDecDeg: widget.targetDecDeg,
    catalogStars: stars,
    config: StarHopConfig(finderFovDeg: finderFovDeg),
    altitudeDegOf: altitudes == null
        ? null
        : (HopStar star) => altitudes[star.id] ?? double.nan,
  );

  void _selectFinderFov(double fovDeg) {
    if (fovDeg == _finderFovDeg) {
      return;
    }
    final StarHopRoute? route = _stars.isEmpty
        ? null
        : _computeRoute(_stars, fovDeg, _starAltitudesDeg);
    setState(() {
      _finderFovDeg = fovDeg;
      _route = route;
      _selectedLegIndex = route != null && route.legs.isNotEmpty ? 0 : null;
    });
  }

  String _presetLabel(AppLocalizations l10n, double fovDeg) {
    if ((fovDeg - 1.5).abs() < 0.01) {
      return l10n.starHopPresetEyepiece;
    }
    if ((fovDeg - 7.0).abs() < 0.01) {
      return l10n.starHopPresetBinocular;
    }
    return l10n.starHopPresetFinder;
  }

  String _cardinalLabel(AppLocalizations l10n, SkyCardinal cardinal) =>
      switch (cardinal) {
        SkyCardinal.north => l10n.starHopCardinalN,
        SkyCardinal.northEast => l10n.starHopCardinalNE,
        SkyCardinal.east => l10n.starHopCardinalE,
        SkyCardinal.southEast => l10n.starHopCardinalSE,
        SkyCardinal.south => l10n.starHopCardinalS,
        SkyCardinal.southWest => l10n.starHopCardinalSW,
        SkyCardinal.west => l10n.starHopCardinalW,
        SkyCardinal.northWest => l10n.starHopCardinalNW,
      };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final StarHopRoute? route = _route;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${l10n.starHopTitle} · ${widget.targetLabel}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  l10n.starHopFinderLabel,
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final double fov in _finderPresetsDeg)
                      _OptionChip(
                        key: ValueKey<String>(
                          'star-hop-fov-${fov.toStringAsFixed(1)}',
                        ),
                        label: _presetLabel(l10n, fov),
                        selected: (_finderFovDeg - fov).abs() < 0.01,
                        onTap: () => _selectFinderFov(fov),
                      ),
                    _OptionChip(
                      key: const ValueKey<String>('star-hop-toggle-circles'),
                      label: l10n.starHopShowCircles,
                      selected: _showFinderCircles,
                      onTap: () => setState(
                        () => _showFinderCircles = !_showFinderCircles,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      l10n.starHopLoading,
                      style: TextStyle(fontSize: 14, color: p.muted),
                    ),
                  )
                else if (_loadFailed)
                  _NoticeStrip(text: l10n.starHopLoadError, palette: p)
                else if (route == null)
                  _NoticeStrip(text: l10n.starHopNoRoute, palette: p)
                else ...<Widget>[
                  if (route.anchorLow && route.anchorAltitudeDeg != null)
                    _NoticeStrip(
                      key: const ValueKey<String>('star-hop-anchor-low-notice'),
                      text: l10n.starHopAnchorLowNotice(
                        formatHopStarName(route.anchor, locale),
                        route.anchorAltitudeDeg!.round().toString(),
                      ),
                      palette: p,
                    ),
                  if (route.anchorRelaxed)
                    _NoticeStrip(
                      key: const ValueKey<String>(
                        'star-hop-anchor-relaxed-notice',
                      ),
                      text: route.anchorRelaxedForAltitude
                          ? l10n.starHopAnchorRelaxedAltitudeNotice(
                              formatHopStarName(route.anchor, locale),
                              route.anchor.mag.toStringAsFixed(1),
                            )
                          : l10n.starHopAnchorRelaxedNotice(
                              formatHopStarName(route.anchor, locale),
                              route.anchor.mag.toStringAsFixed(1),
                            ),
                      palette: p,
                    ),

                  // Finding chart canvas
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: StarHopCanvas(
                        route: route,
                        locale: locale,
                        northLabel: l10n.fovSimNorth,
                        eastLabel: l10n.fovSimEast,
                        showFinderCircles: _showFinderCircles,
                        selectedLegIndex: _selectedLegIndex,
                        semanticsLabel: l10n.starHopCanvasSemantics(
                          formatHopStarName(route.anchor, locale),
                          route.targetLabel,
                          route.legs.length,
                          route.totalDistanceDeg.toStringAsFixed(1),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Divider(color: p.rule, height: 1),

                  // Summary ledger
                  _LedgerRow(
                    label: l10n.starHopAnchorLabel,
                    value: _anchorSummary(route.anchor, locale),
                    highlight: true,
                  ),
                  _LedgerRow(
                    label: l10n.starHopStepsLabel,
                    value: l10n.starHopStepsValue(
                      route.legs.length,
                      route.totalDistanceDeg.toStringAsFixed(1),
                      route.directDistanceDeg.toStringAsFixed(1),
                    ),
                  ),

                  const SizedBox(height: 20),
                  Text(
                    l10n.starHopStepsHeading,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.starHopStepHint,
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                  const SizedBox(height: 8),
                  Divider(color: p.rule, height: 1),

                  // Step-by-step legs
                  for (int i = 0; i < route.legs.length; i++)
                    _HopLegRow(
                      key: ValueKey<String>('star-hop-leg-$i'),
                      leg: route.legs[i],
                      fromLabel: _waypointLabel(route.legs[i].from, locale),
                      toLabel: _waypointLabel(route.legs[i].to, locale),
                      detail: l10n.starHopLegDetail(
                        _cardinalLabel(l10n, route.legs[i].cardinal),
                        route.legs[i].positionAngleDeg.round().toString(),
                        route.legs[i].distanceDeg.toStringAsFixed(1),
                        route.legs[i].finderFields.toStringAsFixed(1),
                      ),
                      selected: _selectedLegIndex == i,
                      onTap: () => setState(
                        () => _selectedLegIndex = _selectedLegIndex == i
                            ? null
                            : i,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _anchorSummary(HopStar star, Locale locale) {
    final String primary = formatHopStarName(star, locale);
    final String des = star.catalogDesignation;
    final String mag = star.mag.toStringAsFixed(1);
    if (primary == des) {
      return '$primary · $mag mag';
    }
    return '$primary ($des) · $mag mag';
  }

  String _waypointLabel(HopWaypoint wp, Locale locale) {
    if (wp.isTarget) {
      return wp.targetLabel ?? widget.targetLabel;
    }
    final HopStar star = wp.star!;
    return '${formatHopStarName(star, locale)} (${star.mag.toStringAsFixed(1)})';
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? p.surface : null,
        side: BorderSide(color: selected ? p.accent : p.rule),
        foregroundColor: selected ? p.accent : p.text,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
      ),
      child: Text(label),
    );
  }
}

class _NoticeStrip extends StatelessWidget {
  const _NoticeStrip({required this.text, required this.palette, super.key});

  final String text;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.rule),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(text, style: TextStyle(fontSize: 12, color: palette.muted)),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule, width: 0.75)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 14, color: p.muted),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontFamily: Fonts.mono,
                  fontFamilyFallback: Fonts.sansFallback,
                  fontSize: 14,
                  color: highlight ? p.accent : p.text,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HopLegRow extends StatelessWidget {
  const _HopLegRow({
    required this.leg,
    required this.fromLabel,
    required this.toLabel,
    required this.detail,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final HopLeg leg;
  final String fromLabel;
  final String toLabel;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? p.surface : null,
          border: Border(
            bottom: BorderSide(color: p.rule, width: 0.75),
            left: BorderSide(
              color: selected ? p.accent : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 24,
                child: Text(
                  '${leg.index}.',
                  style: TextStyle(
                    fontFamily: Fonts.mono,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected ? p.accent : p.muted,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '$fromLabel → $toLabel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: TextStyle(
                        fontFamily: Fonts.mono,
                        fontFamilyFallback: Fonts.sansFallback,
                        fontSize: 12,
                        color: selected ? p.accent : p.muted,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
