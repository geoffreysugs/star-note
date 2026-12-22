import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/journal/achievements.dart';
import '../../core/journal/journal_entry.dart';
import '../../core/journal/journal_statistics.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate, TargetCategory;
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../location/site_controller.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart' show RedLightToggleIcon;
import '../tonight/tonight_format.dart';
import 'journal_controller.dart';
import 'journal_format.dart';

/// Observing achievements, streaks and statistics derived from the journal.
class JournalAchievementsPage extends StatefulWidget {
  const JournalAchievementsPage({super.key});

  @override
  State<JournalAchievementsPage> createState() =>
      _JournalAchievementsPageState();
}

class _JournalAchievementsPageState extends State<JournalAchievementsPage> {
  final Set<AchievementKind> _expanded = <AchievementKind>{};

  void _toggleExpanded(AchievementKind kind) {
    setState(() {
      if (!_expanded.remove(kind)) {
        _expanded.add(kind);
      }
    });
  }

  /// Local calendar date for [utc] matching [AchievementMatcher.solarDate]:
  /// uses the site's IANA time zone (no 06:00 night cut-off), falling back to
  /// mean solar time from longitude when the zone is unknown, or UTC when no
  /// site is available.
  static LocalDate _localCalendarDate(
    DateTime utc, {
    required String? timeZoneId,
    double? longitudeDeg,
  }) {
    final DateTime u = utc.toUtc();
    final Duration offset;
    if (timeZoneId != null && TimeZoneRules.isKnown(timeZoneId)) {
      offset = TimeZoneRules.offsetAt(timeZoneId, u);
    } else if (longitudeDeg != null) {
      offset = Duration(minutes: (longitudeDeg * 4).round());
    } else {
      offset = Duration.zero;
    }
    final DateTime local = u.add(offset);
    return LocalDate(local.year, local.month, local.day);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final JournalController journal = JournalScope.of(context);
    final SiteController? sites = LocationScope.maybeOf(context)?.sites;
    final DisplayController? display = DisplayScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;
    final Listenable listenable = sites == null
        ? journal
        : Listenable.merge(<Listenable>[journal, sites]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, Widget? _) {
        final DateTime nowUtc = journal.nowUtc;
        final ObservingSite? selectedSite = sites?.value.selected;
        final JournalSiteSnapshot? latestEntrySite = journal.entries.isNotEmpty
            ? journal.entries.first.site
            : null;
        final LocalDate today = _localCalendarDate(
          nowUtc,
          timeZoneId: selectedSite?.timeZoneId ?? latestEntrySite?.timeZoneId,
          longitudeDeg:
              selectedSite?.longitudeDeg ?? latestEntrySite?.longitudeDeg,
        );
        final AchievementReport report = AchievementReport.compute(
          journal.entries,
          today: today,
        );
        final JournalStatistics stats = JournalStatistics.compute(
          journal.entries,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.journalAchievementsTitle),
            actions: <Widget>[
              if (display != null)
                IconButton(
                  key: const ValueKey<String>(
                    'journal-achievements-redlight-toggle',
                  ),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                children: <Widget>[
                  if (stats.isEmpty) ...<Widget>[
                    _EmptyNotice(text: l10n.journalStatsEmpty),
                    const SizedBox(height: 20),
                  ],
                  _SectionHeading(text: l10n.journalAchievementsHeading),
                  const SizedBox(height: 8),
                  for (final CollectionProgress collection
                      in report.collections)
                    _CollectionRow(
                      collection: collection,
                      expanded: _expanded.contains(collection.kind),
                      onToggle: () => _toggleExpanded(collection.kind),
                    ),
                  const SizedBox(height: 24),
                  _SectionHeading(text: l10n.journalStreakHeading),
                  const SizedBox(height: 8),
                  _StreakSection(solar: report.solarStreak),
                  if (!stats.isEmpty) ...<Widget>[
                    const SizedBox(height: 24),
                    _SectionHeading(text: l10n.journalStatsHeading),
                    const SizedBox(height: 8),
                    _StatisticsSection(stats: stats),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme theme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Text(text, style: theme.titleLarge?.copyWith(color: p.text)),
    );
  }
}

class _SubHeading extends StatelessWidget {
  const _SubHeading({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(text, style: theme.titleMedium?.copyWith(color: p.text)),
    );
  }
}

class _EmptyNotice extends StatelessWidget {
  const _EmptyNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme theme = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey<String>('journal-achievements-empty'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Text(text, style: theme.bodyMedium?.copyWith(color: p.muted)),
    );
  }
}

/// Hairline horizontal bar using the single accent color on a rule track.
class _HairlineBar extends StatelessWidget {
  const _HairlineBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final double clamped = fraction.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 0;
        return Container(
          height: 4,
          alignment: Alignment.centerLeft,
          color: p.rule,
          child: clamped > 0
              ? Container(width: width * clamped, height: 4, color: p.accent)
              : null,
        );
      },
    );
  }
}

