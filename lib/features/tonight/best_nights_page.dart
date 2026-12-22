import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/geo/observing_site.dart';
import '../../core/plan/best_nights.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../core/weather/weather.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart' show RedLightToggleIcon;
import '../tutorials/glossary_text.dart';
import 'tonight_format.dart';

/// Calendar screen ranking the next 7–14 observing nights by combining lunar
/// darkness (phase and time above the horizon during the darkest window) with
/// Open-Meteo weather forecasts when available.
///
/// Pops with the chosen [LocalDate] when the user taps "Open this night".
class BestNightsPage extends StatefulWidget {
  const BestNightsPage({
    super.key,
    required this.site,
    required this.startDate,
    this.initialSelectedDate,
    this.initialWeatherResult,
    this.weatherService,
    this.weatherEnabled = true,
    this.initialNights = 14,
  });

  final ObservingSite site;
  final LocalDate startDate;
  final LocalDate? initialSelectedDate;
  final WeatherFetchResult? initialWeatherResult;
  final OpenMeteoService? weatherService;
  final bool weatherEnabled;
  final int initialNights;

  @override
  State<BestNightsPage> createState() => _BestNightsPageState();
}

class _BestNightsPageState extends State<BestNightsPage> {
  late int _nights = widget.initialNights <= 7 ? 7 : 14;
  late WeatherFetchResult? _weatherResult = widget.initialWeatherResult;
  bool _weatherLoading = false;
  late List<BestNightEntry> _entries = _computeEntries();
  late LocalDate _selectedDate = _pickInitialSelected();

  @override
  void initState() {
    super.initState();
    // If we have a weather service without data yet, fetch in the background.
    if (widget.weatherEnabled &&
        widget.weatherService != null &&
        _weatherResult == null) {
      unawaited(_refreshWeather(force: false));
    }
  }

  List<BestNightEntry> _computeEntries() => BestNightsCalendar.compute(
    site: widget.site,
    startDate: widget.startDate,
    nights: _nights,
    forecast: widget.weatherEnabled ? _weatherResult?.forecast : null,
  );

  LocalDate _pickInitialSelected() {
    final LocalDate? preferred = widget.initialSelectedDate;
    if (preferred != null &&
        _entries.any((BestNightEntry e) => e.eveningDate == preferred)) {
      return preferred;
    }
    final BestNightEntry? best = BestNightsCalendar.bestOf(_entries);
    if (best != null) {
      return best.eveningDate;
    }
    return _entries.first.eveningDate;
  }

  BestNightEntry get _selectedEntry => _entries.firstWhere(
    (BestNightEntry e) => e.eveningDate == _selectedDate,
    orElse: () => _entries.first,
  );

  void _setRange(int nights) {
    if (_nights == nights) {
      return;
    }
    setState(() {
      _nights = nights;
      _entries = _computeEntries();
      if (!_entries.any((BestNightEntry e) => e.eveningDate == _selectedDate)) {
        _selectedDate =
            BestNightsCalendar.bestOf(_entries)?.eveningDate ??
            _entries.first.eveningDate;
      }
    });
  }

