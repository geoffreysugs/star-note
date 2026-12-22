import 'dart:async' show unawaited;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/content/target_notes.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/imaging/imaging.dart';
import '../../core/plan/star_colour.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/plan/visual_stars.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/content/target_notes_scope.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/timeline/timeline.dart';
import '../ai/ai_controller.dart';
import '../ai/ai_guide_page.dart';
import '../equipment/equipment_controller.dart';
import '../equipment/equipment_presets_l10n.dart';
import '../imaging/exposure_advice_panel.dart';
import '../imaging/fov_simulator_page.dart';
import '../pointer/sky_pointer_page.dart';
import '../solar/solar_safety_gate_view.dart' show SolarSafetyGuidePage;
import '../starhop/star_hop_page.dart';
import '../tutorials/glossary_text.dart';
import '../tutorials/target_how_to_image_panel.dart';
import 'difficulty_badge.dart';
import 'planet_moon_section.dart';
import 'target_extras.dart';
import 'tonight_format.dart';

/// Observatory-ledger detail sheet for a single [PlannedTarget].
///
/// Shares the exact computed [target] and [plan] from [TonightPage] and
/// adapts its depth to the active [ExperienceLevel] (beginner vs advanced).
class TargetDetailPage extends StatelessWidget {
  const TargetDetailPage({
    required this.target,
    required this.plan,
    super.key,
    this.targetNotes,
    this.now,
    this.liveNow = true,
  });

  final PlannedTarget target;
  final TonightPlan plan;

  /// Optional pre-generated target notes library override (primarily for tests);
  /// falls back to [TargetNotesScope] when omitted.
  final TargetNotesLibrary? targetNotes;

  /// Pinned "now" instant for deterministic widget tests.
  final DateTime? now;

  /// Whether the embedded [NightTimeline] animates its live clock pointer.
  final bool liveNow;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final EquipmentController equipment = EquipmentScope.of(context);
    final TargetNotesController? notesController = TargetNotesScope.maybeOf(
      context,
    );
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;

    final Listenable listenable = notesController == null
        ? equipment
        : Listenable.merge(<Listenable>[equipment, notesController]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, Widget? _) {
        final EquipmentBook eqBook = equipment.value;
        final ExperienceLevel level = eqBook.experienceLevel;
        final bool isAdvanced = level == ExperienceLevel.advanced;

        final CatalogCandidate c = target.candidate;
        final TargetNotesLibrary? notesLib =
            targetNotes ?? notesController?.value;
        final TargetNote? curatedNote = notesLib?.lookup(
          id: c.id,
          designation: c.designation,
          messierNumber: c.messierNumber,
        );
        final String primaryName = TonightFormat.displayName(c, l10n, locale);
        final String appBarTitle = primaryName == c.designation
            ? primaryName
            : '${c.designation}  $primaryName';

        return Scaffold(
          appBar: AppBar(
            title: Text(
              appBarTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: OutlinedButton(
                  key: const ValueKey<String>('target-detail-mode-toggle'),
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
            ],
          ),
          body: _TargetDetailBody(
            target: target,
            plan: plan,
            equipmentBook: eqBook,
            level: level,
            curatedNote: curatedNote,
            now: now,
            liveNow: liveNow,
          ),
        );
      },
    );
  }
}

class _TargetDetailBody extends StatelessWidget {
  const _TargetDetailBody({
    required this.target,
    required this.plan,
    required this.equipmentBook,
    required this.level,
    this.curatedNote,
    this.now,
    this.liveNow = true,
  });

  final PlannedTarget target;
  final TonightPlan plan;
  final EquipmentBook equipmentBook;
  final ExperienceLevel level;
  final TargetNote? curatedNote;
  final DateTime? now;
  final bool liveNow;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final String tz = plan.site.timeZoneId;
    final bool isAdvanced = level == ExperienceLevel.advanced;

