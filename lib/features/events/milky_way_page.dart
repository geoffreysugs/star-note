import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/data/sky_glow_atlas.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/plan/milky_way.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/sky/sky_brightness.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../imaging/exposure_advice_panel.dart';
import '../location/locations_page.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart' show RedLightToggleIcon;
import 'milky_way_chart.dart';

/// Observatory-ledger guide for Galactic Core rise/transit/set times,
/// Milky Way arch panorama windows, and a 12-month season overview.
class MilkyWayPage extends StatefulWidget {
  const MilkyWayPage({
    super.key,
    this.now,
    this.initialDate,
    this.skyBrightness,
    @visibleForTesting this.skyBrightnessLoader,
  });

  final DateTime? now;
  final LocalDate? initialDate;
  final SkyBrightness? skyBrightness;

  /// Optional test hook overriding [SkyGlowAtlas] lookup when
  /// [skyBrightness] is not supplied directly.
  @visibleForTesting
  final Future<SkyBrightness?> Function(ObservingSite site)?
  skyBrightnessLoader;

  @override
  State<MilkyWayPage> createState() => _MilkyWayPageState();
}

class _MilkyWayPageState extends State<MilkyWayPage> {
  SiteController? _sites;
  LocalDate? _selectedDate;
  String? _loadedSiteId;
  MilkyWayNightPlan? _nightPlan;
  List<MilkyWayMonthSummary> _yearOverview = const <MilkyWayMonthSummary>[];

  Future<SkyGlowAtlas>? _atlasFuture;
  SkyBrightness? _loadedSkyBrightness;
  String? _skyBrightnessSiteKey;
  int _skyLoadGeneration = 0;

