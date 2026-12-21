import 'dart:async' show unawaited;
import 'dart:io' show FileSystemException, Platform;
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, PlatformException, rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/export/export.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../equipment/equipment_presets_l10n.dart';
import '../location/app_storage.dart';
import 'tonight_format.dart';

/// Builds [ExportLabels] from the active [AppLocalizations].
ExportLabels exportLabelsFromL10n(AppLocalizations l10n) => ExportLabels(
  appTitle: l10n.appTitle,
  documentTitle: l10n.exportSheetTitle,
  scheduleHeading: l10n.exportScheduleHeading,
  listHeading: l10n.exportListHeading,
  metaSite: l10n.exportMetaSite,
  metaDate: l10n.exportMetaDate,
  metaSky: l10n.exportMetaSky,
  metaMoon: l10n.exportMetaMoon,
  metaEquipment: l10n.exportMetaEquipment,
  metaDarkWindow: l10n.tonightDarkWindow,
  metaNoDarkWindow: l10n.tonightDarkWindowNone,
  metaMoonBelowDark: l10n.tonightMoonBelowDark,
  metaMoonRise: l10n.exportMoonRise,
  metaMoonSet: l10n.exportMoonSet,
  metaMoonMaxAlt: l10n.exportMoonMaxAlt,
  metaScope: l10n.exportMetaScope,
  twilightSunset: l10n.exportTwilightSunset,
  twilightCivilDusk: l10n.exportTwilightCivilDusk,
  twilightNauticalDusk: l10n.exportTwilightNauticalDusk,
  twilightAstroDusk: l10n.exportTwilightAstroDusk,
  twilightAstroDawn: l10n.exportTwilightAstroDawn,
  twilightNauticalDawn: l10n.exportTwilightNauticalDawn,
  twilightCivilDawn: l10n.exportTwilightCivilDawn,
  twilightSunrise: l10n.exportTwilightSunrise,
  colOrder: l10n.exportColOrder,
  colDesignation: l10n.exportColDesignation,
  colSecondaryDesignation: l10n.exportColSecondaryDesignation,
  colName: l10n.exportColName,
  colType: l10n.exportColType,
  colConstellation: l10n.exportColConstellation,
  colMagnitude: l10n.exportColMagnitude,
  colSurfaceBrightness: l10n.exportColSurfaceBrightness,
  colAngularSize: l10n.exportColAngularSize,
  colRaJ2000: l10n.exportColRaJ2000,
  colDecJ2000: l10n.exportColDecJ2000,
  colRaDeg: l10n.exportColRaDeg,
  colDecDeg: l10n.exportColDecDeg,
  colScheduledWindow: l10n.exportColScheduledWindow,
  colBestTime: l10n.exportColBestTime,
  colAltitudeDeg: l10n.exportColAltitudeDeg,
  colAzimuthDeg: l10n.exportColAzimuthDeg,
  colDirection: l10n.exportColDirection,
  colPeakAltitudeDeg: l10n.exportColPeakAltitudeDeg,
  colPeakTime: l10n.exportColPeakTime,
  colAirmass: l10n.exportColAirmass,
  colScore: l10n.exportColScore,
  colVisibleWindows: l10n.exportColVisibleWindows,
  colLimitingFactor: l10n.exportColLimitingFactor,
  colNotes: l10n.exportColNotes,
  pdfColTime: l10n.exportPdfColTime,
  pdfColTarget: l10n.exportPdfColTarget,
  pdfColAltAz: l10n.exportPdfColAltAz,
  pdfColLog: l10n.exportPdfColLog,
  pdfColWindow: l10n.exportPdfColWindow,
  pdfColAltAir: l10n.exportPdfColAltAir,
  pdfEmptyList: l10n.exportPdfEmptyList,
  pdfPageOf: l10n.exportPdfPageOf,
  suitabilitySummary: (NightSuitability rating, int score) =>
      '${TonightFormat.suitabilityLabel(rating, l10n)} ($score/100)',
  darknessLabel: (Darkness d) => TonightFormat.darknessLabel(d, l10n),
  moonSummary: (bool waxing, int pct) =>
      waxing ? l10n.tonightMoonWaxing(pct) : l10n.tonightMoonWaning(pct),
  bortleLabel: l10n.tonightSkyBortle,
);

