import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/plan/night_schedule.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/timeline/timeline.dart';
import 'difficulty_badge.dart';
import 'tonight_format.dart';

/// One star-catalogue ledger row in the Tonight observing list.
///
/// Renders either plain-language beginner guidance or full technical figures
/// depending on [experienceLevel], sharing the exact same computed [target].
class TonightTargetRow extends StatelessWidget {
  const TonightTargetRow({
    required this.target,
    required this.night,
    required this.grid,
    required this.viewport,
    required this.timeZoneId,
    required this.experienceLevel,
    super.key,
    this.selected = false,
    this.now,
    this.onTap,
    this.logged = false,
    this.logBusy = false,
    this.onLog,
  });

  final PlannedTarget target;
  final NightWindow night;
  final NightGrid grid;
  final TimeSpan viewport;
  final String timeZoneId;
  final ExperienceLevel experienceLevel;
  final bool selected;
  final DateTime? now;
  final VoidCallback? onTap;

  /// Whether this target already has a journal entry for the plan's night.
  final bool logged;

  /// Whether a quick-log write for this target is currently in flight.
  final bool logBusy;

  /// Logs the target in the journal (or opens its entry when [logged]);
  /// the button is hidden when `null`.
  final VoidCallback? onLog;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final CatalogCandidate c = target.candidate;
    final String name = TonightFormat.displayName(c, l10n, locale);
    final bool showDesignation = name != c.designation;
    final int scoreInt = target.bestScore.round();

    final Color scoreColor = target.bestScore >= 75
        ? p.good
        : (target.isVisible ? p.accent : p.muted);

    final TimeSpan? scheduledSpan = target.scheduled == null
        ? null
        : TimeSpan(target.scheduled!.start, target.scheduled!.end);

    final String? visibleText = TonightFormat.visibleWindows(
      target.visibleSpans,
      timeZoneId,
      l10n,
      preferredInstant: target.effectiveTime,
    );
    final String timeBadge = target.scheduled != null
        ? l10n.tonightScheduledSlot(
            TonightFormat.localSpan(
              target.scheduled!.start,
              target.scheduled!.end,
              timeZoneId,
            ),
          )
        : (visibleText != null
              ? l10n.tonightVisibleWindow(visibleText)
              : l10n.tonightBestAt(
                  TonightFormat.localClock(target.bestTime, timeZoneId),
                ));

    final String? limiting = TonightFormat.limitingFactorLabel(
      target.bestLimitingFactor,
      l10n,
    );
    final String summaryLine = TonightFormat.cardSummaryLine(
      target,
      night,
      grid,
      timeZoneId,
      l10n,
    );

