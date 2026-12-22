import 'package:material_ui/material_ui.dart';

import '../../core/plan/tonight_plan.dart';
import '../../core/weather/weather.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/timeline/timeline.dart';
import '../tutorials/glossary_text.dart';
import 'tonight_format.dart';

/// Editorial summary panel at the top of the Tonight screen:
/// suitability rating, dark window, Moon conditions, site sky darkness,
/// embedded [NightTimeline], and top three recommended targets.
class TonightSummaryCard extends StatelessWidget {
  const TonightSummaryCard({
    required this.plan,
    super.key,
    this.selectedTargetId,
    this.onSelectTarget,
    this.now,
    this.liveNow = true,
    this.topPicksEmptyText,
    this.weatherResult,
    this.weatherLoading = false,
    this.weatherEnabled = true,
    this.onRefreshWeather,
    this.onOpenWeatherSettings,
  });

  final TonightPlan plan;
  final String? selectedTargetId;
  final ValueChanged<String>? onSelectTarget;
  final DateTime? now;
  final bool liveNow;

  /// Replaces the usual message when there is no top pick.
  final String? topPicksEmptyText;
  final WeatherFetchResult? weatherResult;
  final bool weatherLoading;
  final bool weatherEnabled;
  final VoidCallback? onRefreshWeather;
  final VoidCallback? onOpenWeatherSettings;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final String tz = plan.site.timeZoneId;

    final Color ratingColor = switch (plan.suitability) {
      NightSuitability.excellent || NightSuitability.good => p.good,
      NightSuitability.fair => p.accent,
      NightSuitability.poor || NightSuitability.daylight => p.signal,
    };

    final ({DateTime from, DateTime to})? darkest = plan.night.darkestPeriod;
    final String darkText = darkest == null
        ? l10n.tonightDarkWindowNone
        : TonightFormat.localSpan(darkest.from, darkest.to, tz);
    final String darknessSub = TonightFormat.darknessLabel(
      plan.night.darkness,
      l10n,
    );

    final int moonPct = (plan.moon.illuminatedFraction * 100).round();
    final String moonPrimary = plan.moon.isWaxing
        ? '☽ ${l10n.tonightMoonWaxing(moonPct)}'
        : '☽ ${l10n.tonightMoonWaning(moonPct)}';
    final String? moonSub = !plan.moon.isUpDuringDark
        ? l10n.tonightMoonBelowDark
        : _moonRiseSetText(plan.moon, tz);

    final String skyPrimary = l10n.tonightSkyBortle(plan.darkSky.bortle);
    final String measured =
        '${plan.darkSky.mpsas.toStringAsFixed(1)} mag/arcsec²';
    final String skySub = plan.site.skyOverride == null
        ? measured
        : '$measured · ${l10n.tonightSkyManual}';