/// Builds a localized [ObservingSheetData] using [TonightFormat] and [l10n].
ObservingSheetData buildLocalizedSheetData({
  required TonightPlan plan,
  required List<PlannedTarget> targets,
  required EquipmentBook equipmentBook,
  required String scopeLabel,
  required AppLocalizations l10n,
  required Locale locale,
  DateTime? generatedAtUtc,
}) {
  final EquipmentProfile? activeEq = equipmentBook.selected;
  final String equipmentLabel = activeEq == null
      ? l10n.tonightDefaultEquipment
      : '${activeEq.name} · ${EquipmentFormat.profileFigures(activeEq)}';
  final String tz = plan.site.timeZoneId;

  final List<ExportTargetRow> rows = <ExportTargetRow>[
    for (final PlannedTarget t in targets)
      ExportTargetRow(
        scheduleOrder: t.scheduleIndex == null ? null : t.scheduleIndex! + 1,
        designation: t.candidate.designation,
        secondaryDesignation: t.candidate.secondaryDesignation,
        name: TonightFormat.displayName(t.candidate, l10n, locale),
        alternateName: TonightFormat.alternateName(t.candidate, locale),
        objectType: TonightFormat.objectTypeLabel(t.candidate, l10n),
        constellation: t.candidate.constellation,
        magnitude: t.magnitude,
        surfaceBrightness: t.surfaceBrightness,
        angularSize: TonightFormat.angularSize(t.candidate.photometry),
        raJ2000: SkyFormat.ra(t.raHours),
        decJ2000: SkyFormat.dec(t.decDeg),
        raDeg: t.raHours * 15.0,
        decDeg: t.decDeg,
        scheduledWindow: t.scheduled == null
            ? null
            : TonightFormat.localSpan(t.scheduled!.start, t.scheduled!.end, tz),
        bestTime: TonightFormat.localClock(t.bestTime, tz),
        altitudeDeg: t.effectivePosition.altitudeDeg,
        azimuthDeg: t.effectivePosition.azimuthDeg,
        compass: TonightFormat.compassLabel(t.compassDirection, l10n),
        peakAltitudeDeg: t.peakAltitudeDeg,
        peakTime: t.peakTime == null
            ? null
            : TonightFormat.localClock(t.peakTime!, tz),
        airmass: t.bestAirmass,
        score: t.bestScore.round(),
        visibleWindows: TonightFormat.allVisibleWindows(
          t.visibleSpans,
          tz,
          l10n,
        ),
        limitingFactor: TonightFormat.limitingFactorLabel(
          t.bestLimitingFactor,
          l10n,
        ),
        note: TonightFormat.observerNote(t, plan.night, plan.grid, tz, l10n),
      ),
  ];

  return ObservingSheetData(
    plan: plan,
    equipmentLabel: equipmentLabel,
    scopeLabel: scopeLabel,
    labels: exportLabelsFromL10n(l10n),
    rows: rows,
    generatedAtUtc: (generatedAtUtc ?? DateTime.now()).toUtc(),
  );
}

Future<PdfFontBundle>? _cachedPdfFonts;

/// Loads the bundled TTF fonts from Flutter assets for PDF embedding (cached
/// across exports). Falls back to [PdfFontBundle.builtIn] if asset loading
/// fails.
Future<PdfFontBundle> loadBundledPdfFonts() =>
    _cachedPdfFonts ??= _loadBundledPdfFontsImpl();

