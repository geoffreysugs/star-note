import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../core/content/tutorial_library.dart';
import '../../core/export/export.dart';
import '../../core/weather/weather.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../account/account_controller.dart';
import '../account/account_page.dart';
import '../debug/ephemeris_page.dart';
import '../equipment/equipment_page.dart';
import '../equipment/setup_wizard_page.dart';
import '../events/events_page.dart';
import '../journal/journal_page.dart';
import '../location/locations_page.dart';
import '../notify/reminder_center_page.dart';
import '../notify/reminder_controller.dart';
import '../privacy/privacy_controller.dart';
import '../privacy/privacy_page.dart';
import '../settings/about_page.dart';
import '../settings/display_page.dart';
import '../solar/solar_page.dart';
import '../spectrum/spectrum_page.dart';
import '../tonight/tonight_controller.dart';
import '../tonight/tonight_page.dart';
import '../tutorials/tutorials_page.dart';
import 'app_keyboard.dart';
import 'section_icons.dart';

export 'section_icons.dart' show AppSection, SectionGlyph;

/// Breakpoint at which the top-level shell switches from a bottom ledger bar
/// (phone / narrow tablet) to a left observatory index rail (Windows desktop /
/// wide tablet).
const double kShellRailBreakpoint = 840;

/// Exposes top-level shell state so embedded section pages can keep their
/// AppBars uncluttered (avoiding duplicate nav links when hosted in [AppShell]).
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    required this.activeSection,
    required this.showRail,
    required this.onSelectSection,
    required super.child,
    super.key,
  });

  final AppSection activeSection;
  final bool showRail;
  final ValueChanged<AppSection> onSelectSection;

  static AppShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppShellScope>();

  @override
  bool updateShouldNotify(AppShellScope oldWidget) =>
      oldWidget.activeSection != activeSection ||
      oldWidget.showRail != showRail;
}

