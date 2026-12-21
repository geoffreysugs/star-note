import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/export/export.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';

/// Test-only English [ExportLabels] fixture (production code always constructs
/// [ExportLabels] from `AppLocalizations` via `exportLabelsFromL10n`).
final ExportLabels testExportLabelsEn = ExportLabels(
  appTitle: 'Star Note',
  documentTitle: 'Observing Sheet',
  scheduleHeading: 'Scheduled Observing Order',
  listHeading: 'Observing List',
  metaSite: 'Site',
  metaDate: 'Date',
  metaSky: 'Sky & Conditions',
  metaMoon: 'Moon',
  metaEquipment: 'Equipment',
  metaDarkWindow: 'Dark window',
  metaNoDarkWindow: 'No dark window',
  metaMoonBelowDark: 'Below horizon during dark hours',
  metaMoonRise: (String t) => 'Rise $t',
  metaMoonSet: (String t) => 'Set $t',
  metaMoonMaxAlt: (int alt) => 'Max alt $alt°',
  metaScope: 'List',
  twilightSunset: 'Sunset',
  twilightCivilDusk: 'Civil dusk',
  twilightNauticalDusk: 'Nautical dusk',
  twilightAstroDusk: 'Astro dusk',
  twilightAstroDawn: 'Astro dawn',
  twilightNauticalDawn: 'Nautical dawn',
  twilightCivilDawn: 'Civil dawn',
  twilightSunrise: 'Sunrise',
  colOrder: 'Order',
  colDesignation: 'Designation',
  colSecondaryDesignation: 'Secondary ID',
  colName: 'Name',
  colType: 'Type',
  colConstellation: 'Constellation',
  colMagnitude: 'Magnitude',
  colSurfaceBrightness: 'Surface Brightness',
  colAngularSize: 'Angular Size',
  colRaJ2000: 'RA (J2000)',
  colDecJ2000: 'Dec (J2000)',
  colRaDeg: 'RA (deg)',
  colDecDeg: 'Dec (deg)',
  colScheduledWindow: 'Scheduled Window',
  colBestTime: 'Best Time',
  colAltitudeDeg: 'Altitude (deg)',
  colAzimuthDeg: 'Azimuth (deg)',
  colDirection: 'Direction',
  colPeakAltitudeDeg: 'Peak Alt (deg)',
  colPeakTime: 'Peak Time',
  colAirmass: 'Airmass',
  colScore: 'Score',
  colVisibleWindows: 'Visible Windows',
  colLimitingFactor: 'Limiting Factor',
  colNotes: 'Notes',
  pdfColTime: 'Time',
  pdfColTarget: 'Target',
  pdfColAltAz: 'Alt / Dir',
  pdfColLog: 'Log',
  pdfColWindow: 'Best / Window',
  pdfColAltAir: 'Alt / Air',
  pdfEmptyList: 'No targets match this export selection.',
  pdfPageOf: (int page, int total) => 'Page $page / $total',
  suitabilitySummary: (NightSuitability rating, int score) =>
      '${rating.name} ($score/100)',
  darknessLabel: (Darkness d) => d.name,
  moonSummary: (bool waxing, int pct) =>
      waxing ? 'Waxing $pct%' : 'Waning $pct%',
  bortleLabel: (int b) => 'Bortle $b',
);

/// Test-only Traditional Chinese [ExportLabels] fixture for PDF/CSV rendering
/// tests.
final ExportLabels testExportLabelsZhTw = ExportLabels(
  appTitle: 'Star Note',
  documentTitle: '觀測清單與行程表',
  scheduleHeading: '整晚行程表',
  listHeading: '觀測清單',
  metaSite: '地點',
  metaDate: '日期',
  metaSky: '夜空與條件',
  metaMoon: '月相',
  metaEquipment: '設備',
  metaDarkWindow: '暗夜時段',
  metaNoDarkWindow: '無暗夜時段',
  metaMoonBelowDark: '暗夜時段月亮在地平線下',
  metaMoonRise: (String t) => '月出 $t',
  metaMoonSet: (String t) => '月落 $t',
  metaMoonMaxAlt: (int alt) => '最高仰角 $alt°',
  metaScope: '匯出範圍',
  twilightSunset: '日落',
  twilightCivilDusk: '民用暮',
  twilightNauticalDusk: '航海暮',
  twilightAstroDusk: '天文暮',
  twilightAstroDawn: '天文曙',
  twilightNauticalDawn: '航海曙',
  twilightCivilDawn: '民用曙',
  twilightSunrise: '日出',
  colOrder: '順序',
  colDesignation: '編號',
  colSecondaryDesignation: '副編號',
  colName: '名稱',
  colType: '類型',
  colConstellation: '星座',
  colMagnitude: '星等',
  colSurfaceBrightness: '表面亮度',
  colAngularSize: '視大小',
  colRaJ2000: '赤經 (J2000)',
  colDecJ2000: '赤緯 (J2000)',
  colRaDeg: '赤經 (°)',
  colDecDeg: '赤緯 (°)',
  colScheduledWindow: '排程時段',
  colBestTime: '最佳時間',
  colAltitudeDeg: '仰角 (°)',
  colAzimuthDeg: '方位角 (°)',
  colDirection: '方位',
  colPeakAltitudeDeg: '最高仰角 (°)',
  colPeakTime: '最高時間',
  colAirmass: '大氣質量',
  colScore: '評分',
  colVisibleWindows: '可見時段',
  colLimitingFactor: '主要限制',
  colNotes: '觀測備註',
  pdfColTime: '時段',
  pdfColTarget: '目標',
  pdfColAltAz: '仰角 / 方位',
  pdfColLog: '紀錄',
  pdfColWindow: '最佳 / 可見時段',
  pdfColAltAir: '仰角 / 氣團',
  pdfEmptyList: '目前範圍沒有可匯出的目標。',
  pdfPageOf: (int page, int total) => '第 $page / $total 頁',
  suitabilitySummary: (NightSuitability rating, int score) =>
      '${rating.name} ($score/100)',
  darknessLabel: (Darkness d) => d.name,
  moonSummary: (bool waxing, int pct) => waxing ? '漸盈 $pct%' : '漸虧 $pct%',
  bortleLabel: (int b) => 'Bortle $b 級',
);