Future<PdfFontBundle> _loadBundledPdfFontsImpl() async {
  try {
    final List<ByteData> loaded = await Future.wait<ByteData>(
      <Future<ByteData>>[
        rootBundle.load('assets/fonts/Fraunces-Regular.ttf'),
        rootBundle.load('assets/fonts/Fraunces-SemiBold.ttf'),
        rootBundle.load('assets/fonts/IBMPlexSans-Regular.ttf'),
        rootBundle.load('assets/fonts/IBMPlexSans-SemiBold.ttf'),
        rootBundle.load('assets/fonts/IBMPlexMono-Regular.ttf'),
        rootBundle.load('assets/fonts/IBMPlexMono-Medium.ttf'),
        rootBundle.load('assets/fonts/NotoSerifTC-Medium.ttf'),
        rootBundle.load('assets/fonts/NotoSerifTC-SemiBold.ttf'),
      ],
    );
    return PdfFontBundle.fromBytes(
      serif: loaded[0],
      serifBold: loaded[1],
      sans: loaded[2],
      sansBold: loaded[3],
      mono: loaded[4],
      monoBold: loaded[5],
      cjk: loaded[6],
      cjkBold: loaded[7],
    );
  } on Object {
    return PdfFontBundle.builtIn();
  }
}

/// Opens the observing-list export dialog (CSV / printable PDF).
Future<ExportWriteResult?> showExportObservingListDialog(
  BuildContext context, {
  required TonightPlan plan,
  required List<PlannedTarget> currentTargets,
  required EquipmentBook equipmentBook,
  ExportWriter? writer,
  Future<PdfFontBundle> Function()? pdfFontsLoader,
}) => showDialog<ExportWriteResult>(
  context: context,
  builder: (BuildContext dialogContext) => _ExportObservingListDialog(
    plan: plan,
    currentTargets: currentTargets,
    equipmentBook: equipmentBook,
    writer:
        writer ??
        (Platform.isAndroid
            ? AndroidSafExportWriter()
            : FileExportWriter(
                fallbackDirectoryProvider: AppStorage.directory,
              )),
    pdfFontsLoader: pdfFontsLoader ?? loadBundledPdfFonts,
  ),
);

class _ExportObservingListDialog extends StatefulWidget {
  const _ExportObservingListDialog({
    required this.plan,
    required this.currentTargets,
    required this.equipmentBook,
    required this.writer,
    required this.pdfFontsLoader,
  });

  final TonightPlan plan;
  final List<PlannedTarget> currentTargets;
  final EquipmentBook equipmentBook;
  final ExportWriter writer;
  final Future<PdfFontBundle> Function() pdfFontsLoader;

  @override
  State<_ExportObservingListDialog> createState() =>
      _ExportObservingListDialogState();
}