class _CollectionRow extends StatelessWidget {
  const _CollectionRow({
    required this.collection,
    required this.expanded,
    required this.onToggle,
  });

  final CollectionProgress collection;
  final bool expanded;
  final VoidCallback onToggle;

  String _title(AppLocalizations l10n) => switch (collection.kind) {
    AchievementKind.messier => l10n.journalAchievementsMessier,
    AchievementKind.caldwell => l10n.journalAchievementsCaldwell,
    AchievementKind.herschel400 => l10n.journalAchievementsHerschel400,
    AchievementKind.spectralClasses => l10n.journalAchievementsSpectral,
    AchievementKind.solarStreak => l10n.journalStreakSolarTitle,
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final List<AchievementItem> missing = collection.missing;
    final LocalDate? completedOn = collection.completedOn;

    return Container(
      key: ValueKey<String>('achievement-${collection.kind.name}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: <Widget>[
              Text(
                _title(l10n),
                style: text.titleMedium?.copyWith(color: p.text),
              ),
              Text(
                l10n.journalAchievementsProgress(
                  collection.observedCount,
                  collection.total,
                ),
                key: ValueKey<String>(
                  'achievement-progress-${collection.kind.name}',
                ),
                style: sn
                    .figures(size: 14)
                    .copyWith(color: collection.isComplete ? p.accent : p.text),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _HairlineBar(fraction: collection.fraction),
          const SizedBox(height: 8),
          if (collection.isComplete)
            Text(
              completedOn != null
                  ? l10n.journalAchievementsCompletedOn(completedOn.iso)
                  : l10n.journalAchievementsCompleteAll,
              style: text.bodySmall?.copyWith(color: p.accent),
            )
          else
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                Text(
                  l10n.journalAchievementsMissingCount(missing.length),
                  style: sn.figures(size: 12, muted: true),
                ),
                TextButton(
                  key: ValueKey<String>(
                    'achievement-toggle-${collection.kind.name}',
                  ),
                  onPressed: onToggle,
                  style: TextButton.styleFrom(
                    foregroundColor: p.accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(
                    expanded
                        ? l10n.journalAchievementsHideMissing
                        : l10n.journalAchievementsShowMissing,
                  ),
                ),
              ],
            ),
          if (expanded && missing.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              key: ValueKey<String>(
                'achievement-missing-${collection.kind.name}',
              ),
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final AchievementItem item in missing)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: p.rule),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Text(
                      item.label,
                      style: sn.figures(size: 12, muted: true),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StreakSection extends StatelessWidget {
  const _StreakSection({required this.solar});

  final SolarStreak solar;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final int? nextMilestone = solar.nextMilestone;

    return Container(
      key: const ValueKey<String>('journal-streaks'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.journalStreakSolarTitle,
            style: text.titleMedium?.copyWith(color: p.text),
          ),
          const SizedBox(height: 10),
          _FigureGrid(
            items: <({Key? key, String label, String value, String? detail})>[
              (
                key: const ValueKey<String>('journal-streak-current'),
                label: l10n.journalStreakCurrent,
                value: l10n.journalStreakDays(solar.currentDays),
                detail: null,
              ),
              (
                key: null,
                label: l10n.journalStreakLongest,
                value: l10n.journalStreakDays(solar.longestDays),
                detail: solar.longestStart != null && solar.longestEnd != null
                    ? l10n.journalStreakRange(
                        solar.longestStart!.iso,
                        solar.longestEnd!.iso,
                      )
                    : null,
              ),
              (
                key: null,
                label: l10n.journalStreakTotalDays,
                value: l10n.journalStreakDays(solar.totalDays),
                detail: null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.journalStreakMilestones,
            style: text.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              for (final int m in SolarStreak.milestones)
                Container(
                  key: ValueKey<String>('solar-milestone-$m'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: solar.longestDays >= m ? p.accent : p.rule,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  // Reached is also a tick: on paper the two colours are
                  // alike to a colour-blind reader.
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (solar.longestDays >= m) ...<Widget>[
                        Icon(
                          Icons.check,
                          size: 14,
                          color: p.accent,
                          semanticLabel: l10n.journalStreakMilestoneReached,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          l10n.journalStreakMilestoneItem(m),
                          style: sn
                              .figures(size: 12)
                              .copyWith(
                                color: solar.longestDays >= m
                                    ? p.accent
                                    : p.muted,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            nextMilestone != null
                ? l10n.journalStreakNextMilestone(nextMilestone)
                : l10n.journalStreakAllMilestones,
            style: text.bodySmall?.copyWith(
              color: nextMilestone != null ? p.muted : p.accent,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _StatisticsSection extends StatelessWidget {
  const _StatisticsSection({required this.stats});

  final JournalStatistics stats;

  String _kindLabel(JournalObservationKind kind, AppLocalizations l10n) =>
      switch (kind) {
        JournalObservationKind.night => l10n.journalStatsKindNight,
        JournalObservationKind.solar => l10n.journalStatsKindSolar,
        JournalObservationKind.spectrum => l10n.journalStatsKindSpectrum,
      };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final bool hasConditions =
        stats.averageSeeing != null ||
        stats.averageTransparency != null ||
        stats.darkestSkyMpsas != null;

    final List<({TargetCategory? category, int count})> categories =
        <({TargetCategory? category, int count})>[
          for (final MapEntry<TargetCategory?, int> e
              in stats.targetsByCategory.entries)
            (category: e.key, count: e.value),
        ]..sort((a, b) => b.count.compareTo(a.count));

    final int maxMonthEntries = stats.monthly.isEmpty
        ? 1
        : stats.monthly
              .map((MonthlyCount m) => m.entries)
              .reduce((int a, int b) => a > b ? a : b);

    return Column(
      key: const ValueKey<String>('journal-statistics'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _FigureGrid(
          items: <({Key? key, String label, String value, String? detail})>[
            (
              key: null,
              label: l10n.journalStatsEntries,
              value: '${stats.totalEntries}',
              detail: null,
            ),
            (
              key: null,
              label: l10n.journalStatsTargets,
              value: '${stats.distinctTargets}',
              detail: null,
            ),
            (
              key: null,
              label: l10n.journalStatsNights,
              value: '${stats.observingNights}',
              detail: null,
            ),
            (
              key: const ValueKey<String>('journal-stats-night-streak'),
              label: l10n.journalStreakNightLongest,
              value: l10n.journalStreakDays(stats.longestNightStreak),
              detail: null,
            ),
            (
              key: null,
              label: l10n.journalStatsSites,
              value: '${stats.distinctSites}',
              detail: null,
            ),
            (
              key: null,
              label: l10n.journalStatsPhotos,
              value: '${stats.entriesWithPhotos}',
              detail: null,
            ),
            if (stats.firstNight != null && stats.lastNight != null)
              (
                key: null,
                label: l10n.journalStatsSpan,
                value: stats.firstNight == stats.lastNight
                    ? stats.firstNight!.iso
                    : l10n.journalStreakRange(
                        stats.firstNight!.iso,
                        stats.lastNight!.iso,
                      ),
                detail: null,
              ),
          ],
        ),
        if (hasConditions) ...<Widget>[
          _SubHeading(text: l10n.journalStatsConditionsHeading),
          _FigureGrid(
            items: <({Key? key, String label, String value, String? detail})>[
              if (stats.averageSeeing != null)
                (
                  key: null,
                  label: l10n.journalStatsAvgSeeing,
                  value: '${stats.averageSeeing!.toStringAsFixed(1)} / 5',
                  detail: null,
                ),
              if (stats.averageTransparency != null)
                (
                  key: null,
                  label: l10n.journalStatsAvgTransparency,
                  value: '${stats.averageTransparency!.toStringAsFixed(1)} / 5',
                  detail: null,
                ),
              if (stats.darkestSkyMpsas != null)
                (
                  key: null,
                  label: l10n.journalStatsDarkestSky,
                  value: l10n.journalSkyValue(
                    stats.darkestSkyMpsas!.toStringAsFixed(1),
                  ),
                  detail: null,
                ),
            ],
          ),
        ],
        if (stats.entriesByKind.isNotEmpty) ...<Widget>[
          _SubHeading(text: l10n.journalStatsByKindHeading),
          for (final JournalObservationKind kind
              in JournalObservationKind.values)
            if ((stats.entriesByKind[kind] ?? 0) > 0)
              _ProportionRow(
                label: _kindLabel(kind, l10n),
                value: '${stats.entriesByKind[kind]}',
                fraction: stats.entriesByKind[kind]! / stats.totalEntries,
              ),
        ],
        if (categories.isNotEmpty) ...<Widget>[
          _SubHeading(text: l10n.journalStatsByCategoryHeading),
          for (final ({TargetCategory? category, int count}) item in categories)
            _ProportionRow(
              label: item.category == null
                  ? l10n.journalStatsCategoryOther
                  : TonightFormat.categoryLabel(item.category, l10n),
              value: '${item.count}',
              fraction: stats.distinctTargets == 0
                  ? 0
                  : item.count / stats.distinctTargets,
            ),
        ],
        if (stats.mostObserved.isNotEmpty) ...<Widget>[
          _SubHeading(text: l10n.journalStatsMostObservedHeading),
          for (final TargetCount tc in stats.mostObserved)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.rule)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 2,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        tc.target.designation,
                        style: sn.figures(size: 12, muted: true),
                      ),
                      Text(
                        JournalFormat.displayName(tc.target, l10n, locale),
                        style: text.bodyMedium?.copyWith(color: p.text),
                      ),
                    ],
                  ),
                  Text(
                    l10n.journalStatsTargetCount(tc.nights, tc.entries),
                    style: sn.figures(size: 12, muted: true),
                  ),
                ],
              ),
            ),
        ],
        if (stats.monthly.isNotEmpty) ...<Widget>[
          _SubHeading(text: l10n.journalStatsMonthlyHeading),
          for (final MonthlyCount m in stats.monthly.reversed)
            _ProportionRow(
              label: '${m.year}-${m.month.toString().padLeft(2, '0')}',
              labelIsFigures: true,
              value: l10n.journalStatsMonthSummary(m.entries, m.nights),
              fraction: m.entries / maxMonthEntries,
            ),
        ],
      ],
    );
  }
}

class _ProportionRow extends StatelessWidget {
  const _ProportionRow({
    required this.label,
    required this.value,
    required this.fraction,
    this.labelIsFigures = false,
  });

  final String label;
  final String value;
  final double fraction;
  final bool labelIsFigures;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 2,
            children: <Widget>[
              Text(
                label,
                style: labelIsFigures
                    ? sn.figures(size: 14)
                    : text.bodyMedium?.copyWith(color: p.text),
              ),
              Text(value, style: sn.figures(size: 12, muted: true)),
            ],
          ),
          const SizedBox(height: 6),
          _HairlineBar(fraction: fraction),
        ],
      ),
    );
  }
}

class _FigureGrid extends StatelessWidget {
  const _FigureGrid({required this.items});

  final List<({Key? key, String label, String value, String? detail})> items;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns = width >= 640 ? 3 : 2;
        const double spacing = 10;
        final double cellWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: <Widget>[
            for (final ({Key? key, String label, String value, String? detail})
                item
                in items)
              SizedBox(
                width: cellWidth,
                child: Container(
                  key: item.key,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.rule),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.label,
                        style: text.bodySmall?.copyWith(color: p.muted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.value,
                        style: sn.figures(size: 14).copyWith(color: p.text),
                      ),
                      if (item.detail != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          item.detail!,
                          style: sn.figures(size: 11, muted: true),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