/// Top-level navigation shell unifying Star Note v1.0's four main modules:
/// Night sky ([TonightPage]), Solar ([SolarPage]), Spectroscopy
/// ([SpectrumPage]), and Tutorials ([TutorialsPage]).
///
/// - Wide layout (`>= 840px`, e.g. Windows 1440px): left 196px hairline index
///   rail with the four observing sections at top and setup/utility links below.
/// - Compact layout (`< 840px`, e.g. phone 360dp): hairline bottom ledger bar
///   with four equal-width tabs and a single brass active indicator rule.
/// - Uses a lazy-mounted [IndexedStack] so non-active sections do not trigger
///   work on app launch while preserving state once visited.
/// - Intentionally omits an outer [Scaffold] so each section retains its own
///   single [Scaffold] and [AppBar] without nesting scaffolds.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.initialSection = AppSection.tonight,
    this.tonightController,
    this.weatherService,
    this.contentReader,
    this.now,
    this.liveNow = true,
    this.exportWriter,
    this.pdfFontsLoader,
  });

  final AppSection initialSection;
  final TonightController? tonightController;
  final OpenMeteoService? weatherService;
  final ContentReader? contentReader;
  final DateTime? now;
  final bool liveNow;
  final ExportWriter? exportWriter;
  final Future<PdfFontBundle> Function()? pdfFontsLoader;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late AppSection _active = widget.initialSection;
  late final Set<AppSection> _visited = <AppSection>{widget.initialSection};

  KeyboardSections? _keyboard;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboard = KeyboardSectionsScope.maybeOf(context);
    _keyboard?.select = _selectSection;
  }

  @override
  void dispose() {
    if (_keyboard?.select == _selectSection) {
      _keyboard?.select = null;
    }
    super.dispose();
  }

  void _selectSection(AppSection section) {
    if (_active == section) {
      return;
    }
    setState(() {
      _active = section;
      _visited.add(section);
    });
  }

  void _pushUtilityPage(Widget page) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (BuildContext _) => page));
  }

  Widget _buildSection(AppSection section) {
    if (!_visited.contains(section)) {
      return const SizedBox.shrink();
    }
    switch (section) {
      case AppSection.tonight:
        return TonightPage(
          controller: widget.tonightController,
          weatherService: widget.weatherService,
          now: widget.now,
          liveNow: widget.liveNow,
          exportWriter: widget.exportWriter,
          pdfFontsLoader: widget.pdfFontsLoader,
        );
      case AppSection.solar:
        return SolarPage(now: widget.now);
      case AppSection.spectrum:
        return SpectrumPage(now: widget.now, liveNow: widget.liveNow);
      case AppSection.tutorials:
        return TutorialsPage(contentReader: widget.contentReader);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;

    return PopScope<void>(
      canPop: _active == AppSection.tonight,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop) {
          _selectSection(AppSection.tonight);
        }
      },
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool showRail = constraints.maxWidth >= kShellRailBreakpoint;
          // Its own group, so Tab finishes the rail before the page.
          final Widget content = FocusTraversalGroup(
            child: IndexedStack(
              index: _active.index,
              children: <Widget>[
                for (final AppSection section in AppSection.values)
                  _buildSection(section),
              ],
            ),
          );

          return AppShellScope(
            activeSection: _active,
            showRail: showRail,
            onSelectSection: _selectSection,
            child: ColoredBox(
              color: p.background,
              child: showRail
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _ObservatoryRail(
                          active: _active,
                          onSelect: _selectSection,
                          onOpenEvents: () =>
                              _pushUtilityPage(EventsPage(now: widget.now)),
                          onOpenJournal: () =>
                              _pushUtilityPage(const JournalPage()),
                          onOpenReminders:
                              ReminderScope.maybeOf(context) == null
                              ? null
                              : () => _pushUtilityPage(
                                  ReminderCenterPage(
                                    onOpenSolar: () {
                                      Navigator.of(context).pop();
                                      _selectSection(AppSection.solar);
                                    },
                                  ),
                                ),
                          onOpenLocations: () =>
                              _pushUtilityPage(const LocationsPage()),
                          onOpenEquipment: () =>
                              _pushUtilityPage(const EquipmentPage()),
                          onOpenDisplay: () =>
                              _pushUtilityPage(const DisplayPage()),
                          onOpenAccount: AccountScope.showsEntries(context)
                              ? () => _pushUtilityPage(const AccountPage())
                              : null,
                          onOpenPrivacy: PrivacyScope.maybeOf(context) == null
                              ? null
                              : () => _pushUtilityPage(const PrivacyPage()),
                          onOpenWizard: () =>
                              _pushUtilityPage(const SetupWizardPage()),
                          onOpenEphemeris: () =>
                              _pushUtilityPage(const EphemerisPage()),
                          onOpenAbout: () =>
                              _pushUtilityPage(const AboutPage()),
                        ),
                        Expanded(child: content),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(child: content),
                        _BottomLedgerBar(
                          active: _active,
                          onSelect: _selectSection,
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

/// Shared overflow menu for utility screens (locations, equipment, display,
/// setup wizard, ephemeris check) used in section AppBars on compact layouts.
class AppShellUtilityMenu extends StatelessWidget {
  const AppShellUtilityMenu({this.compactOnly = true, super.key});

  /// When true, omits locations/equipment/display when the wide rail already
  /// displays them.
  final bool compactOnly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool railVisible =
        compactOnly && (AppShellScope.maybeOf(context)?.showRail ?? false);

    return PopupMenuButton<_UtilityAction>(
      key: const ValueKey<String>('shell-utility-menu'),
      icon: const Icon(Icons.more_horiz),
      onSelected: (_UtilityAction action) {
        final AppShellScope? shell = AppShellScope.maybeOf(context);
        final Widget target = switch (action) {
          _UtilityAction.events => const EventsPage(),
          _UtilityAction.journal => const JournalPage(),
          _UtilityAction.reminders => ReminderCenterPage(
            onOpenSolar: shell == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    shell.onSelectSection(AppSection.solar);
                  },
          ),
          _UtilityAction.locations => const LocationsPage(),
          _UtilityAction.equipment => const EquipmentPage(),
          _UtilityAction.display => const DisplayPage(),
          _UtilityAction.account => const AccountPage(),
          _UtilityAction.privacy => const PrivacyPage(),
          _UtilityAction.wizard => const SetupWizardPage(),
          _UtilityAction.ephemeris => const EphemerisPage(),
          _UtilityAction.about => const AboutPage(),
        };
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (BuildContext _) => target));
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_UtilityAction>>[
        if (!railVisible) ...<PopupMenuEntry<_UtilityAction>>[
          PopupMenuItem<_UtilityAction>(
            key: const ValueKey<String>('shell-menu-events'),
            value: _UtilityAction.events,
            child: Text(l10n.eventsPageTitle),
          ),
          PopupMenuItem<_UtilityAction>(
            key: const ValueKey<String>('shell-menu-journal'),
            value: _UtilityAction.journal,
            child: Text(l10n.journalTitle),
          ),
          if (ReminderScope.maybeOf(context) != null)
            PopupMenuItem<_UtilityAction>(
              key: const ValueKey<String>('shell-menu-reminders'),
              value: _UtilityAction.reminders,
              child: Text(l10n.remindersMenuAction),
            ),
          const PopupMenuDivider(),
          PopupMenuItem<_UtilityAction>(
            value: _UtilityAction.locations,
            child: Text(l10n.locationsTitle),
          ),
          PopupMenuItem<_UtilityAction>(
            value: _UtilityAction.equipment,
            child: Text(l10n.equipmentTitle),
          ),
          PopupMenuItem<_UtilityAction>(
            value: _UtilityAction.display,
            child: Text(l10n.displayTitle),
          ),
          if (AccountScope.showsEntries(context))
            PopupMenuItem<_UtilityAction>(
              key: const ValueKey<String>('shell-menu-account'),
              value: _UtilityAction.account,
              child: Text(l10n.accountTitle),
            ),
          if (PrivacyScope.maybeOf(context) != null)
            PopupMenuItem<_UtilityAction>(
              key: const ValueKey<String>('shell-menu-privacy'),
              value: _UtilityAction.privacy,
              child: Text(l10n.privacyTitle),
            ),
          const PopupMenuDivider(),
        ],
        PopupMenuItem<_UtilityAction>(
          value: _UtilityAction.wizard,
          child: Text(l10n.homeOpenWizard),
        ),
        if (kDebugMode)
          PopupMenuItem<_UtilityAction>(
            value: _UtilityAction.ephemeris,
            child: Text(l10n.ephemerisOpen),
          ),
        PopupMenuItem<_UtilityAction>(
          key: const ValueKey<String>('shell-menu-about'),
          value: _UtilityAction.about,
          child: Text(l10n.aboutTitle),
        ),
      ],
    );
  }
}

enum _UtilityAction {
  events,
  journal,
  reminders,
  locations,
  equipment,
  display,
  account,
  privacy,
  wizard,
  ephemeris,
  about,
}

String _sectionLabel(AppLocalizations l10n, AppSection section) =>
    switch (section) {
      AppSection.tonight => l10n.tonightNavLabel,
      AppSection.solar => l10n.solarNavLabel,
      AppSection.spectrum => l10n.spectrumNavLabel,
      AppSection.tutorials => l10n.tutorialsNavLabel,
    };

class _ObservatoryRail extends StatelessWidget {
  const _ObservatoryRail({
    required this.active,
    required this.onSelect,
    required this.onOpenEvents,
    required this.onOpenJournal,
    required this.onOpenLocations,
    required this.onOpenEquipment,
    required this.onOpenDisplay,
    required this.onOpenWizard,
    required this.onOpenEphemeris,
    required this.onOpenAbout,
    this.onOpenReminders,
    this.onOpenAccount,
    this.onOpenPrivacy,
  });

  final AppSection active;
  final ValueChanged<AppSection> onSelect;
  final VoidCallback onOpenEvents;
  final VoidCallback onOpenJournal;
  final VoidCallback? onOpenReminders;
  final VoidCallback onOpenLocations;
  final VoidCallback onOpenEquipment;
  final VoidCallback onOpenDisplay;
  final VoidCallback? onOpenAccount;
  final VoidCallback? onOpenPrivacy;
  final VoidCallback onOpenWizard;
  final VoidCallback onOpenEphemeris;
  final VoidCallback onOpenAbout;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return FocusTraversalGroup(
      child: Material(
        color: p.background,
        child: Container(
          key: const ValueKey<String>('shell-rail'),
          width: 196,
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: p.rule)),
          ),
          child: SafeArea(
            right: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // App masthead aligned with AppBar height.
                Container(
                  height: kToolbarHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.rule)),
                  ),
                  child: Text(
                    l10n.appTitle,
                    style: text.titleMedium?.copyWith(color: p.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: <Widget>[
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            const SizedBox(height: 8),
                            for (final AppSection section in AppSection.values)
                              _RailSectionTile(
                                section: section,
                                label: _sectionLabel(l10n, section),
                                selected: section == active,
                                onTap: () => onSelect(section),
                              ),
                          ],
                        ),
                      ),
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            const SizedBox(height: 12),
                            Divider(height: AppTheme.hairline, color: p.rule),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                              child: Text(
                                l10n.navToolsHeading,
                                style: text.labelMedium?.copyWith(
                                  color: p.muted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            _RailUtilityTile(
                              key: const ValueKey<String>('shell-rail-events'),
                              label: l10n.eventsPageTitle,
                              onTap: onOpenEvents,
                            ),
                            _RailUtilityTile(
                              key: const ValueKey<String>('shell-rail-journal'),
                              label: l10n.journalTitle,
                              onTap: onOpenJournal,
                            ),
                            if (onOpenReminders != null)
                              _RailUtilityTile(
                                key: const ValueKey<String>(
                                  'shell-rail-reminders',
                                ),
                                label: l10n.remindersMenuAction,
                                onTap: onOpenReminders!,
                              ),
                            _RailUtilityTile(
                              key: const ValueKey<String>(
                                'shell-rail-locations',
                              ),
                              label: l10n.locationsTitle,
                              onTap: onOpenLocations,
                            ),
                            _RailUtilityTile(
                              key: const ValueKey<String>(
                                'shell-rail-equipment',
                              ),
                              label: l10n.equipmentTitle,
                              onTap: onOpenEquipment,
                            ),
                            _RailUtilityTile(
                              key: const ValueKey<String>('shell-rail-display'),
                              label: l10n.displayTitle,
                              onTap: onOpenDisplay,
                            ),
                            if (onOpenAccount != null)
                              _RailUtilityTile(
                                key: const ValueKey<String>(
                                  'shell-rail-account',
                                ),
                                label: l10n.accountTitle,
                                onTap: onOpenAccount!,
                              ),
                            if (onOpenPrivacy != null)
                              _RailUtilityTile(
                                key: const ValueKey<String>(
                                  'shell-rail-privacy',
                                ),
                                label: l10n.privacyTitle,
                                onTap: onOpenPrivacy!,
                              ),
                            _RailUtilityTile(
                              key: const ValueKey<String>('shell-rail-wizard'),
                              label: l10n.homeOpenWizard,
                              onTap: onOpenWizard,
                            ),
                            if (kDebugMode)
                              _RailUtilityTile(
                                key: const ValueKey<String>(
                                  'shell-rail-ephemeris',
                                ),
                                label: l10n.ephemerisOpen,
                                onTap: onOpenEphemeris,
                              ),
                            _RailUtilityTile(
                              key: const ValueKey<String>('shell-rail-about'),
                              label: l10n.aboutTitle,
                              onTap: onOpenAbout,
                            ),
                            const SizedBox(height: 12),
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
      ),
    );
  }
}

