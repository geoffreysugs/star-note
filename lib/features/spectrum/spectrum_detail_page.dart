import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/content/target_notes.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/journal/journal.dart';
import '../../core/spectrum/spectral_catalog.dart';
import '../../core/spectrum/spectral_lines.dart';
import '../../core/spectrum/spectrum_plan.dart';
import '../../core/spectrum/standard_star.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/content/target_notes_scope.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/timeline/altitude_sparkline.dart';
import '../../ui/timeline/night_timeline.dart';
import '../equipment/equipment_controller.dart';
import '../journal/journal_controller.dart';
import '../journal/journal_log_button.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart';
import '../tonight/tonight_format.dart';
import '../tutorials/glossary_text.dart';
import 'reference_spectrum_chart.dart';
import 'spectrum_format.dart';

/// Detailed observatory-ledger view for a single [PlannedSpectrumTarget]:
/// full 380–720 nm reference spectrum chart, observing note, night timeline
/// and altitude curve, paired A0V calibration standard, and key lines table.
class SpectrumTargetDetailPage extends StatelessWidget {
  const SpectrumTargetDetailPage({
    required this.plan,
    required this.item,
    super.key,
    this.targetNotes,
    this.now,
    this.liveNow = true,
  });

  final SpectrumPlan plan;
  final PlannedSpectrumTarget item;

  /// Optional pre-generated target notes library override (primarily for tests);
  /// falls back to [TargetNotesScope] when omitted.
  final TargetNotesLibrary? targetNotes;

  final DateTime? now;
  final bool liveNow;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final EquipmentController equipment = EquipmentScope.of(context);
    final DisplayController? display = DisplayScope.maybeOf(context);
    final TargetNotesController? notesController = TargetNotesScope.maybeOf(
      context,
    );

    final SpectralTargetSpec target = item.target;
    final String primaryName = SpectrumFormat.displayName(target, locale);
    final String? altName = SpectrumFormat.alternateName(target, locale);
    final bool highRes =
        plan.limits.effectiveSpectrograph ==
        SpectrographKind.highResSpectrograph;

