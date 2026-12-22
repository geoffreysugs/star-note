import 'dart:async' show Timer, unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/astro/time_span.dart';
import '../../core/astro/types.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/geo/observing_site.dart';
import '../../core/journal/journal.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/solar/solar_activity.dart';
import '../../core/solar/solar_day.dart';
import '../../core/solar/solar_events.dart';
import '../../core/solar/solar_safety.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/red_light_filter.dart';
import '../equipment/equipment_controller.dart';
import '../equipment/equipment_page.dart';
import '../equipment/equipment_presets_l10n.dart';
import '../journal/journal_controller.dart';
import '../journal/journal_log_button.dart';
import '../location/locations_page.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart';
import '../shell/app_shell.dart';
import '../tonight/tonight_format.dart';
import '../tutorials/glossary_text.dart';
import 'solar_altitude_chart.dart';
import 'solar_controller.dart';
import 'solar_format.dart';
import 'solar_safety_gate_view.dart';

/// Solar observing screen: mandatory first-entry safety notice, daytime solar
/// altitude timeline (>20° optimal window), certified-filter safety gate,
/// real-time NOAA SWPC solar activity, SDO/GONG reference imagery (wrapped in
/// [RedLightFilter]), filter-matched targets (with Ca-K imaging-only warning),
/// and offline eclipse/transit forecasts.
class SolarPage extends StatefulWidget {
  const SolarPage({super.key, this.now});

  /// Pinned "now" instant for deterministic widget tests.
  final DateTime? now;

  @override
  State<SolarPage> createState() => _SolarPageState();
}

class _SolarPageState extends State<SolarPage> {
  SiteController? _sites;
  EquipmentController? _equipment;
  SolarController? _solar;
  bool _liveTriggered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SiteController nextSites = LocationScope.of(context).sites;
    final EquipmentController nextEquipment = EquipmentScope.of(context);
    final SolarController nextSolar = SolarScope.of(context).controller;

    if (_sites != nextSites) {
      _sites?.removeListener(_onInputsChanged);
      _sites = nextSites;
      _sites!.addListener(_onInputsChanged);
    }
    if (_equipment != nextEquipment) {
      _equipment?.removeListener(_onInputsChanged);
      _equipment = nextEquipment;
      _equipment!.addListener(_onInputsChanged);
    }
    if (_solar != nextSolar) {
      _solar?.removeListener(_onSolarChanged);
      _solar = nextSolar;
      _solar!.addListener(_onSolarChanged);
      _liveTriggered = false;
    }

