import 'dart:async' show unawaited;
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/events/minor_bodies/minor_bodies.dart';
import '../../core/export/export.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/journal/journal_entry.dart';
import '../../core/notify/notify.dart';
import '../../core/plan/recommendations.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/sky/score_weights.dart';
import '../../core/solar/solar_events.dart';
import '../../core/weather/weather.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../ai/ai_controller.dart';
import '../ai/ai_guide_page.dart';
import '../debug/ephemeris_page.dart';
import '../equipment/equipment_controller.dart';
import '../equipment/equipment_page.dart';
import '../equipment/equipment_presets_l10n.dart';
import '../equipment/setup_wizard_page.dart';
import '../events/minor_body_controller.dart';
import '../journal/journal_controller.dart';
import '../journal/journal_editor_page.dart';
import '../journal/journal_format.dart';
import '../journal/journal_page.dart';
import '../location/app_storage.dart';
import '../location/locations_page.dart';
import '../location/site_controller.dart';
import '../notify/reminder_center_page.dart';
import '../notify/reminder_controller.dart';
import '../notify/reminder_input_builder.dart';
import '../privacy/share_list_dialog.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart';
import '../settings/update_widgets.dart';
import '../shell/app_shell.dart';
import '../solar/solar_page.dart';
import '../spectrum/spectrum_page.dart';
import '../tutorials/tutorials_page.dart';
import 'best_nights_page.dart';
import 'export_dialog.dart';
import 'natural_query_bar.dart';
import 'observing_prefs_controller.dart';
import 'observing_range_controls.dart';
import 'recommendations_page.dart';
import 'score_weights_page.dart';
import 'target_detail_page.dart';
import 'tonight_controller.dart';
import 'tonight_events_strip.dart';
import 'tonight_format.dart';
import 'tonight_summary_card.dart';
import 'tonight_target_row.dart';

/// Main observing list screen: Tonight summary card, category/visibility
/// filters, sort selector, and beginner/advanced presentation toggle.
class TonightPage extends StatefulWidget {
  const TonightPage({
    super.key,
    this.controller,
    this.weatherService,
    this.now,
    this.liveNow = true,
    this.exportWriter,
    this.pdfFontsLoader,
    this.solarEventsProvider,
  });

  /// Injected for tests; created internally otherwise.
  final TonightController? controller;

  /// Optional Open-Meteo weather service used when [controller] is not injected.
  final OpenMeteoService? weatherService;

  /// Pinned "now" instant for deterministic widget tests.
  final DateTime? now;

  /// Whether the embedded [NightTimeline] animates its live clock pointer.
  final bool liveNow;

  /// Optional export destination override for tests.
  final ExportWriter? exportWriter;

  /// Optional PDF font loader override for tests.
  final Future<PdfFontBundle> Function()? pdfFontsLoader;

  /// Optional override for computing upcoming solar events (for tests).
  final SolarSpecialEvents? Function(ObservingSite site, DateTime nowUtc)?
  solarEventsProvider;

  @override
  State<TonightPage> createState() => _TonightPageState();
}

class _TonightPageState extends State<TonightPage> {
  late final TonightController _controller =
      widget.controller ??
      TonightController(weatherService: widget.weatherService);
  late final bool _ownsController = widget.controller == null;