    final HorizonEvents horizon = TonightFormat.horizonEvents(
      target.track,
      plan.grid,
    );
    final List<HourlySample> samples = TonightFormat.hourlySamples(
      target,
      plan.grid,
    );
    final AiController? ai = AiScope.maybeOf(context);
    final bool hasAiKey = ai != null && ai.hasApiKey;
    final Palette p = StarNoteTheme.of(context).palette;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (target.candidate.needsSunSafetyWarning) ...<Widget>[
                _NearSunSafetyBanner(
                  elongationDeg: target.candidate.solarElongationDeg ?? 0,
                ),
                const SizedBox(height: 12),
              ],
              _HeaderPanel(
                target: target,
                eveningIso: plan.eveningDate.iso,
                locale: locale,
              ),
              const SizedBox(height: 16),
              _FieldNotePanel(
                target: target,
                plan: plan,
                level: level,
                curatedNote: curatedNote,
              ),
              TargetExtras(candidate: target.candidate, note: curatedNote),
              const SizedBox(height: 20),
              _VisibilityPanel(
                target: target,
                plan: plan,
                horizon: horizon,
                now: now,
                liveNow: liveNow,
              ),
              if (target.doublePair != null) ...<Widget>[
                const SizedBox(height: 20),
                _DoubleStarSection(target: target),
              ],
              if (target.candidate.variable != null) ...<Widget>[
                const SizedBox(height: 20),
                _VariableStarSection(target: target),
              ],
              if (PlanetMoonSection.appliesTo(target.candidate)) ...<Widget>[
                const SizedBox(height: 20),
                PlanetMoonSection(target: target, plan: plan),
              ],
              const SizedBox(height: 20),
              if (isAdvanced)
                _AdvancedLedger(
                  target: target,
                  plan: plan,
                  equipmentBook: equipmentBook,
                )
              else
                _BeginnerLedger(
                  target: target,
                  plan: plan,
                  equipmentBook: equipmentBook,
                ),
              const SizedBox(height: 20),
              TargetHowToImagePanel(candidate: target.candidate),
              if (target.candidate.solarSystemBody != Body.sun &&
                  !target.candidate.needsSunSafetyWarning) ...<Widget>[
                const SizedBox(height: 12),
                ExposureAdvicePanel(
                  target: target,
                  plan: plan,
                  equipment: equipmentBook.selected,
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton(
                    key: const ValueKey<String>(
                      'target-detail-sky-pointer-button',
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => SkyPointerPage(
                          target: target,
                          plan: plan,
                          now: now,
                          liveClock: liveNow,
                        ),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.rule),
                      foregroundColor: p.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    child: Text(l10n.skyPointerButton),
                  ),
                  if (target.candidate.raHours != null &&
                      target.candidate.decDeg != null)
                    OutlinedButton(
                      key: const ValueKey<String>('target-detail-fov-button'),
                      onPressed: () {
                        final CatalogCandidate c = target.candidate;
                        final String name = TonightFormat.displayName(
                          c,
                          l10n,
                          locale,
                        );
                        final double? major = c.photometry?.majorArcmin;
                        final FovTargetShape? shape =
                            (major != null && major > 0)
                            ? FovTargetShape(
                                majorArcmin: major,
                                minorArcmin: c.photometry?.minorArcmin,
                                positionAngleDeg:
                                    c.photometry?.positionAngleDeg,
                                label: c.designation,
                              )
                            : null;
                        unawaited(
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) => FovSimulatorPage(
                                targetLabel: name == c.designation
                                    ? name
                                    : '${c.designation} $name',
                                centerRaDeg: c.raHours! * 15.0,
                                centerDecDeg: c.decDeg!,
                                targetShape: shape,
                              ),
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.rule),
                        foregroundColor: p.text,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: Text(l10n.fovSimOpenButton),
                    ),
                  if (target.candidate.raHours != null &&
                      target.candidate.decDeg != null)
                    OutlinedButton(
                      key: const ValueKey<String>(
                        'target-detail-star-hop-button',
                      ),
                      onPressed: () {
                        final CatalogCandidate c = target.candidate;
                        final String name = TonightFormat.displayName(
                          c,
                          l10n,
                          locale,
                        );
                        unawaited(
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) => StarHopPage(
                                targetLabel: name == c.designation
                                    ? name
                                    : '${c.designation} $name',
                                targetRaDeg: c.raHours! * 15.0,
                                targetDecDeg: c.decDeg!,
                                site: plan.site,
                                referenceTime: target.bestTime,
                              ),
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.rule),
                        foregroundColor: p.text,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: Text(l10n.starHopOpenButton),
                    ),
                  if (hasAiKey)
                    OutlinedButton(
                      key: const ValueKey<String>(
                        'target-detail-ai-guide-button',
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext _) =>
                              AiGuidePage(plan: plan, focusedTarget: target),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.accent),
                        foregroundColor: p.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: Text(l10n.aiGuideTargetButton),
                    ),
                ],
              ),
              if (samples.isNotEmpty) ...<Widget>[
                const SizedBox(height: 20),
                _HourlyEphemerisTable(
                  samples: samples,
                  timeZoneId: tz,
                  heading: l10n.targetDetailHourlyHeading,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderPanel extends StatelessWidget {
  const _HeaderPanel({
    required this.target,
    required this.eveningIso,
    required this.locale,
  });

  final PlannedTarget target;
  final String eveningIso;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final CatalogCandidate c = target.candidate;
    final String primaryName = TonightFormat.displayName(c, l10n, locale);
    final Body? body = c.solarSystemBody;
    // Planets and the Moon have no catalogue names, only localised ones.
    final String? altName = body == null
        ? TonightFormat.alternateName(c, locale)
        : TonightFormat.bodyName(
            body,
            lookupAppLocalizations(
              locale.languageCode == 'zh'
                  ? const Locale('en')
                  : const Locale('zh', 'TW'),
            ),
          );
    final bool showDesignation = primaryName != c.designation;
    final String typeLabel = TonightFormat.objectTypeLabel(c, l10n);
    final String? sizeText = TonightFormat.angularSize(c.photometry);
    final int scoreInt = target.bestScore.round();
    final Color scoreColor = target.bestScore >= 75
        ? p.good
        : (target.isVisible ? p.accent : p.muted);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (showDesignation)
                      Text(
                        c.designation,
                        style: sn
                            .figures(size: 12)
                            .copyWith(
                              color: target.isScheduled ? p.accent : p.muted,
                            ),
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
                    if (c.spectralType != null && c.spectralType!.isNotEmpty)
                      Text(
                        c.spectralType!,
                        style: sn.figures(size: 12, muted: true),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  primaryName,
                  style: text.headlineSmall?.copyWith(color: p.text),
                ),
                if (altName != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    altName,
                    style: text.bodySmall?.copyWith(color: p.muted),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      typeLabel,
                      style: text.labelMedium?.copyWith(color: p.text),
                    ),
                    if (sizeText != null)
                      Text(sizeText, style: sn.figures(size: 12, muted: true)),
                    Text(eveningIso, style: sn.figures(size: 12, muted: true)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text(
                    '$scoreInt',
                    style: sn.figures(size: 32).copyWith(color: scoreColor),
                  ),
                  const SizedBox(width: 2),
                  Text('/100', style: sn.figures(size: 12, muted: true)),
                ],
              ),
              const SizedBox(height: 6),
              DifficultyBadge(target: target),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldNotePanel extends StatelessWidget {
  const _FieldNotePanel({
    required this.target,
    required this.plan,
    required this.level,
    this.curatedNote,
  });

  final PlannedTarget target;
  final TonightPlan plan;
  final ExperienceLevel level;
  final TargetNote? curatedNote;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final String timing = TonightFormat.observerNote(
      target,
      plan.night,
      plan.grid,
      plan.site.timeZoneId,
      l10n,
    );
    final TargetNoteCopy? curatedCopy = curatedNote?.copyFor(
      lang: contentLangForLocale(locale),
      depth: targetNoteDepthForLevel(level),
    );
    final String? conditionHint = curatedCopy != null
        ? TonightFormat.conditionHint(target, l10n)
        : null;
    final String? limitExplain = TonightFormat.limitingExplanation(
      target.bestLimitingFactor,
      l10n,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
      decoration: BoxDecoration(
        color: p.background,
        border: Border(
          left: BorderSide(
            color: target.isVisible ? p.accent : p.rule,
            width: 2.5,
          ),
          top: BorderSide(color: p.rule),
          right: BorderSide(color: p.rule),
          bottom: BorderSide(color: p.rule),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.targetDetailNoteHeading,
            style: text.labelMedium?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 6),
          Text(timing, style: text.bodyMedium?.copyWith(color: p.text)),
          const SizedBox(height: 6),
          if (curatedCopy != null) ...<Widget>[
            Text(
              curatedCopy.summary,
              key: const ValueKey<String>('target-detail-curated-summary'),
              style: text.bodySmall?.copyWith(color: p.text),
            ),
            const SizedBox(height: 6),
            Text(
              curatedCopy.observing,
              key: const ValueKey<String>('target-detail-curated-observing'),
              style: text.bodySmall?.copyWith(color: p.text),
            ),
            if (conditionHint != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                conditionHint,
                key: const ValueKey<String>('target-detail-condition-hint'),
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            ],
          ] else
            Text(
              TonightFormat.visualExpectation(target, l10n),
              key: const ValueKey<String>('target-detail-fallback-expectation'),
              style: text.bodySmall?.copyWith(color: p.text),
            ),
          if (limitExplain != null && target.bestScore < 80) ...<Widget>[
            const SizedBox(height: 6),
            Text(limitExplain, style: text.bodySmall?.copyWith(color: p.muted)),
          ],
        ],
      ),
    );
  }
}

class _VisibilityPanel extends StatelessWidget {
  const _VisibilityPanel({
    required this.target,
    required this.plan,
    required this.horizon,
    this.now,
    this.liveNow = true,
  });

  final PlannedTarget target;
  final TonightPlan plan;
  final HorizonEvents horizon;
  final DateTime? now;
  final bool liveNow;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final String tz = plan.site.timeZoneId;

    final TimeSpan? scheduledSpan = target.scheduled == null
        ? null
        : TimeSpan(target.scheduled!.start, target.scheduled!.end);

    final String name = TonightFormat.displayName(
      target.candidate,
      l10n,
      locale,
    );
    final TimelineTrack track = TimelineTrack.fromTargetTrack(
      grid: plan.grid,
      track: target.track,
      scheduled: target.scheduled,
      code: target.candidate.designation,
      label: name == target.candidate.designation ? null : name,
      emphasized: true,
    );

    final String riseText = horizon.alwaysUp
        ? l10n.targetDetailAlwaysUp
        : (horizon.rise != null
              ? TonightFormat.localClock(horizon.rise!, tz)
              : SkyFormat.none);
    final ({DateTime time, double altitudeDeg})? transit =
        TonightFormat.nightTransit(target, plan.night, plan.grid);
    final String transitValue = transit != null
        ? '${TonightFormat.localClock(transit.time, tz)} · '
              '${SkyFormat.signedDeg(transit.altitudeDeg)}'
        : l10n.targetDetailTransitOutside;
    final String setText = horizon.alwaysUp
        ? l10n.targetDetailAlwaysUp
        : (horizon.set != null
              ? TonightFormat.localClock(horizon.set!, tz)
              : SkyFormat.none);

    final String visibleAll =
        TonightFormat.allVisibleWindows(target.visibleSpans, tz, l10n) ??
        l10n.targetDetailVisibleNone;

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
            child: Text(
              l10n.targetDetailTimelineHeading,
              style: text.titleSmall?.copyWith(color: p.text),
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: NightTimeline(
              night: plan.night,
              viewport: plan.viewport,
              timeZoneId: tz,
              tracks: <TimelineTrack>[track],
              now: now,
              liveNow: liveNow,
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return AltitudeSparkline(
                  altitudesDeg: target.altitudesDeg,
                  span: plan.viewport,
                  highlightSpan: scheduledSpan,
                  now: now,
                  thresholdDeg: 10,
                  timeZoneId: tz,
                  emphasized: true,
                  width: constraints.maxWidth,
                  height: 88,
                );
              },
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 480;
              final List<Widget> cells = <Widget>[
                _InstantCell(
                  label: l10n.targetDetailRise,
                  value: riseText,
                  tabular: !horizon.alwaysUp,
                ),
                _InstantCell(
                  label: l10n.targetDetailTransit,
                  value: transitValue,
                  tabular: transit != null,
                ),
                _InstantCell(
                  label: l10n.targetDetailSet,
                  value: setText,
                  tabular: !horizon.alwaysUp,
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _KeyValueRow(
                  label: l10n.targetDetailVisibleWindows,
                  value: visibleAll,
                  tabular: target.visibleSpans.isNotEmpty,
                ),
                if (target.scheduled != null) ...<Widget>[
                  const SizedBox(height: 6),
                  _KeyValueRow(
                    label: l10n.targetDetailScheduled,
                    value: l10n.targetDetailScheduledDetail(
                      TonightFormat.localSpan(
                        target.scheduled!.start,
                        target.scheduled!.end,
                        tz,
                      ),
                      target.scheduled!.end
                          .difference(target.scheduled!.start)
                          .inMinutes,
                    ),
                    tabular: true,
                    accentValue: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InstantCell extends StatelessWidget {
  const _InstantCell({
    required this.label,
    required this.value,
    this.tabular = true,
  });

  final String label;
  final String value;
  final bool tabular;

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
          Text(label, style: text.labelSmall?.copyWith(color: p.muted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: tabular
                ? sn.figures(size: 14)
                : text.bodySmall?.copyWith(color: p.text),
          ),
        ],
      ),
    );
  }
}

class _BeginnerLedger extends StatelessWidget {
  const _BeginnerLedger({
    required this.target,
    required this.plan,
    required this.equipmentBook,
  });

  final PlannedTarget target;
  final TonightPlan plan;
  final EquipmentBook equipmentBook;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogCandidate c = target.candidate;
    final String direction = TonightFormat.beginnerDirection(target, l10n);
    final ({DateTime time, double altitudeDeg}) peak = TonightFormat.darkPeak(
      target,
      plan.night,
      plan.grid,
    );
    final bool hasTransit =
        TonightFormat.nightTransit(target, plan.night, plan.grid) != null;
    final int peakFists = (peak.altitudeDeg / 10).round().clamp(0, 9);
    final String peakText = l10n.targetDetailPeakFists(
      '${peak.altitudeDeg.round()}°',
      peakFists,
    );
    final String? sizeText = TonightFormat.angularSizeWithComparison(
      c.photometry,
      l10n,
    );
    final String limitingText =
        TonightFormat.limitingFactorLabel(target.bestLimitingFactor, l10n) ??
        l10n.targetDetailLimitingNone;
    final EquipmentProfile? activeEq = equipmentBook.selected;
    final String eqLabel = activeEq == null
        ? l10n.tonightDefaultEquipment
        : '${activeEq.name} · ${EquipmentFormat.profileFigures(activeEq)}';
    final String siteSky =
        '${plan.site.name} · ${l10n.tonightSkyBortle(plan.darkSky.bortle)}';
    final int moonPct = (plan.moon.illuminatedFraction * 100).round();
    final String moonBase = plan.moon.isWaxing
        ? '☽ ${l10n.tonightMoonWaxing(moonPct)}'
        : '☽ ${l10n.tonightMoonWaning(moonPct)}';
    final String moonText = plan.moon.isUpDuringDark
        ? moonBase
        : '$moonBase · ${l10n.tonightMoonBelowDark}';

    final List<({String label, String value, bool tabular})>
    rows = <({String label, String value, bool tabular})>[
      (label: l10n.targetDetailDirection, value: direction, tabular: false),
      (
        label: hasTransit
            ? l10n.targetDetailPeakAlt
            : l10n.targetDetailDarkPeakAlt,
        value: peakText,
        tabular: true,
      ),
      (
        label: l10n.targetDetailMagnitude,
        value: TonightFormat.magnitudeText(target, l10n),
        tabular: true,
      ),
      if (sizeText != null)
        (label: l10n.targetDetailAngularSize, value: sizeText, tabular: true),
      ..._discRows(target, l10n),
      if (c.spectralType != null && c.spectralType!.isNotEmpty)
        (
          label: l10n.targetDetailSpectralType,
          value: c.spectralType!,
          tabular: true,
        ),
      ..._colourRows(c, l10n),
      if (c.constellation != null)
        (
          label: l10n.targetDetailConstellation,
          value: c.constellation!,
          tabular: true,
        ),
      (label: l10n.targetDetailLimiting, value: limitingText, tabular: false),
      (label: l10n.targetDetailEquipment, value: eqLabel, tabular: false),
      (label: l10n.targetDetailSiteSky, value: siteSky, tabular: false),
      (label: l10n.targetDetailMoon, value: moonText, tabular: false),
    ];

    return _LedgerSection(
      heading: l10n.targetDetailConditionsHeading,
      rows: rows,
    );
  }
}

class _AdvancedLedger extends StatelessWidget {
  const _AdvancedLedger({
    required this.target,
    required this.plan,
    required this.equipmentBook,
  });

  final PlannedTarget target;
  final TonightPlan plan;
  final EquipmentBook equipmentBook;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String tz = plan.site.timeZoneId;
    final CatalogCandidate c = target.candidate;

    final String raDec =
        '${SkyFormat.ra(target.raHours)}  ${SkyFormat.dec(target.decDeg)}';
    final String effClock = TonightFormat.localClock(target.effectiveTime, tz);
    final String altAz =
        '${SkyFormat.signedDeg(target.effectivePosition.altitudeDeg)} / '
        '${SkyFormat.azimuth(target.effectivePosition.azimuthDeg)}  ($effClock)';
    final ({DateTime time, double altitudeDeg}) peak = TonightFormat.darkPeak(
      target,
      plan.night,
      plan.grid,
    );
    final bool hasTransit =
        TonightFormat.nightTransit(target, plan.night, plan.grid) != null;
    final String peakClock = TonightFormat.localClock(peak.time, tz);
    final String peakAlt =
        '${SkyFormat.signedDeg(peak.altitudeDeg)}  ($peakClock)';
    final String airmassText = target.bestAirmass == null
        ? SkyFormat.none
        : target.bestAirmass!.toStringAsFixed(2);
    final String? sbText = target.surfaceBrightness == null
        ? null
        : '${target.surfaceBrightness!.toStringAsFixed(1)} mag/arcsec²';
    final String? sizeText = TonightFormat.angularSize(c.photometry);
    final String marginText = target.bestMarginMag == null
        ? SkyFormat.none
        : '${SkyFormat.signed(target.bestMarginMag!)} mag';
    final String skyText = target.bestSkyMpsas == null
        ? SkyFormat.none
        : '${target.bestSkyMpsas!.toStringAsFixed(1)} mag/arcsec²';
    final String limitingText =
        TonightFormat.limitingFactorLabel(target.bestLimitingFactor, l10n) ??
        l10n.targetDetailLimitingNone;

    final EquipmentProfile? activeEq = equipmentBook.selected;
    final String eqLabel = activeEq == null
        ? l10n.tonightDefaultEquipment
        : '${activeEq.name} · ${EquipmentFormat.profileFigures(activeEq)}';
    final String siteSky =
        '${plan.site.name} · ${l10n.tonightSkyBortle(plan.darkSky.bortle)} '
        '(${plan.darkSky.mpsas.toStringAsFixed(1)} mag/arcsec²)';
    final int moonPct = (plan.moon.illuminatedFraction * 100).round();
    final String moonBase = plan.moon.isWaxing
        ? '☽ ${l10n.tonightMoonWaxing(moonPct)}'
        : '☽ ${l10n.tonightMoonWaning(moonPct)}';
    final String moonText = plan.moon.isUpDuringDark
        ? moonBase
        : '$moonBase · ${l10n.tonightMoonBelowDark}';

    final List<({String label, String value, bool tabular})>
    rows = <({String label, String value, bool tabular})>[
      (label: l10n.tonightAdvRaDec, value: raDec, tabular: true),
      (label: l10n.tonightAdvAltAz, value: altAz, tabular: true),
      (
        label: hasTransit
            ? l10n.targetDetailPeakAlt
            : l10n.targetDetailDarkPeakAlt,
        value: peakAlt,
        tabular: true,
      ),
      (label: l10n.tonightAdvAirmass, value: airmassText, tabular: true),
      (
        label: l10n.targetDetailMagnitude,
        value: TonightFormat.magnitudeText(target, l10n),
        tabular: true,
      ),
      if (sbText != null)
        (
          label: l10n.targetDetailSurfaceBrightness,
          value: sbText,
          tabular: true,
        ),
      if (sizeText != null)
        (label: l10n.targetDetailAngularSize, value: sizeText, tabular: true),
      ..._discRows(target, l10n),
      if (c.spectralType != null && c.spectralType!.isNotEmpty)
        (
          label: l10n.targetDetailSpectralType,
          value: c.spectralType!,
          tabular: true,
        ),
      ..._colourRows(c, l10n),
      (label: l10n.tonightAdvMargin, value: marginText, tabular: true),
      (label: l10n.tonightAdvSky, value: skyText, tabular: true),
      (label: l10n.targetDetailLimiting, value: limitingText, tabular: false),
      (label: l10n.targetDetailEquipment, value: eqLabel, tabular: false),
      (label: l10n.targetDetailSiteSky, value: siteSky, tabular: false),
      (label: l10n.targetDetailMoon, value: moonText, tabular: false),
    ];

    return _LedgerSection(
      heading: l10n.targetDetailCatalogueHeading,
      rows: rows,
    );
  }
}

/// Size, phase and Moon distance, as far as they apply to [target].
List<({String label, String value, bool tabular})> _discRows(
  PlannedTarget target,
  AppLocalizations l10n,
) => <({String label, String value, bool tabular})>[
  if (target.apparentDiameterArcsec case final double diameter)
    (
      label: l10n.targetDetailApparentDiameter,
      value: TonightFormat.discDiameter(diameter),
      tabular: true,
    ),
  if (target.illuminatedFraction case final double lit)
    (
      label: l10n.targetDetailPhaseLit,
      value: TonightFormat.litFraction(lit),
      tabular: true,
    ),
  if (target.moonSeparationDeg case final double separation)
    (
      label: l10n.targetDetailMoonSeparation,
      value: '${separation.round()}°',
      tabular: true,
    ),
];

/// Colour of a single star, from its colour index or else its spectral type.
/// Doubles show the contrast in their own section.
List<({String label, String value, bool tabular})> _colourRows(
  CatalogCandidate c,
  AppLocalizations l10n,
) {
  if (c.category != TargetCategory.star &&
      c.category != TargetCategory.variableStar) {
    return const <({String label, String value, bool tabular})>[];
  }
  final StarColour? colour =
      StarColour.fromColorIndex(c.colorIndex) ??
      StarColour.fromSpectralType(c.spectralType);
  return <({String label, String value, bool tabular})>[
    if (colour != null)
      (
        label: l10n.targetDetailColour,
        value: TonightFormat.colourName(colour, l10n),
        tabular: false,
      ),
    if (c.colorIndex case final double bv)
      (
        label: l10n.targetDetailColourIndex,
        value: SkyFormat.signed(bv),
        tabular: true,
      ),
  ];
}

/// The pair's colours as far as its catalogue type names them.
String? _pairColours(DoublePair pair, AppLocalizations l10n) {
  final ({StarColour? primary, StarColour? companion}) colours =
      StarColour.ofPair(pair.spectralType);
  final StarColour? primary = colours.primary;
  if (primary == null) return null;
  final StarColour? companion = colours.companion;
  final String first = TonightFormat.colourName(primary, l10n);
  return companion == null
      ? l10n.starColourPrimaryOnly(first)
      : l10n.starColourPair(first, TonightFormat.colourName(companion, l10n));
}

/// Catalogue figures for the pair this setup shows best.
class _DoubleStarSection extends StatelessWidget {
  const _DoubleStarSection({required this.target});

  final PlannedTarget target;

  static String _pairName(DoublePair p) =>
      p.component == null ? p.disc : '${p.disc} ${p.component}';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DoublePair pair = target.doublePair!;
    final List<DoublePair> others = <DoublePair>[
      for (final DoublePair p in target.candidate.doublePairs)
        if (!identical(p, pair)) p,
    ];
    return _SourcedSection(
      source: l10n.doubleStarSource,
      section: _LedgerSection(
        key: const ValueKey<String>('target-detail-double'),
        heading: '${l10n.targetDetailDoubleHeading} · ${_pairName(pair)}',
        rows: <({String label, String value, bool tabular})>[
          (
            label: l10n.targetDetailSeparation,
            value: '${TonightFormat.separation(pair.separationArcsec)}″',
            tabular: true,
          ),
          if (_pairColours(pair, l10n) case final String colours)
            (
              label: l10n.targetDetailColourContrast,
              value: colours,
              tabular: false,
            ),
          if (pair.positionAngleDeg != null)
            (
              label: l10n.targetDetailPositionAngle,
              value: '${pair.positionAngleDeg!.round()}°',
              tabular: true,
            ),
          (
            label: l10n.targetDetailPairMagnitudes,
            value:
                '${pair.mag1.toStringAsFixed(1)} / '
                '${pair.mag2.toStringAsFixed(1)}',
            tabular: true,
          ),
          if (pair.year != null)
            (
              label: l10n.targetDetailMeasured,
              value: '${pair.year}',
              tabular: true,
            ),
          (
            label: l10n.targetDetailSplit,
            value: target.showsDoublePair
                ? l10n.targetDetailSplitYes
                : target.splitsDoublePair
                ? l10n.targetDetailSplitFaint
                : l10n.targetDetailSplitNo,
            tabular: false,
          ),
          if (others.isNotEmpty)
            (
              label: l10n.targetDetailOtherPairs,
              value: others
                  .map(
                    (DoublePair p) =>
                        '${_pairName(p)}  '
                        '${TonightFormat.separation(p.separationArcsec)}″',
                  )
                  .join('\n'),
              tabular: true,
            ),
        ],
      ),
    );
  }
}

class _VariableStarSection extends StatelessWidget {
  const _VariableStarSection({required this.target});

  final PlannedTarget target;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final VariableInfo v = target.candidate.variable!;
    final bool phased = target.variableEstimate?.phased ?? false;
    return _SourcedSection(
      caveat: phased ? l10n.variableEstimateCaveat : null,
      source: l10n.variableStarSource,
      section: _LedgerSection(
        key: const ValueKey<String>('target-detail-variable'),
        heading:
            '${l10n.targetDetailVariableHeading} · '
            '${VisualStars.greekName(v.name)}',
        rows: <({String label, String value, bool tabular})>[
          (
            label: l10n.targetDetailRange,
            value: TonightFormat.variableRange(v, l10n),
            tabular: true,
          ),
          (
            label: l10n.targetDetailTonight,
            value: phased
                ? l10n.variableEstimateValue(
                    SkyFormat.signed(target.variableEstimate!.magnitude),
                  )
                : l10n.variableNoEstimate,
            tabular: false,
          ),
          (label: l10n.targetDetailVariableType, value: v.type, tabular: true),
          if (v.periodDays != null)
            (
              label: l10n.targetDetailPeriod,
              value: l10n.targetDetailPeriodDays(
                v.periodDays!.toStringAsFixed(v.periodDays! < 10 ? 3 : 0),
              ),
              tabular: true,
            ),
        ],
      ),
    );
  }
}