    // Show up to 5 top scheduled (or visible) tracks on the overview timeline.
    final List<PlannedTarget> timelineTargets = _timelineTargets(plan);
    final List<TimelineTrack> tracks = <TimelineTrack>[
      for (final PlannedTarget t in timelineTargets)
        TimelineTrack.fromTargetTrack(
          grid: plan.grid,
          track: t.track,
          scheduled: t.scheduled,
          code: t.candidate.designation,
          label: _shortTimelineLabel(t, l10n, locale),
          emphasized: t.candidate.id == selectedTargetId,
          onTap: onSelectTarget == null
              ? null
              : () => onSelectTarget!(t.candidate.id),
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Header: title + suitability verdict & score.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: <Widget>[
                Text(l10n.tonightSummaryHeading, style: text.titleMedium),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: ratingColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            TonightFormat.suitabilityLabel(
                              plan.suitability,
                              l10n,
                            ),
                            style: text.labelLarge?.copyWith(color: p.text),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${plan.suitabilityScore}/100',
                      style: sn.figures(size: 14).copyWith(color: ratingColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          // Metrics strip: Darkness · Moon · Sky.
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 560;
              final List<Widget> cells = <Widget>[
                _MetricCell(
                  label: l10n.tonightDarkWindow,
                  value: darkText,
                  detail: darknessSub,
                  tabularValue: darkest != null,
                  sideBySide: wide,
                ),
                _MetricCell(
                  label: l10n.tonightMoonLabel,
                  value: moonPrimary,
                  detail: moonSub,
                  tabularValue: true,
                  sideBySide: wide,
                ),
                _MetricCell(
                  label: l10n.tonightSkyLabel,
                  value: skyPrimary,
                  detail: skySub,
                  tabularValue: true,
                  sideBySide: wide,
                ),
              ];
              if (wide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(child: cells[0]),
                      VerticalDivider(width: AppTheme.hairline, color: p.rule),
                      Expanded(child: cells[1]),
                      VerticalDivider(width: AppTheme.hairline, color: p.rule),
                      Expanded(child: cells[2]),
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  cells[0],
                  Divider(height: AppTheme.hairline, color: p.rule),
                  cells[1],
                  Divider(height: AppTheme.hairline, color: p.rule),
                  cells[2],
                ],
              );
            },
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          if (plan.weather != null ||
              weatherLoading ||
              weatherResult != null ||
              !weatherEnabled) ...<Widget>[
            _WeatherStrip(
              summary: weatherEnabled ? plan.weather : null,
              result: weatherEnabled ? weatherResult : null,
              loading: weatherEnabled && weatherLoading,
              weatherEnabled: weatherEnabled,
              timeZoneId: tz,
              onRefresh: weatherEnabled ? onRefreshWeather : null,
              onOpenSettings: onOpenWeatherSettings,
            ),
            Divider(height: AppTheme.hairline, color: p.rule),
          ],
          // Observatory timeline.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: NightTimeline(
              night: plan.night,
              viewport: plan.viewport,
              timeZoneId: tz,
              tracks: tracks,
              now: now,
              liveNow: liveNow,
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          // Top 3 picks.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.tonightTopPicks,
                  style: text.labelMedium?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 8),
                if (plan.topRecommendations.isEmpty)
                  Text(
                    topPicksEmptyText ?? l10n.tonightTopPicksNone,
                    style: text.bodySmall?.copyWith(color: p.muted),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final PlannedTarget target
                          in plan.topRecommendations)
                        _TopPickChip(
                          key: ValueKey<String>(
                            'tonight-top-pick-${target.candidate.id}',
                          ),
                          target: target,
                          timeZoneId: tz,
                          selected: target.candidate.id == selectedTargetId,
                          onTap: onSelectTarget == null
                              ? null
                              : () => onSelectTarget!(target.candidate.id),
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

  static List<PlannedTarget> _timelineTargets(TonightPlan plan) {
    final List<PlannedTarget> scheduled =
        plan.targets.where((PlannedTarget t) => t.isScheduled).toList()..sort(
          (PlannedTarget a, PlannedTarget b) =>
              a.scheduleIndex!.compareTo(b.scheduleIndex!),
        );
    if (scheduled.isNotEmpty) {
      return scheduled.take(5).toList();
    }
    return plan.topRecommendations;
  }

  static String? _shortTimelineLabel(
    PlannedTarget t,
    AppLocalizations l10n,
    Locale locale,
  ) {
    final String name = TonightFormat.displayName(t.candidate, l10n, locale);
    return name == t.candidate.designation ? null : name;
  }

  static String? _moonRiseSetText(MoonNightSummary moon, String tz) {
    final List<String> parts = <String>[];
    if (moon.rise != null) {
      parts.add('↑ ${TonightFormat.localClock(moon.rise!, tz)}');
    }
    if (moon.set != null) {
      parts.add('↓ ${TonightFormat.localClock(moon.set!, tz)}');
    }
    return parts.isEmpty ? null : parts.join('  ');
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    this.detail,
    this.tabularValue = false,
    this.sideBySide = false,
  });

  final String label;
  final String value;
  final String? detail;
  final bool tabularValue;
  final bool sideBySide;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GlossaryText(
            label,
            style: text.labelSmall?.copyWith(color: p.muted),
            matchTermHeight: sideBySide,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: tabularValue ? sn.figures(size: 14) : text.bodyMedium,
          ),
          if (detail != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(detail!, style: sn.figures(size: 12, muted: true)),
          ],
        ],
      ),
    );
  }
}