  SiteController? _sites;
  EquipmentController? _equipment;
  DisplayController? _display;
  ReminderController? _reminders;
  MinorBodyController? _minorBodies;
  ObservingPrefsController? _prefs;
  TonightPlan? _reminderPlan;
  String? _reminderPlanSiteId;
  String? _solarEventsCacheKey;
  SolarSpecialEvents? _cachedSolarEvents;
  bool _reminderSyncScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTonightStateChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SiteController nextSites = LocationScope.of(context).sites;
    final EquipmentController nextEquipment = EquipmentScope.of(context);
    final DisplayController? nextDisplay = DisplayScope.maybeOf(context);
    final MinorBodyController? nextMinorBodies = MinorBodyScope.maybeOf(
      context,
    );
    final ObservingPrefsController? nextPrefs = ObservingPrefsScope.maybeOf(
      context,
    );
    _reminders = ReminderScope.maybeRead(context);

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
    if (_display != nextDisplay) {
      _display?.removeListener(_onInputsChanged);
      _display = nextDisplay;
      _display?.addListener(_onInputsChanged);
    }
    if (_minorBodies != nextMinorBodies) {
      _minorBodies?.removeListener(_onInputsChanged);
      _minorBodies = nextMinorBodies;
      _minorBodies?.addListener(_onInputsChanged);
    }
    if (_prefs != nextPrefs) {
      _prefs?.removeListener(_onInputsChanged);
      _prefs = nextPrefs;
      _prefs?.addListener(_onInputsChanged);
    }
    _syncPlan();
    _scheduleReminderSync();
  }

  @override
  void dispose() {
    _controller.removeListener(_onTonightStateChanged);
    _sites?.removeListener(_onInputsChanged);
    _equipment?.removeListener(_onInputsChanged);
    _display?.removeListener(_onInputsChanged);
    _minorBodies?.removeListener(_onInputsChanged);
    _prefs?.removeListener(_onInputsChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onInputsChanged() {
    _syncPlan();
    _scheduleReminderSync();
  }

  void _onTonightStateChanged() {
    _scheduleReminderSync();
  }

  void _scheduleReminderSync() {
    if (_reminders == null) {
      return;
    }
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      _syncReminders();
      return;
    }
    if (_reminderSyncScheduled) {
      return;
    }
    _reminderSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reminderSyncScheduled = false;
      if (mounted) {
        _syncReminders();
      }
    });
  }

  void _syncReminders() {
    if (!mounted) {
      return;
    }
    final ReminderController? reminders = _reminders;
    if (reminders == null) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ObservingSite? site = _sites?.value.selected;
    final DateTime nowUtc = (widget.now ?? _controller.nowUtc).toUtc();
    if (site == null) {
      _reminderPlan = null;
      _reminderPlanSiteId = null;
      _solarEventsCacheKey = null;
      _cachedSolarEvents = null;
      reminders.evaluate(buildReminderInput(nowUtc: nowUtc));
      if (reminders.systemNotificationsEnabled) {
        unawaited(
          reminders.dispatchDueNotifications(
            payloadBuilder: (ReminderItem item) =>
                ReminderCenterPage.buildPayload(l10n, item, null),
          ),
        );
      }
      return;
    }

    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final LocalDate tonight = LocalDate.forObservingInstant(nowUtc, zoneId);
    final TonightState state = _controller.value;
    if (_reminderPlanSiteId != site.id ||
        _reminderPlan?.eveningDate != tonight) {
      _reminderPlan = null;
      _reminderPlanSiteId = site.id;
    }
    final TonightPlan? currentPlan = state.plan;
    if (currentPlan != null &&
        currentPlan.site.id == site.id &&
        currentPlan.eveningDate == tonight) {
      _reminderPlan = currentPlan;
      _reminderPlanSiteId = site.id;
    }

    final WeatherForecast? forecast = state.weatherResult?.forecast;
    final String forecastKey =
        '${site.id}:${OpenMeteoService.siteKey(site.latitudeDeg, site.longitudeDeg)}';
    if (forecast != null) {
      reminders.updateForecast(forecastKey, forecast);
    }

    final SolarSpecialEvents? solarEvents = _solarEventsFor(site, nowUtc);
    reminders.evaluate(
      buildReminderInput(
        nowUtc: nowUtc,
        site: site,
        plan: _reminderPlan,
        forecast: forecast,
        previousForecast: forecast == null
            ? null
            : reminders.previousForecastFor(forecastKey),
        solarEvents: solarEvents,
      ),
    );
    if (reminders.systemNotificationsEnabled) {
      unawaited(
        reminders.dispatchDueNotifications(
          payloadBuilder: (ReminderItem item) =>
              ReminderCenterPage.buildPayload(l10n, item, site),
        ),
      );
    }
  }

  SolarSpecialEvents? _solarEventsFor(ObservingSite site, DateTime nowUtc) {
    final String zoneId = TimeZoneRules.isKnown(site.timeZoneId)
        ? site.timeZoneId
        : 'Etc/UTC';
    final LocalDate localDay = LocalDate.forObservingInstant(nowUtc, zoneId);
    final String key = '${site.id}:${localDay.iso}';
    if (_solarEventsCacheKey == key) {
      return _cachedSolarEvents;
    }
    _solarEventsCacheKey = key;
    final SolarSpecialEvents? Function(ObservingSite, DateTime)? provider =
        widget.solarEventsProvider;
    if (provider != null) {
      _cachedSolarEvents = provider(site, nowUtc);
      return _cachedSolarEvents;
    }
    try {
      _cachedSolarEvents = SolarEventsService.upcoming(
        Observer(
          latitudeDeg: site.latitudeDeg,
          longitudeDeg: site.longitudeDeg,
          elevationM: site.elevationM,
        ),
        nowUtc,
        maxLocalEclipses: 1,
        maxGlobalEclipses: 0,
        localEclipseHorizon: const Duration(days: 30),
      );
    } on Object {
      _cachedSolarEvents = null;
    }
    return _cachedSolarEvents;
  }

  void _syncPlan() {
    final ObservingSite? site = _sites?.value.selected;
    final EquipmentBook? eq = _equipment?.value;
    if (eq == null) {
      return;
    }
    final bool weatherEnabled = _display?.value.weatherForecastEnabled ?? true;
    final List<MinorBodyEntry> pinnedMinorBodies =
        _minorBodies?.value.pinnedBodies ?? const <MinorBodyEntry>[];
    unawaited(
      _controller.syncInputs(
        site: site,
        instrument: eq.activeInstrument,
        weatherEnabled: weatherEnabled,
        minorBodies: pinnedMinorBodies,
        // Beginner mode always uses the standard score.
        weights: eq.experienceLevel == ExperienceLevel.advanced
            ? _prefs?.weights ?? ScoreWeights.standard
            : ScoreWeights.standard,
      ),
    );
  }

  TonightPlan? _fullPlan;
  Set<String> _hiddenIds = const <String>{};
  TonightPlan? _shownPlan;

  /// The plan to show and the ids left out of it. Rescheduling is only redone
  /// when the plan or the hidden set changes.
  ({TonightPlan? plan, Set<String> ids}) _hidden(
    TonightPlan? plan,
    JournalController? journal,
  ) {
    final bool hide = ObservingPrefsScope.maybeOf(context)?.hideLogged ?? false;
    final Set<String> ids = plan == null || journal == null || !hide
        ? const <String>{}
        : TargetRecommender.observedTargetIds(plan.targets, journal.entries);
    if (!identical(plan, _fullPlan) || !setEquals(ids, _hiddenIds)) {
      _fullPlan = plan;
      _hiddenIds = ids;
      _shownPlan = plan?.without(ids);
    }
    return (plan: _shownPlan, ids: _hiddenIds);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    final EquipmentController equipment = EquipmentScope.of(context);
    final JournalController? journal = JournalScope.maybeOf(context);

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        sites,
        equipment,
        _controller,
        ?journal,
        ?ObservingPrefsScope.maybeOf(context),
      ]),
      builder: (BuildContext context, Widget? _) {
        final ObservingSite? site = sites.value.selected;
        final EquipmentBook eqBook = equipment.value;
        final TonightState state = _controller.value;

        final DisplayController? display = DisplayScope.maybeOf(context);
        final bool isRedLight = display?.value.isRedLight ?? false;
        final AppShellScope? shell = AppShellScope.maybeOf(context);
        final bool inShell = shell != null;
        final bool railVisible = shell?.showRail ?? false;

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool wideBar = !inShell && constraints.maxWidth >= 720;
            final bool showSpectrumInBar =
                !inShell && constraints.maxWidth >= 960;
            final bool showTutorialsInBar =
                !inShell && constraints.maxWidth >= 1080;
            return Scaffold(
              appBar: AppBar(
                title: Text(railVisible ? l10n.tonightNavLabel : l10n.appTitle),
                actions: <Widget>[
                  if (site != null)
                    _ModeToggleButton(
                      level: eqBook.experienceLevel,
                      onToggle: () {
                        final ExperienceLevel next =
                            eqBook.experienceLevel == ExperienceLevel.beginner
                            ? ExperienceLevel.advanced
                            : ExperienceLevel.beginner;
                        unawaited(equipment.setExperienceLevel(next));
                      },
                    ),
                  if (display != null)
                    IconButton(
                      key: const ValueKey<String>('tonight-redlight-toggle'),
                      tooltip: isRedLight
                          ? l10n.displayRedLightToggleOff
                          : l10n.displayRedLightToggleOn,
                      onPressed: () => unawaited(display.toggleRedLight()),
                      icon: RedLightToggleIcon(active: isRedLight),
                    ),
                  if (inShell) ...<Widget>[
                    if (!railVisible) const AppShellUtilityMenu(),
                  ] else ...<Widget>[
                    if (wideBar) ...<Widget>[
                      TextButton(
                        key: const ValueKey<String>('tonight-solar-button'),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => const SolarPage(),
                          ),
                        ),
                        child: Text('☉ ${l10n.solarNavLabel}'),
                      ),
                      if (showSpectrumInBar)
                        TextButton(
                          key: const ValueKey<String>(
                            'tonight-spectrum-button',
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) => const SpectrumPage(),
                            ),
                          ),
                          child: Text(l10n.spectrumNavLabel),
                        ),
                      if (showTutorialsInBar)
                        TextButton(
                          key: const ValueKey<String>(
                            'tonight-tutorials-button',
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) =>
                                  const TutorialsPage(),
                            ),
                          ),
                          child: Text(l10n.tutorialsNavLabel),
                        ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => const LocationsPage(),
                          ),
                        ),
                        child: Text(l10n.locationsTitle),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => const EquipmentPage(),
                          ),
                        ),
                        child: Text(l10n.equipmentTitle),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => const DisplayPage(),
                          ),
                        ),
                        child: Text(l10n.displayTitle),
                      ),
                    ],
                    PopupMenuButton<_HeaderAction>(
                      icon: const Icon(Icons.more_horiz),
                      onSelected: (_HeaderAction action) {
                        switch (action) {
                          case _HeaderAction.solar:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) => const SolarPage(),
                              ),
                            );
                          case _HeaderAction.spectrum:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const SpectrumPage(),
                              ),
                            );
                          case _HeaderAction.tutorials:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const TutorialsPage(),
                              ),
                            );
                          case _HeaderAction.locations:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const LocationsPage(),
                              ),
                            );
                          case _HeaderAction.equipment:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const EquipmentPage(),
                              ),
                            );
                          case _HeaderAction.display:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const DisplayPage(),
                              ),
                            );
                          case _HeaderAction.journal:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const JournalPage(),
                              ),
                            );
                          case _HeaderAction.wizard:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const SetupWizardPage(),
                              ),
                            );
                          case _HeaderAction.ephemeris:
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext _) =>
                                    const EphemerisPage(),
                              ),
                            );
                        }
                      },
                      itemBuilder: (BuildContext context) =>
                          <PopupMenuEntry<_HeaderAction>>[
                            if (!wideBar) ...<PopupMenuEntry<_HeaderAction>>[
                              PopupMenuItem<_HeaderAction>(
                                value: _HeaderAction.solar,
                                child: Text('☉ ${l10n.solarPageTitle}'),
                              ),
                              PopupMenuItem<_HeaderAction>(
                                value: _HeaderAction.spectrum,
                                child: Text(l10n.spectrumPageTitle),
                              ),
                              PopupMenuItem<_HeaderAction>(
                                value: _HeaderAction.tutorials,
                                child: Text(l10n.tutorialsPageTitle),
                              ),
                              PopupMenuItem<_HeaderAction>(
                                value: _HeaderAction.locations,
                                child: Text(l10n.locationsTitle),
                              ),
                              PopupMenuItem<_HeaderAction>(
                                value: _HeaderAction.equipment,
                                child: Text(l10n.equipmentTitle),
                              ),
                              PopupMenuItem<_HeaderAction>(
                                value: _HeaderAction.display,
                                child: Text(l10n.displayTitle),
                              ),
                              const PopupMenuDivider(),
                            ] else if (!showSpectrumInBar ||
                                !showTutorialsInBar) ...<
                              PopupMenuEntry<_HeaderAction>
                            >[
                              if (!showSpectrumInBar)
                                PopupMenuItem<_HeaderAction>(
                                  value: _HeaderAction.spectrum,
                                  child: Text(l10n.spectrumPageTitle),
                                ),
                              if (!showTutorialsInBar)
                                PopupMenuItem<_HeaderAction>(
                                  value: _HeaderAction.tutorials,
                                  child: Text(l10n.tutorialsPageTitle),
                                ),
                              const PopupMenuDivider(),
                            ],
                            if (journal != null)
                              PopupMenuItem<_HeaderAction>(
                                key: const ValueKey<String>(
                                  'tonight-menu-journal',
                                ),
                                value: _HeaderAction.journal,
                                child: Text(l10n.journalTitle),
                              ),
                            PopupMenuItem<_HeaderAction>(
                              value: _HeaderAction.wizard,
                              child: Text(l10n.homeOpenWizard),
                            ),
                            PopupMenuItem<_HeaderAction>(
                              value: _HeaderAction.ephemeris,
                              child: Text(l10n.ephemerisOpen),
                            ),
                          ],
                    ),
                  ],
                  const SizedBox(width: 4),
                ],
              ),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const UpdateBanner(),
                  Expanded(
                    child: site == null
                        ? _EmptySiteView(
                            equipmentBook: eqBook,
                            controller: _controller,
                            now: widget.now,
                          )
                        : _TonightBody(
                            hidden: _hidden(state.plan, journal),
                            site: site,
                            equipmentBook: eqBook,
                            state: state,
                            controller: _controller,
                            now: widget.now,
                            liveNow: widget.liveNow,
                            exportWriter: widget.exportWriter,
                            pdfFontsLoader: widget.pdfFontsLoader,
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

enum _HeaderAction {
  solar,
  spectrum,
  tutorials,
  locations,
  equipment,
  display,
  journal,
  wizard,
  ephemeris,
}

class _ModeToggleButton extends StatelessWidget {
  const _ModeToggleButton({required this.level, required this.onToggle});

  final ExperienceLevel level;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final bool isAdvanced = level == ExperienceLevel.advanced;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: OutlinedButton(
        key: const ValueKey<String>('tonight-mode-toggle'),
        onPressed: onToggle,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: isAdvanced ? p.accent : p.rule),
          foregroundColor: isAdvanced ? p.accent : p.text,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 32),
        ),
        child: Text(
          isAdvanced ? l10n.experienceAdvanced : l10n.experienceBeginner,
        ),
      ),
    );
  }
}

