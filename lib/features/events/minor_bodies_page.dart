import 'dart:async' show scheduleMicrotask, unawaited;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/events/minor_bodies/minor_bodies.dart';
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
import '../solar/solar_safety_gate_view.dart' show SolarSafetyGuidePage;
import '../tonight/tonight_format.dart';
import 'events_format.dart';
import 'minor_body_controller.dart';

enum _MinorBodyFilter { all, comets, asteroids, pinned }

/// Comets and bright asteroids ephemeris screen backed by Minor Planet Center
/// (MPC) orbital elements, with one-tap pinning into the Tonight observing list.
class MinorBodiesPage extends StatefulWidget {
  const MinorBodiesPage({
    super.key,
    this.now,
    this.controller,
    this.initialMaxMagnitude = 16.0,
  });

  final DateTime? now;
  final MinorBodyController? controller;
  final double initialMaxMagnitude;

  @override
  State<MinorBodiesPage> createState() => _MinorBodiesPageState();
}

class _MinorBodiesPageState extends State<MinorBodiesPage> {
  static const List<int> _magLimits = <int>[10, 13, 16];

  late int _maxMag = _magLimits.contains(widget.initialMaxMagnitude.round())
      ? widget.initialMaxMagnitude.round()
      : 16;
  _MinorBodyFilter _filter = _MinorBodyFilter.all;
  bool _aboveHorizonOnly = true;
  final Set<String> _expandedIds = <String>{};

  SiteController? _sites;
  MinorBodyController? _ownedController;
  MinorBodyController? _activeController;
  bool _didInitialLoad = false;

  DateTime get _nowUtc => (widget.now ?? DateTime.now()).toUtc();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SiteController? nextSites = LocationScope.maybeOf(context)?.sites;
    final bool siteChanged = !identical(nextSites, _sites);
    if (siteChanged) {
      _sites?.removeListener(_onSiteChanged);
      _sites = nextSites;
      _sites?.addListener(_onSiteChanged);
    }

    final MinorBodyController nextCtrl =
        widget.controller ??
        MinorBodyScope.maybeOf(context) ??
        (_ownedController ??= MinorBodyController());
    final bool ctrlChanged = !identical(nextCtrl, _activeController);
    _activeController = nextCtrl;

