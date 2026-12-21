import 'dart:async' show scheduleMicrotask, unawaited;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/events/satellites/satellites.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/plan/tonight_plan.dart' show CompassDirection;
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../location/locations_page.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart' show RedLightToggleIcon;
import '../tonight/tonight_format.dart';
import 'events_format.dart';
import 'satellite_controller.dart';

enum _SatelliteFilter { all, stations, bright }

/// Artificial satellite pass forecast screen (ISS, Tiangong, and bright LEO
/// satellites computed locally from CelesTrak TLEs via pure-Dart SGP4).
class SatellitePassesPage extends StatefulWidget {
  const SatellitePassesPage({
    super.key,
    this.now,
    this.controller,
    this.initialHorizonDays = 3,
  });

  final DateTime? now;
  final SatelliteController? controller;
  final int initialHorizonDays;

  @override
  State<SatellitePassesPage> createState() => _SatellitePassesPageState();
}

class _SatellitePassesPageState extends State<SatellitePassesPage> {
  static const List<int> _horizons = <int>[3, 7];

  late int _horizonDays = _horizons.contains(widget.initialHorizonDays)
      ? widget.initialHorizonDays
      : 3;
  _SatelliteFilter _filter = _SatelliteFilter.all;
  bool _visibleOnly = true;
  final Set<String> _expandedIds = <String>{};

  SiteController? _sites;
  SatelliteController? _ownedController;
  SatelliteController? _activeController;
  bool _didInitialLoad = false;

  DateTime get _nowUtc => (widget.now ?? DateTime.now()).toUtc();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SiteController? nextSites = LocationScope.maybeOf(context)?.sites;
    final bool siteControllerChanged = !identical(nextSites, _sites);
    if (siteControllerChanged) {
      _sites?.removeListener(_onSiteChanged);
      _sites = nextSites;
      _sites?.addListener(_onSiteChanged);
    }

    final SatelliteController nextCtrl =
        widget.controller ??
        SatelliteScope.maybeOf(context) ??
        (_ownedController ??= SatelliteController());
    final bool satControllerChanged = !identical(nextCtrl, _activeController);
    _activeController = nextCtrl;

