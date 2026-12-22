import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/astro/astro_engine.dart';
import '../../core/astro/types.dart';
import '../../core/events/events.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/journal/achievements.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/sky/sky_brightness.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../journal/journal_achievements_page.dart';
import '../journal/journal_controller.dart';
import '../location/locations_page.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart' show RedLightToggleIcon;
import '../solar/solar_safety_gate_view.dart' show SolarSafetyGuidePage;
import 'events_format.dart';
import 'messier_marathon.dart';
import 'messier_marathon_page.dart';
import 'milky_way_page.dart';
import 'minor_bodies_page.dart';
import 'satellite_passes_page.dart';

/// Function signature for loading upcoming celestial events (injectable for
/// fast deterministic widget tests).
typedef CelestialEventsLoader = Future<CelestialEventsBundle> Function(
  Observer observer,
  DateTime fromUtc,
  Duration horizon,
  SkyBrightness? darkSky,
);

enum _EventFilter {
  all,
  meteor,
  conjunction,
  opposition,
  elongation,
  occultation,
  eclipse,
}

final class _EventsRequest {
  const _EventsRequest({
    required this.observer,
    required this.fromUtc,
    required this.horizonDays,
    required this.darkSkyBortle,
  });

  final Observer observer;
  final DateTime fromUtc;
  final int horizonDays;
  final int? darkSkyBortle;
}

CelestialEventsBundle _computeEventsBundle(_EventsRequest req) =>
    CelestialEventsService.upcoming(
      req.observer,
      req.fromUtc,
      horizon: Duration(days: req.horizonDays),
      darkSky: req.darkSkyBortle == null
          ? null
          : SkyBrightness.fromBortle(req.darkSkyBortle!),
    );

Future<CelestialEventsBundle> _defaultLoader(
  Observer observer,
  DateTime fromUtc,
  Duration horizon,
  SkyBrightness? darkSky,
) => compute<_EventsRequest, CelestialEventsBundle>(
  _computeEventsBundle,
  _EventsRequest(
    observer: observer,
    fromUtc: fromUtc,
    horizonDays: horizon.inDays,
    darkSkyBortle: darkSky?.bortle,
  ),
);

/// Upcoming special celestial events calendar and seasonal Messier Marathon
/// challenge screen.
class EventsPage extends StatefulWidget {
  const EventsPage({
    super.key,
    this.now,
    this.loader,
    this.initialHorizonDays = 90,
  });

  final DateTime? now;
  final CelestialEventsLoader? loader;
  final int initialHorizonDays;

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  static const List<int> _horizons = <int>[30, 90, 180];

  late int _horizonDays = _horizons.contains(widget.initialHorizonDays)
      ? widget.initialHorizonDays
      : 90;
  _EventFilter _filter = _EventFilter.all;
  final Set<String> _expandedIds = <String>{};

  CelestialEventsBundle? _bundle;
  Object? _error;
  bool _loading = false;
  String? _loadedKey;
  SiteController? _sites;

