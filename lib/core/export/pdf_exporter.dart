// Printable A4 observatory-logbook PDF exporter for Tonight's observing list
// and night schedule.

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../astro/night.dart';
import '../geo/observing_site.dart';
import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart';
import 'export_models.dart';

/// Font set used by [ObservingPdfExporter].
///
/// Production code loads the bundled TTF assets (Fraunces, IBM Plex Sans/Mono,
/// Noto Serif TC) via [PdfFontBundle.fromBytes]; pure-Dart tests can also use
/// [PdfFontBundle.builtIn] for fast ASCII-only checks.
class PdfFontBundle {
  const PdfFontBundle({
    required this.serif,
    required this.serifBold,
    required this.sans,
    required this.sansBold,
    required this.mono,
    required this.monoBold,
    this.cjk,
    this.cjkBold,
  });

  /// Constructs a bundle from raw TTF byte buffers (e.g. from `rootBundle` or
  /// `File.readAsBytesSync`).
  factory PdfFontBundle.fromBytes({
    required ByteData serif,
    required ByteData serifBold,
    required ByteData sans,
    required ByteData sansBold,
    required ByteData mono,
    required ByteData monoBold,
    ByteData? cjk,
    ByteData? cjkBold,
  }) => PdfFontBundle(
    serif: pw.Font.ttf(serif),
    serifBold: pw.Font.ttf(serifBold),
    sans: pw.Font.ttf(sans),
    sansBold: pw.Font.ttf(sansBold),
    mono: pw.Font.ttf(mono),
    monoBold: pw.Font.ttf(monoBold),
    cjk: cjk == null ? null : pw.Font.ttf(cjk),
    cjkBold: cjkBold == null ? null : pw.Font.ttf(cjkBold),
  );

  /// Built-in PDF standard Type 1 fonts (no embedded CJK; useful as a fallback
  /// or for lightweight ASCII-only unit tests).
  factory PdfFontBundle.builtIn() => PdfFontBundle(
    serif: pw.Font.times(),
    serifBold: pw.Font.timesBold(),
    sans: pw.Font.helvetica(),
    sansBold: pw.Font.helveticaBold(),
    mono: pw.Font.courier(),
    monoBold: pw.Font.courierBold(),
  );

  final pw.Font serif;
  final pw.Font serifBold;
  final pw.Font sans;
  final pw.Font sansBold;
  final pw.Font mono;
  final pw.Font monoBold;
  final pw.Font? cjk;
  final pw.Font? cjkBold;

  List<pw.Font> get _cjkFallback => <pw.Font>[?cjk, sans];

  List<pw.Font> get _cjkBoldFallback => <pw.Font>[?cjkBold, ?cjk, sansBold];
}

/// Renders an [ObservingSheetData] into a printable A4 observatory-logbook PDF.
abstract final class ObservingPdfExporter {
  // Paper-print observatory palette (DESIGN.md daytime/ledger aesthetic).
  static const PdfColor _ink = PdfColor.fromInt(0xFF1E2124);
  static const PdfColor _muted = PdfColor.fromInt(0xFF5C5850);
  static const PdfColor _rule = PdfColor.fromInt(0xFFC4B9A6);
  static const PdfColor _accent = PdfColor.fromInt(0xFF7D5C24);
  static const PdfColor _headerTint = PdfColor.fromInt(0xFFF4EFE4);