    if (!_didInitialLoad || siteControllerChanged || satControllerChanged) {
      _didInitialLoad = true;
      scheduleMicrotask(_triggerLoad);
    }
  }

  @override
  void dispose() {
    _sites?.removeListener(_onSiteChanged);
    _ownedController?.dispose();
    super.dispose();
  }

  void _onSiteChanged() => _triggerLoad();

  void _triggerLoad({bool forceRefreshTle = false}) {
    if (!mounted) {
      return;
    }
    final ObservingSite? site = _sites?.value.selected;
    final SatelliteController? ctrl = _activeController;
    if (site == null || ctrl == null) {
      return;
    }
    unawaited(
      ctrl.ensureLoaded(
        site: site,
        nowUtc: _nowUtc,
        horizonDays: _horizonDays,
        visibleOnly: _visibleOnly,
        forceRefreshTle: forceRefreshTle,
      ),
    );
  }

  bool _matchesFilter(SatellitePass pass) => switch (_filter) {
    _SatelliteFilter.all => true,
    _SatelliteFilter.stations => pass.isStation,
    _SatelliteFilter.bright =>
      pass.peakMagnitude != null && pass.peakMagnitude! <= 2.0,
  };

  void _toggleExpanded(String id) {
    setState(() {
      if (!_expandedIds.remove(id)) {
        _expandedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final DisplayController? display = DisplayScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;
    final SatelliteController? ctrl = _activeController;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[?_sites, ?ctrl]),
      builder: (BuildContext context, Widget? _) {
        final ObservingSite? site = _sites?.value.selected;
        final SatelliteState state = ctrl?.value ?? const SatelliteState();
        final List<SatellitePass> filtered = state.passes
            .where(_matchesFilter)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.satellitesPageTitle),
            actions: <Widget>[
              if (site != null)
                IconButton(
                  key: const ValueKey<String>('satellites-refresh'),
                  tooltip: l10n.satellitesRefreshTooltip,
                  onPressed: state.loadingTle
                      ? null
                      : () => _triggerLoad(forceRefreshTle: true),
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              if (display != null)
                IconButton(
                  key: const ValueKey<String>('satellites-redlight-toggle'),
                  tooltip: isRedLight
                      ? l10n.displayRedLightToggleOff
                      : l10n.displayRedLightToggleOn,
                  onPressed: () => unawaited(display.toggleRedLight()),
                  icon: RedLightToggleIcon(active: isRedLight),
                ),
            ],
          ),
          body: site == null
              ? _NoSiteView(
                  onOpenLocations: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => const LocationsPage(),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: CustomScrollView(
                      slivers: <Widget>[
                        if (state.hasCatalog)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              child: _TleStatusStrip(
                                state: state,
                                site: site,
                                nowUtc: _nowUtc,
                                locale: locale,
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            child: _ControlsBar(
                              horizonDays: _horizonDays,
                              horizons: _horizons,
                              filter: _filter,
                              visibleOnly: _visibleOnly,
                              onSelectHorizon: (int days) {
                                if (_horizonDays == days) {
                                  return;
                                }
                                setState(() => _horizonDays = days);
                                _triggerLoad();
                              },
                              onSelectFilter: (_SatelliteFilter next) {
                                if (_filter == next) {
                                  return;
                                }
                                setState(() => _filter = next);
                              },
                              onToggleVisibleOnly: () {
                                setState(() => _visibleOnly = !_visibleOnly);
                                _triggerLoad();
                              },
                            ),
                          ),
                        ),
                        if (state.loadingTle && !state.hasCatalog)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                l10n.satellitesLoadingTle,
                                style: text.bodyMedium?.copyWith(
                                  color: p.muted,
                                ),
                              ),
                            ),
                          )
                        else if (!state.hasCatalog && state.error != null)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _OfflineEmptyView(
                              onRetry: () =>
                                  _triggerLoad(forceRefreshTle: true),
                            ),
                          )
                        else if (state.computingPasses && filtered.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                l10n.satellitesComputing,
                                style: text.bodyMedium?.copyWith(
                                  color: p.muted,
                                ),
                              ),
                            ),
                          )
                        else if (filtered.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  l10n.satellitesEmpty,
                                  textAlign: TextAlign.center,
                                  style: text.bodyMedium?.copyWith(
                                    color: p.muted,
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            sliver: SliverList.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  Divider(height: 1, color: p.rule),
                              itemBuilder: (BuildContext context, int index) {
                                final SatellitePass pass = filtered[index];
                                return _SatellitePassRow(
                                  pass: pass,
                                  site: site,
                                  locale: locale,
                                  expanded: _expandedIds.contains(pass.id),
                                  onToggle: () => _toggleExpanded(pass.id),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _TleStatusStrip extends StatelessWidget {
  const _TleStatusStrip({
    required this.state,
    required this.site,
    required this.nowUtc,
    required this.locale,
  });

  final SatelliteState state;
  final ObservingSite site;
  final DateTime nowUtc;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final TleCatalog catalog = state.catalog!;
    final double? medianAgeDays = catalog.medianTleAgeDaysAt(nowUtc);
    final bool isStale = medianAgeDays != null && medianAgeDays > 7.0;

    final String fetchedLabel = EventsFormat.localDateTime(
      catalog.fetchedAtUtc,
      site.timeZoneId,
    );

    String? badge;
    if (state.rateLimited) {
      badge = l10n.satellitesBadgeRateLimited;
    } else if (state.source == TleDataSource.staleCache) {
      badge = l10n.satellitesBadgeOfflineCache;
    } else if (state.source == TleDataSource.cache) {
      badge = l10n.satellitesBadgeCached;
    }

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(3),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                l10n.satellitesSourceAttribution(catalog.satellites.length),
                style: text.bodySmall?.copyWith(color: p.text),
              ),
              Text(
                l10n.satellitesUpdatedAt(fetchedLabel),
                style: sn.figures(size: 12).copyWith(color: p.muted),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.rule),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Text(
                    badge,
                    style: text.bodySmall?.copyWith(
                      fontSize: 11,
                      color: state.source == TleDataSource.staleCache
                          ? p.signal
                          : p.muted,
                    ),
                  ),
                ),
            ],
          ),
          if (isStale) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: p.signal, width: 2)),
                color: p.background,
              ),
              child: Text(
                l10n.satellitesStaleWarning(medianAgeDays.toStringAsFixed(1)),
                style: text.bodySmall?.copyWith(color: p.signal),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ControlsBar extends StatelessWidget {
  const _ControlsBar({
    required this.horizonDays,
    required this.horizons,
    required this.filter,
    required this.visibleOnly,
    required this.onSelectHorizon,
    required this.onSelectFilter,
    required this.onToggleVisibleOnly,
  });

  final int horizonDays;
  final List<int> horizons;
  final _SatelliteFilter filter;
  final bool visibleOnly;
  final ValueChanged<int> onSelectHorizon;
  final ValueChanged<_SatelliteFilter> onSelectFilter;
  final VoidCallback onToggleVisibleOnly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    Widget chip({
      required Key key,
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(3),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? p.surface : Colors.transparent,
            border: Border.all(color: selected ? p.accent : p.rule),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            label,
            style: text.bodySmall?.copyWith(
              color: selected ? p.accent : p.text,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final int d in horizons)
              chip(
                key: ValueKey<String>('sat-horizon-$d'),
                label: d == 3
                    ? l10n.satellitesHorizon3
                    : l10n.satellitesHorizon7,
                selected: horizonDays == d,
                onTap: () => onSelectHorizon(d),
              ),
            chip(
              key: const ValueKey<String>('sat-visible-only'),
              label: l10n.satellitesVisibleOnlyToggle,
              selected: visibleOnly,
              onTap: onToggleVisibleOnly,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            chip(
              key: const ValueKey<String>('sat-filter-all'),
              label: l10n.satellitesFilterAll,
              selected: filter == _SatelliteFilter.all,
              onTap: () => onSelectFilter(_SatelliteFilter.all),
            ),
            chip(
              key: const ValueKey<String>('sat-filter-stations'),
              label: l10n.satellitesFilterStations,
              selected: filter == _SatelliteFilter.stations,
              onTap: () => onSelectFilter(_SatelliteFilter.stations),
            ),
            chip(
              key: const ValueKey<String>('sat-filter-bright'),
              label: l10n.satellitesFilterBright,
              selected: filter == _SatelliteFilter.bright,
              onTap: () => onSelectFilter(_SatelliteFilter.bright),
            ),
          ],
        ),
      ],
    );
  }
}