    final Listenable listenable = notesController == null
        ? equipment
        : Listenable.merge(<Listenable>[equipment, notesController]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, Widget? _) {
        final ExperienceLevel level = equipment.value.experienceLevel;
        final bool isAdvanced = level == ExperienceLevel.advanced;
        final bool isRedLight = display?.value.isRedLight ?? false;
        final TargetNotesLibrary? notesLib =
            targetNotes ?? notesController?.value;
        // The curated notes on planets and the Moon are about looking at them,
        // not about their spectra.
        final TargetNote? curatedNote = target.body != null
            ? null
            : notesLib?.lookup(id: target.id, designation: target.designation);
        final TargetNoteCopy? curatedCopy = curatedNote?.copyFor(
          lang: contentLangForLocale(locale),
          depth: targetNoteDepthForLevel(level),
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(
              target.designation,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: <Widget>[
              TextButton(
                key: const ValueKey<String>('spectrum-detail-mode-toggle'),
                onPressed: () {
                  final ExperienceLevel next = isAdvanced
                      ? ExperienceLevel.beginner
                      : ExperienceLevel.advanced;
                  unawaited(equipment.setExperienceLevel(next));
                },
                child: Text(
                  isAdvanced
                      ? l10n.experienceAdvanced
                      : l10n.experienceBeginner,
                  style: TextStyle(fontSize: 12, color: p.accent),
                ),
              ),
              if (display != null)
                IconButton(
                  key: const ValueKey<String>('spectrum-detail-redlight'),
                  tooltip: isRedLight
                      ? l10n.displayRedLightToggleOff
                      : l10n.displayRedLightToggleOn,
                  onPressed: () => unawaited(display.toggleRedLight()),
                  icon: RedLightToggleIcon(active: isRedLight),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // 1. Header block
                    _DetailHeader(
                      target: target,
                      primaryName: primaryName,
                      alternateName: altName,
                      isAdvanced: isAdvanced,
                    ),
                    const SizedBox(height: 12),
                    JournalLogButton(
                      targetId: target.id,
                      kind: JournalObservationKind.spectrum,
                      date: plan.eveningDate,
                      onLog: (JournalController journal) => journal.logSpectrum(
                        plan: plan,
                        item: item,
                        equipment: equipment.value.selected,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Full 380-720 nm Reference Spectrum Chart
                    _SectionHeading(title: l10n.spectrumDetailChartHeading),
                    const SizedBox(height: 8),
                    ReferenceSpectrumChart(
                      key: const ValueKey<String>('spectrum-detail-chart'),
                      profile: target.referenceProfile,
                      highResolution: highRes,
                    ),
                    const SizedBox(height: 16),

                    // 3. Observing note (curated bilingual dual-depth note with
                    //    smooth fallback to category/class dynamic note)
                    if (curatedCopy != null)
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                        decoration: BoxDecoration(
                          color: p.background,
                          border: Border(
                            left: BorderSide(color: p.accent, width: 2.5),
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
                              style: tt.labelMedium?.copyWith(color: p.muted),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              curatedCopy.summary,
                              key: const ValueKey<String>(
                                'spectrum-detail-curated-summary',
                              ),
                              style: tt.bodyMedium?.copyWith(color: p.text),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              curatedCopy.observing,
                              key: const ValueKey<String>(
                                'spectrum-detail-curated-observing',
                              ),
                              style: tt.bodySmall?.copyWith(color: p.text),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border.all(color: p.rule),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(AppTheme.radius),
                          ),
                        ),
                        child: Text(
                          SpectrumFormat.observingNote(target, l10n),
                          key: const ValueKey<String>(
                            'spectrum-detail-fallback-note',
                          ),
                          style: tt.bodyMedium?.copyWith(color: p.text),
                        ),
                      ),
                    const SizedBox(height: 20),

                    // 4. Observing window + NightTimeline + AltitudeSparkline
                    _SectionHeading(title: l10n.spectrumDetailWindowHeading),
                    const SizedBox(height: 8),
                    NightTimeline(
                      night: plan.night,
                      viewport: plan.viewport,
                      timeZoneId: plan.site.timeZoneId,
                      now: now,
                      liveNow: liveNow,
                      tracks: <TimelineTrack>[
                        TimelineTrack(
                          id: target.id,
                          visibleSpans: item.observableSpans,
                          peakTime: item.peakTime,
                          emphasized: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints box) =>
                          AltitudeSparkline(
                            altitudesDeg: item.altitudesDeg,
                            span: plan.viewport,
                            now: now,
                            thresholdDeg: SpectrumPlanner.defaultMinAltitudeDeg,
                            timeZoneId: plan.site.timeZoneId,
                            emphasized: true,
                            width: box.maxWidth,
                            height: 44,
                          ),
                    ),
                    const SizedBox(height: 12),
                    _ObservingLedger(
                      plan: plan,
                      item: item,
                      isAdvanced: isAdvanced,
                    ),
                    const SizedBox(height: 20),

                    // 5. A0V Calibration Standard Star
                    _SectionHeading(title: l10n.spectrumDetailStandardHeading),
                    const SizedBox(height: 8),
                    _StandardStarPanel(
                      match: item.calibrationStandard,
                      isAdvanced: isAdvanced,
                    ),
                    const SizedBox(height: 20),

                    // 6. Key spectral lines table
                    _SectionHeading(title: l10n.spectrumDetailLinesHeading),
                    const SizedBox(height: 8),
                    _SpectralLinesTable(
                      lines: target.keyLines,
                      highResolution: highRes,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({
    required this.target,
    required this.primaryName,
    required this.isAdvanced,
    this.alternateName,
  });

  final SpectralTargetSpec target;
  final String primaryName;
  final String? alternateName;
  final bool isAdvanced;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    final List<String> codes = <String>[
      target.designation,
      if (target.secondaryDesignation != null) target.secondaryDesignation!,
      if (target.spectralType.isNotEmpty) target.spectralType,
      if (target.constellation != null) target.constellation!,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(primaryName, style: tt.headlineMedium),
            if (alternateName != null)
              Text(
                alternateName!,
                style: tt.bodyMedium?.copyWith(color: p.muted),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(codes.join(' · '), style: sn.figures(size: 13, muted: true)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: <Widget>[
            Text(
              SpectrumFormat.categoryLabel(target.category, l10n),
              style: tt.bodySmall?.copyWith(color: p.accent),
            ),
            Text(
              SpectrumFormat.magnitude(target.magnitude),
              style: sn.figures(size: 13),
            ),
            if (target.sizeArcmin != null)
              Text(
                SpectrumFormat.sizeArcmin(target.sizeArcmin!),
                style: sn.figures(size: 13, muted: true),
              ),
            if (isAdvanced)
              Text(
                '${SkyFormat.ra(target.raHours)}  ${SkyFormat.dec(target.decDeg)}',
                style: sn.figures(size: 12, muted: true),
              ),
          ],
        ),
      ],
    );
  }
}

class _ObservingLedger extends StatelessWidget {
  const _ObservingLedger({
    required this.plan,
    required this.item,
    required this.isAdvanced,
  });

  final SpectrumPlan plan;
  final PlannedSpectrumTarget item;
  final bool isAdvanced;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String tz = plan.site.timeZoneId;
    final String bestClock = TonightFormat.localClock(item.bestTime, tz);
    final String bestAlt = SpectrumFormat.altitude(
      item.bestPosition.altitudeDeg,
    );
    final String peakAlt = SpectrumFormat.altitude(item.peakAltitudeDeg);
    final String spans =
        TonightFormat.visibleWindows(
          item.observableSpans,
          tz,
          l10n,
          preferredInstant: item.bestTime,
        ) ??
        '—';

    return _LedgerBox(
      rows: <(String, String)>[
        (l10n.spectrumDetailBestTime, '$bestClock · $bestAlt'),
        (l10n.spectrumDetailObservableSpans, spans),
        (l10n.spectrumDetailPeakAlt, peakAlt),
        if (isAdvanced) ...<(String, String)>[
          (
            l10n.spectrumDetailAirmass,
            item.bestAirmass == null
                ? '—'
                : 'X ${item.bestAirmass!.toStringAsFixed(2)}',
          ),
          (
            l10n.spectrumDetailLimit,
            SpectrumFormat.magnitude(item.limitingMagnitudeAtBest),
          ),
          (
            l10n.spectrumDetailMargin,
            SpectrumFormat.signedMargin(item.marginMag),
          ),
        ],
      ],
    );
  }
}

class _StandardStarPanel extends StatelessWidget {
  const _StandardStarPanel({required this.match, required this.isAdvanced});

  final CalibrationStandardMatch? match;
  final bool isAdvanced;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    if (match == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.rule),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppTheme.radius),
          ),
        ),
        child: Text(
          l10n.spectrumStandardNone,
          style: tt.bodyMedium?.copyWith(color: p.muted),
        ),
      );
    }

    final CalibrationStandardMatch m = match!;
    final String starName = SpectrumFormat.displayName(m.star, locale);
    final String heading = starName == m.star.designation
        ? m.star.designation
        : '$starName (${m.star.designation})';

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
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(heading, style: tt.titleMedium),
              Text(
                '${m.star.spectralType} · ${SpectrumFormat.magnitude(m.star.magnitude)}',
                style: sn.figures(size: 13, muted: true),
              ),
            ],
          ),
          if (!isAdvanced) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.spectrumDetailStandardBeginnerTip,
              style: tt.bodySmall?.copyWith(color: p.muted),
            ),
          ],
          const SizedBox(height: 10),
          _LedgerRows(
            rows: <(String, String)>[
              (
                l10n.spectrumDetailAltDiff,
                '${SpectrumFormat.altitude(m.position.altitudeDeg)} (Δ ${m.altitudeDiffDeg.toStringAsFixed(1)}°)',
              ),
              (
                l10n.spectrumDetailSeparation,
                '${m.angularSeparationDeg.toStringAsFixed(0)}°',
              ),
              if (isAdvanced)
                (
                  l10n.spectrumDetailAirmassDiff,
                  'X ${m.airmassValue.toStringAsFixed(2)} (Δ ${m.airmassDiff.toStringAsFixed(2)})',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpectralLinesTable extends StatelessWidget {
  const _SpectralLinesTable({
    required this.lines,
    required this.highResolution,
  });

  final List<SpectralLine> lines;
  final bool highResolution;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: Table(
        columnWidths: const <int, TableColumnWidth>{
          0: FlexColumnWidth(1.15),
          1: FlexColumnWidth(1.45),
          2: FlexColumnWidth(1.2),
          3: FlexColumnWidth(1.1),
        },
        border: TableBorder(horizontalInside: BorderSide(color: p.rule)),
        children: <TableRow>[
          TableRow(
            decoration: BoxDecoration(color: p.surface),
            children: <Widget>[
              _TableHeaderCell(l10n.spectrumColWavelength),
              _TableHeaderCell(l10n.spectrumColFeature),
              _TableHeaderCell(l10n.spectrumColType),
              _TableHeaderCell(l10n.spectrumColResolution),
            ],
          ),
          for (final SpectralLine line in lines)
            TableRow(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    SpectrumFormat.wavelength(line.wavelengthNm),
                    style: sn.figures(size: 12),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    line.label,
                    style: tt.bodySmall?.copyWith(
                      color:
                          line.kind == SpectralLineKind.emission ||
                              line.kind == SpectralLineKind.pCygni
                          ? p.accent
                          : p.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    SpectrumFormat.lineKindLabel(line.kind, l10n),
                    style: tt.bodySmall?.copyWith(color: p.muted),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    line.requiresHighRes
                        ? l10n.spectrumResHigh
                        : l10n.spectrumResGrating,
                    style: sn.figures(
                      size: 11,
                      muted: line.requiresHighRes && !highResolution,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _TableHeaderCell extends StatelessWidget {
  const _TableHeaderCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: p.muted,
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    final Palette p = StarNoteTheme.of(context).palette;
    return Text(title, style: tt.titleMedium?.copyWith(color: p.text));
  }
}

class _LedgerBox extends StatelessWidget {
  const _LedgerBox({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: _LedgerRows(rows: rows),
    );
  }
}

class _LedgerRows extends StatelessWidget {
  const _LedgerRows({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        for (int i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0) Divider(height: 12, color: p.rule),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                flex: 2,
                child: GlossaryText(
                  rows[i].$1,
                  style: tt.bodySmall?.copyWith(color: p.muted),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: Text(
                  rows[i].$2,
                  textAlign: TextAlign.end,
                  style: sn.figures(size: 13),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