  Future<void> _refreshWeather({required bool force}) async {
    final OpenMeteoService? service = widget.weatherService;
    if (service == null || !widget.weatherEnabled || _weatherLoading) {
      return;
    }
    setState(() => _weatherLoading = true);
    try {
      final WeatherFetchResult result = await service.fetch(
        latitudeDeg: widget.site.latitudeDeg,
        longitudeDeg: widget.site.longitudeDeg,
        forceRefresh: force,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _weatherResult = result;
        _weatherLoading = false;
        _entries = _computeEntries();
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() => _weatherLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final BestNightEntry? best = BestNightsCalendar.bestOf(_entries);
    final BestNightEntry selected = _selectedEntry;
    final bool anyWeather = _entries.any((BestNightEntry e) => e.hasWeather);
    final DisplayController? display = DisplayScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.bestNightsTitle),
        actions: <Widget>[
          if (widget.weatherEnabled && widget.weatherService != null)
            IconButton(
              key: const ValueKey<String>('best-nights-refresh'),
              tooltip: l10n.weatherRefresh,
              onPressed: _weatherLoading
                  ? null
                  : () => unawaited(_refreshWeather(force: true)),
              icon: _weatherLoading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: p.accent,
                      ),
                    )
                  : const Icon(Icons.refresh, size: 20),
            ),
          if (display != null)
            IconButton(
              tooltip: isRedLight
                  ? l10n.displayRedLightToggleOff
                  : l10n.displayRedLightToggleOn,
              onPressed: () => unawaited(display.toggleRedLight()),
              icon: RedLightToggleIcon(active: isRedLight),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: <Widget>[
              // Site line and 7 / 14 night range switcher.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  Text(
                    widget.site.name,
                    style: text.titleMedium?.copyWith(color: p.text),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      _RangeChip(
                        key: const ValueKey<String>('best-nights-range-7'),
                        label: l10n.bestNightsRange7,
                        selected: _nights == 7,
                        onTap: () => _setRange(7),
                      ),
                      _RangeChip(
                        key: const ValueKey<String>('best-nights-range-14'),
                        label: l10n.bestNightsRange14,
                        selected: _nights == 14,
                        onTap: () => _setRange(14),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Scoring & weather provenance note.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border.all(color: p.rule),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Text(
                  anyWeather
                      ? '${l10n.bestNightsWeightsNote} · ${l10n.weatherAttribution}'
                      : l10n.bestNightsMoonOnlyNote,
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
              ),
              const SizedBox(height: 14),

              // Best night summary strip.
              if (best != null)
                _TopPickBanner(
                  entry: best,
                  timeZoneId: widget.site.timeZoneId,
                  onSelect: () =>
                      setState(() => _selectedDate = best.eveningDate),
                  onOpen: () => Navigator.of(context).pop(best.eveningDate),
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.rule),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Text(
                    l10n.bestNightsAllPolarDay,
                    style: text.bodyMedium?.copyWith(color: p.muted),
                  ),
                ),
              const SizedBox(height: 16),

              // 7-column weekday-aligned calendar grid.
              _CalendarGrid(
                entries: _entries,
                selectedDate: _selectedDate,
                bestDate: best?.eveningDate,
                onSelect: (LocalDate d) => setState(() => _selectedDate = d),
              ),
              const SizedBox(height: 16),

              // Selected night detail ledger.
              _SelectedNightDetail(
                entry: selected,
                timeZoneId: widget.site.timeZoneId,
                onOpenTonight: () =>
                    Navigator.of(context).pop(selected.eveningDate),
              ),
              const SizedBox(height: 16),

              // Compact ledger rows for quick side-by-side comparison.
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: p.rule),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < _entries.length; i++) ...<Widget>[
                      if (i > 0) Divider(height: 1, color: p.rule),
                      _NightLedgerRow(
                        entry: _entries[i],
                        selected: _entries[i].eveningDate == _selectedDate,
                        isBest: _entries[i].eveningDate == best?.eveningDate,
                        onTap: () => setState(
                          () => _selectedDate = _entries[i].eveningDate,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      side: BorderSide(color: selected ? p.accent : p.rule),
      labelStyle: text.labelMedium?.copyWith(
        color: selected ? p.accent : p.text,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _TopPickBanner extends StatelessWidget {
  const _TopPickBanner({
    required this.entry,
    required this.timeZoneId,
    required this.onSelect,
    required this.onOpen,
  });

  final BestNightEntry entry;
  final String timeZoneId;
  final VoidCallback onSelect;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final int moonPct = (entry.moonAtMidnight.illuminatedFraction * 100)
        .round();
    final Color tone = _ratingColor(entry.rating, p);

    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        key: const ValueKey<String>('best-nights-top-pick'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.accent),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.bestNightsTopPick,
                  style: text.labelSmall?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      entry.eveningDate.iso,
                      style: sn.figures(size: 17).copyWith(color: p.text),
                    ),
                    Text(
                      '${entry.totalScore}',
                      style: sn.figures(size: 22).copyWith(color: tone),
                    ),
                    Text(
                      _ratingLabel(entry.rating, l10n),
                      style: text.labelMedium?.copyWith(color: tone),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  entry.weather == null
                      ? '${l10n.bestNightsMoonIllumLabel} $moonPct% · ${l10n.bestNightsMoonOnlyBadge}'
                      : '${l10n.bestNightsCloudValue(entry.weather!.meanCloudPct.round())} · '
                            '${l10n.bestNightsMoonIllumLabel} $moonPct%',
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
              ],
            ),
            TextButton(
              onPressed: onOpen,
              child: Text(l10n.bestNightsOpenTonight),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.entries,
    required this.selectedDate,
    required this.bestDate,
    required this.onSelect,
  });

  final List<BestNightEntry> entries;
  final LocalDate selectedDate;
  final LocalDate? bestDate;
  final ValueChanged<LocalDate> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final List<String> weekdays = <String>[
      l10n.bestNightsWeekdayMon,
      l10n.bestNightsWeekdayTue,
      l10n.bestNightsWeekdayWed,
      l10n.bestNightsWeekdayThu,
      l10n.bestNightsWeekdayFri,
      l10n.bestNightsWeekdaySat,
      l10n.bestNightsWeekdaySun,
    ];

    final LocalDate first = entries.first.eveningDate;
    final int leadingBlanks =
        DateTime.utc(first.year, first.month, first.day).weekday - 1;
    final int totalCells = ((leadingBlanks + entries.length + 6) ~/ 7) * 7;
    final int rowCount = totalCells ~/ 7;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        children: <Widget>[
          // Weekday header row.
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(bottom: BorderSide(color: p.rule)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: <Widget>[
                for (final String label in weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: text.labelSmall?.copyWith(color: p.muted),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Week rows.
          for (int row = 0; row < rowCount; row++) ...<Widget>[
            if (row > 0) Divider(height: 1, color: p.rule),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int col = 0; col < 7; col++) ...<Widget>[
                    if (col > 0) VerticalDivider(width: 1, color: p.rule),
                    Expanded(
                      child: _buildCell(
                        context: context,
                        index: row * 7 + col - leadingBlanks,
                        l10n: l10n,
                        sn: sn,
                        p: p,
                      ),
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

  Widget _buildCell({
    required BuildContext context,
    required int index,
    required AppLocalizations l10n,
    required StarNoteTheme sn,
    required Palette p,
  }) {
    if (index < 0 || index >= entries.length) {
      return const SizedBox(height: 54);
    }
    final BestNightEntry entry = entries[index];
    final bool selected = entry.eveningDate == selectedDate;
    final bool isBest = entry.eveningDate == bestDate;
    final Color barColor = _ratingColor(entry.rating, p);
    final double barFrac = entry.rating == BestNightRating.polarDay
        ? 0.0
        : (entry.totalScore / 100.0).clamp(0.05, 1.0);
    final String semanticsLabel = entry.rating == BestNightRating.polarDay
        ? l10n.bestNightsRatingPolarDay
        : l10n.bestNightsCellSemantics(
            entry.eveningDate.iso,
            entry.totalScore,
            _ratingLabel(entry.rating, l10n),
          );

    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: InkWell(
        key: ValueKey<String>('best-nights-cell-${entry.eveningDate.iso}'),
        onTap: () => onSelect(entry.eveningDate),
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? p.surface : null,
              border: selected
                  ? Border.all(color: p.accent, width: 1.5)
                  : isBest
                  ? Border.all(color: p.accent.withAlpha(140))
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '${entry.eveningDate.day}',
                  style: sn
                      .figures(size: 12)
                      .copyWith(color: selected || isBest ? p.accent : p.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.rating == BestNightRating.polarDay
                      ? '—'
                      : '${entry.totalScore}',
                  style: sn
                      .figures(size: 14)
                      .copyWith(
                        color: entry.rating == BestNightRating.polarDay
                            ? p.muted
                            : barColor,
                      ),
                ),
                const SizedBox(height: 4),
                // Real data-driven horizontal score bar (no decorative fill).
                SizedBox(
                  width: double.infinity,
                  height: 2,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: barFrac,
                      child: Container(height: 2, color: barColor),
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

class _SelectedNightDetail extends StatelessWidget {
  const _SelectedNightDetail({
    required this.entry,
    required this.timeZoneId,
    required this.onOpenTonight,
  });

  final BestNightEntry entry;
  final String timeZoneId;
  final VoidCallback onOpenTonight;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color tone = _ratingColor(entry.rating, p);
    final ({DateTime from, DateTime to})? dark = entry.night.darkestPeriod;
    final NightWeatherSummary? w = entry.weather;
    final int moonIllumPct = (entry.moonAtMidnight.illuminatedFraction * 100)
        .round();
    final int moonUpPct = (entry.moonUpFraction * 100).round();

    return Container(
      key: const ValueKey<String>('best-nights-detail'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: <Widget>[
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    entry.eveningDate.iso,
                    style: sn.figures(size: 17).copyWith(color: p.text),
                  ),
                  Text(
                    _ratingLabel(entry.rating, l10n),
                    style: text.labelMedium?.copyWith(color: tone),
                  ),
                  if (!entry.hasWeather &&
                      entry.rating != BestNightRating.polarDay)
                    Text(
                      l10n.bestNightsMoonOnlyBadge,
                      style: text.labelSmall?.copyWith(color: p.muted),
                    ),
                ],
              ),
              Text(
                entry.rating == BestNightRating.polarDay
                    ? '—'
                    : '${entry.totalScore}',
                style: sn.figures(size: 22).copyWith(color: tone),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: p.rule),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 10,
            children: <Widget>[
              if (dark != null)
                _DetailFigure(
                  label: l10n.bestNightsDarkWindowLabel,
                  value: TonightFormat.localSpan(
                    dark.from,
                    dark.to,
                    timeZoneId,
                  ),
                ),
              _DetailFigure(
                label: l10n.bestNightsMoonScoreLabel,
                value: '${entry.moonScore}',
              ),
              _DetailFigure(
                label: l10n.bestNightsMoonIllumLabel,
                value: '$moonIllumPct%',
              ),
              _DetailFigure(
                label: l10n.bestNightsMoonUpLabel,
                value: '$moonUpPct%',
              ),
              if (w != null) ...<Widget>[
                _DetailFigure(
                  label: l10n.bestNightsWeatherScoreLabel,
                  value: '${w.verdictScore}',
                ),
                _DetailFigure(
                  label: l10n.bestNightsWeatherWeightLabel,
                  value: '${(entry.weatherWeight * 100).round()}%',
                ),
                _DetailFigure(
                  label: l10n.weatherCloudLabel,
                  value: '${w.meanCloudPct.round()}%',
                ),
                _DetailFigure(
                  label: l10n.weatherTransparencyLabel,
                  value: TonightFormat.transparencyLabel(w.transparency, l10n),
                ),
                _DetailFigure(
                  label: l10n.weatherSeeingLabel,
                  value: TonightFormat.seeingLabel(w.seeing, l10n),
                ),
                _DetailFigure(
                  label: l10n.weatherSummaryLabel,
                  value: l10n.bestNightsClearHoursValue(
                    w.clearHours.toStringAsFixed(1),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const ValueKey<String>('best-nights-open-tonight'),
              onPressed: onOpenTonight,
              child: Text(l10n.bestNightsOpenTonight),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailFigure extends StatelessWidget {
  const _DetailFigure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlossaryText(
          label,
          style: text.labelSmall?.copyWith(color: p.muted),
          matchTermHeight: true,
        ),
        const SizedBox(height: 2),
        Text(value, style: sn.figures(size: 14).copyWith(color: p.text)),
      ],
    );
  }
}

class _NightLedgerRow extends StatelessWidget {
  const _NightLedgerRow({
    required this.entry,
    required this.selected,
    required this.isBest,
    required this.onTap,
  });

  final BestNightEntry entry;
  final bool selected;
  final bool isBest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color tone = _ratingColor(entry.rating, p);
    final int moonPct = (entry.moonAtMidnight.illuminatedFraction * 100)
        .round();
    final NightWeatherSummary? w = entry.weather;

    final String summary = entry.rating == BestNightRating.polarDay
        ? l10n.bestNightsRatingPolarDay
        : w == null
        ? '☽ $moonPct% · ${l10n.bestNightsMoonOnlyBadge}'
        : '☽ $moonPct% · ${l10n.bestNightsCloudValue(w.meanCloudPct.round())}';

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: selected ? p.surface : null,
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 96,
              child: Text(
                entry.eveningDate.iso,
                // The best night is also underlined, not only brass.
                style: sn
                    .figures(size: 12)
                    .copyWith(
                      color: selected || isBest ? p.accent : p.text,
                      decoration: isBest ? TextDecoration.underline : null,
                      decorationColor: p.accent,
                    ),
              ),
            ),
            Expanded(
              child: Text(
                summary,
                style: text.bodySmall?.copyWith(color: p.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 34,
              child: Text(
                entry.rating == BestNightRating.polarDay
                    ? '—'
                    : '${entry.totalScore}',
                textAlign: TextAlign.right,
                style: sn.figures(size: 14).copyWith(color: tone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _ratingColor(BestNightRating rating, Palette p) => switch (rating) {
  BestNightRating.excellent => p.good,
  BestNightRating.good => p.accent,
  BestNightRating.fair => p.text,
  BestNightRating.poor => p.signal,
  BestNightRating.polarDay => p.muted,
};

String _ratingLabel(BestNightRating rating, AppLocalizations l10n) =>
    switch (rating) {
      BestNightRating.excellent => l10n.bestNightsRatingExcellent,
      BestNightRating.good => l10n.bestNightsRatingGood,
      BestNightRating.fair => l10n.bestNightsRatingFair,
      BestNightRating.poor => l10n.bestNightsRatingPoor,
      BestNightRating.polarDay => l10n.bestNightsRatingPolarDay,
    };