  DateTime get _nowUtc => (widget.now ?? DateTime.now()).toUtc();
  SkyBrightness? get _effectiveSkyBrightness =>
      widget.skyBrightness ??
      _sites?.value.selected?.skyOverride ??
      _loadedSkyBrightness;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SiteController next = LocationScope.of(context).sites;
    if (!identical(_sites, next)) {
      _sites?.removeListener(_onSiteChanged);
      _sites = next;
      _sites!.addListener(_onSiteChanged);
    }
    _recomputeIfNeeded();
  }

  @override
  void didUpdateWidget(covariant MilkyWayPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool brightnessChanged =
        oldWidget.skyBrightness != widget.skyBrightness;
    final bool loaderChanged =
        oldWidget.skyBrightnessLoader != widget.skyBrightnessLoader;
    if (brightnessChanged || loaderChanged) {
      if (widget.skyBrightness != null) {
        _loadedSkyBrightness = null;
        _skyBrightnessSiteKey = null;
        _skyLoadGeneration++;
      } else {
        _skyBrightnessSiteKey = null;
      }
      _recomputeIfNeeded(forceNight: true, forceYear: true);
    }
  }

  @override
  void dispose() {
    _sites?.removeListener(_onSiteChanged);
    super.dispose();
  }

  void _onSiteChanged() {
    _recomputeIfNeeded(forceYear: true);
  }

  String _zoneOf(ObservingSite site) =>
      TimeZoneRules.isKnown(site.timeZoneId) ? site.timeZoneId : 'Etc/UTC';

  String _siteSkyKey(ObservingSite site) =>
      '${site.id}:${site.latitudeDeg.toStringAsFixed(5)}:'
      '${site.longitudeDeg.toStringAsFixed(5)}:'
      '${site.skyOverride?.userStorage}';

  Future<void> _loadSkyBrightness(ObservingSite site, int generation) async {
    SkyBrightness? loaded;
    try {
      if (widget.skyBrightnessLoader != null) {
        loaded = await widget.skyBrightnessLoader!(site);
      } else {
        final SkyGlowAtlas atlas = await (_atlasFuture ??=
            SkyGlowAtlas.openAsset());
        loaded = atlas.sample(site.latitudeDeg, site.longitudeDeg).brightness;
      }
    } on Object {
      if (widget.skyBrightnessLoader == null) {
        _atlasFuture = null;
      }
      return;
    }
    if (!mounted ||
        generation != _skyLoadGeneration ||
        widget.skyBrightness != null) {
      return;
    }
    _loadedSkyBrightness = loaded;
    if (loaded != null) {
      _recomputeIfNeeded(forceNight: true, forceYear: true);
    }
  }

  void _recomputeIfNeeded({bool forceNight = false, bool forceYear = false}) {
    final ObservingSite? site = _sites?.value.selected;
    if (site == null) {
      _loadedSkyBrightness = null;
      _skyBrightnessSiteKey = null;
      _skyLoadGeneration++;
      if (_nightPlan != null || _yearOverview.isNotEmpty) {
        setState(() {
          _nightPlan = null;
          _yearOverview = const <MilkyWayMonthSummary>[];
          _loadedSiteId = null;
        });
      }
      return;
    }

    if (widget.skyBrightness == null) {
      final String skyKey = _siteSkyKey(site);
      if (_skyBrightnessSiteKey != skyKey) {
        _skyBrightnessSiteKey = skyKey;
        _loadedSkyBrightness = null;
        final int gen = ++_skyLoadGeneration;
        unawaited(_loadSkyBrightness(site, gen));
      }
    }

    final String zoneId = _zoneOf(site);
    final LocalDate date =
        _selectedDate ??
        widget.initialDate ??
        LocalDate.forObservingInstant(_nowUtc, zoneId);
    final bool siteChanged = _loadedSiteId != site.id;

    if (!forceNight &&
        !forceYear &&
        !siteChanged &&
        _nightPlan != null &&
        _nightPlan!.date == date) {
      return;
    }

    _selectedDate = date;
    _loadedSiteId = site.id;

    final SkyBrightness? skyBrightness = _effectiveSkyBrightness;
    final MilkyWayNightPlan plan = MilkyWayGuide.computeNight(
      site,
      date,
      skyBrightness: skyBrightness,
    );
    final List<MilkyWayMonthSummary> overview =
        (forceYear || siteChanged || _yearOverview.isEmpty)
        ? MilkyWayGuide.computeYearOverview(
            site,
            LocalDate(date.year, date.month, 1),
            skyBrightness: skyBrightness,
          )
        : _yearOverview;

    setState(() {
      _nightPlan = plan;
      _yearOverview = overview;
    });
  }

  void _stepDate(int deltaDays) {
    final ObservingSite? site = _sites?.value.selected;
    if (site == null || _selectedDate == null) {
      return;
    }
    final DateTime d = DateTime.utc(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
    ).add(Duration(days: deltaDays));
    _selectedDate = LocalDate(d.year, d.month, d.day);
    _recomputeIfNeeded();
  }

  void _jumpToDate(LocalDate target) {
    _selectedDate = target;
    _recomputeIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DisplayController? display = DisplayScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[?_sites]),
      builder: (BuildContext context, Widget? _) {
        final ObservingSite? site = _sites?.value.selected;
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.milkyWayPageTitle),
            actions: <Widget>[
              if (display != null)
                IconButton(
                  key: const ValueKey<String>('milky-way-redlight-toggle'),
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
              : _nightPlan == null
              ? Center(child: Text(l10n.milkyWayLoading))
              : _buildContent(context, site, _nightPlan!),
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    ObservingSite site,
    MilkyWayNightPlan plan,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final String zoneId = _zoneOf(site);

    final Color ratingColor = switch (plan.rating) {
      MilkyWayRating.excellent || MilkyWayRating.good => p.good,
      MilkyWayRating.fair => p.accent,
      MilkyWayRating.poor => p.signal,
      MilkyWayRating.notVisible => p.muted,
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: <Widget>[
            _DateHeaderRow(
              siteName: site.name,
              dateIso: plan.date.iso,
              ratingLabel: _ratingLabel(l10n, plan.rating),
              ratingColor: ratingColor,
              onPrev: () => _stepDate(-1),
              onNext: () => _stepDate(1),
            ),
            const SizedBox(height: 12),
            if (plan.isPolarDay)
              _NoticeBox(text: l10n.milkyWayPolarDayNotice, color: p.signal)
            else if (plan.neverRises)
              _NoticeBox(text: l10n.milkyWayNeverRisesNotice, color: p.muted),
            if (plan.bortle != null && plan.bortle! >= 5) ...<Widget>[
              const SizedBox(height: 8),
              _NoticeBox(
                text: l10n.milkyWayBortleWarning(plan.bortle!),
                color: p.signal,
              ),
            ],
            const SizedBox(height: 16),
            _SectionHeader(title: l10n.milkyWayCoreHeading),
            const SizedBox(height: 6),
            _LedgerTable(
              rows: <Widget>[
                _LedgerRow(
                  label: l10n.milkyWayCoreRiseLabel,
                  value: plan.coreRiseUtc == null
                      ? '—'
                      : '${_formatTime(plan.coreRiseUtc!, zoneId)} · ${_formatAz(l10n, plan.coreRiseAzDeg!)}',
                ),
                _LedgerRow(
                  label: l10n.milkyWayCoreTransitLabel,
                  value: plan.coreTransitUtc == null
                      ? '—'
                      : '${_formatTime(plan.coreTransitUtc!, zoneId)} · ${l10n.milkyWayAltFormat(plan.coreTransitAltDeg!.toStringAsFixed(0))}',
                ),
                _LedgerRow(
                  label: l10n.milkyWayCoreSetLabel,
                  value: plan.coreSetUtc == null
                      ? '—'
                      : '${_formatTime(plan.coreSetUtc!, zoneId)} · ${_formatAz(l10n, plan.coreSetAzDeg!)}',
                ),
                _LedgerRow(
                  label: l10n.milkyWayCoreWindowLabel,
                  value: plan.coreDarkWindow == null
                      ? l10n.milkyWayCoreNoWindow
                      : '${_formatTime(plan.coreDarkWindow!.fromUtc, zoneId)}–${_formatTime(plan.coreDarkWindow!.toUtc, zoneId)} (${_formatDuration(l10n, plan.coreDarkWindow!.duration)})',
                  highlight: plan.coreDarkWindow != null,
                ),
                _LedgerRow(
                  label: l10n.milkyWayMoonLabel,
                  value: _moonSummary(l10n, plan),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SectionHeader(title: l10n.milkyWayChartHeading),
            const SizedBox(height: 8),
            MilkyWayAltitudeChart(
              plan: plan,
              zoneId: zoneId,
              semanticsLabel: l10n.milkyWayChartSemantics,
              coreLegend: l10n.milkyWayChartLegendCore,
              thresholdLegend: l10n.milkyWayChartLegendThreshold,
            ),
            const SizedBox(height: 20),
            _SectionHeader(title: l10n.milkyWayArchHeading),
            const SizedBox(height: 6),
            if (plan.archWindow == null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: p.rule),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  l10n.milkyWayArchNone,
                  style: text.bodyMedium?.copyWith(color: p.muted),
                ),
              )
            else
              _LedgerTable(
                rows: <Widget>[
                  _LedgerRow(
                    label: l10n.milkyWayArchBestWindow,
                    value:
                        '${_formatTime(plan.archWindow!.fromUtc, zoneId)}–${_formatTime(plan.archWindow!.toUtc, zoneId)}',
                    highlight: true,
                  ),
                  _LedgerRow(
                    label: l10n.milkyWayArchPeakLabel,
                    value:
                        '${_formatTime(plan.archWindow!.peakTimeUtc, zoneId)} · ${plan.archWindow!.direction == MilkyWayArchDirection.rising ? l10n.milkyWayArchDirectionRising : l10n.milkyWayArchDirectionSetting}',
                  ),
                  _LedgerRow(
                    label: l10n.milkyWayArchBandAltLabel,
                    value: l10n.milkyWayAltFormat(
                      plan.archWindow!.archPeakAltDeg.toStringAsFixed(0),
                    ),
                  ),
                  _LedgerRow(
                    label: l10n.milkyWayArchCoreAltLabel,
                    value:
                        '${l10n.milkyWayAltFormat(plan.archWindow!.coreAltAtPeakDeg.toStringAsFixed(0))} · ${_formatAz(l10n, plan.archWindow!.coreAzAtPeakDeg)}',
                  ),
                  _LedgerRow(
                    label: l10n.milkyWayArchScoreLabel,
                    value: '${plan.archWindow!.score.round()} / 100',
                  ),
                ],
              ),
            const SizedBox(height: 22),
            MilkyWayExposureAdvice(bortle: plan.bortle),
            const SizedBox(height: 22),
            _SectionHeader(title: l10n.milkyWaySeasonHeading),
            const SizedBox(height: 4),
            Text(
              l10n.milkyWaySeasonHint,
              style: text.bodySmall?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 8),
            _SeasonOverviewTable(
              months: _yearOverview,
              selectedMonth: plan.date.month,
              selectedYear: plan.date.year,
              zoneId: zoneId,
              onSelectDate: _jumpToDate,
            ),
          ],
        ),
      ),
    );
  }

  String _moonSummary(AppLocalizations l10n, MilkyWayNightPlan plan) {
    final int illumPct = (plan.moonIlluminationAtMidnight * 100).round();
    final MilkyWayCoreWindow? w = plan.coreDarkWindow;
    if (w == null) {
      return '$illumPct%';
    }
    if (w.moonBelowHorizonFraction >= 0.999) {
      return '$illumPct% · ${l10n.milkyWayMoonDownAllWindow}';
    }
    final int downPct = (w.moonBelowHorizonFraction * 100).round();
    return '$illumPct% · ${l10n.milkyWayMoonUpDetail(downPct, w.minMoonSeparationDeg.round())}';
  }

  String _formatDuration(AppLocalizations l10n, Duration d) {
    final int hours = d.inHours;
    final int minutes = d.inMinutes.remainder(60);
    return l10n.milkyWayCoreDuration(hours, minutes);
  }
}