    if (!_didInitialLoad || siteChanged || ctrlChanged) {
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

  void _triggerLoad({bool forceRefreshElements = false}) {
    if (!mounted) {
      return;
    }
    final ObservingSite? site = _sites?.value.selected;
    final MinorBodyController? ctrl = _activeController;
    if (site == null || ctrl == null) {
      return;
    }
    unawaited(
      ctrl.ensureLoaded(
        site: site,
        nowUtc: _nowUtc,
        maxMagnitude: _maxMag.toDouble(),
        forceRefreshElements: forceRefreshElements,
      ),
    );
  }

  bool _matchesFilter(MinorBodyNightSummary s, MinorBodyState state) {
    if (_aboveHorizonOnly && !s.aboveHorizon) {
      return false;
    }
    return switch (_filter) {
      _MinorBodyFilter.all => true,
      _MinorBodyFilter.comets => s.entry.kind == MinorBodyKind.comet,
      _MinorBodyFilter.asteroids => s.entry.kind == MinorBodyKind.asteroid,
      _MinorBodyFilter.pinned => state.isPinned(s.entry.id),
    };
  }

  void _toggleExpanded(String id) {
    setState(() {
      if (!_expandedIds.remove(id)) {
        _expandedIds.add(id);
      }
    });
  }

  void _openSafetyGuide() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            SolarSafetyGuidePage(contentReader: rootBundle.loadString),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final ObservingSite? site = _sites?.value.selected;
    final MinorBodyController? ctrl = _activeController;
    final DisplayController display = DisplayScope.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.minorBodiesPageTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.minorBodiesRefreshTooltip,
            onPressed: site == null
                ? null
                : () => _triggerLoad(forceRefreshElements: true),
            icon: const Icon(Icons.refresh, size: 20),
          ),
          IconButton(
            tooltip: display.value.appearance == Appearance.red
                ? l10n.displayRedLightToggleOff
                : l10n.displayRedLightToggleOn,
            onPressed: display.toggleRedLight,
            icon: RedLightToggleIcon(
              active: display.value.appearance == Appearance.red,
            ),
          ),
        ],
      ),
      body: site == null || ctrl == null
          ? _NoSiteNotice(l10n: l10n, palette: p)
          : AnimatedBuilder(
              animation: ctrl,
              builder: (BuildContext context, _) =>
                  _buildContent(context, l10n, p, site, ctrl),
            ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppLocalizations l10n,
    Palette p,
    ObservingSite site,
    MinorBodyController ctrl,
  ) {
    final MinorBodyState state = ctrl.value;
    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final List<MinorBodyNightSummary> visible = state.summaries
        .where((MinorBodyNightSummary s) => _matchesFilter(s, state))
        .toList();

    final double? ageDays = state.catalog?.ageDaysAt(_nowUtc);
    final bool isOld = ageDays != null && ageDays > 30.0;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: <Widget>[
            _StatusHeader(
              l10n: l10n,
              palette: p,
              state: state,
              zoneId: zoneId,
              isOld: isOld,
              ageDays: ageDays,
            ),
            const SizedBox(height: 12),
            _ControlsStrip(
              l10n: l10n,
              palette: p,
              maxMag: _maxMag,
              magLimits: _magLimits,
              filter: _filter,
              pinnedCount: state.pinnedBodies.length,
              aboveHorizonOnly: _aboveHorizonOnly,
              onMagChanged: (int mag) {
                setState(() => _maxMag = mag);
                _triggerLoad();
              },
              onFilterChanged: (_MinorBodyFilter next) {
                setState(() => _filter = next);
              },
              onAboveHorizonChanged: (bool value) {
                setState(() => _aboveHorizonOnly = value);
              },
            ),
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 1, color: p.rule),
            if (state.loadingElements && !state.hasCatalog)
              _LoadingBlock(
                palette: p,
                message: l10n.minorBodiesLoadingElements,
              )
            else if (!state.hasCatalog)
              _OfflineEmptyBlock(
                l10n: l10n,
                palette: p,
                onRetry: () => _triggerLoad(forceRefreshElements: true),
              )
            else if (state.computing && visible.isEmpty)
              _LoadingBlock(palette: p, message: l10n.minorBodiesComputing)
            else if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  l10n.minorBodiesEmpty,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: p.muted),
                ),
              )
            else
              for (int i = 0; i < visible.length; i++) ...<Widget>[
                _MinorBodyRow(
                  summary: visible[i],
                  zoneId: zoneId,
                  pinned: state.isPinned(visible[i].entry.id),
                  expanded: _expandedIds.contains(visible[i].entry.id),
                  onToggleExpanded: () => _toggleExpanded(visible[i].entry.id),
                  onTogglePin: () =>
                      unawaited(ctrl.togglePin(visible[i].entry)),
                  onOpenSafetyGuide: _openSafetyGuide,
                ),
                if (i + 1 < visible.length)
                  Divider(height: 1, thickness: 0.5, color: p.rule),
              ],
          ],
        ),
      ),
    );
  }
}

class _NoSiteNotice extends StatelessWidget {
  const _NoSiteNotice({required this.l10n, required this.palette});