class _SatellitePassRow extends StatelessWidget {
  const _SatellitePassRow({
    required this.pass,
    required this.site,
    required this.locale,
    required this.expanded,
    required this.onToggle,
  });

  final SatellitePass pass;
  final ObservingSite site;
  final Locale locale;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final DateTime displayStart = pass.visibleStartUtc ?? pass.riseTimeUtc;
    final DateTime displayEnd = pass.visibleEndUtc ?? pass.setTimeUtc;
    final String dateStr = EventsFormat.localMonthDay(
      displayStart,
      site.timeZoneId,
    );
    final String startTime = _formatHm(displayStart, site.timeZoneId);
    final String endTime = _formatHm(displayEnd, site.timeZoneId);
    final String maxAltStr =
        '${pass.maxElevationDeg.round()}° ${_compassDir(pass.maxAzimuthDeg, l10n)}';
    final String? magStr = pass.peakMagnitude == null
        ? null
        : '${pass.peakMagnitude!.toStringAsFixed(1)} mag';
    final bool highlightPeak =
        pass.isVisible &&
        (pass.isStation ||
            pass.maxElevationDeg >= 45.0 ||
            (pass.peakMagnitude != null && pass.peakMagnitude! <= 0.0));

    return InkWell(
      key: ValueKey<String>('sat-row-${pass.id}'),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        pass.name,
                        style: text.titleMedium?.copyWith(color: p.text),
                      ),
                      Text(
                        '#${pass.noradId}',
                        style: sn.figures(size: 12).copyWith(color: p.muted),
                      ),
                      if (pass.isStation)
                        _Tag(
                          label: l10n.satellitesStationBadge,
                          borderColor: p.accent,
                          textColor: p.accent,
                        ),
                      if (!pass.isVisible)
                        _Tag(
                          label: l10n.satellitesEclipsedBadge,
                          borderColor: p.rule,
                          textColor: p.muted,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: p.muted,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  '$dateStr  $startTime–$endTime',
                  style: sn.figures(size: 13).copyWith(color: p.text),
                ),
                Text(
                  maxAltStr,
                  style: sn
                      .figures(size: 13)
                      .copyWith(
                        color: highlightPeak ? p.accent : p.text,
                        fontWeight: highlightPeak
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                ),
                if (magStr != null)
                  Text(
                    magStr,
                    style: sn.figures(size: 13).copyWith(color: p.muted),
                  ),
              ],
            ),
            if (expanded) ...<Widget>[
              const SizedBox(height: 12),
              _PassDetailPanel(pass: pass, site: site),
            ],
          ],
        ),
      ),
    );
  }
}