    if (!_solar!.value.safetyLoaded) {
      unawaited(_solar!.loadSafety());
    }
    _syncInputs();
    _maybeLoadLive();
  }

  @override
  void dispose() {
    _sites?.removeListener(_onInputsChanged);
    _equipment?.removeListener(_onInputsChanged);
    _solar?.removeListener(_onSolarChanged);
    super.dispose();
  }

  void _onInputsChanged() {
    _syncInputs();
  }

  void _onSolarChanged() {
    _maybeLoadLive();
  }

  void _syncInputs() {
    final SolarController? solar = _solar;
    if (solar == null) {
      return;
    }
    solar.syncInputs(
      site: _sites?.value.selected,
      profile: _equipment?.value.selected,
    );
  }

  void _maybeLoadLive() {
    final SolarController? solar = _solar;
    if (solar == null || _liveTriggered || !solar.value.safetyAcknowledged) {
      return;
    }
    _liveTriggered = true;
    unawaited(solar.ensureLiveDataLoaded());
  }

  void _openSafetyGuide(BuildContext context) {
    final SolarScope scope = SolarScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) =>
            SolarSafetyGuidePage(contentReader: scope.effectiveContentReader),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    final EquipmentController equipment = EquipmentScope.of(context);
    final SolarController solar = SolarScope.of(context).controller;
    final DisplayController? display = DisplayScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[sites, equipment, solar]),
      builder: (BuildContext context, Widget? _) {
        final SolarState state = solar.value;
        final bool acknowledged = state.safetyAcknowledged;
        final AppShellScope? shell = AppShellScope.maybeOf(context);
        final bool showCompactMenu = shell != null && !shell.showRail;

        return Scaffold(
          appBar: AppBar(
            title: Text('☉  ${l10n.solarPageTitle}'),
            actions: <Widget>[
              if (display != null)
                IconButton(
                  key: const ValueKey<String>('solar-redlight-toggle'),
                  tooltip: isRedLight
                      ? l10n.displayRedLightToggleOff
                      : l10n.displayRedLightToggleOn,
                  onPressed: () => unawaited(display.toggleRedLight()),
                  icon: RedLightToggleIcon(active: isRedLight),
                ),
              if (acknowledged) ...<Widget>[
                IconButton(
                  key: const ValueKey<String>('solar-appbar-guide'),
                  tooltip: l10n.solarSafetyGuideTitle,
                  onPressed: () => _openSafetyGuide(context),
                  icon: const Icon(Icons.menu_book_outlined, size: 20),
                ),
                IconButton(
                  key: const ValueKey<String>('solar-appbar-refresh'),
                  tooltip: l10n.solarRefreshAction,
                  onPressed:
                      state.activityLoading || state.isCurrentImageLoading
                      ? null
                      : () => unawaited(solar.refreshLiveData()),
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              ],
              if (showCompactMenu) const AppShellUtilityMenu(),
              const SizedBox(width: 4),
            ],
          ),
          body: !acknowledged
              ? SolarSafetyNoticeView(
                  onConfirm: solar.confirmSafetyNotice,
                  onOpenGuide: () => _openSafetyGuide(context),
                )
              : _SolarMainBody(
                  state: state,
                  controller: solar,
                  now: widget.now,
                  onOpenGuide: () => _openSafetyGuide(context),
                ),
        );
      },
    );
  }
}

class _SolarMainBody extends StatelessWidget {
  const _SolarMainBody({
    required this.state,
    required this.controller,
    required this.onOpenGuide,
    this.now,
  });