/// A ledger section with an optional caveat and its data source underneath.
class _SourcedSection extends StatelessWidget {
  const _SourcedSection({
    required this.section,
    required this.source,
    this.caveat,
  });

  final Widget section;
  final String source;
  final String? caveat;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextStyle? style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: p.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        section,
        if (caveat != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(caveat!, style: style),
        ],
        const SizedBox(height: 6),
        Text(source, style: style),
      ],
    );
  }
}

class _LedgerSection extends StatelessWidget {
  const _LedgerSection({super.key, required this.heading, required this.rows});

  final String heading;
  final List<({String label, String value, bool tabular})> rows;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Text(
              heading,
              style: text.titleSmall?.copyWith(color: p.text),
            ),
          ),
          for (final ({String label, String value, bool tabular}) row
              in rows) ...<Widget>[
            Divider(height: AppTheme.hairline, color: p.rule),
            Padding(
              // A tappable term already has space around it; below, a value
              // on two lines still needs some.
              padding:
                  glossaryIdFor(row.label, AppLocalizations.of(context)) == null
                  ? const EdgeInsets.symmetric(horizontal: 16, vertical: 9)
                  : const EdgeInsets.fromLTRB(16, 0, 16, 5),
              child: _KeyValueRow(
                label: row.label,
                value: row.value,
                tabular: row.tabular,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.tabular = false,
    this.accentValue = false,
  });

  final String label;
  final String value;
  final bool tabular;
  final bool accentValue;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final TextStyle? valueStyle = tabular
        ? sn.figures(size: 14).copyWith(color: accentValue ? p.accent : p.text)
        : text.bodySmall?.copyWith(color: accentValue ? p.accent : p.text);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 108, maxWidth: 150),
          child: GlossaryText(
            label,
            style: text.bodySmall?.copyWith(color: p.muted),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(value, textAlign: TextAlign.right, style: valueStyle),
        ),
      ],
    );
  }
}

