import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/geo/observing_site.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/spectrum/spectral_catalog.dart';
import '../../core/spectrum/spectral_limits.dart';
import '../../core/spectrum/spectral_lines.dart';
import '../../core/spectrum/spectrum_plan.dart';
import '../../core/spectrum/standard_star.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../equipment/equipment_controller.dart';
import '../equipment/equipment_page.dart';
import '../location/locations_page.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart';
import '../shell/app_shell.dart';
import '../tonight/tonight_format.dart';
import '../tutorials/glossary_text.dart';
import 'reference_spectrum_chart.dart';
import 'spectrum_controller.dart';
import 'spectrum_detail_page.dart';
import 'spectrum_format.dart';

/// Spectroscopy observing screen: nightly OBAFGKM spectral-type tour, special
/// spectral stars (Be, Carbon, Wolf-Rayet, M-type), and emission-line nebulae
/// with paired A0V calibration standards and inline reference spectra.
class SpectrumPage extends StatefulWidget {
  const SpectrumPage({
    super.key,
    this.controller,
    this.now,
    this.liveNow = true,
  });

  /// Optional controller override for tests; otherwise uses [SpectrumScope].
  final SpectrumController? controller;

  /// Pinned "now" instant for deterministic widget tests.
  final DateTime? now;

  /// Whether detail-page timelines tick their live clock pointer.
  final bool liveNow;

  @override
  State<SpectrumPage> createState() => _SpectrumPageState();
}

class _SpectrumPageState extends State<SpectrumPage> {
  SpectrumController? _controller;
  bool _ownsController = false;
  SiteController? _sites;
  EquipmentController? _equipment;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SpectrumController nextController =
        widget.controller ??
        SpectrumScope.maybeOf(context) ??
        _controller ??
        _createLocalController();
    final SiteController nextSites = LocationScope.of(context).sites;
    final EquipmentController nextEquipment = EquipmentScope.of(context);

