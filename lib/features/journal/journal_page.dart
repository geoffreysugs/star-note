import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/equipment/equipment_profile.dart';
import '../../core/journal/journal.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../equipment/equipment_controller.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart' show RedLightToggleIcon;
import 'journal_achievements_page.dart';
import 'journal_controller.dart';
import 'journal_editor_page.dart';
import 'journal_format.dart';

/// How the journal page presents entries.
enum JournalView { list, calendar }

/// Observing journal: entries grouped by night (ledger list) or on a month
/// calendar, with search. Tapping an entry opens [JournalEditorPage].
class JournalPage extends StatefulWidget {
  const JournalPage({super.key, this.initialView = JournalView.list});

  final JournalView initialView;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  late JournalView _view = widget.initialView;
  final TextEditingController _search = TextEditingController();
  String _query = '';

  /// First day of the month shown in the calendar; set on first build.
  DateTime? _month;
  LocalDate? _selectedDay;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _ensureMonth(JournalController journal) {
    if (_month != null) {
      return;
    }
    final List<JournalEntry> all = journal.entries;
    if (all.isNotEmpty) {
      final LocalDate d = all.first.observingDate;
      _month = DateTime(d.year, d.month);
      _selectedDay = d;
    } else {
      final DateTime now = journal.nowUtc;
      _month = DateTime(now.year, now.month);
    }
  }

  void _shiftMonth(int delta) {
    final DateTime m = _month!;
    setState(() {
      _month = DateTime(m.year, m.month + delta);
      _selectedDay = null;
    });
  }

  void _openEntry(JournalEntry entry) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => JournalEditorPage(entryId: entry.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final JournalController journal = JournalScope.of(context);
    final EquipmentController equipment = EquipmentScope.of(context);
    final DisplayController? display = DisplayScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[journal, equipment]),
      builder: (BuildContext context, Widget? _) {
        final ExperienceLevel level = equipment.value.experienceLevel;
        _ensureMonth(journal);
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.journalTitle),
            actions: <Widget>[
              _ModeButton(
                level: level,
                onToggle: () => unawaited(
                  equipment.setExperienceLevel(
                    level == ExperienceLevel.beginner
                        ? ExperienceLevel.advanced
                        : ExperienceLevel.beginner,
                  ),
                ),
              ),
              if (display != null)
                IconButton(
                  key: const ValueKey<String>('journal-redlight-toggle'),
                  tooltip: isRedLight
                      ? l10n.displayRedLightToggleOff
                      : l10n.displayRedLightToggleOn,
                  onPressed: () => unawaited(display.toggleRedLight()),
                  icon: RedLightToggleIcon(active: isRedLight),
                ),
              const SizedBox(width: 4),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: _Header(
                      journal: journal,
                      view: _view,
                      onViewChanged: (JournalView v) =>
                          setState(() => _view = v),
                    ),
                  ),
                  if (journal.loaded && journal.entries.isEmpty)
                    const SliverToBoxAdapter(child: _EmptyJournal())
                  else if (_view == JournalView.list)
                    ..._listSlivers(context, journal, level)
                  else
                    ..._calendarSlivers(context, journal, level),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _listSlivers(
    BuildContext context,
    JournalController journal,
    ExperienceLevel level,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    final List<JournalEntry> matched = journal.query(
      JournalQuery(searchText: _query),
    );

    // Group by observing night, newest night first.
    final List<({LocalDate night, List<JournalEntry> entries})> nights =
        <({LocalDate night, List<JournalEntry> entries})>[];
    for (final JournalEntry e in matched) {
      if (nights.isEmpty || nights.last.night != e.observingDate) {
        nights.add((night: e.observingDate, entries: <JournalEntry>[e]));
      } else {
        nights.last.entries.add(e);
      }
    }

    return <Widget>[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            key: const ValueKey<String>('journal-search'),
            controller: _search,
            onChanged: (String v) => setState(() => _query = v),
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.journalSearchHint,
              prefixIcon: Icon(Icons.search, size: 18, color: p.muted),
            ),
          ),
        ),
      ),
      if (nights.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.journalNoMatches,
              style: text.bodyMedium?.copyWith(color: p.muted),
            ),
          ),
        )
      else
        for (final ({LocalDate night, List<JournalEntry> entries}) group
            in nights) ...<Widget>[
          SliverToBoxAdapter(
            child: _NightHeader(night: group.night, entries: group.entries),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: group.entries.length,
              itemBuilder: (BuildContext context, int i) => JournalEntryRow(
                entry: group.entries[i],
                experienceLevel: level,
                onTap: () => _openEntry(group.entries[i]),
              ),
            ),
          ),
        ],
    ];
  }

  List<Widget> _calendarSlivers(
    BuildContext context,
    JournalController journal,
    ExperienceLevel level,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime month = _month!;
    final Map<LocalDate, int> counts = journal.countsForMonth(
      month.year,
      month.month,
    );
    final LocalDate? selected = _selectedDay;
    final List<JournalEntry> dayEntries = selected == null
        ? const <JournalEntry>[]
        : journal.query(
            JournalQuery(
              observingDate: selected,
              sortOrder: JournalSortOrder.oldestFirst,
            ),
          );

    return <Widget>[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: JournalCalendar(
            month: month,
            counts: counts,
            selected: selected,
            onSelect: (LocalDate d) => setState(() => _selectedDay = d),
            onPrevMonth: () => _shiftMonth(-1),
            onNextMonth: () => _shiftMonth(1),
          ),
        ),
      ),
      if (selected != null) ...<Widget>[
        SliverToBoxAdapter(
          child: _NightHeader(night: selected, entries: dayEntries),
        ),
        if (dayEntries.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                l10n.journalCalendarNoEntries,
                style: text.bodyMedium?.copyWith(color: p.muted),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: dayEntries.length,
              itemBuilder: (BuildContext context, int i) => JournalEntryRow(
                entry: dayEntries[i],
                experienceLevel: level,
                onTap: () => _openEntry(dayEntries[i]),
              ),
            ),
          ),
      ],
    ];
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({required this.level, required this.onToggle});

  final ExperienceLevel level;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final bool advanced = level == ExperienceLevel.advanced;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: OutlinedButton(
        key: const ValueKey<String>('journal-mode-toggle'),
        onPressed: onToggle,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: advanced ? p.accent : p.rule),
          foregroundColor: advanced ? p.accent : p.text,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 32),
        ),
        child: Text(
          advanced ? l10n.experienceAdvanced : l10n.experienceBeginner,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.journal,
    required this.view,
    required this.onViewChanged,
  });

  final JournalController journal;
  final JournalView view;
  final ValueChanged<JournalView> onViewChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    Widget viewChip(JournalView v, String label) => ChoiceChip(
      key: ValueKey<String>('journal-view-${v.name}'),
      label: Text(label),
      selected: view == v,
      showCheckmark: false,
      side: BorderSide(color: view == v ? p.accent : p.rule),
      labelStyle: text.labelMedium?.copyWith(
        color: view == v ? p.accent : p.text,
      ),
      onSelected: (_) => onViewChanged(v),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (journal.loadFailed) ...<Widget>[
            _Notice(text: l10n.journalLoadFailed, signal: true),
            const SizedBox(height: 10),
          ],
          if (journal.sessionOnly) ...<Widget>[
            _Notice(text: l10n.journalSessionOnly),
            const SizedBox(height: 10),
          ],
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: <Widget>[
              Text(
                l10n.journalSummary(
                  journal.entries.length,
                  journal.distinctTargetCount,
                ),
                key: const ValueKey<String>('journal-summary'),
                style: sn.figures(size: 12, muted: true),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  viewChip(JournalView.list, l10n.journalViewList),
                  viewChip(JournalView.calendar, l10n.journalViewCalendar),
                  OutlinedButton(
                    key: const ValueKey<String>('journal-open-achievements'),
                    onPressed: () => unawaited(
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext _) =>
                              const JournalAchievementsPage(),
                        ),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.rule),
                      foregroundColor: p.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(l10n.journalAchievementsButton),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.signal = false});

  final String text;
  final bool signal;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme theme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: signal ? p.signal : p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Text(
        text,
        style: theme.bodySmall?.copyWith(color: signal ? p.signal : p.muted),
      ),
    );
  }
}