class _RailSectionTile extends StatelessWidget {
  const _RailSectionTile({
    required this.section,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppSection section;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        key: ValueKey<String>('shell-nav-${section.name}'),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: selected ? p.surface : null,
            border: Border(
              left: BorderSide(
                color: selected ? p.accent : const Color(0x00000000),
                width: 2,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: <Widget>[
              SectionGlyph(
                section: section,
                color: selected ? p.accent : p.muted,
                size: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: text.labelLarge?.copyWith(
                    color: selected ? p.text : p.muted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailUtilityTile extends StatelessWidget {
  const _RailUtilityTile({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            style: text.bodySmall?.copyWith(color: p.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _BottomLedgerBar extends StatelessWidget {
  const _BottomLedgerBar({required this.active, required this.onSelect});

  final AppSection active;
  final ValueChanged<AppSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return FocusTraversalGroup(
      child: Material(
        color: p.background,
        child: Container(
          key: const ValueKey<String>('shell-bottom-bar'),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: p.rule)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: <Widget>[
                for (final AppSection section in AppSection.values)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: section == active,
                      label: _sectionLabel(l10n, section),
                      child: InkWell(
                        key: ValueKey<String>('shell-nav-${section.name}'),
                        onTap: () => onSelect(section),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 54),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: section == active
                                    ? p.accent
                                    : const Color(0x00000000),
                                width: 2,
                              ),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              SectionGlyph(
                                section: section,
                                color: section == active ? p.accent : p.muted,
                                size: 18,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _sectionLabel(l10n, section),
                                style: text.labelMedium?.copyWith(
                                  color: section == active ? p.text : p.muted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