class _PassDetailPanel extends StatelessWidget {
  const _PassDetailPanel({required this.pass, required this.site});

  final SatellitePass pass;
  final ObservingSite site;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final int durSec = pass.duration.inSeconds;
    final String durLabel = l10n.satellitesPassDurationMinSec(
      durSec ~/ 60,
      durSec % 60,
    );

    final Widget ledger = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _DetailLine(
          label: l10n.satellitesDetailRise,
          value:
              '${_formatHms(pass.riseTimeUtc, site.timeZoneId)} · '
              '${pass.riseAzimuthDeg.round()}° ${_compassDir(pass.riseAzimuthDeg, l10n)}',
        ),
        const SizedBox(height: 4),
        _DetailLine(
          label: l10n.satellitesDetailMax,
          value:
              '${_formatHms(pass.maxTimeUtc, site.timeZoneId)} · '
              '${pass.maxElevationDeg.toStringAsFixed(1)}° ${_compassDir(pass.maxAzimuthDeg, l10n)} · '
              '${l10n.satellitesDetailRange(pass.maxRangeKm.round())}',
        ),
        const SizedBox(height: 4),
        _DetailLine(
          label: l10n.satellitesDetailSet,
          value:
              '${_formatHms(pass.setTimeUtc, site.timeZoneId)} · '
              '${pass.setAzimuthDeg.round()}° ${_compassDir(pass.setAzimuthDeg, l10n)}',
        ),
        const SizedBox(height: 4),
        _DetailLine(label: l10n.satellitesDetailDuration, value: durLabel),
        if (pass.visibleStartUtc != null &&
            pass.visibleEndUtc != null) ...<Widget>[
          const SizedBox(height: 4),
          _DetailLine(
            label: l10n.satellitesDetailSunlit,
            value:
                '${_formatHms(pass.visibleStartUtc!, site.timeZoneId)}–'
                '${_formatHms(pass.visibleEndUtc!, site.timeZoneId)}',
          ),
        ],
        const SizedBox(height: 4),
        _DetailLine(
          label: l10n.satellitesDetailTleAge,
          value: l10n.satellitesDetailTleAgeDays(
            pass.tleAgeDays.abs().toStringAsFixed(1),
          ),
        ),
      ],
    );

    final Widget track = Column(
      children: <Widget>[
        SizedBox(
          width: 136,
          height: 136,
          child: CustomPaint(
            painter: _PolarPassTrackPainter(
              samples: pass.samples,
              palette: p,
              labelStyle: sn.figures(size: 10).copyWith(color: p.muted),
              northLabel: l10n.satellitesTrackNorth,
              southLabel: l10n.satellitesTrackSouth,
              eastLabel: l10n.satellitesTrackEast,
              westLabel: l10n.satellitesTrackWest,
            ),
          ),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 184),
          child: Text(
            l10n.satellitesTrackLegend,
            style: text.bodySmall?.copyWith(fontSize: 11, color: p.muted),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(3),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth >= 520) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                track,
                const SizedBox(width: 20),
                Expanded(child: ledger),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ledger,
              const SizedBox(height: 12),
              Center(child: track),
            ],
          );
        },
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      children: <Widget>[
        Text(label, style: text.bodySmall?.copyWith(color: p.muted)),
        Text(value, style: sn.figures(size: 12).copyWith(color: p.text)),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.borderColor,
    required this.textColor,
  });

  final String label;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        label,
        style: text.bodySmall?.copyWith(fontSize: 11, color: textColor),
      ),
    );
  }
}

/// Minimalist observatory polar sky-track chart (zenith at center, horizon at
/// outer ring, North at top, East to the left matching standard sky charts).
class _PolarPassTrackPainter extends CustomPainter {
  const _PolarPassTrackPainter({
    required this.samples,
    required this.palette,
    required this.labelStyle,
    required this.northLabel,
    required this.southLabel,
    required this.eastLabel,
    required this.westLabel,
  });

  final List<SatellitePassSample> samples;
  final Palette palette;
  final TextStyle labelStyle;
  final String northLabel;
  final String southLabel;
  final String eastLabel;
  final String westLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 14;
    if (radius <= 0) {
      return;
    }