class _EmptyJournal extends StatelessWidget {
  const _EmptyJournal();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      key: const ValueKey<String>('journal-empty'),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.journalEmptyTitle, style: text.headlineSmall),
            const SizedBox(height: 8),
            Text(
              l10n.journalEmptyBody,
              style: text.bodyMedium?.copyWith(color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Night heading in the journal ledger: date, site(s), entry count.
class _NightHeader extends StatelessWidget {
  const _NightHeader({required this.night, required this.entries});

  final LocalDate night;
  final List<JournalEntry> entries;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final List<String> sites = <String>[];
    for (final JournalEntry e in entries) {
      if (!sites.contains(e.site.name)) {
        sites.add(e.site.name);
      }
    }
    return Padding(
      key: ValueKey<String>('journal-night-${night.iso}'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.rule)),
        ),
        child: Wrap(
          spacing: 12,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(night.iso, style: sn.figures(size: 14)),
            if (sites.isNotEmpty)
              Text(
                sites.join(' · '),
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            if (entries.isNotEmpty)
              Text(
                l10n.journalNightCount(entries.length),
                style: sn.figures(size: 12, muted: true),
              ),
          ],
        ),
      ),
    );
  }
}

/// One ledger row of the journal: local time, target, and either the note
/// (beginner) or the recorded figures (advanced).
class JournalEntryRow extends StatelessWidget {
  const JournalEntryRow({
    required this.entry,
    required this.experienceLevel,
    super.key,
    this.onTap,
  });

  final JournalEntry entry;
  final ExperienceLevel experienceLevel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final String name = JournalFormat.displayName(entry.target, l10n, locale);
    final bool showDesignation = name != entry.target.designation;
    final String? excerpt = JournalFormat.notesExcerpt(entry.notes);
    final int photos = entry.photos.length;
    final int sketches = entry.sketches.length;
    final bool advanced = experienceLevel == ExperienceLevel.advanced;