class _TopPickChip extends StatelessWidget {
  const _TopPickChip({
    required this.target,
    required this.timeZoneId,
    required this.selected,
    this.onTap,
    super.key,
  });

  final PlannedTarget target;
  final String timeZoneId;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final String name = TonightFormat.displayName(
      target.candidate,
      l10n,
      locale,
    );
    final String timeText = target.scheduled != null
        ? TonightFormat.localSpan(
            target.scheduled!.start,
            target.scheduled!.end,
            timeZoneId,
          )
        : TonightFormat.localClock(target.bestTime, timeZoneId);

    final String scoreText = '${target.bestScore.round()}';
    final String extraName = name == target.candidate.designation ? '' : name;
    final String semanticLabel = l10n.tonightTopPickSemantics(
      target.candidate.designation,
      extraName,
      timeText,
      scoreText,
    );

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: p.background,
            border: Border.all(color: selected ? p.accent : p.rule),
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                target.candidate.designation,
                style: sn.figures(size: 12).copyWith(color: p.accent),
              ),
              if (name != target.candidate.designation)
                Text(
                  name,
                  style: text.bodySmall?.copyWith(color: p.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(timeText, style: sn.figures(size: 12, muted: true)),
              Text(scoreText, style: sn.figures(size: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherStrip extends StatelessWidget {
  const _WeatherStrip({
    required this.timeZoneId,
    this.summary,
    this.result,
    this.loading = false,
    this.weatherEnabled = true,
    this.onRefresh,
    this.onOpenSettings,
  });

  final NightWeatherSummary? summary;
  final WeatherFetchResult? result;
  final bool loading;
  final bool weatherEnabled;
  final String timeZoneId;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final NightWeatherSummary? s = summary;
    final Color? verdictColor = s == null
        ? null
        : switch (s.verdict) {
            ObservingVerdict.go => p.good,
            ObservingVerdict.marginal => p.accent,
            ObservingVerdict.stayHome => p.signal,
          };

    final String statusText = weatherEnabled ? _statusText(l10n) : '';
    final String metaText = !weatherEnabled
        ? ''
        : statusText.isEmpty
        ? l10n.weatherAttribution
        : '$statusText · ${l10n.weatherAttribution}';

    return Padding(
      key: const ValueKey<String>('tonight-weather-strip'),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    l10n.weatherSummaryLabel,
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
                  if (s != null && verdictColor != null) ...<Widget>[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: verdictColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      TonightFormat.weatherVerdictLabel(s.verdict, l10n),
                      style: text.labelMedium?.copyWith(color: p.text),
                    ),
                    Text(
                      '${s.verdictScore}/100',
                      style: sn.figures(size: 12).copyWith(color: verdictColor),
                    ),
                  ],
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (metaText.isNotEmpty)
                    Text(
                      metaText,
                      key: const ValueKey<String>('tonight-weather-status'),
                      style: sn.figures(size: 12, muted: true),
                    ),
                  if (onRefresh != null && !loading)
                    InkWell(
                      key: const ValueKey<String>('tonight-weather-refresh'),
                      onTap: onRefresh,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          l10n.weatherRefresh,
                          style: text.labelSmall?.copyWith(color: p.accent),
                        ),
                      ),
                    ),
                  if (onOpenSettings != null)
                    InkWell(
                      key: const ValueKey<String>('tonight-weather-settings'),
                      onTap: onOpenSettings,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          l10n.weatherPrivacyLink,
                          style: text.labelSmall?.copyWith(color: p.muted),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (!weatherEnabled)
            Text(
              l10n.weatherDisabled,
              key: const ValueKey<String>('tonight-weather-disabled'),
              style: text.bodySmall?.copyWith(color: p.muted),
            )
          else if (s != null)
            Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _WeatherFigure(
                  label: l10n.weatherCloudLabel,
                  value: l10n.weatherCloudDetail(
                    s.meanCloudPct.round(),
                    s.meanCloudLowPct.round(),
                    s.meanCloudMidPct.round(),
                    s.meanCloudHighPct.round(),
                  ),
                ),
                _WeatherFigure(
                  label: l10n.weatherTransparencyLabel,
                  value: TonightFormat.transparencyLabel(s.transparency, l10n),
                ),
                _WeatherFigure(
                  label: l10n.weatherSeeingLabel,
                  value: TonightFormat.seeingLabel(s.seeing, l10n),
                ),
                _WeatherFigure(
                  label: l10n.weatherHumidityLabel,
                  value: '${s.meanHumidityPct.round()}%',
                ),
                _WeatherFigure(
                  label: l10n.weatherDewPointLabel,
                  value: s.dewRisk
                      ? l10n.weatherDewPointRisk(
                          s.meanDewPointC.toStringAsFixed(1),
                        )
                      : '${s.meanDewPointC.toStringAsFixed(1)}°C',
                  highlightSignal: s.dewRisk,
                ),
                _WeatherFigure(
                  label: l10n.weatherWindLabel,
                  value: l10n.weatherWindSpeed(s.meanWindKmh.round()),
                ),
              ],
            )
          else if (loading)
            Text(
              l10n.weatherLoading,
              style: text.bodySmall?.copyWith(color: p.muted),
            )
          else if (result != null && result!.hasData)
            Text(
              l10n.weatherOutOfRange,
              style: text.bodySmall?.copyWith(color: p.muted),
            )
          else
            Text(
              l10n.weatherUnavailable,
              style: text.bodySmall?.copyWith(color: p.muted),
            ),
        ],
      ),
    );
  }

  String _statusText(AppLocalizations l10n) {
    if (loading) {
      return l10n.weatherUpdating;
    }
    final WeatherFetchResult? r = result;
    if (r == null) {
      return '';
    }
    final DateTime? fetched = r.forecast?.fetchedAtUtc;
    final String? clock = fetched == null
        ? null
        : TonightFormat.localClock(fetched, timeZoneId);
    return switch (r.source) {
      WeatherDataSource.live =>
        clock == null ? '' : l10n.weatherStatusUpdated(clock),
      WeatherDataSource.cache =>
        clock == null ? '' : l10n.weatherStatusCached(clock),
      WeatherDataSource.staleCache =>
        clock == null
            ? l10n.weatherStatusOffline
            : l10n.weatherStatusStale(clock),
      WeatherDataSource.unavailable => l10n.weatherStatusOffline,
    };
  }
}

class _WeatherFigure extends StatelessWidget {
  const _WeatherFigure({
    required this.label,
    required this.value,
    this.highlightSignal = false,
  });

  final String label;
  final String value;
  final bool highlightSignal;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle valueStyle = sn
        .figures(size: 12)
        .copyWith(color: highlightSignal ? p.signal : p.text);
    if (glossaryIdFor(label, AppLocalizations.of(context)) != null) {
      return Wrap(
        spacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          GlossaryText(label, style: text.labelSmall?.copyWith(color: p.muted)),
          Text(value, style: valueStyle),
        ],
      );
    }
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: '$label ',
            style: text.labelSmall?.copyWith(color: p.muted),
          ),
          TextSpan(text: value, style: valueStyle),
        ],
      ),
    );
  }
}