/// Builds a synthetic [ObservingSheetData] for pure-core unit tests.
ObservingSheetData buildTestSheetData({
  required TonightPlan plan,
  required String equipmentLabel,
  required String scopeLabel,
  required ExportLabels labels,
  List<PlannedTarget>? targets,
  bool preferChinese = false,
  DateTime? generatedAtUtc,
}) {
  final List<PlannedTarget> source = targets ?? plan.query();
  final String tz = plan.site.timeZoneId;
  final List<ExportTargetRow> rows = <ExportTargetRow>[
    for (final PlannedTarget t in source)
      ExportTargetRow(
        scheduleOrder: t.scheduleIndex == null ? null : t.scheduleIndex! + 1,
        designation: t.candidate.designation,
        secondaryDesignation: t.candidate.secondaryDesignation,
        name: _testDisplayName(t.candidate, preferChinese: preferChinese),
        objectType: t.candidate.category.name,
        kind: ExportObjectKind.fromCandidate(t.candidate),
        constellation: t.candidate.constellation,
        magnitude: t.magnitude,
        surfaceBrightness: t.surfaceBrightness,
        raJ2000: _formatRa(t.raHours),
        decJ2000: _formatDec(t.decDeg),
        raDeg: t.raHours * 15.0,
        decDeg: t.decDeg,
        scheduledWindow: t.scheduled == null
            ? null
            : '${_localClock(t.scheduled!.start, tz)}–'
                  '${_localClock(t.scheduled!.end, tz)}',
        bestTime: _localClock(t.bestTime, tz),
        altitudeDeg: t.effectivePosition.altitudeDeg,
        azimuthDeg: t.effectivePosition.azimuthDeg,
        compass: t.compassDirection.name.toUpperCase(),
        peakAltitudeDeg: t.peakAltitudeDeg,
        peakTime: t.peakTime == null ? null : _localClock(t.peakTime!, tz),
        airmass: t.bestAirmass,
        score: t.bestScore.round(),
        visibleWindows: t.visibleSpans.isEmpty
            ? null
            : t.visibleSpans
                  .map(
                    (s) =>
                        '${_localClock(s.start, tz)}–${_localClock(s.end, tz)}',
                  )
                  .join('; '),
        limitingFactor: t.bestLimitingFactor == LimitingFactor.none
            ? null
            : t.bestLimitingFactor.name,
      ),
  ];
  return ObservingSheetData(
    plan: plan,
    equipmentLabel: equipmentLabel,
    scopeLabel: scopeLabel,
    labels: labels,
    rows: rows,
    generatedAtUtc: (generatedAtUtc ?? DateTime.utc(2026, 12, 14, 12)).toUtc(),
  );
}

String _testDisplayName(CatalogCandidate c, {required bool preferChinese}) {
  if (preferChinese && c.chineseName != null && c.chineseName!.isNotEmpty) {
    return c.chineseName!;
  }
  return c.englishName ?? c.chineseName ?? c.designation;
}

String _localClock(DateTime utc, String timeZoneId) {
  final DateTime t = utc.toUtc();
  final DateTime local = t.add(TimeZoneRules.offsetAt(timeZoneId, t));
  final String hh = local.hour.toString().padLeft(2, '0');
  final String mm = local.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

String _formatRa(double hours) {
  double wrapped = hours % 24;
  if (wrapped < 0) {
    wrapped += 24;
  }
  int tenths = (wrapped * 36000).round();
  tenths %= 24 * 36000;
  final int h = tenths ~/ 36000;
  final int m = (tenths % 36000) ~/ 600;
  final int s = tenths % 600;
  return '${h.toString().padLeft(2, '0')}h '
      '${m.toString().padLeft(2, '0')}m '
      '${(s ~/ 10).toString().padLeft(2, '0')}.${s % 10}s';
}

String _formatDec(double degrees) {
  final String sign = degrees < 0 ? '-' : '+';
  final int arcsec = (degrees.abs() * 3600).round();
  final int d = arcsec ~/ 3600;
  final int m = (arcsec % 3600) ~/ 60;
  final int s = arcsec % 60;
  return '$sign${d.toString().padLeft(2, '0')}° '
      '${m.toString().padLeft(2, '0')}′ '
      '${s.toString().padLeft(2, '0')}″';
}