class _HourlyEphemerisTable extends StatelessWidget {
  const _HourlyEphemerisTable({
    required this.samples,
    required this.timeZoneId,
    required this.heading,
  });

  final List<HourlySample> samples;
  final String timeZoneId;
  final String heading;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Text(
              heading,
              style: text.titleSmall?.copyWith(color: p.text),
            ),
          ),
          Divider(height: AppTheme.hairline, color: p.rule),
          // Column header row.
          Container(
            color: p.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.targetDetailColTime,
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.targetDetailColAlt,
                    textAlign: TextAlign.right,
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.targetDetailColAz,
                    textAlign: TextAlign.right,
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.targetDetailColAirmass,
                    textAlign: TextAlign.right,
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.targetDetailColScore,
                    textAlign: TextAlign.right,
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
              ],
            ),
          ),
          for (final HourlySample s in samples) ...<Widget>[
            Divider(height: AppTheme.hairline, color: p.rule),
            Container(
              color: s.isHighlighted ? p.surface : p.background,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: Text(
                      TonightFormat.localClock(s.time, timeZoneId),
                      style: sn
                          .figures(size: 12)
                          .copyWith(color: s.isHighlighted ? p.accent : p.text),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      SkyFormat.signedDeg(s.position.altitudeDeg),
                      textAlign: TextAlign.right,
                      style: sn.figures(
                        size: 12,
                        muted: s.position.altitudeDeg <= 0,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      SkyFormat.azimuth(s.position.azimuthDeg),
                      textAlign: TextAlign.right,
                      style: sn.figures(size: 12, muted: true),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      s.airmassValue == null
                          ? SkyFormat.none
                          : s.airmassValue!.toStringAsFixed(2),
                      textAlign: TextAlign.right,
                      style: sn.figures(size: 12, muted: true),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${s.score.round()}',
                      textAlign: TextAlign.right,
                      style: sn
                          .figures(size: 12)
                          .copyWith(
                            color: s.isHighlighted
                                ? p.accent
                                : (s.score >= TonightPlanner.visibleThreshold
                                      ? p.text
                                      : p.muted),
                          ),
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

class _NearSunSafetyBanner extends StatelessWidget {
  const _NearSunSafetyBanner({required this.elongationDeg});

  final double elongationDeg;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey<String>('target-detail-near-sun-warning'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: p.signal, width: 1),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.minorBodiesNearSunWarning(elongationDeg.round()),
            style: text.bodySmall?.copyWith(color: p.signal),
          ),
          const SizedBox(height: 4),
          TextButton(
            key: const ValueKey<String>('target-detail-solar-safety-link'),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext _) =>
                    SolarSafetyGuidePage(contentReader: rootBundle.loadString),
              ),
            ),
            child: Text(
              l10n.eventsOpenSolarSafety,
              style: text.labelMedium?.copyWith(color: p.signal),
            ),
          ),
        ],
      ),
    );
  }
}