  DateTime get _nowUtc => (widget.now ?? DateTime.now()).toUtc();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SiteController next = LocationScope.of(context).sites;
    if (!identical(_sites, next)) {
      _sites?.removeListener(_onSiteChanged);
      _sites = next;
      _sites!.addListener(_onSiteChanged);
    }
    _ensureLoaded();
  }

  @override
  void dispose() {
    _sites?.removeListener(_onSiteChanged);
    super.dispose();
  }

  void _onSiteChanged() {
    _ensureLoaded();
  }

  String? _keyFor(ObservingSite? site) {
    if (site == null) {
      return null;
    }
    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final LocalDate today = LocalDate.forObservingInstant(_nowUtc, zoneId);
    return '${site.id}:${today.iso}:$_horizonDays:'
        '${site.skyOverride?.userStorage}';
  }

  void _ensureLoaded({bool force = false}) {
    final ObservingSite? site = _sites?.value.selected;
    if (site == null) {
      if (_bundle != null || _error != null || _loadedKey != null) {
        setState(() {
          _bundle = null;
          _error = null;
          _loadedKey = null;
          _loading = false;
        });
      }
      return;
    }
    final String? key = _keyFor(site);
    if (!force && key == _loadedKey) {
      return;
    }
    _loadedKey = key;
    setState(() {
      _loading = true;
      _error = null;
    });

    final Observer observer = Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    );
    final CelestialEventsLoader run = widget.loader ?? _defaultLoader;
    final String requestedKey = key!;

    unawaited(
      run(
        observer,
        _nowUtc,
        Duration(days: _horizonDays),
        site.skyOverride,
      ).then(
        (CelestialEventsBundle bundle) {
          if (!mounted || _loadedKey != requestedKey) {
            return;
          }
          setState(() {
            _bundle = bundle;
            _loading = false;
            _error = null;
          });
        },
        onError: (Object err) {
          if (!mounted || _loadedKey != requestedKey) {
            return;
          }
          setState(() {
            _error = err;
            _loading = false;
          });
        },
      ),
    );
  }

  bool _matchesFilter(CelestialEventItem item) => switch (_filter) {
    _EventFilter.all => true,
    _EventFilter.meteor => item.kind == CelestialEventKind.meteorShower,
    _EventFilter.conjunction =>
      item.kind == CelestialEventKind.lunarConjunction ||
          item.kind == CelestialEventKind.planetaryConjunction,
    _EventFilter.opposition => item.kind == CelestialEventKind.opposition,
    _EventFilter.elongation => item.kind == CelestialEventKind.maxElongation,
    _EventFilter.occultation =>
      item.kind == CelestialEventKind.lunarOccultation,
    _EventFilter.eclipse => item.kind == CelestialEventKind.lunarEclipse,
  };

  void _toggleExpanded(String id) {
    setState(() {
      if (!_expandedIds.remove(id)) {
        _expandedIds.add(id);
      }
    });
  }

  void _openSolarSafety() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) =>
            SolarSafetyGuidePage(contentReader: rootBundle.loadString),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final DisplayController? display = DisplayScope.maybeOf(context);
    final JournalController? journal = JournalScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[?_sites, ?journal]),
      builder: (BuildContext context, Widget? _) {
        final ObservingSite? site = _sites?.value.selected;

        final List<CelestialEventItem> filtered = _bundle == null
            ? const <CelestialEventItem>[]
            : _bundle!.allChronological.where(_matchesFilter).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.eventsPageTitle),
            actions: <Widget>[
              if (display != null)
                IconButton(
                  key: const ValueKey<String>('events-redlight-toggle'),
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
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: _MessierMarathonCard(
                              site: site,
                              nowUtc: _nowUtc,
                              journal: journal,
                              onOpenOrder: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (BuildContext _) =>
                                      MessierMarathonPage(now: widget.now),
                                ),
                              ),
                              onOpenAchievements: journal == null
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (BuildContext _) =>
                                            const JournalAchievementsPage(),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: _SatellitePassesEntryCard(
                              onOpen: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (BuildContext _) =>
                                      SatellitePassesPage(now: widget.now),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: _MinorBodiesEntryCard(
                              onOpen: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (BuildContext _) =>
                                      MinorBodiesPage(now: widget.now),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: _MilkyWayEntryCard(
                              onOpen: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (BuildContext _) =>
                                      MilkyWayPage(now: widget.now),
                                ),
                              ),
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
                              onSelectHorizon: (int days) {
                                if (_horizonDays == days) {
                                  return;
                                }
                                setState(() => _horizonDays = days);
                                _ensureLoaded(force: true);
                              },
                              onSelectFilter: (_EventFilter next) {
                                if (_filter == next) {
                                  return;
                                }
                                setState(() => _filter = next);
                              },
                            ),
                          ),
                        ),
                        if (_loading && _bundle == null)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                l10n.eventsLoading,
                                style: text.bodyMedium?.copyWith(
                                  color: p.muted,
                                ),
                              ),
                            ),
                          )
                        else if (_error != null && _bundle == null)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      l10n.eventsLoadFailed,
                                      style: text.bodyMedium?.copyWith(
                                        color: p.signal,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton(
                                      onPressed: () =>
                                          _ensureLoaded(force: true),
                                      child: Text(l10n.eventsRetry),
                                    ),
                                  ],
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
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      l10n.eventsEmptyTitle,
                                      style: text.titleMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      l10n.eventsEmptyBody,
                                      style: text.bodyMedium?.copyWith(
                                        color: p.muted,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate((
                                BuildContext context,
                                int index,
                              ) {
                                final CelestialEventItem item = filtered[index];
                                final bool expanded = _expandedIds.contains(
                                  item.id,
                                );
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _EventRowCard(
                                    item: item,
                                    timeZoneId: site.timeZoneId,
                                    locale: locale,
                                    expanded: expanded,
                                    onToggle: () => _toggleExpanded(item.id),
                                    onOpenSolarSafety: _openSolarSafety,
                                  ),
                                );
                              }, childCount: filtered.length),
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