    final List<String> figures = <String>[
      JournalFormat.moonLabel(entry.moon, l10n),
      ?JournalFormat.skyLabel(entry.skyMpsas, l10n),
      ?JournalFormat.ratingsShort(entry),
      JournalFormat.equipmentLabel(entry.equipment, l10n),
    ];

    final Widget body = Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 52,
            child: Text(
              JournalFormat.localClock(entry),
              style: sn.figures(size: 14),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (showDesignation)
                      Text(
                        entry.target.designation,
                        style: sn.figures(size: 12, muted: true),
                      ),
                    Text(
                      name,
                      style: text.titleMedium?.copyWith(color: p.text),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                if (advanced)
                  Text(
                    figures.join('  ·  '),
                    style: sn.figures(size: 12, muted: true),
                  )
                else
                  Text(
                    excerpt ?? l10n.journalNoNotes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: excerpt == null ? p.muted : p.text,
                    ),
                  ),
                if (advanced && excerpt != null) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    excerpt,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: p.text),
                  ),
                ],
                if (photos > 0) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    l10n.journalPhotoCount(photos),
                    style: sn.figures(size: 12, muted: true),
                  ),
                ],
                if (sketches > 0) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    l10n.journalSketchCount(sketches),
                    style: sn.figures(size: 12, muted: true),
                  ),
                ],
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right, size: 18, color: p.muted),
        ],
      ),
    );

    return Semantics(
      key: ValueKey<String>('journal-entry-${entry.id}'),
      container: true,
      button: onTap != null,
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}

/// Month grid marking observing nights with their entry count.
class JournalCalendar extends StatelessWidget {
  const JournalCalendar({
    required this.month,
    required this.counts,
    required this.onSelect,
    required this.onPrevMonth,
    required this.onNextMonth,
    super.key,
    this.selected,
  });

  /// Any instant in the month shown (only year and month are used).
  final DateTime month;
  final Map<LocalDate, int> counts;
  final LocalDate? selected;
  final ValueChanged<LocalDate> onSelect;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final MaterialLocalizations ml = MaterialLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final int year = month.year;
    final int mon = month.month;
    final int daysInMonth = DateTime.utc(year, mon + 1, 0).day;
    final int firstWeekday = DateTime.utc(year, mon).weekday % 7; // Sun = 0
    final int firstDayIndex = ml.firstDayOfWeekIndex; // Sun = 0
    final int leading = (firstWeekday - firstDayIndex + 7) % 7;
    final int cells = ((leading + daysInMonth + 6) ~/ 7) * 7;

    final List<String> weekdays = <String>[
      for (int i = 0; i < 7; i++) ml.narrowWeekdays[(firstDayIndex + i) % 7],
    ];

    return Container(
      key: const ValueKey<String>('journal-calendar'),
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.rule)),
            ),
            child: Row(
              children: <Widget>[
                IconButton(
                  key: const ValueKey<String>('journal-cal-prev'),
                  tooltip: l10n.journalCalendarPrev,
                  onPressed: onPrevMonth,
                  icon: const Icon(Icons.chevron_left, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: Text(
                    ml.formatMonthYear(DateTime(year, mon)),
                    key: const ValueKey<String>('journal-cal-title'),
                    textAlign: TextAlign.center,
                    style: text.titleMedium,
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('journal-cal-next'),
                  tooltip: l10n.journalCalendarNext,
                  onPressed: onNextMonth,
                  icon: const Icon(Icons.chevron_right, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
            child: Row(
              children: <Widget>[
                for (final String w in weekdays)
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: text.labelSmall?.copyWith(color: p.muted),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Column(
              children: <Widget>[
                for (int row = 0; row < cells ~/ 7; row++)
                  Row(
                    children: <Widget>[
                      for (int col = 0; col < 7; col++)
                        Expanded(
                          child: _dayCell(
                            context,
                            row * 7 + col - leading + 1,
                            daysInMonth,
                            year,
                            mon,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(
    BuildContext context,
    int day,
    int daysInMonth,
    int year,
    int mon,
  ) {
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: 52);
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final LocalDate date = LocalDate(year, mon, day);
    final int count = counts[date] ?? 0;
    final bool isSelected = selected == date;

    return Semantics(
      button: true,
      selected: isSelected,
      label: l10n.journalCalendarDaySemantics(date.iso, count),
      child: InkWell(
        key: ValueKey<String>('journal-cal-${date.iso}'),
        onTap: () => onSelect(date),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: ExcludeSemantics(
          child: Container(
            height: 50,
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: count > 0 ? p.surface : null,
              border: Border.all(
                color: isSelected ? p.accent : const Color(0x00000000),
              ),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  '$day',
                  style: sn
                      .figures(size: 12, muted: count == 0)
                      .copyWith(color: isSelected ? p.accent : null),
                ),
                if (count > 0)
                  Text(
                    '$count',
                    style: sn.figures(size: 11).copyWith(color: p.accent),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