    final Paint ringPaint = Paint()
      ..color = palette.rule
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // 0° (horizon), 30°, 60° altitude rings.
    canvas.drawCircle(center, radius, ringPaint);
    canvas.drawCircle(center, radius * (2.0 / 3.0), ringPaint);
    canvas.drawCircle(center, radius * (1.0 / 3.0), ringPaint);

    // N-S and E-W crosshairs.
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      ringPaint,
    );
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      ringPaint,
    );

    // Cardinal ticks (N top, E left, S bottom, W right — looking up at the sky).
    _drawLabel(canvas, northLabel, Offset(center.dx, center.dy - radius - 8));
    _drawLabel(canvas, southLabel, Offset(center.dx, center.dy + radius + 8));
    _drawLabel(canvas, eastLabel, Offset(center.dx - radius - 8, center.dy));
    _drawLabel(canvas, westLabel, Offset(center.dx + radius + 8, center.dy));

    if (samples.length < 2) {
      return;
    }

    Offset project(SatellitePassSample s) {
      final double r =
          radius * ((90.0 - s.elevationDeg.clamp(0.0, 90.0)) / 90.0);
      final double azRad = s.azimuthDeg * math.pi / 180.0;
      // Sky-chart convention: North up (-Y), East left (-X).
      return Offset(
        center.dx - r * math.sin(azRad),
        center.dy - r * math.cos(azRad),
      );
    }

    final Paint sunlitPaint = Paint()
      ..color = palette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final Paint shadowPaint = Paint()
      ..color = palette.muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    int peakIdx = 0;
    for (int i = 1; i < samples.length; i++) {
      if (samples[i].elevationDeg > samples[peakIdx].elevationDeg) {
        peakIdx = i;
      }
    }

    for (int i = 0; i < samples.length - 1; i++) {
      final Offset a = project(samples[i]);
      final Offset b = project(samples[i + 1]);
      final bool segVisible =
          (samples[i].sunlit && !samples[i].obstructed) ||
          (samples[i + 1].sunlit && !samples[i + 1].obstructed);
      if (segVisible) {
        canvas.drawLine(a, b, sunlitPaint);
      } else {
        // Dashed segment for eclipsed or horizon-obstructed portion.
        final Offset mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        canvas.drawLine(a, mid, shadowPaint);
      }
    }

    // Start marker (hollow), peak marker (filled accent).
    final Offset startPt = project(samples.first);
    final Offset peakPt = project(samples[peakIdx]);
    canvas.drawCircle(
      startPt,
      2.6,
      Paint()
        ..color = palette.surface
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      startPt,
      2.6,
      Paint()
        ..color = palette.text
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      peakPt,
      3.0,
      Paint()
        ..color = palette.accent
        ..style = PaintingStyle.fill,
    );
  }

  void _drawLabel(Canvas canvas, String text, Offset center) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _PolarPassTrackPainter oldDelegate) =>
      oldDelegate.samples != samples ||
      oldDelegate.palette != palette ||
      oldDelegate.northLabel != northLabel ||
      oldDelegate.southLabel != southLabel ||
      oldDelegate.eastLabel != eastLabel ||
      oldDelegate.westLabel != westLabel;
}

class _OfflineEmptyView extends StatelessWidget {
  const _OfflineEmptyView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.satellitesOfflineEmptyTitle,
                style: text.titleMedium?.copyWith(color: p.text),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.satellitesOfflineEmptyBody,
                style: text.bodyMedium?.copyWith(color: p.muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                key: const ValueKey<String>('satellites-retry'),
                onPressed: onRetry,
                child: Text(l10n.satellitesRetry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoSiteView extends StatelessWidget {
  const _NoSiteView({required this.onOpenLocations});

  final VoidCallback onOpenLocations;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.eventsNoSiteBody,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onOpenLocations,
              child: Text(l10n.eventsOpenLocations),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatHm(DateTime utc, String timeZoneId) =>
    EventsFormat.localClock(utc, timeZoneId);

String _formatHms(DateTime utc, String timeZoneId) {
  final DateTime u = utc.toUtc();
  final Duration offset = TimeZoneRules.isKnown(timeZoneId)
      ? TimeZoneRules.offsetAt(timeZoneId, u)
      : Duration.zero;
  final DateTime local = u.add(offset);
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}:'
      '${local.second.toString().padLeft(2, '0')}';
}

String _compassDir(double azDeg, AppLocalizations l10n) =>
    TonightFormat.compassLabel(CompassDirection.fromAzimuth(azDeg), l10n);