class _NoSiteView extends StatelessWidget {
  const _NoSiteView({required this.onOpenLocations});

  final VoidCallback onOpenLocations;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.eventsNoSiteTitle, style: text.titleLarge),
              const SizedBox(height: 8),
              Text(
                l10n.eventsNoSiteBody,
                style: text.bodyMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onOpenLocations,
                child: Text(l10n.eventsOpenLocations),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessierMarathonCard extends StatelessWidget {
  const _MessierMarathonCard({
    required this.site,
    required this.nowUtc,
    required this.onOpenOrder,
    this.journal,
    this.onOpenAchievements,
  });

  final ObservingSite site;
  final DateTime nowUtc;
  final JournalController? journal;
  final VoidCallback onOpenOrder;
  final VoidCallback? onOpenAchievements;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final LocalDate localDate = LocalDate.forObservingInstant(nowUtc, zoneId);
    double? moonFrac;
    try {
      final double phaseDeg = AstroEngine.moonPhaseDeg(nowUtc);
      moonFrac = (0.5 * (1.0 - math.cos(phaseDeg * math.pi / 180.0))).clamp(
        0.0,
        1.0,
      );
    } on Object {
      moonFrac = null;
    }

    final MessierMarathonStatus status = MessierMarathonStatus.evaluate(
      localDate,
      latitudeDeg: site.latitudeDeg,
      moonIlluminationFraction: moonFrac,
    );

    final String badgeText = switch (status.phase) {
      MessierMarathonPhase.primeWindow => l10n.eventsMarathonPrimeBadge,
      MessierMarathonPhase.shoulderWindow => l10n.eventsMarathonShoulderBadge,
      MessierMarathonPhase.offSeason => l10n.eventsMarathonOffBadge,
    };
    final Color badgeColor = switch (status.phase) {
      MessierMarathonPhase.primeWindow => p.good,
      MessierMarathonPhase.shoulderWindow => p.accent,
      MessierMarathonPhase.offSeason => p.muted,
    };
    final String bodyText = switch (status.phase) {
      MessierMarathonPhase.primeWindow => l10n.eventsMarathonPrimeBody,
      MessierMarathonPhase.shoulderWindow => l10n.eventsMarathonShoulderBody,
      MessierMarathonPhase.offSeason => l10n.eventsMarathonOffBody(
        status.nextWindowStart.iso,
        status.daysUntilWindow,
      ),
    };

    final CollectionProgress? messier = journal == null
        ? null
        : AchievementReport.compute(journal!.entries).messier;
    final int? moonPct = moonFrac == null ? null : (moonFrac * 100).round();

    return Container(
      key: const ValueKey<String>('events-messier-marathon-card'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: <Widget>[
              Text(l10n.eventsMarathonTitle, style: text.titleMedium),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: badgeColor),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Text(
                  badgeText,
                  style: text.labelMedium?.copyWith(color: badgeColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(bodyText, style: text.bodyMedium?.copyWith(color: p.text)),
          if (status.isSouthernHemisphere) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.eventsMarathonSouthernNote,
              style: text.bodySmall?.copyWith(color: p.muted),
            ),
          ],
          if (moonPct != null &&
              status.phase != MessierMarathonPhase.offSeason) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              switch (status.moonRating!) {
                MessierMarathonMoonRating.good => l10n.eventsMarathonMoonGood(
                  moonPct,
                ),
                MessierMarathonMoonRating.fair => l10n.eventsMarathonMoonFair(
                  moonPct,
                ),
                MessierMarathonMoonRating.bright =>
                  l10n.eventsMarathonMoonBright(moonPct),
              },
              style: text.bodySmall?.copyWith(
                color: status.moonRating == MessierMarathonMoonRating.bright
                    ? p.signal
                    : p.muted,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              key: const ValueKey<String>('events-marathon-order-btn'),
              onPressed: onOpenOrder,
              child: Text(l10n.marathonOrderTitle),
            ),
          ),
          if (messier != null) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: <Widget>[
                Text(
                  l10n.eventsMarathonProgress(
                    messier.observedCount,
                    messier.total,
                  ),
                  style: sn.figures(size: 13).copyWith(color: p.accent),
                ),
                if (onOpenAchievements != null)
                  TextButton(
                    key: const ValueKey<String>(
                      'events-marathon-achievements-btn',
                    ),
                    onPressed: onOpenAchievements,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(l10n.eventsMarathonOpenAchievements),
                  ),
              ],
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
    required this.onSelectHorizon,
    required this.onSelectFilter,
  });

  final int horizonDays;
  final List<int> horizons;
  final _EventFilter filter;
  final ValueChanged<int> onSelectHorizon;
  final ValueChanged<_EventFilter> onSelectFilter;

  String _horizonLabel(int days, AppLocalizations l10n) => switch (days) {
    30 => l10n.eventsHorizon30,
    90 => l10n.eventsHorizon90,
    _ => l10n.eventsHorizon180,
  };

  String _filterLabel(_EventFilter f, AppLocalizations l10n) => switch (f) {
    _EventFilter.all => l10n.eventsFilterAll,
    _EventFilter.meteor => l10n.eventsFilterMeteor,
    _EventFilter.conjunction => l10n.eventsFilterConjunction,
    _EventFilter.opposition => l10n.eventsFilterOpposition,
    _EventFilter.elongation => l10n.eventsFilterElongation,
    _EventFilter.occultation => l10n.eventsFilterOccultation,
    _EventFilter.eclipse => l10n.eventsFilterEclipse,
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final int d in horizons)
              ChoiceChip(
                key: ValueKey<String>('events-horizon-$d'),
                label: Text(_horizonLabel(d, l10n)),
                selected: horizonDays == d,
                onSelected: (_) => onSelectHorizon(d),
                showCheckmark: false,
                side: BorderSide(color: horizonDays == d ? p.accent : p.rule),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final _EventFilter f in _EventFilter.values)
              ChoiceChip(
                key: ValueKey<String>('events-filter-${f.name}'),
                label: Text(_filterLabel(f, l10n)),
                selected: filter == f,
                onSelected: (_) => onSelectFilter(f),
                showCheckmark: false,
                side: BorderSide(color: filter == f ? p.accent : p.rule),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _EventRowCard extends StatelessWidget {
  const _EventRowCard({
    required this.item,
    required this.timeZoneId,
    required this.locale,
    required this.expanded,
    required this.onToggle,
    required this.onOpenSolarSafety,
  });

  final CelestialEventItem item;
  final String timeZoneId;
  final Locale locale;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onOpenSolarSafety;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final bool hasSunWarning = EventsFormat.needsSunSafetyWarning(item);

    return Container(
      key: ValueKey<String>('event-row-${item.id}'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(
          color: hasSunWarning ? p.signal : (expanded ? p.accent : p.rule),
        ),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 24,
                    child: Text(
                      EventsFormat.glyphFor(item),
                      style: text.titleMedium?.copyWith(
                        color: hasSunWarning ? p.signal : p.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 2,
                          children: <Widget>[
                            Text(
                              EventsFormat.title(item, l10n, locale),
                              style: text.titleMedium,
                            ),
                            Text(
                              EventsFormat.localDateTime(
                                item.peakUtc,
                                timeZoneId,
                              ),
                              style: sn
                                  .figures(size: 12)
                                  .copyWith(color: p.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              EventsFormat.categoryLabel(item.kind, l10n),
                              style: text.labelMedium?.copyWith(color: p.muted),
                            ),
                            Text(
                              EventsFormat.summary(item, l10n),
                              style: sn
                                  .figures(size: 12)
                                  .copyWith(color: p.text),
                            ),
                          ],
                        ),
                        if (hasSunWarning) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            EventsFormat.sunWarning(item, l10n),
                            style: text.bodySmall?.copyWith(color: p.signal),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 18,
                    color: p.muted,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...<Widget>[
            Divider(height: AppTheme.hairline, color: p.rule),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _DetailTable(rows: _detailRows(item, timeZoneId, l10n)),
                  if (hasSunWarning) ...<Widget>[
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: ValueKey<String>('event-solar-safety-${item.id}'),
                      onPressed: onOpenSolarSafety,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.signal),
                        foregroundColor: p.signal,
                      ),
                      child: Text(l10n.eventsOpenSolarSafety),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<(String, String)> _detailRows(
    CelestialEventItem item,
    String tz,
    AppLocalizations l10n,
  ) {
    final List<(String, String)> rows = <(String, String)>[
      (l10n.eventsLocalTimeLabel, EventsFormat.localDateTime(item.peakUtc, tz)),
      (l10n.eventsUtcTimeLabel, EventsFormat.utcDateTime(item.peakUtc)),
    ];
    switch (item) {
      case MeteorShowerEventItem(event: final MeteorShowerEvent e):
        final String rateStr = e.estimatedPeakRate.toStringAsFixed(0);
        rows.add((
          l10n.eventsDetailRate,
          e.shower.isVariableZhr
              ? l10n.eventsDetailRateVariable(rateStr, e.shower.zhr)
              : l10n.eventsDetailRateValue(rateStr, e.shower.zhr),
        ));
        if (e.peakRadiantAltitudeDeg != null) {
          rows.add((
            l10n.eventsDetailRadiantPeak,
            '${e.peakRadiantAltitudeDeg!.toStringAsFixed(0)}°',
          ));
        }
        rows.add((
          l10n.eventsDetailMoonImpact,
          EventsFormat.moonInterferenceLabel(e.moonInterference, l10n),
        ));
        if (e.shower.parentBody != null) {
          rows.add((l10n.eventsDetailParentBody, e.shower.parentBody!));
        }
      case ConjunctionEventItem(event: final ConjunctionEvent e):
        rows.add((
          l10n.eventsDetailSeparation,
          '${e.separationDeg.toStringAsFixed(2)}°',
        ));
        if (e.separationAtNightDeg != null) {
          rows.add((
            l10n.eventsDetailNightSeparation,
            '${e.separationAtNightDeg!.toStringAsFixed(2)}°',
          ));
        }
        rows.add((
          l10n.eventsDetailSunElongation,
          '${e.sunElongationDeg.toStringAsFixed(1)}°',
        ));
        rows.add((
          l10n.eventsDetailAltitudes,
          '${e.primaryAltitudeDeg.toStringAsFixed(0)}° / '
              '${e.secondaryAltitudeDeg.toStringAsFixed(0)}°',
        ));
        rows.add((
          l10n.eventsDetailObservable,
          e.isObservableAtNight ? l10n.eventsDetailYes : l10n.eventsDetailNo,
        ));
      case OppositionEventItem(event: final OppositionEvent e):
        rows.add((
          l10n.eventsDetailDistance,
          '${e.distanceAu.toStringAsFixed(3)} AU',
        ));
        rows.add((
          l10n.eventsDetailMagnitude,
          '${e.magnitude >= 0 ? '+' : ''}${e.magnitude.toStringAsFixed(2)} mag',
        ));
        rows.add((
          l10n.eventsDetailDiameter,
          '${e.apparentDiameterArcsec.toStringAsFixed(1)}"',
        ));
      case MaxElongationEventItem(event: final MaxElongationEvent e):
        rows.add((
          l10n.eventsDetailElongationAngle,
          '${e.elongationDeg.toStringAsFixed(1)}°',
        ));
        rows.add((
          l10n.eventsDetailMagnitude,
          '${e.magnitude >= 0 ? '+' : ''}${e.magnitude.toStringAsFixed(2)} mag',
        ));
        rows.add((
          l10n.eventsDetailIllumination,
          '${(e.illuminatedFraction * 100).round()}%',
        ));
        rows.add((
          l10n.eventsDetailTwilightAlt,
          e.altitudeAtTwilightDeg == null
              ? l10n.eventsDetailPolarNoTwilight
              : '${e.altitudeAtTwilightDeg!.toStringAsFixed(1)}°',
        ));
      case LunarOccultationEventItem(event: final LunarOccultationEvent e):
        rows.add((
          l10n.eventsDetailOccultationTimes,
          '${EventsFormat.localClock(e.immersionUtc, tz)} – '
              '${EventsFormat.localClock(e.emersionUtc, tz)}',
        ));
        rows.add((
          l10n.eventsDetailDuration,
          l10n.eventsDurationMinutes(e.duration.inMinutes),
        ));
        rows.add((
          l10n.eventsDetailGrazing,
          e.isGrazing ? l10n.eventsDetailYes : l10n.eventsDetailNo,
        ));
        rows.add((
          l10n.eventsDetailImmersionLimb,
          e.isDarkLimbImmersion ? l10n.eventsLimbDark : l10n.eventsLimbBright,
        ));
      case PlanetOccultationEventItem(event: final PlanetOccultationEvent e):
        String clock(DateTime t) => EventsFormat.localClock(t, tz);
        rows.add((
          l10n.eventsDetailDisappears,
          e.immersionEndUtc == null
              ? clock(e.immersionStartUtc)
              : '${clock(e.immersionStartUtc)} – '
                    '${clock(e.immersionEndUtc!)}',
        ));
        rows.add((
          l10n.eventsDetailReappears,
          e.emersionStartUtc == null
              ? clock(e.emersionEndUtc)
              : '${clock(e.emersionStartUtc!)} – '
                    '${clock(e.emersionEndUtc)}',
        ));
        rows.add((
          l10n.eventsDetailDuration,
          l10n.eventsDurationMinutes(e.duration.inMinutes),
        ));
        rows.add((
          l10n.eventsDetailPartial,
          e.isPartial ? l10n.eventsDetailYes : l10n.eventsDetailNo,
        ));
        rows.add((
          l10n.eventsDetailDiameter,
          '${(e.planetSemiDiameterArcsec * 2).toStringAsFixed(1)}"',
        ));
        rows.add((
          l10n.eventsDetailPlanetAltitude,
          '${e.planetAltitudeAtImmersionDeg.toStringAsFixed(0)}° / '
              '${e.planetAltitudeAtEmersionDeg.toStringAsFixed(0)}°',
        ));
        rows.add((
          l10n.eventsDetailSunElongation,
          '${e.sunElongationDeg.toStringAsFixed(0)}°',
        ));
        rows.add((
          l10n.eventsDetailImmersionLimb,
          e.isDarkLimbImmersion ? l10n.eventsLimbDark : l10n.eventsLimbBright,
        ));
      case LunarEclipseEventItem(event: final LunarEclipseEvent e):
        rows.add((
          l10n.eventsDetailEclipseKind,
          EventsFormat.eclipseKindLabel(e.eclipse.kind, l10n),
        ));
        rows.add((
          l10n.eventsDetailEclipseVisibility,
          e.isVisible ? l10n.eventsDetailVisible : l10n.eventsDetailNotVisible,
        ));
        rows.add((
          l10n.eventsDetailPeakAlt,
          '${e.moonAltitudeAtPeakDeg.toStringAsFixed(0)}°',
        ));
    }
    return rows;
  }
}

class _DetailTable extends StatelessWidget {
  const _DetailTable({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      children: <Widget>[
        for (int i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0) Divider(height: AppTheme.hairline, color: p.rule),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Text(
                    rows[i].$1,
                    style: text.labelMedium?.copyWith(color: p.muted),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(
                    rows[i].$2,
                    style: sn.figures(size: 12).copyWith(color: p.text),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SatellitePassesEntryCard extends StatelessWidget {
  const _SatellitePassesEntryCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey<String>('events-satellites-card'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(3),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Widget info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.satellitesEntryTitle,
                style: text.titleMedium?.copyWith(color: p.text),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.satellitesEntrySubtitle,
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            ],
          );
          final Widget action = TextButton(
            key: const ValueKey<String>('events-open-satellites'),
            onPressed: onOpen,
            child: Text(l10n.satellitesEntryAction),
          );
          if (constraints.maxWidth >= 520) {
            return Row(
              children: <Widget>[
                Expanded(child: info),
                const SizedBox(width: 12),
                action,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[info, const SizedBox(height: 6), action],
          );
        },
      ),
    );
  }
}

class _MinorBodiesEntryCard extends StatelessWidget {
  const _MinorBodiesEntryCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey<String>('events-minor-bodies-card'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(3),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Widget info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.minorBodiesEntryTitle,
                style: text.titleMedium?.copyWith(color: p.text),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.minorBodiesEntrySubtitle,
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            ],
          );
          final Widget action = TextButton(
            key: const ValueKey<String>('events-open-minor-bodies'),
            onPressed: onOpen,
            child: Text(l10n.minorBodiesEntryAction),
          );
          if (constraints.maxWidth >= 520) {
            return Row(
              children: <Widget>[
                Expanded(child: info),
                const SizedBox(width: 12),
                action,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[info, const SizedBox(height: 6), action],
          );
        },
      ),
    );
  }
}

class _MilkyWayEntryCard extends StatelessWidget {
  const _MilkyWayEntryCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey<String>('events-milky-way-card'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(3),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Widget info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.milkyWayEntryTitle,
                style: text.titleMedium?.copyWith(color: p.text),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.milkyWayEntrySubtitle,
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            ],
          );
          final Widget action = TextButton(
            key: const ValueKey<String>('events-open-milky-way'),
            onPressed: onOpen,
            child: Text(l10n.milkyWayPageTitle),
          );
          if (constraints.maxWidth >= 520) {
            return Row(
              children: <Widget>[
                Expanded(child: info),
                const SizedBox(width: 12),
                action,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[info, const SizedBox(height: 6), action],
          );
        },
      ),
    );
  }
}