  final SolarState state;
  final SolarController controller;
  final VoidCallback onOpenGuide;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (state.safetySaveFailed) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(color: p.signal),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Text(
                    l10n.solarSafetySaveError,
                    style: text.bodySmall?.copyWith(color: p.signal),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _SiteAndDateStrip(state: state, controller: controller),
              const SizedBox(height: 14),
              if (state.site == null || state.dayWindow == null)
                _NoSitePanel(prompt: l10n.solarNoSitePrompt)
              else
                _DaytimeWindowPanel(
                  window: state.dayWindow!,
                  timeZoneId: state.site!.timeZoneId,
                  now: now,
                  liveNow: now == null && controller.isToday,
                  clock: controller.nowUtc,
                ),
              const SizedBox(height: 16),
              _FilterGateAndTargetsPanel(
                assessment: state.assessment,
                profile: state.profile,
                onOpenGuide: onOpenGuide,
              ),
              _SolarLogAction(state: state),
              const SizedBox(height: 16),
              _SolarActivityPanel(
                result: state.activityResult,
                loading: state.activityLoading,
                timeZoneId: state.site?.timeZoneId,
                onRefresh: () =>
                    unawaited(controller.loadActivity(forceRefresh: true)),
              ),
              const SizedBox(height: 16),
              _SolarImageryPanel(
                state: state,
                timeZoneId: state.site?.timeZoneId,
                onSelectChannel: (SolarImagerySource src) =>
                    unawaited(controller.selectImageSource(src)),
                onRefresh: () => unawaited(
                  controller.selectImageSource(
                    state.selectedImageSource,
                    forceRefresh: true,
                  ),
                ),
              ),
              if (state.specialEvents != null) ...<Widget>[
                const SizedBox(height: 16),
                _SolarEventsPanel(
                  events: state.specialEvents!,
                  timeZoneId: state.site?.timeZoneId,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The journal log action, offered only when the safety notice is accepted and
/// the selected equipment passes the solar filter check.
class _SolarLogAction extends StatelessWidget {
  const _SolarLogAction({required this.state});

  final SolarState state;

  @override
  Widget build(BuildContext context) {
    final JournalController? journal = JournalScope.maybeOf(context);
    final SolarDayWindow? window = state.dayWindow;
    final ObservingSite? site = state.site;
    if (journal == null ||
        window == null ||
        site == null ||
        !state.safetyAcknowledged ||
        !state.assessment.allowsTelescopeRecommendations ||
        !journal.canLogSolar(window)) {
      return const SizedBox.shrink();
    }
    final LocalDate date = LocalDate(
      state.localDate.year,
      state.localDate.month,
      state.localDate.day,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: JournalLogButton(
        targetId: JournalEntryBuilder.sunTarget().id,
        kind: JournalObservationKind.solar,
        date: date,
        onLog: (JournalController j) => j.logSolar(
          site: site,
          window: window,
          date: date,
          safety: state.assessment,
          equipment: state.profile,
        ),
      ),
    );
  }
}

class _SiteAndDateStrip extends StatelessWidget {
  const _SiteAndDateStrip({required this.state, required this.controller});

  final SolarState state;
  final SolarController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: <Widget>[
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (BuildContext _) => const LocationsPage(),
            ),
          ),
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  state.site?.name ?? l10n.locationsTitle,
                  style: text.titleMedium?.copyWith(color: p.text),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: p.muted),
              ],
            ),
          ),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 4,
          children: <Widget>[
            IconButton(
              key: const ValueKey<String>('solar-date-prev'),
              tooltip: l10n.solarDatePrev,
              visualDensity: VisualDensity.compact,
              onPressed: () => controller.shiftDate(-1),
              icon: const Icon(Icons.chevron_left, size: 18),
            ),
            Text(
              SolarFormat.plainDate(state.localDate),
              style: sn.figures(size: 13),
            ),
            IconButton(
              key: const ValueKey<String>('solar-date-next'),
              tooltip: l10n.solarDateNext,
              visualDensity: VisualDensity.compact,
              onPressed: () => controller.shiftDate(1),
              icon: const Icon(Icons.chevron_right, size: 18),
            ),
            if (!controller.isToday)
              TextButton(
                onPressed: controller.resetToday,
                child: Text(l10n.solarDateToday),
              ),
          ],
        ),
      ],
    );
  }
}

class _NoSitePanel extends StatelessWidget {
  const _NoSitePanel({required this.prompt});

  final String prompt;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(prompt, style: text.bodyMedium?.copyWith(color: p.text)),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext _) => const LocationsPage(),
              ),
            ),
            child: Text(l10n.locationsTitle),
          ),
        ],
      ),
    );
  }
}

class _DaytimeWindowPanel extends StatelessWidget {
  const _DaytimeWindowPanel({
    required this.window,
    required this.timeZoneId,
    required this.liveNow,
    required this.clock,
    this.now,
  });

  final SolarDayWindow window;
  final String timeZoneId;
  final DateTime? now;
  final bool liveNow;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final Color badgeColor = switch (window.daylight) {
      SolarDaylight.normal || SolarDaylight.polarDay => p.good,
      SolarDaylight.lowSun => p.accent,
      SolarDaylight.polarNight => p.signal,
    };

    final String sunriseText = window.sunrise == null
        ? l10n.solarMetricNoneToday
        : SolarFormat.localClock(window.sunrise!, timeZoneId);
    final String sunsetText = window.sunset == null
        ? l10n.solarMetricNoneToday
        : SolarFormat.localClock(window.sunset!, timeZoneId);
    final String noonText = SolarFormat.localClock(
      window.solarNoon.time,
      timeZoneId,
    );
    final String peakAltText = l10n.solarMetricPeakAlt(
      SolarFormat.altitude(window.maxAltitudeDeg),
    );

    final TimeSpan? primaryOptimal = window.primaryOptimalSpan;
    final String optimalText = primaryOptimal == null
        ? l10n.solarMetricNoneToday
        : SolarFormat.localSpan(
            primaryOptimal.start,
            primaryOptimal.end,
            timeZoneId,
          );
    final String? optimalSub = window.optimalDuration > Duration.zero
        ? SolarFormat.duration(window.optimalDuration, l10n)
        : null;