    final Widget body = Container(
      decoration: BoxDecoration(
        color: selected ? p.surface : p.background,
        border: Border(
          left: BorderSide(
            color: selected ? p.accent : p.background.withValues(alpha: 0),
            width: 2.5,
          ),
          bottom: BorderSide(color: p.rule),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Top line: designation + serif name + sparkline + score.
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 2,
                      children: <Widget>[
                        if (showDesignation)
                          Text(
                            c.designation,
                            style: sn
                                .figures(size: 12)
                                .copyWith(
                                  color: target.isScheduled
                                      ? p.accent
                                      : p.muted,
                                ),
                          ),
                        Text(
                          name,
                          style: text.titleMedium?.copyWith(color: p.text),
                        ),
                        if (c.secondaryDesignation != null)
                          Text(
                            c.secondaryDesignation!,
                            style: sn.figures(size: 12, muted: true),
                          ),
                        if (c.constellation != null)
                          Text(
                            c.constellation!,
                            style: sn.figures(size: 12, muted: true),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      summaryLine,
                      style: text.bodySmall?.copyWith(color: p.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (c.needsSunSafetyWarning) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        l10n.tonightNearSunWarning,
                        key: ValueKey<String>('tonight-near-sun-${c.id}'),
                        style: text.bodySmall?.copyWith(color: p.signal),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      timeBadge,
                      style: sn
                          .figures(size: 12, muted: !target.isScheduled)
                          .copyWith(
                            color: target.isScheduled ? p.accent : p.muted,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AltitudeSparkline(
                altitudesDeg: target.altitudesDeg,
                span: viewport,
                highlightSpan: scheduledSpan,
                now: now,
                thresholdDeg: 10,
                timeZoneId: timeZoneId,
                emphasized: selected,
                width: 84,
                height: 28,
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 34,
                child: Text(
                  '$scoreInt',
                  textAlign: TextAlign.right,
                  style: sn.figures(size: 17).copyWith(color: scoreColor),
                ),
              ),
              if (onTap != null) ...<Widget>[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: p.muted),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: experienceLevel == ExperienceLevel.beginner
                    ? _BeginnerDetails(target: target, limiting: limiting)
                    : _AdvancedDetails(target: target, limiting: limiting),
              ),
              if (onLog != null) ...<Widget>[
                const SizedBox(width: 8),
                JournalLogButton(
                  key: ValueKey<String>('tonight-log-${c.id}'),
                  logged: logged,
                  onPressed: logBusy ? null : onLog,
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return Semantics(
      key: ValueKey<String>('tonight-target-${c.id}'),
      container: true,
      selected: selected,
      hint: onTap != null ? l10n.targetCardOpenTooltip : null,
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}

/// Compact ledger tick box on a Night list row: an empty square with "Log",
/// or a ticked square with "Logged" once the target is in the journal.
class JournalLogButton extends StatelessWidget {
  const JournalLogButton({
    required this.logged,
    required this.onPressed,
    super.key,
  });

  final bool logged;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color color = logged ? p.accent : p.muted;

    return Tooltip(
      message: logged ? l10n.journalLoggedTooltip : l10n.journalLogTooltip,
      // The button's own label already says this.
      excludeFromSemantics: true,
      child: Semantics(
        // Its own node, so the row's tap target does not swallow it.
        container: true,
        button: true,
        checked: logged,
        label: logged ? l10n.journalLoggedTooltip : l10n.journalLogTooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: logged ? p.accent : p.rule),
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CustomPaint(
                      painter: _TickBoxPainter(color: color, ticked: logged),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    logged ? l10n.journalLoggedAction : l10n.journalLogAction,
                    style: text.labelMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TickBoxPainter extends CustomPainter {
  const _TickBoxPainter({required this.color, required this.ticked});

  final Color color;
  final bool ticked;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRect(Offset.zero & size, stroke);
    if (ticked) {
      final Path tick = Path()
        ..moveTo(size.width * 0.2, size.height * 0.55)
        ..lineTo(size.width * 0.42, size.height * 0.78)
        ..lineTo(size.width * 0.82, size.height * 0.24);
      canvas.drawPath(tick, stroke);
    }
  }

  @override
  bool shouldRepaint(_TickBoxPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.ticked != ticked;
}

class _BeginnerDetails extends StatelessWidget {
  const _BeginnerDetails({required this.target, this.limiting});

  final PlannedTarget target;
  final String? limiting;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final String? disc = TonightFormat.discSummary(target, l10n);
    final String direction = TonightFormat.beginnerDirection(target, l10n);

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        DifficultyBadge(target: target),
        Text(direction, style: text.bodySmall?.copyWith(color: p.text)),
        if (disc != null)
          Text(disc, style: text.bodySmall?.copyWith(color: p.muted)),
        if (limiting != null && target.bestScore < 75)
          Text(limiting!, style: text.bodySmall?.copyWith(color: p.muted)),
      ],
    );
  }
}

class _AdvancedDetails extends StatelessWidget {
  const _AdvancedDetails({required this.target, this.limiting});

  final PlannedTarget target;
  final String? limiting;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;

    final String altAz =
        '${SkyFormat.signedDeg(target.effectivePosition.altitudeDeg)} / '
        '${SkyFormat.azimuth(target.effectivePosition.azimuthDeg)}';
    final String magText = TonightFormat.magnitudeText(target, l10n);
    final String? sbText = target.surfaceBrightness?.toStringAsFixed(1);
    final String airmassText = target.bestAirmass == null
        ? SkyFormat.none
        : target.bestAirmass!.toStringAsFixed(2);
    final String marginText = target.bestMarginMag == null
        ? SkyFormat.none
        : SkyFormat.signed(target.bestMarginMag!);
    final String skyText = target.bestSkyMpsas == null
        ? SkyFormat.none
        : target.bestSkyMpsas!.toStringAsFixed(1);
    final String raDec =
        '${SkyFormat.ra(target.raHours)}  ${SkyFormat.dec(target.decDeg)}';

    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: <Widget>[
        _FigurePair(label: l10n.tonightAdvAltAz, value: altAz, sn: sn, p: p),
        _FigurePair(label: l10n.tonightAdvMag, value: magText, sn: sn, p: p),
        if (sbText != null)
          _FigurePair(label: l10n.tonightAdvSb, value: sbText, sn: sn, p: p),
        _FigurePair(
          label: l10n.tonightAdvAirmass,
          value: airmassText,
          sn: sn,
          p: p,
        ),
        _FigurePair(
          label: l10n.tonightAdvMargin,
          value: marginText,
          sn: sn,
          p: p,
        ),
        _FigurePair(label: l10n.tonightAdvSky, value: skyText, sn: sn, p: p),
        _FigurePair(label: l10n.tonightAdvRaDec, value: raDec, sn: sn, p: p),
        if (target.apparentDiameterArcsec != null)
          _FigurePair(
            label: l10n.targetDetailApparentDiameter,
            value: TonightFormat.discDiameter(target.apparentDiameterArcsec!),
            sn: sn,
            p: p,
          ),
        if (target.illuminatedFraction != null)
          _FigurePair(
            label: l10n.targetDetailPhaseLit,
            value: TonightFormat.litFraction(target.illuminatedFraction!),
            sn: sn,
            p: p,
          ),
        if (target.moonSeparationDeg != null)
          _FigurePair(
            label: l10n.targetDetailMoonSeparation,
            value: '${target.moonSeparationDeg!.round()}°',
            sn: sn,
            p: p,
          ),
        if (limiting != null)
          Text(limiting!, style: sn.figures(size: 12, muted: true)),
      ],
    );
  }
}

class _FigurePair extends StatelessWidget {
  const _FigurePair({
    required this.label,
    required this.value,
    required this.sn,
    required this.p,
  });

  final String label;
  final String value;
  final StarNoteTheme sn;
  final Palette p;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: '$label ',
            style: text.labelSmall?.copyWith(color: p.muted),
          ),
          TextSpan(text: value, style: sn.figures(size: 12)),
        ],
      ),
    );
  }
}