  /// Builds the complete PDF document and returns its raw `%PDF-...` bytes.
  static Future<Uint8List> encodeBytes(
    ObservingSheetData data, {
    PdfFontBundle? fonts,
  }) async {
    final PdfFontBundle f = fonts ?? PdfFontBundle.builtIn();
    final _PdfStyles s = _PdfStyles(f);
    final TonightPlan plan = data.plan;
    final ExportLabels l = data.labels;
    final String tz = plan.site.timeZoneId;
    final List<ExportTargetRow> scheduled = data.scheduledRows;

    final pw.Document doc = pw.Document(
      title: '${l.appTitle} — ${plan.eveningDate.iso} — ${plan.site.name}',
      author: l.appTitle,
      creator: l.appTitle,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 38),
        footer: (pw.Context ctx) => _buildFooter(data, ctx, s),
        build: (pw.Context ctx) => <pw.Widget>[
          _buildHeader(data, tz, s),
          pw.SizedBox(height: 10),
          _buildMetadataGrid(data, tz, s),
          pw.SizedBox(height: 8),
          _buildTwilightStrip(plan.night, tz, l, s),
          if (scheduled.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 14),
            _sectionHeading('${l.scheduleHeading} (${scheduled.length})', s),
            pw.SizedBox(height: 5),
            _buildScheduleTable(scheduled, l, s),
          ],
          // Never leave the heading alone at the foot of a page.
          pw.NewPage(freeSpace: 110),
          pw.SizedBox(height: 14),
          _sectionHeading('${l.listHeading} (${data.rows.length})', s),
          pw.SizedBox(height: 5),
          if (data.rows.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 12),
              child: pw.Text(l.pdfEmptyList, style: s.bodyMuted),
            )
          else
            _buildTargetTable(data.rows, l, s),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeader(
    ObservingSheetData data,
    String timeZoneId,
    _PdfStyles s,
  ) {
    final TonightPlan plan = data.plan;
    final ExportLabels l = data.labels;
    final Duration offset = TimeZoneRules.offsetAt(
      timeZoneId,
      plan.night.solarMidnight,
    );
    final String utcOffset = _formatUtcOffset(offset);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Container(height: 1.5, color: _accent),
        pw.SizedBox(height: 1.5),
        pw.Container(height: 0.5, color: _rule),
        pw.SizedBox(height: 8),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(l.appTitle.toUpperCase(), style: s.kicker),
                pw.SizedBox(height: 2),
                pw.Text(l.documentTitle, style: s.title),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: <pw.Widget>[
                pw.Text(plan.eveningDate.iso, style: s.dateMono),
                pw.SizedBox(height: 2),
                pw.Text('$timeZoneId  ($utcOffset)', style: s.monoMuted),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildMetadataGrid(
    ObservingSheetData data,
    String timeZoneId,
    _PdfStyles s,
  ) {
    final TonightPlan plan = data.plan;
    final ObservingSite site = plan.site;
    final ExportLabels l = data.labels;

    final String coords =
        '${_formatLat(site.latitudeDeg)}  '
        '${_formatLon(site.longitudeDeg)}  ·  '
        '${site.elevationM.round()} m';

    final ({DateTime from, DateTime to})? darkest = plan.night.darkestPeriod;
    final String darkSpan = darkest == null
        ? l.metaNoDarkWindow
        : '${_localClock(darkest.from, timeZoneId)}–'
              '${_localClock(darkest.to, timeZoneId)}';
    final String skyLine1 = l.suitabilitySummary(
      plan.suitability,
      plan.suitabilityScore,
    );
    final String skyLine2 =
        '${l.metaDarkWindow}: $darkSpan (${l.darknessLabel(plan.night.darkness)})';
    final String skyLine3 =
        '${l.bortleLabel(plan.darkSky.bortle)} · '
        '${plan.darkSky.mpsas.toStringAsFixed(1)} mag/arcsec²';

    final int moonPct = (plan.moon.illuminatedFraction * 100).round();
    final String moonLine1 = l.moonSummary(plan.moon.isWaxing, moonPct);
    final String moonLine2 = !plan.moon.isUpDuringDark
        ? l.metaMoonBelowDark
        : _moonRiseSetText(plan.moon, timeZoneId, l);

    return pw.Table(
      border: pw.TableBorder.all(color: _rule, width: 0.5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(1),
        1: pw.FlexColumnWidth(1),
      },
      children: <pw.TableRow>[
        pw.TableRow(
          children: <pw.Widget>[
            _metaCell(l.metaSite, <pw.Widget>[
              pw.Text(site.name, style: s.bodyBold),
              pw.SizedBox(height: 1),
              pw.Text(coords, style: s.monoMuted),
            ], s),
            _metaCell(l.metaSky, <pw.Widget>[
              pw.Text(skyLine1, style: s.bodyBold),
              pw.SizedBox(height: 1),
              pw.Text(skyLine2, style: s.monoSmall),
              pw.Text(skyLine3, style: s.monoMuted),
            ], s),
          ],
        ),
        pw.TableRow(
          children: <pw.Widget>[
            _metaCell(l.metaMoon, <pw.Widget>[
              pw.Text(moonLine1, style: s.bodyBold),
              pw.SizedBox(height: 1),
              pw.Text(moonLine2, style: s.monoMuted),
            ], s),
            _metaCell(l.metaEquipment, <pw.Widget>[
              pw.Text(data.equipmentLabel, style: s.bodyBold),
              pw.SizedBox(height: 1),
              pw.Text('${l.metaScope}: ${data.scopeLabel}', style: s.bodyMuted),
            ], s),
          ],
        ),
      ],
    );
  }

  static pw.Widget _metaCell(
    String label,
    List<pw.Widget> lines,
    _PdfStyles s,
  ) => pw.Padding(
    padding: const pw.EdgeInsets.fromLTRB(7, 5, 7, 5),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Text(label.toUpperCase(), style: s.microLabel),
        pw.SizedBox(height: 2),
        ...lines,
      ],
    ),
  );