  final AppLocalizations l10n;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.eventsNoSiteBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const LocationsPage(),
                  ),
                );
              },
              child: Text(l10n.eventsOpenLocations),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({
    required this.l10n,
    required this.palette,
    required this.state,
    required this.zoneId,
    required this.isOld,
    required this.ageDays,
  });

  final AppLocalizations l10n;
  final Palette palette;
  final MinorBodyState state;
  final String zoneId;
  final bool isOld;
  final double? ageDays;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    final MpcCatalog? catalog = state.catalog;
    final String? badge = switch (state.source) {
      MpcDataSource.cache when state.rateLimited =>
        l10n.minorBodiesBadgeRateLimited,
      MpcDataSource.cache => l10n.minorBodiesBadgeCached,
      MpcDataSource.staleCache => l10n.minorBodiesBadgeOfflineCache,
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.rule, width: 1),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (catalog != null)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  l10n.minorBodiesSourceAttribution(
                    catalog.comets.length,
                    catalog.asteroids.length,
                  ),
                  style: tt.bodySmall?.copyWith(color: palette.muted),
                ),
                Text(
                  l10n.minorBodiesUpdatedAt(
                    EventsFormat.localDateTime(catalog.fetchedAtUtc, zoneId),
                  ),
                  style: tt.labelSmall?.copyWith(
                    color: palette.muted,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.rule, width: 0.75),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Text(
                      badge,
                      style: tt.labelSmall?.copyWith(color: palette.muted),
                    ),
                  ),
              ],
            )
          else
            Text(
              l10n.minorBodiesEntrySubtitle,
              style: tt.bodySmall?.copyWith(color: palette.muted),
            ),
          if (isOld && ageDays != null) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: palette.signal, width: 1),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                l10n.minorBodiesStaleWarning(ageDays!.round()),
                style: tt.bodySmall?.copyWith(color: palette.signal),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ControlsStrip extends StatelessWidget {
  const _ControlsStrip({
    required this.l10n,
    required this.palette,
    required this.maxMag,
    required this.magLimits,
    required this.filter,
    required this.pinnedCount,
    required this.aboveHorizonOnly,
    required this.onMagChanged,
    required this.onFilterChanged,
    required this.onAboveHorizonChanged,
  });

  final AppLocalizations l10n;
  final Palette palette;
  final int maxMag;
  final List<int> magLimits;
  final _MinorBodyFilter filter;
  final int pinnedCount;
  final bool aboveHorizonOnly;
  final ValueChanged<int> onMagChanged;
  final ValueChanged<_MinorBodyFilter> onFilterChanged;
  final ValueChanged<bool> onAboveHorizonChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _FilterChipButton(
              label: l10n.minorBodiesFilterAll,
              selected: filter == _MinorBodyFilter.all,
              palette: palette,
              onTap: () => onFilterChanged(_MinorBodyFilter.all),
            ),
            _FilterChipButton(
              label: l10n.minorBodiesFilterComets,
              selected: filter == _MinorBodyFilter.comets,
              palette: palette,
              onTap: () => onFilterChanged(_MinorBodyFilter.comets),
            ),
            _FilterChipButton(
              label: l10n.minorBodiesFilterAsteroids,
              selected: filter == _MinorBodyFilter.asteroids,
              palette: palette,
              onTap: () => onFilterChanged(_MinorBodyFilter.asteroids),
            ),
            _FilterChipButton(
              label: l10n.minorBodiesFilterPinned(pinnedCount),
              selected: filter == _MinorBodyFilter.pinned,
              palette: palette,
              onTap: () => onFilterChanged(_MinorBodyFilter.pinned),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            for (final int m in magLimits)
              _FilterChipButton(
                label: l10n.minorBodiesMagLimit(m),
                selected: maxMag == m,
                palette: palette,
                onTap: () => onMagChanged(m),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Switch(
                  value: aboveHorizonOnly,
                  onChanged: onAboveHorizonChanged,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    l10n.minorBodiesAboveHorizonToggle,
                    style: tt.bodySmall?.copyWith(color: palette.text),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(3),
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? palette.surface : null,
          border: Border.all(
            color: selected ? palette.accent : palette.rule,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          label,
          style: tt.labelMedium?.copyWith(
            color: selected ? palette.accent : palette.text,
          ),
        ),
      ),
    );
  }
}

class _LoadingBlock extends StatelessWidget {
  const _LoadingBlock({required this.palette, required this.message});

  final Palette palette;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: palette.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineEmptyBlock extends StatelessWidget {
  const _OfflineEmptyBlock({
    required this.l10n,
    required this.palette,
    required this.onRetry,
  });

  final AppLocalizations l10n;
  final Palette palette;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.minorBodiesOfflineEmptyTitle,
            style: tt.titleMedium?.copyWith(color: palette.text),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.minorBodiesOfflineEmptyBody,
            style: tt.bodyMedium?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            child: Text(l10n.minorBodiesRetry),
          ),
        ],
      ),
    );
  }
}

class _MinorBodyRow extends StatelessWidget {
  const _MinorBodyRow({
    required this.summary,
    required this.zoneId,
    required this.pinned,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onTogglePin,
    required this.onOpenSafetyGuide,
  });

  final MinorBodyNightSummary summary;
  final String zoneId;
  final bool pinned;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onTogglePin;
  final VoidCallback onOpenSafetyGuide;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final MinorBodyEntry entry = summary.entry;
    final MinorBodyEphemeris ephem = summary.ephemeris;

    final String typeLabel = entry.kind == MinorBodyKind.comet
        ? l10n.targetTypeComet
        : l10n.targetTypeAsteroid;
    final String dirLabel = TonightFormat.compassLabel(
      CompassDirection.fromAzimuth(summary.peakAzimuthDeg),
      l10n,
    );
    final String bestLocalTime = EventsFormat.localClock(
      summary.bestTimeUtc,
      zoneId,
    );
    final TextStyle? mono = tt.bodySmall?.copyWith(
      color: p.text,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );

    return InkWell(
      onTap: onToggleExpanded,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.name,
                        style: tt.titleMedium?.copyWith(color: p.text),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            typeLabel,
                            style: tt.labelSmall?.copyWith(color: p.muted),
                          ),
                          if (entry.designation != entry.name)
                            Text(
                              entry.designation,
                              style: tt.labelSmall?.copyWith(
                                color: p.muted,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          if (!summary.aboveHorizon)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: p.rule, width: 0.75),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Text(
                                l10n.minorBodiesBelowHorizonBadge,
                                style: tt.labelSmall?.copyWith(color: p.muted),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      '${summary.magnitude.toStringAsFixed(1)} mag',
                      style: tt.titleSmall?.copyWith(
                        color: p.accent,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    _PinButton(
                      l10n: l10n,
                      palette: p,
                      pinned: pinned,
                      onPressed: onTogglePin,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                Text(
                  l10n.minorBodiesPeakSummary(
                    summary.peakAltitudeDeg.round(),
                    dirLabel,
                    bestLocalTime,
                  ),
                  style: mono?.copyWith(color: p.muted),
                ),
                if (summary.visibleHours > 0)
                  Text(
                    l10n.minorBodiesVisibleHours(
                      summary.visibleHours.toStringAsFixed(1),
                    ),
                    style: mono?.copyWith(color: p.muted),
                  ),
                Text(
                  '${l10n.minorBodiesDetailElongation} ${ephem.elongationDeg.round()}°',
                  style: mono?.copyWith(color: p.muted),
                ),
              ],
            ),
            if (summary.isNearSun) ...<Widget>[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: p.signal, width: 1),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.minorBodiesNearSunWarning(
                        ephem.elongationDeg.round(),
                      ),
                      style: tt.bodySmall?.copyWith(color: p.signal),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onOpenSafetyGuide,
                      child: Text(
                        l10n.eventsOpenSolarSafety,
                        style: tt.labelMedium?.copyWith(color: p.signal),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (expanded) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border.all(color: p.rule, width: 0.75),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: <Widget>[
                    _DetailCell(
                      label: l10n.minorBodiesDetailRaDec,
                      value:
                          '${_formatRa(ephem.j2000.raHours)}  ${_formatDec(ephem.j2000.decDeg)}',
                      palette: p,
                    ),
                    _DetailCell(
                      label: l10n.minorBodiesDetailHelio,
                      value: l10n.minorBodiesDetailAu(
                        ephem.heliocentricAu.toStringAsFixed(2),
                      ),
                      palette: p,
                    ),
                    _DetailCell(
                      label: l10n.minorBodiesDetailGeo,
                      value: l10n.minorBodiesDetailAu(
                        ephem.geocentricAu.toStringAsFixed(2),
                      ),
                      palette: p,
                    ),
                    _DetailCell(
                      label: l10n.minorBodiesDetailPhase,
                      value: l10n.minorBodiesDetailDeg(
                        ephem.phaseAngleDeg.toStringAsFixed(1),
                      ),
                      palette: p,
                    ),
                    _DetailCell(
                      label: l10n.minorBodiesDetailEccentricity,
                      value:
                          (entry.comet?.eccentricity ??
                                  entry.asteroid!.eccentricity)
                              .toStringAsFixed(4),
                      palette: p,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PinButton extends StatelessWidget {
  const _PinButton({
    required this.l10n,
    required this.palette,
    required this.pinned,
    required this.onPressed,
  });

  final AppLocalizations l10n;
  final Palette palette;
  final bool pinned;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(3),
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: pinned ? palette.accent : null,
          border: Border.all(
            color: pinned ? palette.accent : palette.rule,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          pinned ? l10n.minorBodiesInList : l10n.minorBodiesAddToList,
          style: tt.labelMedium?.copyWith(
            color: pinned ? palette.onAccent : palette.text,
          ),
        ),
      ),
    );
  }
}

class _DetailCell extends StatelessWidget {
  const _DetailCell({
    required this.label,
    required this.value,
    required this.palette,
  });

  final String label;
  final String value;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: tt.labelSmall?.copyWith(color: palette.muted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: tt.bodySmall?.copyWith(
            color: palette.text,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

String _formatRa(double raHours) {
  final double wrapped = ((raHours % 24.0) + 24.0) % 24.0;
  final int h = wrapped.floor();
  final double m = (wrapped - h) * 60.0;
  final String hh = h.toString().padLeft(2, '0');
  final String mm = m.toStringAsFixed(1).padLeft(4, '0');
  return '${hh}h ${mm}m';
}

String _formatDec(double decDeg) {
  final String sign = decDeg < 0 ? '−' : '+';
  final double abs = decDeg.abs();
  final int d = abs.floor();
  final int m = ((abs - d) * 60.0).round();
  if (m == 60) {
    return '$sign${(d + 1).toString().padLeft(2, '0')}° 00′';
  }
  return '$sign${d.toString().padLeft(2, '0')}° ${m.toString().padLeft(2, '0')}′';
}