class _DateHeaderRow extends StatelessWidget {
  const _DateHeaderRow({
    required this.siteName,
    required this.dateIso,
    required this.ratingLabel,
    required this.ratingColor,
    required this.onPrev,
    required this.onNext,
  });

  final String siteName;
  final String dateIso;
  final String ratingLabel;
  final Color ratingColor;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconButton(
                key: const ValueKey<String>('milky-way-prev-night'),
                tooltip: l10n.milkyWayPrevNight,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                padding: EdgeInsets.zero,
                onPressed: onPrev,
                icon: const Icon(Icons.chevron_left, size: 20),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    dateIso,
                    maxLines: 1,
                    style: text.titleMedium?.copyWith(
                      fontFamily: 'IBMPlexMono',
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey<String>('milky-way-next-night'),
                tooltip: l10n.milkyWayNextNight,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                padding: EdgeInsets.zero,
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right, size: 20),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  siteName,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  border: Border.all(color: ratingColor),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  ratingLabel,
                  style: text.labelSmall?.copyWith(color: ratingColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _NoticeBox extends StatelessWidget {
  const _NoticeBox({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: color, width: 3)),
        color: color.withValues(alpha: 0.08),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
      ),
    );
  }
}

class _LedgerTable extends StatelessWidget {
  const _LedgerTable({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.rule),
            rows[i],
          ],
        ],
      ),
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
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(color: p.muted),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: text.bodyMedium?.copyWith(
                fontFamily: 'IBMPlexMono',
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                color: highlight ? p.accent : p.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeasonOverviewTable extends StatelessWidget {
  const _SeasonOverviewTable({
    required this.months,
    required this.selectedMonth,
    required this.selectedYear,
    required this.zoneId,
    required this.onSelectDate,
  });

  final List<MilkyWayMonthSummary> months;
  final int selectedMonth;
  final int selectedYear;
  final String zoneId;
  final ValueChanged<LocalDate> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < months.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.rule),
            Builder(
              builder: (BuildContext context) {
                final MilkyWayMonthSummary m = months[i];
                final bool active =
                    m.year == selectedYear && m.month == selectedMonth;
                final double barFrac = (m.coreDarkHours / 8.0).clamp(0.0, 1.0);
                final Color barColor = switch (m.rating) {
                  MilkyWayRating.excellent || MilkyWayRating.good => p.good,
                  MilkyWayRating.fair => p.accent,
                  MilkyWayRating.poor => p.signal,
                  MilkyWayRating.notVisible => p.rule,
                };
                return InkWell(
                  onTap: () => onSelectDate(m.sampleDate),
                  child: Container(
                    color: active
                        ? p.accent.withValues(alpha: 0.08)
                        : Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: <Widget>[
                        Flexible(
                          flex: 3,
                          fit: FlexFit.tight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${m.year}-${m.month.toString().padLeft(2, '0')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(
                                  fontFamily: 'IBMPlexMono',
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: active ? p.accent : p.text,
                                ),
                              ),
                              Text(
                                _ratingLabel(l10n, m.rating),
                                style: text.labelSmall?.copyWith(
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: ClipRect(
                              child: Stack(
                                children: <Widget>[
                                  Container(
                                    height: 6,
                                    color: p.rule.withValues(alpha: 0.5),
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: barFrac,
                                    child: Container(
                                      height: 6,
                                      color: barColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Flexible(
                          flex: 2,
                          fit: FlexFit.tight,
                          child: Text(
                            l10n.milkyWayMonthCoreHours(
                              m.coreDarkHours.toStringAsFixed(1),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: text.bodySmall?.copyWith(
                              fontFamily: 'IBMPlexMono',
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 2,
                          fit: FlexFit.tight,
                          child: Text(
                            m.coreRiseUtc == null
                                ? '—'
                                : _formatTime(m.coreRiseUtc!, zoneId),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: text.bodySmall?.copyWith(
                              fontFamily: 'IBMPlexMono',
                              color: p.muted,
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
              },
            ),
          ],
        ],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.eventsNoSiteTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onOpenLocations,
              child: Text(l10n.eventsOpenLocations),
            ),
          ],
        ),
      ),
    );
  }
}

String _ratingLabel(AppLocalizations l10n, MilkyWayRating rating) =>
    switch (rating) {
      MilkyWayRating.excellent => l10n.milkyWayRatingExcellent,
      MilkyWayRating.good => l10n.milkyWayRatingGood,
      MilkyWayRating.fair => l10n.milkyWayRatingFair,
      MilkyWayRating.poor => l10n.milkyWayRatingPoor,
      MilkyWayRating.notVisible => l10n.milkyWayRatingNotVisible,
    };

String _formatTime(DateTime utc, String zoneId) {
  final DateTime u = utc.toUtc();
  final DateTime local = u.add(TimeZoneRules.offsetAt(zoneId, u));
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _formatAz(AppLocalizations l10n, double azDeg) {
  final int idx = (((azDeg % 360) + 360) % 360 / 45.0).round() % 8;
  final String dir = switch (idx) {
    0 => l10n.compassN,
    1 => l10n.compassNE,
    2 => l10n.compassE,
    3 => l10n.compassSE,
    4 => l10n.compassS,
    5 => l10n.compassSW,
    6 => l10n.compassW,
    _ => l10n.compassNW,
  };
  return l10n.milkyWayAzFormat(azDeg.round().toString(), dir);
}