  static pw.Widget _buildTwilightStrip(
    NightWindow night,
    String timeZoneId,
    ExportLabels l,
    _PdfStyles s,
  ) {
    final List<({String label, DateTime? time})> items =
        <({String label, DateTime? time})>[
          (label: l.twilightSunset, time: night.sunset),
          (label: l.twilightCivilDusk, time: night.civilDusk),
          (label: l.twilightNauticalDusk, time: night.nauticalDusk),
          (label: l.twilightAstroDusk, time: night.astronomicalDusk),
          (label: l.twilightAstroDawn, time: night.astronomicalDawn),
          (label: l.twilightNauticalDawn, time: night.nauticalDawn),
          (label: l.twilightCivilDawn, time: night.civilDawn),
          (label: l.twilightSunrise, time: night.sunrise),
        ];

    return pw.Table(
      border: pw.TableBorder.all(color: _rule, width: 0.5),
      children: <pw.TableRow>[
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _headerTint),
          children: <pw.Widget>[
            for (final ({String label, DateTime? time}) item in items)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: 3,
                ),
                child: pw.Text(
                  item.label,
                  style: s.microLabel,
                  textAlign: pw.TextAlign.center,
                ),
              ),
          ],
        ),
        pw.TableRow(
          children: <pw.Widget>[
            for (final ({String label, DateTime? time}) item in items)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: 3.5,
                ),
                child: pw.Text(
                  item.time == null ? '—' : _localClock(item.time!, timeZoneId),
                  style: s.monoSmall,
                  textAlign: pw.TextAlign.center,
                ),
              ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _sectionHeading(String text, _PdfStyles s) => pw.Container(
    padding: const pw.EdgeInsets.only(bottom: 3),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _accent, width: 0.8)),
    ),
    child: pw.Text(text, style: s.sectionTitle),
  );

  static pw.Widget _buildScheduleTable(
    List<ExportTargetRow> scheduled,
    ExportLabels l,
    _PdfStyles s,
  ) {
    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _headerTint),
        children: <pw.Widget>[
          _th('#', s, align: pw.TextAlign.right),
          _th(l.pdfColTime, s),
          _th(l.pdfColTarget, s),
          _th(l.colType, s),
          _th(l.colMagnitude, s, align: pw.TextAlign.right),
          _th(l.pdfColAltAz, s, align: pw.TextAlign.right),
          _th(l.colScore, s, align: pw.TextAlign.right),
          _th(l.pdfColLog, s),
        ],
      ),
      for (final ExportTargetRow r in scheduled)
        pw.TableRow(
          children: <pw.Widget>[
            _td('${r.scheduleOrder}', s.monoAccent, align: pw.TextAlign.right),
            _td(r.scheduledWindow ?? r.bestTime, s.monoSmall),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 3.5,
              ),
              child: pw.RichText(
                text: pw.TextSpan(
                  children: <pw.InlineSpan>[
                    if (_pdfSafeCode(r.designation) != null)
                      pw.TextSpan(
                        text: '${_pdfSafeCode(r.designation)}  ',
                        style: s.monoBoldSmall,
                      ),
                    pw.TextSpan(text: r.name, style: s.bodySmall),
                  ],
                ),
              ),
            ),
            _td(r.objectType, s.bodyMuted),
            _td(
              _formatMag(r.magnitude),
              s.monoSmall,
              align: pw.TextAlign.right,
            ),
            _td(
              '${r.altitudeDeg.round()}° ${r.compass}',
              s.monoSmall,
              align: pw.TextAlign.right,
            ),
            _td('${r.score}', s.monoBoldSmall, align: pw.TextAlign.right),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 4,
              ),
              child: pw.Row(
                children: <pw.Widget>[
                  pw.Container(
                    width: 6.5,
                    height: 6.5,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: _muted, width: 0.6),
                    ),
                  ),
                  pw.SizedBox(width: 4),
                  pw.Expanded(
                    child: pw.Container(
                      height: 6.5,
                      decoration: const pw.BoxDecoration(
                        border: pw.Border(
                          bottom: pw.BorderSide(color: _rule, width: 0.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    ];

    return pw.Table(
      border: const pw.TableBorder(
        top: pw.BorderSide(color: _rule, width: 0.5),
        bottom: pw.BorderSide(color: _rule, width: 0.5),
        horizontalInside: pw.BorderSide(color: _rule, width: 0.4),
      ),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FixedColumnWidth(20),
        1: pw.FixedColumnWidth(66),
        2: pw.FlexColumnWidth(2.6),
        3: pw.FlexColumnWidth(1.2),
        4: pw.FixedColumnWidth(32),
        5: pw.FixedColumnWidth(54),
        6: pw.FixedColumnWidth(28),
        7: pw.FixedColumnWidth(58),
      },
      children: tableRows,
    );
  }

  static pw.Widget _buildTargetTable(
    List<ExportTargetRow> rows,
    ExportLabels l,
    _PdfStyles s,
  ) {
    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _headerTint),
        children: <pw.Widget>[
          _th(l.colDesignation, s),
          _th(l.pdfColTarget, s),
          _th('${l.colRaJ2000} / ${l.colDecJ2000}', s),
          _th(l.colMagnitude, s, align: pw.TextAlign.right),
          _th(l.pdfColWindow, s),
          _th(l.pdfColAltAir, s, align: pw.TextAlign.right),
          _th(l.colScore, s, align: pw.TextAlign.right),
        ],
      ),
      for (final ExportTargetRow r in rows)
        pw.TableRow(
          children: <pw.Widget>[
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 3.5,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(
                    _codeCell(r),
                    style: r.isScheduled ? s.monoAccent : s.monoBoldSmall,
                  ),
                  if (r.secondaryDesignation != null &&
                      r.secondaryDesignation!.isNotEmpty)
                    pw.Text(r.secondaryDesignation!, style: s.monoMicro),
                ],
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 3.5,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(r.name, style: s.bodySmall),
                  pw.Text(_targetSubtitle(r), style: s.bodyMicro),
                ],
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 3.5,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(r.raJ2000, style: s.monoMicro),
                  pw.Text(r.decJ2000, style: s.monoMicro),
                ],
              ),
            ),
            _td(
              _formatMag(r.magnitude),
              s.monoSmall,
              align: pw.TextAlign.right,
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 3.5,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(
                    r.scheduledWindow ?? r.bestTime,
                    style: r.isScheduled ? s.monoAccent : s.monoSmall,
                  ),
                  if (r.visibleWindows != null &&
                      r.visibleWindows!.isNotEmpty &&
                      r.visibleWindows != r.scheduledWindow)
                    pw.Text(r.visibleWindows!, style: s.monoMicro),
                ],
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 3.5,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: <pw.Widget>[
                  pw.Text(
                    '${r.peakAltitudeDeg.round()}° ${r.compass}',
                    style: s.monoSmall,
                  ),
                  if (r.airmass != null)
                    pw.Text(
                      'X ${r.airmass!.toStringAsFixed(2)}',
                      style: s.monoMicro,
                    ),
                ],
              ),
            ),
            _td(
              '${r.score}',
              r.isScheduled ? s.monoAccent : s.monoBoldSmall,
              align: pw.TextAlign.right,
            ),
          ],
        ),
    ];

    return pw.Table(
      border: const pw.TableBorder(
        top: pw.BorderSide(color: _rule, width: 0.5),
        bottom: pw.BorderSide(color: _rule, width: 0.5),
        horizontalInside: pw.BorderSide(color: _rule, width: 0.4),
      ),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FixedColumnWidth(80),
        1: pw.FlexColumnWidth(2.4),
        2: pw.FixedColumnWidth(76),
        3: pw.FixedColumnWidth(32),
        4: pw.FixedColumnWidth(74),
        5: pw.FixedColumnWidth(54),
        6: pw.FixedColumnWidth(28),
      },
      children: tableRows,
    );
  }

  static pw.Widget _buildFooter(
    ObservingSheetData data,
    pw.Context ctx,
    _PdfStyles s,
  ) => pw.Container(
    padding: const pw.EdgeInsets.only(top: 5),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _rule, width: 0.5)),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: <pw.Widget>[
        pw.Text(
          '${data.labels.appTitle}  ·  ${data.plan.site.name}  ·  '
          '${data.plan.eveningDate.iso}',
          style: s.bodyMicro,
        ),
        pw.Text(
          data.labels.pdfPageOf(ctx.pageNumber, ctx.pagesCount),
          style: s.monoMicro,
        ),
      ],
    ),
  );

  static pw.Widget _th(
    String text,
    _PdfStyles s, {
    pw.TextAlign align = pw.TextAlign.left,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: pw.Text(text, style: s.tableHeader, textAlign: align),
  );

  static pw.Widget _td(
    String text,
    pw.TextStyle style, {
    pw.TextAlign align = pw.TextAlign.left,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
    child: pw.Text(text, style: style, textAlign: align),
  );

  /// Strips single astronomical glyphs (e.g. `♃`) that may be absent from the
  /// bundled Latin/CJK subset TTFs so PDFs never render missing-glyph boxes.
  static String? _pdfSafeCode(String designation) {
    final String trimmed = designation.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    const String planetGlyphs = '☿♀♂♃♄♅♆♇☉☽';
    if (trimmed.runes.length == 1 && planetGlyphs.contains(trimmed)) {
      return null;
    }
    return trimmed;
  }

  static String _codeCell(ExportTargetRow r) {
    final String? code = _pdfSafeCode(r.designation);
    final String prefix = r.scheduleOrder == null ? '' : '#${r.scheduleOrder} ';
    if (code == null) {
      return prefix.isEmpty ? '—' : prefix.trim();
    }
    return '$prefix$code';
  }

  static String _targetSubtitle(ExportTargetRow r) {
    final List<String> parts = <String>[
      r.objectType,
      if (r.constellation != null && r.constellation!.isNotEmpty)
        r.constellation!,
      if (r.angularSize != null && r.angularSize!.isNotEmpty) r.angularSize!,
      if (r.limitingFactor != null && r.limitingFactor!.isNotEmpty)
        r.limitingFactor!,
    ];
    return parts.join(' · ');
  }

  static String _formatMag(double mag) {
    final String text = mag.toStringAsFixed(1);
    return text == '-0.0' ? '0.0' : text;
  }

  static String _localClock(DateTime utc, String timeZoneId) {
    final DateTime t = utc.toUtc();
    final DateTime local = t.add(TimeZoneRules.offsetAt(timeZoneId, t));
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  static String _formatUtcOffset(Duration offset) {
    final int mins = offset.inMinutes;
    final String sign = mins < 0 ? '-' : '+';
    final int abs = mins.abs();
    return 'UTC$sign${(abs ~/ 60).toString().padLeft(2, '0')}:'
        '${(abs % 60).toString().padLeft(2, '0')}';
  }

  static String _formatLat(double deg) {
    final String body = deg.abs().toStringAsFixed(4);
    final bool neg = deg < 0 && double.parse(body) != 0;
    return '$body° ${neg ? 'S' : 'N'}';
  }

  static String _formatLon(double deg) {
    final String body = deg.abs().toStringAsFixed(4);
    final bool neg = deg < 0 && double.parse(body) != 0;
    return '$body° ${neg ? 'W' : 'E'}';
  }

  static String _moonRiseSetText(
    MoonNightSummary moon,
    String tz,
    ExportLabels l,
  ) {
    final List<String> parts = <String>[];
    if (moon.rise != null) {
      parts.add(l.metaMoonRise(_localClock(moon.rise!, tz)));
    }
    if (moon.set != null) {
      parts.add(l.metaMoonSet(_localClock(moon.set!, tz)));
    }
    if (parts.isEmpty) {
      return l.metaMoonMaxAlt(moon.maxAltitudeDeg.round());
    }
    return parts.join(' · ');
  }
}

class _PdfStyles {
  _PdfStyles(PdfFontBundle f)
    : kicker = pw.TextStyle(
        font: f.monoBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 7.5,
        letterSpacing: 1.4,
        color: ObservingPdfExporter._accent,
      ),
      title = pw.TextStyle(
        font: f.serifBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 16,
        color: ObservingPdfExporter._ink,
      ),
      dateMono = pw.TextStyle(
        font: f.monoBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 12,
        color: ObservingPdfExporter._ink,
      ),
      sectionTitle = pw.TextStyle(
        font: f.serifBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 10.5,
        color: ObservingPdfExporter._ink,
      ),
      microLabel = pw.TextStyle(
        font: f.sansBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 6.5,
        color: ObservingPdfExporter._muted,
      ),
      tableHeader = pw.TextStyle(
        font: f.sansBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 7.2,
        color: ObservingPdfExporter._ink,
      ),
      bodyBold = pw.TextStyle(
        font: f.sansBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 8.5,
        color: ObservingPdfExporter._ink,
      ),
      bodySmall = pw.TextStyle(
        font: f.serif,
        fontFallback: f._cjkFallback,
        fontSize: 8,
        color: ObservingPdfExporter._ink,
      ),
      bodyMuted = pw.TextStyle(
        font: f.sans,
        fontFallback: f._cjkFallback,
        fontSize: 7.5,
        color: ObservingPdfExporter._muted,
      ),
      bodyMicro = pw.TextStyle(
        font: f.sans,
        fontFallback: f._cjkFallback,
        fontSize: 6.8,
        color: ObservingPdfExporter._muted,
      ),
      monoSmall = pw.TextStyle(
        font: f.mono,
        fontFallback: f._cjkFallback,
        fontSize: 7.5,
        color: ObservingPdfExporter._ink,
      ),
      monoBoldSmall = pw.TextStyle(
        font: f.monoBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 7.5,
        color: ObservingPdfExporter._ink,
      ),
      monoAccent = pw.TextStyle(
        font: f.monoBold,
        fontFallback: f._cjkBoldFallback,
        fontSize: 7.5,
        color: ObservingPdfExporter._accent,
      ),
      monoMuted = pw.TextStyle(
        font: f.mono,
        fontFallback: f._cjkFallback,
        fontSize: 7.5,
        color: ObservingPdfExporter._muted,
      ),
      monoMicro = pw.TextStyle(
        font: f.mono,
        fontFallback: f._cjkFallback,
        fontSize: 6.8,
        color: ObservingPdfExporter._muted,
      );

  final pw.TextStyle kicker;
  final pw.TextStyle title;
  final pw.TextStyle dateMono;
  final pw.TextStyle sectionTitle;
  final pw.TextStyle microLabel;
  final pw.TextStyle tableHeader;
  final pw.TextStyle bodyBold;
  final pw.TextStyle bodySmall;
  final pw.TextStyle bodyMuted;
  final pw.TextStyle bodyMicro;
  final pw.TextStyle monoSmall;
  final pw.TextStyle monoBoldSmall;
  final pw.TextStyle monoAccent;
  final pw.TextStyle monoMuted;
  final pw.TextStyle monoMicro;
}