class _EmptySiteView extends StatelessWidget {
  const _EmptySiteView({
    required this.equipmentBook,
    required this.controller,
    this.now,
  });

  final EquipmentBook equipmentBook;
  final TonightController controller;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              NaturalQueryBar(tonightController: controller, now: now),
              const SizedBox(height: 20),
              Text(
                l10n.homeNoLocation,
                style: text.labelMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 6),
              Text(l10n.tonightSetupPromptTitle, style: text.headlineSmall),
              const SizedBox(height: 8),
              Text(
                l10n.tonightSetupPromptBody,
                style: text.bodyMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => const SetupWizardPage(),
                      ),
                    ),
                    child: Text(l10n.homeOpenWizard),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => const LocationsPage(),
                      ),
                    ),
                    child: Text(l10n.homeChooseLocation),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => const EphemerisPage(),
                      ),
                    ),
                    child: Text(l10n.ephemerisOpen),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TonightBody extends StatelessWidget {
  const _TonightBody({
    required this.site,
    required this.equipmentBook,
    required this.state,
    required this.controller,
    required this.hidden,
    this.now,
    this.liveNow = true,
    this.exportWriter,
    this.pdfFontsLoader,
  });

  final ObservingSite site;
  final EquipmentBook equipmentBook;
  final TonightState state;
  final TonightController controller;

  /// The plan without the hidden targets, and their ids.
  final ({TonightPlan? plan, Set<String> ids}) hidden;
  final DateTime? now;
  final bool liveNow;
  final ExportWriter? exportWriter;
  final Future<PdfFontBundle> Function()? pdfFontsLoader;

  static void _openEntry(NavigatorState navigator, String id) {
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => JournalEditorPage(entryId: id),
        ),
      ),
    );
  }

  /// One-tap journal log: opens the existing entry for this night, or
  /// records a new one with the plan's context and offers to edit it.
  Future<void> _logTarget(
    BuildContext context,
    JournalController journal,
    TonightPlan plan,
    PlannedTarget target,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final NavigatorState navigator = Navigator.of(context);
    final JournalEntry? existing = journal.entryForTarget(
      target.candidate.id,
      plan.eveningDate,
    );
    if (existing != null) {
      _openEntry(navigator, existing.id);
      return;
    }
    if (journal.isLogging(target.candidate.id, plan.eveningDate)) {
      return;
    }
    final JournalEntry? saved = await journal.quickLog(
      // "Now" counts as during the night even outside the chosen hours.
      plan: plan.acrossWholeNight,
      target: target,
      equipment: equipmentBook.selected,
      weatherForecast: state.weatherEnabled
          ? state.weatherResult?.forecast
          : null,
    );
    if (!context.mounted) {
      return;
    }
    if (saved == null &&
        journal.isLogging(target.candidate.id, plan.eveningDate)) {
      return;
    }
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) {
      return;
    }
    messenger.hideCurrentSnackBar();
    if (saved == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.journalLogFailed)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        key: const ValueKey<String>('tonight-logged-snack'),
        // A bar with an action stays forever by default and would cover the
        // editor's Save and Delete buttons.
        persist: false,
        content: Text(
          l10n.journalLoggedSnack(
            TonightFormat.displayName(target.candidate, l10n, locale),
            JournalFormat.localClock(saved),
          ),
        ),
        action: SnackBarAction(
          label: l10n.journalSnackEdit,
          onPressed: () {
            if (navigator.mounted) {
              _openEntry(navigator, saved.id);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final TonightPlan? plan = hidden.plan;
    final List<PlannedTarget> filtered =
        plan?.query(
          category: state.category,
          onlyVisible: state.onlyVisible,
          sort: state.sort,
        ) ??
        const <PlannedTarget>[];
    // How many of the current list are left out, not of the whole catalogue.
    final int hiddenCount = hidden.ids.isEmpty
        ? 0
        : state.filteredTargets
              .where((PlannedTarget t) => hidden.ids.contains(t.candidate.id))
              .length;
    final ObservingPrefsController? prefs = ObservingPrefsScope.maybeOf(
      context,
    );
    final LocalDate todayLocal = LocalDate.forObservingInstant(
      controller.nowUtc,
      site.timeZoneId,
    );
    final LocalDate activeDate = state.eveningDate ?? todayLocal;
    final bool isTonight = activeDate == todayLocal;
    final int limit = prefs?.listLimit ?? 0;
    final List<PlannedTarget> shown = limit == 0 || filtered.length <= limit
        ? filtered
        : filtered.sublist(0, limit);
    final String? rangeMessage = plan == null
        ? null
        : rangeStatusMessage(plan.rangeStatus, l10n);
    final JournalController? journal = JournalScope.maybeOf(context);
    final AiController? ai = AiScope.maybeOf(context);
    final bool hasAiKey = ai != null && ai.hasApiKey;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: CustomScrollView(
          slivers: <Widget>[
            // Natural-language quick query bar.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: NaturalQueryBar(tonightController: controller, now: now),
              ),
            ),

            // Date & site/equipment context strip.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: _ContextBar(
                  site: site,
                  equipmentBook: equipmentBook,
                  activeDate: activeDate,
                  isTonight: isTonight,
                  onPrev: controller.previousNight,
                  onNext: controller.nextNight,
                  onResetTonight: controller.resetToTonight,
                  onPickDate: () async {
                    final DateTime first = DateTime(1900);
                    final DateTime last = DateTime(2100, 12, 31);
                    DateTime initial = DateTime(
                      activeDate.year,
                      activeDate.month,
                      activeDate.day,
                    );
                    if (initial.isBefore(first)) initial = first;
                    if (initial.isAfter(last)) initial = last;
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: initial,
                      firstDate: first,
                      lastDate: last,
                    );
                    if (picked != null && context.mounted) {
                      unawaited(
                        controller.setDate(
                          LocalDate(picked.year, picked.month, picked.day),
                        ),
                      );
                    }
                  },
                  timeRange: state.timeRange,
                  onPickRange: () async {
                    final ObservingTimeRange? range =
                        await showObservingRangeDialog(
                          context,
                          initial: state.timeRange,
                        );
                    if (range != null && context.mounted) {
                      unawaited(controller.setTimeRange(range));
                    }
                  },
                  onClearRange: () => unawaited(controller.setTimeRange(null)),
                  onOpenBestNights: () async {
                    final LocalDate? picked = await Navigator.of(context)
                        .push<LocalDate>(
                          MaterialPageRoute<LocalDate>(
                            builder: (BuildContext _) => BestNightsPage(
                              site: site,
                              startDate: todayLocal,
                              initialSelectedDate: activeDate,
                              initialWeatherResult: state.weatherResult,
                              weatherService: controller.weatherService,
                              weatherEnabled: controller.hasWeatherService
                                  ? state.weatherEnabled
                                  : true,
                            ),
                          ),
                        );
                    if (picked != null && context.mounted) {
                      unawaited(controller.setDate(picked));
                    }
                  },
                ),
              ),
            ),

            if (rangeMessage != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    rangeMessage,
                    key: const ValueKey<String>('tonight-range-status'),
                    style: text.bodyMedium?.copyWith(
                      color: plan!.rangeStatus == RangeStatus.daylight
                          ? p.signal
                          : p.muted,
                    ),
                  ),
                ),
              ),

            if (state.loading && plan == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    l10n.tonightCalculating,
                    style: text.bodyMedium?.copyWith(color: p.muted),
                  ),
                ),
              )
            else if (state.error != null && plan == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          l10n.tonightLoadFailed,
                          style: text.bodyMedium?.copyWith(color: p.signal),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => controller.syncInputs(
                            site: site,
                            instrument: equipmentBook.activeInstrument,
                            force: true,
                            weatherEnabled: state.weatherEnabled,
                          ),
                          child: Text(l10n.tonightRetry),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (plan != null) ...<Widget>[
              // Tonight Summary Card.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: TonightSummaryCard(
                    plan: plan,
                    selectedTargetId: state.selectedTargetId,
                    onSelectTarget: controller.selectTarget,
                    now: now,
                    liveNow: liveNow,
                    topPicksEmptyText: hidden.ids.isEmpty
                        ? null
                        : l10n.tonightTopPicksAllLogged,
                    weatherResult: state.weatherResult,
                    weatherLoading: state.weatherLoading,
                    weatherEnabled: controller.hasWeatherService
                        ? state.weatherEnabled
                        : true,
                    onRefreshWeather:
                        controller.hasWeatherService && state.weatherEnabled
                        ? controller.refreshWeather
                        : null,
                    onOpenWeatherSettings: DisplayScope.maybeOf(context) != null
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) => const DisplayPage(),
                            ),
                          )
                        : null,
                  ),
                ),
              ),

              // Filter & Sort bar.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: _FilterSortBar(
                    selectedCategory: state.category,
                    onlyVisible: state.onlyVisible,
                    sort: state.sort,
                    count: shown.length,
                    total: filtered.length,
                    listLimit: limit,
                    onListLimitChanged: prefs == null
                        ? null
                        : (int v) => unawaited(prefs.setListLimit(v)),
                    hideLogged: prefs?.hideLogged ?? false,
                    hiddenCount: hiddenCount,
                    onHideLoggedChanged: prefs == null || journal == null
                        ? null
                        : (bool v) => unawaited(prefs.setHideLogged(v)),
                    onCategoryChanged: controller.setCategory,
                    onOnlyVisibleChanged: (bool v) =>
                        controller.setOnlyVisible(onlyVisible: v),
                    onSortChanged: controller.setSort,
                    customWeights: !(prefs?.weights.isDefault ?? true),
                    onOpenWeights:
                        prefs == null ||
                            equipmentBook.experienceLevel !=
                                ExperienceLevel.advanced
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) =>
                                  const ScoreWeightsPage(),
                            ),
                          ),
                    onExport: () => unawaited(
                      showExportObservingListDialog(
                        context,
                        plan: plan,
                        currentTargets: shown,
                        equipmentBook: equipmentBook,
                        writer: exportWriter,
                        pdfFontsLoader: pdfFontsLoader,
                      ),
                    ),
                    onOpenRecommendations: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) =>
                            RecommendationsPage(plan: plan),
                      ),
                    ),
                    onOpenAiGuide: hasAiKey
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) =>
                                  AiGuidePage(plan: plan),
                            ),
                          )
                        : null,
                    onShare: () {
                      final List<PlannedTarget> allVisible = plan.query();
                      final List<PlannedTarget> scheduled = <PlannedTarget>[
                        for (final PlannedTarget t in allVisible)
                          if (t.isScheduled) t,
                      ];
                      unawaited(
                        showShareObservingListDialog(
                          context,
                          site: plan.site,
                          eveningDateIso: plan.eveningDate.iso,
                          scheduledCount: scheduled.length,
                          currentCount: shown.length,
                          allVisibleCount: allVisible.length,
                          writer:
                              exportWriter ??
                              (Platform.isAndroid
                                  ? AndroidSafExportWriter()
                                  : FileExportWriter(
                                      fallbackDirectoryProvider:
                                          AppStorage.directory,
                                    )),
                          buildSheet: (ExportScope scope) {
                            final List<PlannedTarget> targets = switch (scope) {
                              ExportScope.scheduledOnly => scheduled,
                              ExportScope.currentList => shown,
                              ExportScope.allVisible => allVisible,
                            };
                            final String scopeLabel = switch (scope) {
                              ExportScope.scheduledOnly =>
                                l10n.exportScopeScheduled(targets.length),
                              ExportScope.currentList =>
                                l10n.exportScopeCurrent(targets.length),
                              ExportScope.allVisible =>
                                l10n.exportScopeAllVisible(targets.length),
                            };
                            return buildLocalizedSheetData(
                              plan: plan,
                              targets: targets,
                              equipmentBook: equipmentBook,
                              scopeLabel: scopeLabel,
                              l10n: l10n,
                              locale: Localizations.localeOf(context),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Tonight celestial events strip.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: TonightEventsStrip(plan: plan, now: now),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Divider(height: AppTheme.hairline, color: p.rule),
                ),
              ),

              // Target list or empty-filter message.
              if (filtered.isEmpty && hiddenCount > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      key: const ValueKey<String>('tonight-all-logged'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.tonightAllLoggedHidden(hiddenCount),
                          style: text.bodyMedium?.copyWith(color: p.muted),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          key: const ValueKey<String>('tonight-show-logged'),
                          onPressed: () =>
                              unawaited(prefs?.setHideLogged(false)),
                          child: Text(l10n.tonightShowLogged),
                        ),
                      ],
                    ),
                  ),
                )
              else if (filtered.isEmpty &&
                  plan.rangeStatus != RangeStatus.daylight)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.tonightEmptyFilter,
                      style: text.bodyMedium?.copyWith(color: p.muted),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverList.builder(
                    itemCount: shown.length,
                    itemBuilder: (BuildContext context, int index) {
                      final PlannedTarget target = shown[index];
                      return TonightTargetRow(
                        target: target,
                        night: plan.night,
                        grid: plan.grid,
                        viewport: plan.viewport,
                        timeZoneId: site.timeZoneId,
                        experienceLevel: equipmentBook.experienceLevel,
                        selected: target.candidate.id == state.selectedTargetId,
                        now: now,
                        logged:
                            journal?.entryForTarget(
                              target.candidate.id,
                              plan.eveningDate,
                            ) !=
                            null,
                        logBusy:
                            journal?.isLogging(
                              target.candidate.id,
                              plan.eveningDate,
                            ) ??
                            false,
                        onLog: journal == null
                            ? null
                            : () => unawaited(
                                _logTarget(context, journal, plan, target),
                              ),
                        onTap: () {
                          controller.selectTarget(target.candidate.id);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) => TargetDetailPage(
                                target: target,
                                plan: plan,
                                now: now,
                                liveNow: liveNow,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ContextBar extends StatelessWidget {
  const _ContextBar({
    required this.site,
    required this.equipmentBook,
    required this.activeDate,
    required this.isTonight,
    required this.onPrev,
    required this.onNext,
    required this.onResetTonight,
    required this.onOpenBestNights,
    required this.onPickDate,
    required this.timeRange,
    required this.onPickRange,
    required this.onClearRange,
  });

  final ObservingSite site;
  final EquipmentBook equipmentBook;
  final LocalDate activeDate;
  final bool isTonight;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onResetTonight;
  final VoidCallback onOpenBestNights;
  final VoidCallback onPickDate;
  final ObservingTimeRange? timeRange;
  final VoidCallback onPickRange;
  final VoidCallback onClearRange;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final EquipmentProfile? activeEq = equipmentBook.selected;

    final String equipmentLabel = activeEq == null
        ? l10n.tonightDefaultEquipment
        : '${activeEq.name} · ${EquipmentFormat.profileFigures(activeEq)}';

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: <Widget>[
        // Date stepper.
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            IconButton(
              key: const ValueKey<String>('tonight-prev-night'),
              tooltip: l10n.tonightPrevNight,
              onPressed: onPrev,
              icon: const Icon(Icons.chevron_left, size: 20),
              visualDensity: VisualDensity.compact,
            ),
            Tooltip(
              message: l10n.tonightPickDate,
              child: TextButton(
                key: const ValueKey<String>('tonight-pick-date'),
                onPressed: onPickDate,
                style: TextButton.styleFrom(
                  foregroundColor: p.text,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 40),
                ),
                child: Text(
                  activeDate.iso,
                  style: sn
                      .figures(size: 14)
                      .copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: p.rule,
                      ),
                ),
              ),
            ),
            IconButton(
              key: const ValueKey<String>('tonight-next-night'),
              tooltip: l10n.tonightNextNight,
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right, size: 20),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              key: const ValueKey<String>('tonight-best-nights'),
              tooltip: l10n.bestNightsOpenAction,
              onPressed: onOpenBestNights,
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              visualDensity: VisualDensity.compact,
            ),
            // Observing hours: an icon until set, then the range itself.
            if (timeRange == null)
              IconButton(
                key: const ValueKey<String>('tonight-range-button'),
                tooltip: l10n.tonightRangeButton,
                onPressed: onPickRange,
                icon: const Icon(Icons.schedule, size: 20),
                visualDensity: VisualDensity.compact,
              )
            else ...<Widget>[
              TextButton(
                key: const ValueKey<String>('tonight-range-button'),
                onPressed: onPickRange,
                child: Text(l10n.tonightRangeActive(timeRange!.label)),
              ),
              TextButton(
                key: const ValueKey<String>('tonight-range-clear'),
                onPressed: onClearRange,
                child: Text(l10n.tonightRangeClear),
              ),
            ],
            if (!isTonight)
              TextButton(
                onPressed: onResetTonight,
                child: Text(l10n.tonightJumpTonight),
              ),
          ],
        ),
        // Active site & equipment summary.
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(site.name, style: text.bodySmall?.copyWith(color: p.text)),
            Text(
              '${SkyFormat.latitude(site.latitudeDeg)}  '
              '${SkyFormat.longitude(site.longitudeDeg)}',
              style: sn.figures(size: 12, muted: true),
            ),
            Text(
              equipmentLabel,
              style: text.bodySmall?.copyWith(color: p.muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterSortBar extends StatelessWidget {
  const _FilterSortBar({
    required this.selectedCategory,
    required this.onlyVisible,
    required this.sort,
    required this.count,
    required this.total,
    required this.listLimit,
    required this.onListLimitChanged,
    required this.hideLogged,
    required this.hiddenCount,
    required this.onHideLoggedChanged,
    required this.onCategoryChanged,
    required this.onOnlyVisibleChanged,
    required this.onSortChanged,
    required this.onExport,
    required this.onShare,
    required this.customWeights,
    this.onOpenWeights,
    this.onOpenRecommendations,
    this.onOpenAiGuide,
  });

  final TargetCategory? selectedCategory;
  final bool onlyVisible;
  final TonightSort sort;
  final int count;

  /// Targets matching the filters, before the list length limit.
  final int total;
  final int listLimit;
  final ValueChanged<int>? onListLimitChanged;
  final bool hideLogged;
  final int hiddenCount;
  final ValueChanged<bool>? onHideLoggedChanged;
  final ValueChanged<TargetCategory?> onCategoryChanged;
  final ValueChanged<bool> onOnlyVisibleChanged;
  final ValueChanged<TonightSort> onSortChanged;
  final VoidCallback onExport;
  final VoidCallback onShare;
  final bool customWeights;
  final VoidCallback? onOpenWeights;
  final VoidCallback? onOpenRecommendations;
  final VoidCallback? onOpenAiGuide;

  static const List<TargetCategory?> _categories = <TargetCategory?>[
    null,
    TargetCategory.planet,
    TargetCategory.minorBody,
    TargetCategory.galaxy,
    TargetCategory.nebula,
    TargetCategory.cluster,
    TargetCategory.star,
    TargetCategory.doubleStar,
    TargetCategory.variableStar,
  ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final TargetCategory? cat in _categories)
              ChoiceChip(
                key: ValueKey<String>('tonight-cat-${cat?.name ?? 'all'}'),
                label: Text(TonightFormat.categoryLabel(cat, l10n)),
                selected: selectedCategory == cat,
                showCheckmark: false,
                side: BorderSide(
                  color: selectedCategory == cat ? p.accent : p.rule,
                ),
                labelStyle: text.labelMedium?.copyWith(
                  color: selectedCategory == cat ? p.accent : p.text,
                ),
                onSelected: (_) => onCategoryChanged(cat),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                FilterChip(
                  key: const ValueKey<String>('tonight-visible-toggle'),
                  label: Text(
                    onlyVisible
                        ? l10n.tonightFilterVisibleOnly
                        : l10n.tonightFilterShowAll,
                  ),
                  selected: onlyVisible,
                  showCheckmark: false,
                  side: BorderSide(color: onlyVisible ? p.accent : p.rule),
                  labelStyle: text.labelMedium?.copyWith(
                    color: onlyVisible ? p.accent : p.text,
                  ),
                  onSelected: onOnlyVisibleChanged,
                ),
                if (onHideLoggedChanged != null)
                  FilterChip(
                    key: const ValueKey<String>('tonight-hide-logged-toggle'),
                    label: Text(l10n.tonightFilterHideLogged),
                    selected: hideLogged,
                    showCheckmark: false,
                    side: BorderSide(color: hideLogged ? p.accent : p.rule),
                    labelStyle: text.labelMedium?.copyWith(
                      color: hideLogged ? p.accent : p.text,
                    ),
                    onSelected: onHideLoggedChanged,
                  ),
                // Sort order and list length share one menu.
                PopupMenuButton<Object>(
                  key: const ValueKey<String>('tonight-sort-button'),
                  onSelected: (Object v) {
                    if (v is TonightSort) onSortChanged(v);
                    if (v is int) onListLimitChanged?.call(v);
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<Object>>[
                        for (final TonightSort s in TonightSort.values)
                          PopupMenuItem<Object>(
                            value: s,
                            child: Text(TonightFormat.sortLabel(s, l10n)),
                          ),
                        if (onListLimitChanged !=
                            null) ...<PopupMenuEntry<Object>>[
                          const PopupMenuDivider(),
                          PopupMenuItem<Object>(
                            enabled: false,
                            height: 32,
                            child: Text(
                              l10n.tonightListLimit,
                              style: text.labelSmall?.copyWith(color: p.muted),
                            ),
                          ),
                          for (final int n
                              in ObservingPrefsController.listLimits)
                            CheckedPopupMenuItem<Object>(
                              key: ValueKey<String>('tonight-limit-$n'),
                              value: n,
                              checked: n == listLimit,
                              child: Text(
                                n == 0 ? l10n.tonightListLimitAll : '$n',
                              ),
                            ),
                        ],
                      ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: p.rule),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          '${l10n.tonightSortLabel}: ',
                          style: text.labelSmall?.copyWith(color: p.muted),
                        ),
                        Flexible(
                          child: Text(
                            TonightFormat.sortLabel(sort, l10n),
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium?.copyWith(color: p.text),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_drop_down, size: 18, color: p.muted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  count < total
                      ? l10n.tonightTargetCountLimited(count, total)
                      : l10n.tonightTargetCount(total),
                  style: sn.figures(size: 12, muted: true),
                ),
                if (hiddenCount > 0)
                  Text(
                    l10n.tonightHiddenCount(hiddenCount),
                    key: const ValueKey<String>('tonight-hidden-count'),
                    style: sn.figures(size: 12, muted: true),
                  ),
                if (onOpenWeights != null)
                  OutlinedButton(
                    key: const ValueKey<String>('tonight-weights-button'),
                    onPressed: onOpenWeights,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: customWeights ? p.accent : p.rule,
                      ),
                      foregroundColor: customWeights ? p.accent : p.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      customWeights
                          ? l10n.scoreWeightsCustomButton
                          : l10n.scoreWeightsButton,
                    ),
                  ),
                if (onOpenRecommendations != null)
                  OutlinedButton(
                    key: const ValueKey<String>(
                      'tonight-recommendations-button',
                    ),
                    onPressed: onOpenRecommendations,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.rule),
                      foregroundColor: p.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(l10n.recommendationsAction),
                  ),
                if (onOpenAiGuide != null)
                  OutlinedButton(
                    key: const ValueKey<String>('tonight-ai-guide-button'),
                    onPressed: onOpenAiGuide,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.accent),
                      foregroundColor: p.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(l10n.aiGuideTonightButton),
                  ),
                OutlinedButton(
                  key: const ValueKey<String>('tonight-export-button'),
                  onPressed: onExport,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: p.rule),
                    foregroundColor: p.text,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(l10n.exportButton),
                ),
                OutlinedButton(
                  key: const ValueKey<String>('tonight-share-button'),
                  onPressed: onShare,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: p.rule),
                    foregroundColor: p.text,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(l10n.shareListButton),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