class _ExportObservingListDialogState
    extends State<_ExportObservingListDialog> {
  ExportFormat _format = ExportFormat.pdf;
  late ExportScope _scope;
  late final TextEditingController _folderController;
  late final TextEditingController _fileNameController;
  bool _exporting = false;
  bool _cancelled = false;
  String? _errorText;
  ExportWriteResult? _savedResult;
  bool _pathCopied = false;

  bool get _picksAtSave => widget.writer.picksDestinationAtSave;

  late final List<PlannedTarget> _scheduledTargets;
  late final List<PlannedTarget> _allVisibleTargets;

  @override
  void initState() {
    super.initState();
    _allVisibleTargets = widget.plan.query();
    _scheduledTargets = <PlannedTarget>[
      for (final PlannedTarget t in _allVisibleTargets)
        if (t.isScheduled) t,
    ];
    _scope = _scheduledTargets.isNotEmpty
        ? ExportScope.scheduledOnly
        : ExportScope.currentList;
    _folderController = TextEditingController();
    _fileNameController = TextEditingController(
      text: ExportFileNamer.suggest(widget.plan, _format),
    );
    if (!_picksAtSave) {
      unawaited(_loadDefaultFolder());
    }
  }

  @override
  void dispose() {
    _folderController.dispose();
    _fileNameController.dispose();
    super.dispose();
  }

  Future<void> _loadDefaultFolder() async {
    final String? dir = await widget.writer.defaultDirectoryPath();
    if (!mounted || dir == null || dir.isEmpty) {
      return;
    }
    if (_folderController.text.isEmpty) {
      setState(() {
        _folderController.text = dir;
      });
    }
  }

  List<PlannedTarget> _targetsForScope(ExportScope scope) => switch (scope) {
    ExportScope.scheduledOnly => _scheduledTargets,
    ExportScope.currentList => widget.currentTargets,
    ExportScope.allVisible => _allVisibleTargets,
  };

  String _scopeLabel(ExportScope scope, AppLocalizations l10n) =>
      switch (scope) {
        ExportScope.scheduledOnly => l10n.exportScopeScheduled(
          _scheduledTargets.length,
        ),
        ExportScope.currentList => l10n.exportScopeCurrent(
          widget.currentTargets.length,
        ),
        ExportScope.allVisible => l10n.exportScopeAllVisible(
          _allVisibleTargets.length,
        ),
      };

  String? _externalFormatDesc(AppLocalizations l10n) => switch (_format) {
    ExportFormat.stellarium => l10n.exportFormatStellariumDesc,
    ExportFormat.skysafari => l10n.exportFormatSkySafariDesc,
    ExportFormat.ninaXml => l10n.exportFormatNinaXmlDesc,
    ExportFormat.ninaJson => l10n.exportFormatNinaJsonDesc,
    ExportFormat.pdf || ExportFormat.csv || ExportFormat.json => null,
  };

  void _selectFormat(ExportFormat next) {
    if (_format == next) {
      return;
    }
    final String currentName = _fileNameController.text.trim();
    final String updatedName =
        ExportFileNamer.normalizeFileName(currentName, next) ??
        ExportFileNamer.suggest(widget.plan, next);
    setState(() {
      _format = next;
      _fileNameController.text = updatedName;
      _cancelled = false;
      _errorText = null;
      _savedResult = null;
      _pathCopied = false;
    });
  }

  Future<void> _runExport() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final String folder = _folderController.text.trim();
    final String rawName = _fileNameController.text.trim();

    if (!_picksAtSave && folder.isEmpty) {
      setState(() => _errorText = l10n.exportErrorEmptyFolder);
      return;
    }
    final String? normalizedName = ExportFileNamer.normalizeFileName(
      rawName,
      _format,
    );
    if (normalizedName == null) {
      setState(() => _errorText = l10n.exportErrorInvalidFileName);
      return;
    }

    setState(() {
      _exporting = true;
      _cancelled = false;
      _errorText = null;
      _savedResult = null;
      _pathCopied = false;
    });

    try {
      final List<PlannedTarget> selectedTargets = _targetsForScope(_scope);
      final ObservingSheetData sheet = buildLocalizedSheetData(
        plan: widget.plan,
        targets: selectedTargets,
        equipmentBook: widget.equipmentBook,
        scopeLabel: _scopeLabel(_scope, l10n),
        l10n: l10n,
        locale: locale,
      );

      final Uint8List bytes;
      switch (_format) {
        case ExportFormat.csv:
          bytes = ObservingCsvExporter.encodeBytes(sheet);
        case ExportFormat.pdf:
          final PdfFontBundle fonts = await widget.pdfFontsLoader();
          bytes = await ObservingPdfExporter.encodeBytes(sheet, fonts: fonts);
        case ExportFormat.stellarium:
          bytes = StellariumExporter.encodeBytes(sheet);
        case ExportFormat.skysafari:
          bytes = SkySafariExporter.encodeBytes(sheet);
        case ExportFormat.ninaXml:
          bytes = NinaExporter.encodeTargetListXmlBytes(sheet);
        case ExportFormat.ninaJson:
          bytes = NinaExporter.encodeSequenceJsonBytes(sheet);
        case ExportFormat.json:
          throw UnsupportedError('JSON is handled by the share list dialog');
      }

      final ExportWriteResult? result = await widget.writer.write(
        directoryPath: folder,
        fileName: normalizedName,
        bytes: bytes,
        format: _format,
        targetCount: selectedTargets.length,
      );

      if (!mounted) {
        return;
      }
      if (result == null) {
        setState(() {
          _exporting = false;
          _cancelled = true;
        });
        return;
      }
      setState(() {
        _exporting = false;
        _savedResult = result;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _exporting = false;
        _errorText = _friendlyWriteError(e, l10n);
      });
    }
  }

  static String _friendlyWriteError(Object error, AppLocalizations l10n) {
    if (error is FileSystemException) {
      final int? code = error.osError?.errorCode;
      if (code == 32 || code == 33) {
        return l10n.exportErrorFileInUse;
      }
      if (code == 5 || code == 13 || code == 1) {
        return l10n.exportErrorAccessDenied;
      }
      return l10n.exportErrorWriteFailed(error.message);
    }
    if (error is PlatformException) {
      debugPrint(
        'Export PlatformException(${error.code}): ${error.message ?? ''}',
      );
      switch (error.code) {
        case 'access_denied':
          return l10n.exportErrorAccessDenied;
        case 'unavailable':
          return l10n.exportErrorPickerUnavailable;
        default:
          return l10n.exportErrorWriteFailedGeneric;
      }
    }
    return l10n.exportErrorWriteFailed(error.toString());
  }

  Future<void> _copyPath(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
    if (!mounted) {
      return;
    }
    setState(() => _pathCopied = true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Title & date/site subtitle.
              Text(l10n.exportDialogTitle, style: text.titleMedium),
              const SizedBox(height: 4),
              Text(
                '${widget.plan.eveningDate.iso}  ·  ${widget.plan.site.name}',
                style: sn.figures(size: 12, muted: true),
              ),
              const SizedBox(height: 16),
              Divider(height: AppTheme.hairline, color: p.rule),
              const SizedBox(height: 14),

              // Format selector.
              Text(
                l10n.exportFormatHeading,
                style: text.labelMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 8),
              _FormatOptionTile(
                key: const ValueKey<String>('export-format-pdf'),
                title: l10n.exportFormatPdfTitle,
                description: l10n.exportFormatPdfDesc,
                selected: _format == ExportFormat.pdf,
                onTap: _exporting
                    ? null
                    : () => _selectFormat(ExportFormat.pdf),
              ),
              const SizedBox(height: 6),
              _FormatOptionTile(
                key: const ValueKey<String>('export-format-csv'),
                title: l10n.exportFormatCsvTitle,
                description: l10n.exportFormatCsvDesc,
                selected: _format == ExportFormat.csv,
                onTap: _exporting
                    ? null
                    : () => _selectFormat(ExportFormat.csv),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final (ExportFormat fmt, String keyName, String label)
                      in <(ExportFormat, String, String)>[
                        (
                          ExportFormat.stellarium,
                          'export-format-stellarium',
                          l10n.exportFormatStellariumTitle,
                        ),
                        (
                          ExportFormat.skysafari,
                          'export-format-skysafari',
                          l10n.exportFormatSkySafariTitle,
                        ),
                        (
                          ExportFormat.ninaXml,
                          'export-format-nina-xml',
                          l10n.exportFormatNinaXmlTitle,
                        ),
                        (
                          ExportFormat.ninaJson,
                          'export-format-nina-json',
                          l10n.exportFormatNinaJsonTitle,
                        ),
                      ])
                    ChoiceChip(
                      key: ValueKey<String>(keyName),
                      label: Text(label),
                      selected: _format == fmt,
                      showCheckmark: false,
                      side: BorderSide(
                        color: _format == fmt ? p.accent : p.rule,
                      ),
                      labelStyle: text.labelMedium?.copyWith(
                        color: _format == fmt ? p.accent : p.text,
                      ),
                      onSelected: _exporting ? null : (_) => _selectFormat(fmt),
                    ),
                ],
              ),
              if (_externalFormatDesc(l10n)
                  case final String extDesc) ...<Widget>[
                const SizedBox(height: 6),
                Text(extDesc, style: text.bodySmall?.copyWith(color: p.muted)),
              ],
              const SizedBox(height: 16),

              // Scope selector.
              Text(
                l10n.exportScopeHeading,
                style: text.labelMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final ExportScope scope in ExportScope.values)
                    ChoiceChip(
                      key: ValueKey<String>('export-scope-${scope.name}'),
                      label: Text(_scopeLabel(scope, l10n)),
                      selected: _scope == scope,
                      showCheckmark: false,
                      side: BorderSide(
                        color: _scope == scope ? p.accent : p.rule,
                      ),
                      labelStyle: text.labelMedium?.copyWith(
                        color: _scope == scope ? p.accent : p.text,
                      ),
                      onSelected: _exporting
                          ? null
                          : (_) => setState(() {
                              _scope = scope;
                              _cancelled = false;
                              _savedResult = null;
                              _errorText = null;
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Destination folder (hidden on Android SAF where the OS picker
              // chooses the destination when saving).
              if (!_picksAtSave) ...<Widget>[
                TextField(
                  key: const ValueKey<String>('export-folder-field'),
                  controller: _folderController,
                  enabled: !_exporting,
                  style: sn.figures(size: 13),
                  decoration: InputDecoration(
                    labelText: l10n.exportFolderLabel,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // File name.
              TextField(
                key: const ValueKey<String>('export-filename-field'),
                controller: _fileNameController,
                enabled: !_exporting,
                style: sn.figures(size: 13),
                decoration: InputDecoration(
                  labelText: l10n.exportFileNameLabel,
                  isDense: true,
                ),
              ),

              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey<String>('export-error-banner'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.signal),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Text(
                    _errorText!,
                    style: text.bodySmall?.copyWith(color: p.signal),
                  ),
                ),
              ],

              if (_cancelled) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  l10n.exportCancelled,
                  key: const ValueKey<String>('export-cancelled-banner'),
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
              ],

              if (_savedResult != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey<String>('export-success-banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.background,
                    border: Border.all(color: p.good),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: p.good,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.exportSavedSummary(
                                _savedResult!.targetCount,
                                _formatByteSize(_savedResult!.byteCount),
                              ),
                              style: text.bodySmall?.copyWith(color: p.text),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        _savedResult!.path,
                        style: sn.figures(size: 12, muted: true),
                      ),
                      if (!_picksAtSave) ...<Widget>[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            OutlinedButton(
                              key: const ValueKey<String>('export-copy-path'),
                              onPressed: () =>
                                  unawaited(_copyPath(_savedResult!.path)),
                              child: Text(l10n.exportCopyPath),
                            ),
                            if (_pathCopied)
                              Text(
                                l10n.exportPathCopied,
                                style: text.bodySmall?.copyWith(color: p.good),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('export-close-button'),
                    onPressed: _exporting
                        ? null
                        : () => Navigator.of(context).pop(_savedResult),
                    child: Text(l10n.exportClose),
                  ),
                  FilledButton(
                    key: const ValueKey<String>('export-submit-button'),
                    onPressed: _exporting
                        ? null
                        : () => unawaited(_runExport()),
                    child: Text(
                      _exporting
                          ? l10n.exportWorking
                          : (_picksAtSave
                                ? l10n.exportChooseLocationAction
                                : l10n.exportAction),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatByteSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class _FormatOptionTile extends StatelessWidget {
  const _FormatOptionTile({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? p.background : p.surface,
          border: Border.all(color: selected ? p.accent : p.rule),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? p.accent : Colors.transparent,
                  border: Border.all(color: selected ? p.accent : p.muted),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: text.labelLarge?.copyWith(
                      color: selected ? p.accent : p.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: text.bodySmall?.copyWith(color: p.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