    final String summaryLine = switch (window.daylight) {
      SolarDaylight.polarNight => l10n.solarPolarNightSummary,
      SolarDaylight.lowSun => l10n.solarLowSunSummary(
        SolarFormat.altitude(window.maxAltitudeDeg, decimals: 1),
      ),
      SolarDaylight.normal || SolarDaylight.polarDay =>
        window.optimalDuration > Duration.zero
            ? l10n.solarOptimalSummary(
                SolarFormat.duration(window.optimalDuration, l10n),
              )
            : l10n.solarLowSunSummary(
                SolarFormat.altitude(window.maxAltitudeDeg, decimals: 1),
              ),
    };

    return _SectionPanel(
      title: l10n.solarDaytimeHeading,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: badgeColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              SolarFormat.daylightLabel(window.daylight, l10n),
              style: text.labelMedium?.copyWith(color: p.text),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 520;
              final List<Widget> cells = <Widget>[
                _MetricCell(
                  label: l10n.solarMetricSunrise,
                  value: sunriseText,
                  tabular: window.sunrise != null,
                ),
                _MetricCell(
                  label: l10n.solarMetricNoon,
                  value: noonText,
                  detail: peakAltText,
                  tabular: true,
                ),
                _MetricCell(
                  label: l10n.solarMetricSunset,
                  value: sunsetText,
                  tabular: window.sunset != null,
                ),
                _MetricCell(
                  label: l10n.solarMetricOptimal,
                  value: optimalText,
                  detail: optimalSub,
                  tabular: primaryOptimal != null,
                  accentValue: primaryOptimal != null,
                ),
              ];
              if (wide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < cells.length; i++) ...<Widget>[
                        if (i > 0)
                          VerticalDivider(
                            width: AppTheme.hairline,
                            color: p.rule,
                          ),
                        Expanded(child: cells[i]),
                      ],
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: cells[0]),
                      Expanded(child: cells[1]),
                    ],
                  ),
                  Divider(height: AppTheme.hairline, color: p.rule),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: cells[2]),
                      Expanded(child: cells[3]),
                    ],
                  ),
                ],
              );
            },
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: _LiveSolarAltitudeChart(
              window: window,
              timeZoneId: timeZoneId,
              now: now,
              liveNow: liveNow,
              clock: clock,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Text(
              summaryLine,
              style: text.bodySmall?.copyWith(color: p.muted, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveSolarAltitudeChart extends StatefulWidget {
  const _LiveSolarAltitudeChart({
    required this.window,
    required this.timeZoneId,
    required this.liveNow,
    required this.clock,
    this.now,
  });

  final SolarDayWindow window;
  final String timeZoneId;
  final DateTime? now;
  final bool liveNow;
  final DateTime Function() clock;

  @override
  State<_LiveSolarAltitudeChart> createState() =>
      _LiveSolarAltitudeChartState();
}

class _LiveSolarAltitudeChartState extends State<_LiveSolarAltitudeChart> {
  Timer? _clockTimer;
  DateTime? _liveInstant;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(_LiveSolarAltitudeChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveNow != widget.liveNow ||
        oldWidget.now != widget.now ||
        oldWidget.clock != widget.clock) {
      _syncTimer();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _syncTimer() {
    _clockTimer?.cancel();
    _clockTimer = null;
    if (widget.now == null && widget.liveNow) {
      _liveInstant = widget.clock().toUtc();
      _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) {
          setState(() {
            _liveInstant = widget.clock().toUtc();
          });
        }
      });
    } else {
      _liveInstant = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SolarAltitudeChart(
      window: widget.window,
      timeZoneId: widget.timeZoneId,
      now: widget.now ?? _liveInstant,
    );
  }
}

class _FilterGateAndTargetsPanel extends StatelessWidget {
  const _FilterGateAndTargetsPanel({
    required this.assessment,
    required this.profile,
    required this.onOpenGuide,
  });

  final SolarSafetyAssessment assessment;
  final EquipmentProfile? profile;
  final VoidCallback onOpenGuide;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    if (!assessment.allowsTelescopeRecommendations) {
      final String title =
          assessment.blockReason == SolarGateBlockReason.noEquipmentProfile
          ? l10n.solarBlockedNoEquipmentTitle
          : l10n.solarBlockedNoFilterTitle;

      return Container(
        key: const ValueKey<String>('solar-filter-blocked-banner'),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.signal),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: p.signal, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: text.titleMedium?.copyWith(color: p.signal)),
              const SizedBox(height: 8),
              Text(
                l10n.solarBlockedBody,
                style: text.bodyMedium?.copyWith(color: p.text, height: 1.5),
              ),
              if (assessment.hasUnsafeNightHAlphaOnly) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey<String>('solar-night-halpha-warning'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.background,
                    border: Border.all(color: p.signal),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Text(
                    l10n.solarNightHAlphaWarning,
                    style: text.bodySmall?.copyWith(
                      color: p.signal,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton(
                    key: const ValueKey<String>('solar-open-equipment'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => const EquipmentPage(),
                      ),
                    ),
                    child: Text(l10n.solarOpenEquipment),
                  ),
                  OutlinedButton(
                    key: const ValueKey<String>('solar-blocked-open-guide'),
                    onPressed: onOpenGuide,
                    child: Text(l10n.solarSafetyOpenGuide),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final bool hasCaK = assessment.recommendedTargets.any(
      (SolarObservationTarget t) => t.imagingOnly,
    );

    return _SectionPanel(
      key: const ValueKey<String>('solar-targets-panel'),
      title: l10n.solarFilterGateHeading,
      trailing: profile == null
          ? null
          : Text(
              profile!.name,
              style: text.labelMedium?.copyWith(color: p.muted),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                GlossaryText(
                  l10n.solarActiveFiltersLabel,
                  style: text.labelSmall?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final ObservingFilter f
                        in assessment.certifiedSolarFilters)
                      _TagChip(
                        label: EquipmentFormat.filter(f, l10n),
                        color: p.accent,
                      ),
                  ],
                ),
                if (assessment.hasUnsafeNightHAlphaOnly) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    l10n.solarNightHAlphaWarning,
                    key: const ValueKey<String>('solar-night-halpha-warning'),
                    style: text.bodySmall?.copyWith(
                      color: p.signal,
                      height: 1.45,
                    ),
                  ),
                ],
                if (hasCaK) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    key: const ValueKey<String>('solar-cak-imaging-note'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.background,
                      border: Border.all(color: p.signal),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Text(
                      l10n.solarImagingOnlyNote,
                      style: text.bodySmall?.copyWith(
                        color: p.signal,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          for (final SolarObservationTarget target
              in assessment.recommendedTargets) ...<Widget>[
            Divider(height: AppTheme.hairline, color: p.rule),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        SolarFormat.featureTitle(target.feature, l10n),
                        style: text.titleMedium?.copyWith(color: p.text),
                      ),
                      _TagChip(
                        label: EquipmentFormat.filter(
                          target.requiredFilter,
                          l10n,
                        ),
                        color: p.muted,
                      ),
                      if (target.imagingOnly)
                        _TagChip(
                          key: ValueKey<String>(
                            'solar-imaging-only-${target.feature.name}',
                          ),
                          label: l10n.solarImagingOnlyBadge,
                          color: p.signal,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    SolarFormat.featureNote(target.feature, l10n),
                    style: text.bodySmall?.copyWith(
                      color: p.muted,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SolarActivityPanel extends StatelessWidget {
  const _SolarActivityPanel({
    required this.result,
    required this.loading,
    required this.timeZoneId,
    required this.onRefresh,
  });

  final SolarActivityResult? result;
  final bool loading;
  final String? timeZoneId;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final SolarActivitySnapshot? snap = result?.snapshot;
    final String statusText = result == null
        ? ''
        : SolarFormat.sourceStatus(
            source: result!.source,
            fetchedAtUtc: snap?.fetchedAtUtc,
            timeZoneId: timeZoneId,
            l10n: l10n,
          );

    return _SectionPanel(
      title: l10n.solarActivityHeading,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (statusText.isNotEmpty)
            Flexible(
              child: Text(
                statusText,
                style: sn
                    .figures(size: 11, muted: !result!.isStale)
                    .copyWith(color: result!.isStale ? p.signal : p.muted),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (loading) ...<Widget>[
            const SizedBox(width: 8),
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: p.accent,
              ),
            ),
          ],
        ],
      ),
      child: snap == null
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.solarActivityOfflineBody,
                    style: text.bodySmall?.copyWith(
                      color: p.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: loading ? null : onRefresh,
                    child: Text(l10n.solarRefreshAction),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (result?.isPartial ?? false) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Text(
                      l10n.solarActivityPartialNotice,
                      style: text.bodySmall?.copyWith(color: p.muted),
                    ),
                  ),
                ],
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final bool wide = constraints.maxWidth >= 520;
                    final String flareValue = snap.latestFlare == null
                        ? (snap.flareAvailable ? l10n.solarNoRecentFlare : '—')
                        : snap.latestFlare!.flareClass;
                    final String? flareDetail =
                        snap.latestFlare?.peakTimeUtc == null
                        ? null
                        : SolarFormat.localDateTime(
                            snap.latestFlare!.peakTimeUtc!,
                            timeZoneId,
                          );
                    final List<Widget> cells = <Widget>[
                      _MetricCell(
                        label: l10n.solarMetricSunspotNumber,
                        value: snap.sunspotNumber?.toString() ?? '—',
                        tabular: true,
                        accentValue: snap.sunspotNumber != null,
                      ),
                      _MetricCell(
                        label: l10n.solarMetricTotalSpots,
                        value: snap.totalSpotCount?.toString() ?? '—',
                        tabular: true,
                      ),
                      _MetricCell(
                        label: l10n.solarMetricActiveRegions,
                        value: snap.regionsAvailable
                            ? snap.activeRegions.length.toString()
                            : '—',
                        tabular: true,
                      ),
                      _MetricCell(
                        label: l10n.solarMetricLatestFlare,
                        value: flareValue,
                        detail: flareDetail,
                        tabular: snap.latestFlare != null,
                      ),
                    ];
                    if (wide) {
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            for (int i = 0; i < cells.length; i++) ...<Widget>[
                              if (i > 0)
                                VerticalDivider(
                                  width: AppTheme.hairline,
                                  color: p.rule,
                                ),
                              Expanded(child: cells[i]),
                            ],
                          ],
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(child: cells[0]),
                            Expanded(child: cells[1]),
                          ],
                        ),
                        Divider(height: AppTheme.hairline, color: p.rule),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(child: cells[2]),
                            Expanded(child: cells[3]),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                if (snap.regionsAvailable) ...<Widget>[
                  Divider(height: AppTheme.hairline, color: p.rule),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: snap.activeRegions.isEmpty
                        ? Text(
                            l10n.solarRegionsEmpty,
                            style: text.bodySmall?.copyWith(color: p.muted),
                          )
                        : _ActiveRegionsTable(regions: snap.activeRegions),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ActiveRegionsTable extends StatelessWidget {
  const _ActiveRegionsTable({required this.regions});

  final List<SolarActiveRegion> regions;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle headStyle = text.labelSmall!.copyWith(color: p.muted);
    final TextStyle cellStyle = sn.figures(size: 12);

    final List<SolarActiveRegion> shown = regions.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.solarRegionsTableHeading,
          style: text.labelMedium?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 320),
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              columnWidths: const <int, TableColumnWidth>{
                0: FixedColumnWidth(64),
                1: FixedColumnWidth(66),
                2: FixedColumnWidth(52),
                3: FixedColumnWidth(48),
                4: FixedColumnWidth(84),
                5: FixedColumnWidth(86),
              },
              border: TableBorder(horizontalInside: BorderSide(color: p.rule)),
              children: <TableRow>[
                TableRow(
                  children: <Widget>[
                    _TableCell(l10n.solarColRegion, headStyle),
                    _TableCell(l10n.solarColLocation, headStyle),
                    _TableCell(l10n.solarColArea, headStyle, right: true),
                    _TableCell(l10n.solarColSpots, headStyle, right: true),
                    _TableCell(l10n.solarColMagClass, headStyle),
                    _TableCell(l10n.solarColFlareProb, headStyle, right: true),
                  ],
                ),
                for (final SolarActiveRegion r in shown)
                  TableRow(
                    children: <Widget>[
                      _TableCell(
                        'AR ${r.regionNumber}',
                        cellStyle.copyWith(color: p.accent),
                      ),
                      _TableCell(
                        r.location.isEmpty ? '—' : r.location,
                        cellStyle,
                      ),
                      _TableCell(
                        r.area?.toString() ?? '—',
                        cellStyle,
                        right: true,
                      ),
                      _TableCell(
                        r.spotCount?.toString() ?? '—',
                        cellStyle,
                        right: true,
                      ),
                      _TableCell(r.magneticClass ?? '—', cellStyle),
                      _TableCell(_formatFlareProbs(r), cellStyle, right: true),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _formatFlareProbs(SolarActiveRegion r) {
    if (r.cFlareProbability == null &&
        r.mFlareProbability == null &&
        r.xFlareProbability == null) {
      return '—';
    }
    return '${r.cFlareProbability ?? 0}/${r.mFlareProbability ?? 0}/${r.xFlareProbability ?? 0}%';
  }
}

class _TableCell extends StatelessWidget {
  const _TableCell(this.text, this.style, {this.right = false});

  final String text;
  final TextStyle style;
  final bool right;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
      child: Text(
        text,
        style: style,
        textAlign: right ? TextAlign.right : TextAlign.left,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _SolarImageryPanel extends StatelessWidget {
  const _SolarImageryPanel({
    required this.state,
    required this.timeZoneId,
    required this.onSelectChannel,
    required this.onRefresh,
  });

  final SolarState state;
  final String? timeZoneId;
  final ValueChanged<SolarImagerySource> onSelectChannel;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final List<SolarImagerySource> sources =
        SolarImageryCatalog.prioritizedForFilters(
          state.assessment.certifiedSolarFilters,
        );
    final SolarImagerySource active = state.selectedImageSource;
    final SolarImageResult? result = state.currentImageResult;
    final bool loading = state.isCurrentImageLoading;

    final String statusText = result == null
        ? ''
        : SolarFormat.sourceStatus(
            source: result.source,
            fetchedAtUtc: result.fetchedAtUtc,
            timeZoneId: timeZoneId,
            l10n: l10n,
          );

    return _SectionPanel(
      title: l10n.solarImageryHeading,
      trailing: statusText.isEmpty
          ? null
          : Text(
              statusText,
              style: sn
                  .figures(size: 11, muted: !(result?.isStale ?? false))
                  .copyWith(
                    color: (result?.isStale ?? false) ? p.signal : p.muted,
                  ),
              overflow: TextOverflow.ellipsis,
            ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final SolarImagerySource src in sources)
                  ChoiceChip(
                    key: ValueKey<String>('solar-img-channel-${src.id}'),
                    label: Text(
                      SolarFormat.imageryChannelLabel(src.channel, l10n),
                    ),
                    selected: src.id == active.id,
                    onSelected: (_) => onSelectChannel(src),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.background,
                      border: Border.all(color: p.rule),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildImageBody(context, result, loading),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.solarImageryAttribution(active.observatory),
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
                TextButton(
                  onPressed: loading ? null : onRefresh,
                  child: Text(l10n.solarRefreshAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageBody(
    BuildContext context,
    SolarImageResult? result,
    bool loading,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    if (result != null && result.hasImage) {
      return RedLightFilter(
        key: const ValueKey<String>('solar-reference-image-filter'),
        child: Image.memory(
          result.bytes!,
          key: ValueKey<String>(
            'solar-reference-image-${result.imagerySource.id}',
          ),
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      );
    }
    if (loading) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2, color: p.accent),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          l10n.solarImageryOfflineBody,
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: p.muted, height: 1.5),
        ),
      ),
    );
  }
}

class _SolarEventsPanel extends StatelessWidget {
  const _SolarEventsPanel({required this.events, required this.timeZoneId});

  final SolarSpecialEvents events;
  final String? timeZoneId;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return _SectionPanel(
      title: l10n.solarEventsHeading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Local eclipses.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.solarEventsLocalEclipses,
                  style: text.labelMedium?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 8),
                if (events.localEclipses.isEmpty)
                  Text(
                    l10n.solarEventsNoLocal,
                    style: text.bodySmall?.copyWith(color: p.muted),
                  )
                else
                  for (final LocalSolarEclipse e in events.localEclipses)
                    _EventRow(
                      date: SolarFormat.localDate(e.peak.time, timeZoneId),
                      title: SolarFormat.eclipseKindLabel(e.kind, l10n),
                      detail:
                          '${SolarFormat.localClock(e.peak.time, timeZoneId)} · '
                          '${l10n.solarEclipseObscuration((e.obscuration * 100).toStringAsFixed(0), SolarFormat.altitude(e.peak.sunAltitudeDeg))}',
                    ),
              ],
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          // Global eclipses.
          if (events.globalEclipses.isNotEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.solarEventsGlobalEclipses,
                    style: text.labelMedium?.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: 8),
                  for (final GlobalSolarEclipse e in events.globalEclipses)
                    _EventRow(
                      date: SolarFormat.localDate(e.peak, timeZoneId),
                      title: SolarFormat.eclipseKindLabel(e.kind, l10n),
                      detail: SolarFormat.localDateTime(e.peak, timeZoneId),
                    ),
                ],
              ),
            ),
            Divider(height: AppTheme.hairline, color: p.rule),
          ],
          // Transits.
          if (events.transits.isNotEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.solarEventsTransits,
                    style: text.labelMedium?.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: 8),
                  for (final PlanetaryTransit t in events.transits)
                    _EventRow(
                      date: SolarFormat.localDate(t.peak, timeZoneId),
                      title: l10n.solarTransitTitle(
                        TonightFormat.bodyName(t.body, l10n),
                      ),
                      detail: l10n.solarTransitDetail(
                        SolarFormat.localClock(t.peak, timeZoneId),
                        SolarFormat.duration(
                          t.finish.difference(t.start),
                          l10n,
                        ),
                        '${t.separationArcmin.toStringAsFixed(1)}′',
                      ),
                    ),
                ],
              ),
            ),
            Divider(height: AppTheme.hairline, color: p.rule),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Text(
              l10n.solarEventsSafetyNote,
              style: text.bodySmall?.copyWith(color: p.muted, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.date,
    required this.title,
    required this.detail,
  });

  final String date;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 88,
            child: Text(date, style: sn.figures(size: 12, muted: true)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: text.bodyMedium?.copyWith(color: p.text)),
                const SizedBox(height: 2),
                Text(detail, style: sn.figures(size: 12, muted: true)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionPanel extends StatelessWidget {
  const _SectionPanel({
    required this.title,
    required this.child,
    super.key,
    this.trailing,
  });

  final String title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                Text(title, style: text.titleMedium),
                ?trailing,
              ],
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          child,
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    this.detail,
    this.tabular = false,
    this.accentValue = false,
  });

  final String label;
  final String value;
  final String? detail;
  final bool tabular;
  final bool accentValue;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color valColor = accentValue ? p.accent : p.text;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GlossaryText(
            label,
            style: text.labelSmall?.copyWith(color: p.muted),
            matchTermHeight: true,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: tabular
                ? sn.figures(size: 14).copyWith(color: valColor)
                : text.bodyMedium?.copyWith(color: valColor),
          ),
          if (detail != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(detail!, style: sn.figures(size: 11, muted: true)),
          ],
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.color, super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Text(label, style: text.labelSmall?.copyWith(color: color)),
    );
  }
}