    if (_controller != nextController) {
      _controller = nextController;
    }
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
    _syncPlan();
  }

  SpectrumController _createLocalController() {
    _ownsController = true;
    return SpectrumController();
  }

  @override
  void dispose() {
    _sites?.removeListener(_onInputsChanged);
    _equipment?.removeListener(_onInputsChanged);
    if (_ownsController) {
      _controller?.dispose();
    }
    super.dispose();
  }

  void _onInputsChanged() {
    _syncPlan();
  }

  void _syncPlan() {
    final SpectrumController? ctrl = _controller;
    if (ctrl == null) {
      return;
    }
    unawaited(
      ctrl.syncInputs(
        site: _sites?.value.selected,
        equipment: _equipment?.value.selected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final SiteController sites = LocationScope.of(context).sites;
    final EquipmentController equipment = EquipmentScope.of(context);
    final DisplayController? display = DisplayScope.maybeOf(context);
    final SpectrumController ctrl = _controller!;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[sites, equipment, ctrl]),
      builder: (BuildContext context, Widget? _) {
        final ObservingSite? site = sites.value.selected;
        final EquipmentBook eqBook = equipment.value;
        final SpectrumState state = ctrl.value;
        final bool isAdvanced =
            eqBook.experienceLevel == ExperienceLevel.advanced;
        final bool isRedLight = display?.value.isRedLight ?? false;
        final AppShellScope? shell = AppShellScope.maybeOf(context);
        final bool showCompactMenu = shell != null && !shell.showRail;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.spectrumPageTitle),
            actions: <Widget>[
              if (site != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: OutlinedButton(
                    key: const ValueKey<String>('spectrum-mode-toggle'),
                    onPressed: () {
                      final ExperienceLevel next = isAdvanced
                          ? ExperienceLevel.beginner
                          : ExperienceLevel.advanced;
                      unawaited(equipment.setExperienceLevel(next));
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: isAdvanced ? p.accent : p.rule),
                      foregroundColor: isAdvanced ? p.accent : p.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      isAdvanced
                          ? l10n.experienceAdvanced
                          : l10n.experienceBeginner,
                    ),
                  ),
                ),
              if (display != null)
                IconButton(
                  key: const ValueKey<String>('spectrum-redlight-toggle'),
                  tooltip: isRedLight
                      ? l10n.displayRedLightToggleOff
                      : l10n.displayRedLightToggleOn,
                  onPressed: () => unawaited(display.toggleRedLight()),
                  icon: RedLightToggleIcon(active: isRedLight),
                ),
              if (showCompactMenu) const AppShellUtilityMenu(),
              const SizedBox(width: 4),
            ],
          ),
          body: site == null
              ? _NoSiteState(
                  onOpenLocations: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => const LocationsPage(),
                    ),
                  ),
                )
              : _SpectrumMainBody(
                  site: site,
                  state: state,
                  controller: ctrl,
                  isAdvanced: isAdvanced,
                  now: widget.now,
                  liveNow: widget.liveNow,
                  onOpenEquipment: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => const EquipmentPage(),
                    ),
                  ),
                  onRetry: () => unawaited(
                    ctrl.syncInputs(
                      site: site,
                      equipment: eqBook.selected,
                      force: true,
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _NoSiteState extends StatelessWidget {
  const _NoSiteState({required this.onOpenLocations});

  final VoidCallback onOpenLocations;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.spectrumNoSitePrompt,
                style: tt.bodyMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onOpenLocations,
                child: Text(l10n.locationsTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpectrumMainBody extends StatelessWidget {
  const _SpectrumMainBody({
    required this.site,
    required this.state,
    required this.controller,
    required this.isAdvanced,
    required this.liveNow,
    required this.onOpenEquipment,
    required this.onRetry,
    this.now,
  });

  final ObservingSite site;
  final SpectrumState state;
  final SpectrumController controller;
  final bool isAdvanced;
  final DateTime? now;
  final bool liveNow;
  final VoidCallback onOpenEquipment;
  final VoidCallback onRetry;

  /// Feasible reflected-light targets as rows, the rest as one line each.
  List<Widget> _solarSystemSection(
    BuildContext context,
    SpectrumPlan plan,
    bool highRes,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final List<PlannedSpectrumTarget> feasible = <PlannedSpectrumTarget>[
      for (final PlannedSpectrumTarget t in plan.solarSystemTargets)
        if (t.isFeasible) t,
    ];
    return <Widget>[
      _SpectrumSectionHeader(
        title: l10n.spectrumSectionPlanetsTitle,
        subtitle: l10n.spectrumSectionPlanetsSubtitle,
        count: feasible.length,
      ),
      const SizedBox(height: 8),
      if (feasible.isEmpty)
        _EmptySectionNote(text: l10n.spectrumSectionEmpty)
      else
        _TargetListBox(
          plan: plan,
          items: feasible,
          isAdvanced: isAdvanced,
          highResolution: highRes,
          showClassBadge: false,
          now: now,
          liveNow: liveNow,
        ),
      for (final PlannedSpectrumTarget t in plan.solarSystemTargets)
        if (!t.isFeasible) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            key: ValueKey<String>('spectrum-skipped-${t.target.id}'),
            switch (t.infeasibleReason) {
              SpectrumInfeasibleReason.tooFaint => l10n.spectrumSkippedFaint(
                SpectrumFormat.displayName(t.target, locale),
              ),
              SpectrumInfeasibleReason.tooExtendedForSlitless =>
                l10n.spectrumSkippedLarge(
                  SpectrumFormat.displayName(t.target, locale),
                ),
              _ => l10n.spectrumSkippedLow(
                SpectrumFormat.displayName(t.target, locale),
              ),
            },
            style: tt.bodySmall?.copyWith(color: p.muted),
          ),
        ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    if (state.loading && state.plan == null) {
      return Center(
        child: Text(
          l10n.spectrumCalculating,
          style: tt.bodyMedium?.copyWith(color: p.muted),
        ),
      );
    }

    if (state.error != null && state.plan == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.spectrumLoadFailed,
                style: tt.bodyMedium?.copyWith(color: p.signal),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: Text(l10n.tonightRetry),
              ),
            ],
          ),
        ),
      );
    }

    final SpectrumPlan? plan = state.plan;
    if (plan == null) {
      return const SizedBox.shrink();
    }

    final bool highRes =
        plan.limits.effectiveSpectrograph ==
        SpectrographKind.highResSpectrograph;
    final bool isPolarDay = plan.night.darkness == Darkness.polarDay;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Date navigation bar
              _DateNavigationBar(
                site: site,
                plan: plan,
                eveningDate: state.eveningDate,
                loading: state.loading,
                hasError: state.error != null,
                controller: controller,
                onRetry: onRetry,
              ),
              const SizedBox(height: 12),

              // 2. Default grating estimation banner
              if (plan.limits.isEstimatedWithDefaultGrating) ...<Widget>[
                _DefaultGratingBanner(
                  limits: plan.limits,
                  onOpenEquipment: onOpenEquipment,
                ),
                const SizedBox(height: 12),
              ],

              // 3. Spectroscopic reach summary ledger
              _SpectrumSummaryLedger(plan: plan, isAdvanced: isAdvanced),
              const SizedBox(height: 16),

              if (isPolarDay)
                Container(
                  key: const ValueKey<String>('spectrum-polar-day-notice'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(color: p.rule),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppTheme.radius),
                    ),
                  ),
                  child: Text(
                    l10n.spectrumPolarDayNotice,
                    style: tt.bodyMedium?.copyWith(color: p.text),
                  ),
                )
              else ...<Widget>[
                // 4. Section filter strip
                _SectionFilterBar(
                  selected: state.filter,
                  onSelected: controller.setFilter,
                ),
                const SizedBox(height: 16),

                // 5. OBAFGKM Spectral-Type Tour
                if (state.filter == SpectrumSectionFilter.all ||
                    state.filter == SpectrumSectionFilter.tour) ...<Widget>[
                  _SpectrumSectionHeader(
                    title: l10n.spectrumSectionTourTitle,
                    subtitle: isAdvanced
                        ? null
                        : l10n.spectrumSectionTourSubtitle,
                    count: plan.obafgkmTour.length,
                  ),
                  if (plan.missingTourClasses.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      l10n.spectrumMissingClasses(
                        plan.missingTourClasses
                            .map((SpectralClass c) => c.letter)
                            .join(', '),
                      ),
                      style: tt.bodySmall?.copyWith(color: p.muted),
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (plan.obafgkmTour.isEmpty)
                    _EmptySectionNote(text: l10n.spectrumSectionEmpty)
                  else
                    _TargetListBox(
                      plan: plan,
                      items: plan.obafgkmTour,
                      isAdvanced: isAdvanced,
                      highResolution: highRes,
                      showClassBadge: true,
                      now: now,
                      liveNow: liveNow,
                    ),
                  const SizedBox(height: 20),
                ],

                // 6. Special spectral stars
                if (state.filter == SpectrumSectionFilter.all ||
                    state.filter == SpectrumSectionFilter.special) ...<Widget>[
                  _SpectrumSectionHeader(
                    title: l10n.spectrumSectionSpecialTitle,
                    subtitle: isAdvanced
                        ? null
                        : l10n.spectrumSectionSpecialSubtitle,
                    count: plan.specialTargets.length,
                  ),
                  const SizedBox(height: 8),
                  if (plan.specialTargets.isEmpty)
                    _EmptySectionNote(text: l10n.spectrumSectionEmpty)
                  else
                    _TargetListBox(
                      plan: plan,
                      items: plan.specialTargets,
                      isAdvanced: isAdvanced,
                      highResolution: highRes,
                      showClassBadge: false,
                      now: now,
                      liveNow: liveNow,
                    ),
                  const SizedBox(height: 20),
                ],

                // 7. Emission-line targets
                if (state.filter == SpectrumSectionFilter.all ||
                    state.filter == SpectrumSectionFilter.emission) ...<Widget>[
                  _SpectrumSectionHeader(
                    title: l10n.spectrumSectionEmissionTitle,
                    subtitle: isAdvanced
                        ? null
                        : l10n.spectrumSectionEmissionSubtitle,
                    count: plan.emissionTargets.length,
                  ),
                  if (!highRes) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      l10n.spectrumEmissionSlitlessNote,
                      style: tt.bodySmall?.copyWith(color: p.muted),
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (plan.emissionTargets.isEmpty)
                    _EmptySectionNote(text: l10n.spectrumSectionEmpty)
                  else
                    _TargetListBox(
                      plan: plan,
                      items: plan.emissionTargets,
                      isAdvanced: isAdvanced,
                      highResolution: highRes,
                      showClassBadge: false,
                      now: now,
                      liveNow: liveNow,
                    ),
                  const SizedBox(height: 20),
                ],

                // 8. Moonlight and giant planets
                if (state.filter == SpectrumSectionFilter.all ||
                    state.filter == SpectrumSectionFilter.planets)
                  ..._solarSystemSection(context, plan, highRes),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DateNavigationBar extends StatelessWidget {
  const _DateNavigationBar({
    required this.site,
    required this.plan,
    required this.eveningDate,
    required this.loading,
    required this.hasError,
    required this.controller,
    required this.onRetry,
  });

  final ObservingSite site;
  final SpectrumPlan plan;
  final LocalDate? eveningDate;
  final bool loading;
  final bool hasError;
  final SpectrumController controller;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    final LocalDate shown = eveningDate ?? plan.eveningDate;
    final String dateText =
        '${shown.year}-${shown.month.toString().padLeft(2, '0')}-${shown.day.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              key: const ValueKey<String>('spectrum-prev-night'),
              tooltip: l10n.tonightPrevNight,
              onPressed: () => unawaited(controller.previousNight()),
              icon: const Icon(Icons.chevron_left, size: 20),
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Column(
                children: <Widget>[
                  Text(
                    dateText,
                    style: sn.figures(size: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${site.name} · ${l10n.tonightSkyBortle(plan.darkSky.bortle)}',
                    style: tt.bodySmall?.copyWith(color: p.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (loading) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      l10n.spectrumCalculatingNight,
                      key: const ValueKey<String>('spectrum-inline-loading'),
                      style: tt.bodySmall?.copyWith(color: p.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              key: const ValueKey<String>('spectrum-next-night'),
              tooltip: l10n.tonightNextNight,
              onPressed: () => unawaited(controller.nextNight()),
              icon: const Icon(Icons.chevron_right, size: 20),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        if (hasError && !loading) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            key: const ValueKey<String>('spectrum-inline-error'),
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.spectrumLoadFailed,
                  style: tt.bodySmall?.copyWith(color: p.signal),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                key: const ValueKey<String>('spectrum-inline-retry'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onRetry,
                child: Text(l10n.tonightRetry),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DefaultGratingBanner extends StatelessWidget {
  const _DefaultGratingBanner({
    required this.limits,
    required this.onOpenEquipment,
  });

  final SpectralLimits limits;
  final VoidCallback onOpenEquipment;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey<String>('spectrum-default-grating-banner'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          top: BorderSide(color: p.rule),
          right: BorderSide(color: p.rule),
          bottom: BorderSide(color: p.rule),
          left: BorderSide(color: p.accent, width: 2.5),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.spectrumDefaultGratingTitle,
            style: tt.bodyMedium?.copyWith(
              color: p.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            limits.isEstimatedAperture
                ? l10n.spectrumDefaultGratingAndApertureBody
                : l10n.spectrumDefaultGratingBody,
            style: tt.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const ValueKey<String>('spectrum-open-equipment'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onOpenEquipment,
            child: Text(l10n.spectrumOpenEquipment),
          ),
        ],
      ),
    );
  }
}

class _SpectrumSummaryLedger extends StatelessWidget {
  const _SpectrumSummaryLedger({required this.plan, required this.isAdvanced});

  final SpectrumPlan plan;
  final bool isAdvanced;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final SpectralLimits lim = plan.limits;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.spectrumSummaryHeading, style: tt.titleMedium),
          if (!isAdvanced) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.spectrumSummaryBeginnerNote,
              style: tt.bodySmall?.copyWith(color: p.muted),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 20,
            runSpacing: 10,
            children: <Widget>[
              _MetricCell(
                label: l10n.spectrumMetricSetup,
                value: l10n.spectrumSetupValue(
                  lim.effectiveApertureMm.round(),
                  SpectrumFormat.resolvingPowerText(lim),
                ),
              ),
              _MetricCell(
                label: l10n.spectrumMetricContinuumLimit,
                value: SpectrumFormat.magnitude(lim.zenithContinuumLimitMag),
              ),
              _MetricCell(
                label: l10n.spectrumMetricEmissionLimit,
                value: SpectrumFormat.magnitude(lim.zenithEmissionLimitMag),
              ),
              _MetricCell(
                label: l10n.spectrumMetricTourCoverage,
                value: l10n.spectrumTourCoverageValue(plan.obafgkmTour.length),
                highlight: plan.obafgkmTour.length == 7,
              ),
            ],
          ),
          if (plan.filteredOutCount > 0) ...<Widget>[
            const SizedBox(height: 8),
            Divider(height: 1, color: p.rule),
            const SizedBox(height: 8),
            Text(
              l10n.spectrumFilteredOutNote(plan.filteredOutCount),
              style: tt.bodySmall?.copyWith(color: p.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlossaryText(
          label,
          style: TextStyle(fontSize: 11, color: p.muted),
          matchTermHeight: true,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: sn
              .figures(size: 14)
              .copyWith(color: highlight ? p.accent : p.text),
        ),
      ],
    );
  }
}

class _SectionFilterBar extends StatelessWidget {
  const _SectionFilterBar({required this.selected, required this.onSelected});

  final SpectrumSectionFilter selected;
  final ValueChanged<SpectrumSectionFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;

    final List<(SpectrumSectionFilter, String)> options =
        <(SpectrumSectionFilter, String)>[
          (SpectrumSectionFilter.all, l10n.spectrumFilterAll),
          (SpectrumSectionFilter.tour, l10n.spectrumFilterTour),
          (SpectrumSectionFilter.special, l10n.spectrumFilterSpecial),
          (SpectrumSectionFilter.emission, l10n.spectrumFilterEmission),
          (SpectrumSectionFilter.planets, l10n.spectrumFilterPlanets),
        ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final (SpectrumSectionFilter filter, String label) in options)
          InkWell(
            key: ValueKey<String>('spectrum-filter-${filter.name}'),
            onTap: () => onSelected(filter),
            borderRadius: const BorderRadius.all(
              Radius.circular(AppTheme.radius),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: selected == filter ? p.surface : p.background,
                border: Border.all(
                  color: selected == filter ? p.accent : p.rule,
                ),
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppTheme.radius),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected == filter
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: selected == filter ? p.accent : p.text,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SpectrumSectionHeader extends StatelessWidget {
  const _SpectrumSectionHeader({
    required this.title,
    required this.count,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final int count;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(title, style: tt.titleMedium)),
            Text('$count', style: sn.figures(size: 13, muted: true)),
          ],
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: 2),
          Text(subtitle!, style: tt.bodySmall?.copyWith(color: p.muted)),
        ],
      ],
    );
  }
}

class _EmptySectionNote extends StatelessWidget {
  const _EmptySectionNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: Text(text, style: tt.bodySmall?.copyWith(color: p.muted)),
    );
  }
}

class _TargetListBox extends StatelessWidget {
  const _TargetListBox({
    required this.plan,
    required this.items,
    required this.isAdvanced,
    required this.highResolution,
    required this.showClassBadge,
    required this.liveNow,
    this.now,
  });

  final SpectrumPlan plan;
  final List<PlannedSpectrumTarget> items;
  final bool isAdvanced;
  final bool highResolution;
  final bool showClassBadge;
  final DateTime? now;
  final bool liveNow;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, color: p.rule),
            _SpectrumTargetRow(
              plan: plan,
              item: items[i],
              isAdvanced: isAdvanced,
              highResolution: highResolution,
              showClassBadge: showClassBadge,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) => SpectrumTargetDetailPage(
                    plan: plan,
                    item: items[i],
                    now: now,
                    liveNow: liveNow,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpectrumTargetRow extends StatelessWidget {
  const _SpectrumTargetRow({
    required this.plan,
    required this.item,
    required this.isAdvanced,
    required this.highResolution,
    required this.showClassBadge,
    required this.onTap,
  });

  final SpectrumPlan plan;
  final PlannedSpectrumTarget item;
  final bool isAdvanced;
  final bool highResolution;
  final bool showClassBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    final SpectralTargetSpec target = item.target;
    final String name = SpectrumFormat.displayName(target, locale);
    final String tz = plan.site.timeZoneId;
    final String bestClock = TonightFormat.localClock(item.bestTime, tz);
    final String bestAlt = SpectrumFormat.altitude(
      item.bestPosition.altitudeDeg,
    );
    final String linesText = SpectrumFormat.keyLinesSummary(
      target.keyLines,
      includeHighRes: highResolution,
    );
    final CalibrationStandardMatch? std = item.calibrationStandard;

    return InkWell(
      key: ValueKey<String>('spectrum-row-${target.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (showClassBadge && target.spectralClass != null) ...<Widget>[
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.surface,
                      border: Border.all(color: p.accent),
                      borderRadius: const BorderRadius.all(
                        Radius.circular(AppTheme.radius),
                      ),
                    ),
                    child: Text(
                      target.spectralClass!.letter,
                      style: sn
                          .figures(size: 13)
                          .copyWith(
                            color: p.accent,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(name, style: tt.titleMedium),
                          if (name != target.designation)
                            Text(
                              target.designation,
                              style: sn.figures(size: 12, muted: true),
                            ),
                          if (target.spectralType.isNotEmpty)
                            Text(
                              target.spectralType,
                              style: sn.figures(size: 12, muted: true),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 10,
                        runSpacing: 2,
                        children: <Widget>[
                          if (!showClassBadge)
                            Text(
                              SpectrumFormat.categoryLabel(
                                target.category,
                                l10n,
                              ),
                              style: tt.bodySmall?.copyWith(color: p.accent),
                            ),
                          Text(
                            SpectrumFormat.magnitude(target.magnitude),
                            style: sn.figures(size: 12),
                          ),
                          Text(
                            l10n.spectrumBestWindowLabel(bestClock, bestAlt),
                            style: sn.figures(size: 12, muted: true),
                          ),
                          if (isAdvanced && item.bestAirmass != null)
                            Text(
                              'X ${item.bestAirmass!.toStringAsFixed(2)}',
                              style: sn.figures(size: 12, muted: true),
                            ),
                          if (isAdvanced)
                            Text(
                              SpectrumFormat.signedMargin(item.marginMag),
                              style: sn.figures(size: 12, muted: true),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 18, color: p.muted),
              ],
            ),
            const SizedBox(height: 8),
            ReferenceSpectrumChart(
              profile: target.referenceProfile,
              highResolution: highResolution,
              compact: true,
              showLegend: false,
            ),
            const SizedBox(height: 6),
            Text(
              linesText,
              style: sn.figures(size: 11.5, muted: true),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              std == null
                  ? l10n.spectrumStandardNone
                  : (isAdvanced
                        ? l10n.spectrumStandardShort(
                            std.star.designation,
                            '${std.altitudeDiffDeg.toStringAsFixed(1)}°',
                            '${std.angularSeparationDeg.toStringAsFixed(0)}°',
                          )
                        : l10n.spectrumStandardBeginnerShort(
                            SpectrumFormat.displayName(std.star, locale),
                            '${std.altitudeDiffDeg.toStringAsFixed(1)}°',
                          )),
              style: tt.bodySmall?.copyWith(color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}
