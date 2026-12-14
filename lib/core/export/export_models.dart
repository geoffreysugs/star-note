// Data models, localized label bundle, and filename helpers for exporting
// Tonight's observing list and schedule to CSV and printable PDF.

import '../astro/night.dart';
import '../astro/types.dart';
import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart';
import '../sky/observability.dart';

/// Supported observing-list export file formats.
enum ExportFormat {
  csv('csv'),
  pdf('pdf');

  const ExportFormat(this.extension);

  /// Lowercase file extension without leading dot.
  final String extension;
}

/// Which subset of tonight's plan to include in the exported file.
enum ExportScope {
  /// Only targets placed in the optimised night schedule, in observing order.
  scheduledOnly,

  /// The list currently shown on screen (respecting active filters and sort).
  currentList,

  /// All targets above the visibility threshold, sorted by schedule order.
  allVisible,
}

/// Pre-formatted, locale-aware strings supplied to the CSV and PDF exporters.
///
/// Keeping labels as a plain value object lets `lib/core/export/` stay pure
/// Dart (no Flutter `BuildContext` or `AppLocalizations` dependency) while the
/// UI constructs an instance directly from `AppLocalizations`.
class ExportLabels {
  const ExportLabels({
    required this.appTitle,
    required this.documentTitle,
    required this.scheduleHeading,
    required this.listHeading,
    required this.metaSite,
    required this.metaDate,
    required this.metaSky,
    required this.metaMoon,
    required this.metaEquipment,
    required this.metaDarkWindow,
    required this.metaNoDarkWindow,
    required this.metaMoonBelowDark,
    required this.metaMoonRise,
    required this.metaMoonSet,
    required this.metaMoonMaxAlt,
    required this.metaScope,
    required this.twilightSunset,
    required this.twilightCivilDusk,
    required this.twilightNauticalDusk,
    required this.twilightAstroDusk,
    required this.twilightAstroDawn,
    required this.twilightNauticalDawn,
    required this.twilightCivilDawn,
    required this.twilightSunrise,
    required this.colOrder,
    required this.colDesignation,
    required this.colSecondaryDesignation,
    required this.colName,
    required this.colType,
    required this.colConstellation,
    required this.colMagnitude,
    required this.colSurfaceBrightness,
    required this.colAngularSize,
    required this.colRaJ2000,
    required this.colDecJ2000,
    required this.colScheduledWindow,
    required this.colBestTime,
    required this.colAltitudeDeg,
    required this.colAzimuthDeg,
    required this.colDirection,
    required this.colPeakAltitudeDeg,
    required this.colPeakTime,
    required this.colAirmass,
    required this.colScore,
    required this.colVisibleWindows,
    required this.colLimitingFactor,
    required this.colNotes,
    required this.pdfColTime,
    required this.pdfColTarget,
    required this.pdfColAltAz,
    required this.pdfColLog,
    required this.pdfColWindow,
    required this.pdfColAltAir,
    required this.pdfEmptyList,
    required this.pdfPageOf,
    required this.suitabilitySummary,
    required this.darknessLabel,
    required this.moonSummary,
    required this.bortleLabel,
  });

  final String appTitle;
  final String documentTitle;
  final String scheduleHeading;
  final String listHeading;

  final String metaSite;
  final String metaDate;
  final String metaSky;
  final String metaMoon;
  final String metaEquipment;
  final String metaDarkWindow;
  final String metaNoDarkWindow;
  final String metaMoonBelowDark;
  final String Function(String clock) metaMoonRise;
  final String Function(String clock) metaMoonSet;
  final String Function(int altDeg) metaMoonMaxAlt;
  final String metaScope;

  final String twilightSunset;
  final String twilightCivilDusk;
  final String twilightNauticalDusk;
  final String twilightAstroDusk;
  final String twilightAstroDawn;
  final String twilightNauticalDawn;
  final String twilightCivilDawn;
  final String twilightSunrise;

  final String colOrder;
  final String colDesignation;
  final String colSecondaryDesignation;
  final String colName;
  final String colType;
  final String colConstellation;
  final String colMagnitude;
  final String colSurfaceBrightness;
  final String colAngularSize;
  final String colRaJ2000;
  final String colDecJ2000;
  final String colScheduledWindow;
  final String colBestTime;
  final String colAltitudeDeg;
  final String colAzimuthDeg;
  final String colDirection;
  final String colPeakAltitudeDeg;
  final String colPeakTime;
  final String colAirmass;
  final String colScore;
  final String colVisibleWindows;
  final String colLimitingFactor;
  final String colNotes;

  final String pdfColTime;
  final String pdfColTarget;
  final String pdfColAltAz;
  final String pdfColLog;
  final String pdfColWindow;
  final String pdfColAltAir;
  final String pdfEmptyList;
  final String Function(int page, int total) pdfPageOf;
  final String Function(NightSuitability rating, int score) suitabilitySummary;
  final String Function(Darkness darkness) darknessLabel;
  final String Function(bool isWaxing, int percent) moonSummary;
  final String Function(int bortle) bortleLabel;

  /// English fallback labels (also convenient for pure-Dart unit tests).
  static final ExportLabels en = ExportLabels(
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
    suitabilitySummary: (NightSuitability rating, int score) {
      final String label = switch (rating) {
        NightSuitability.excellent => 'Excellent',
        NightSuitability.good => 'Good',
        NightSuitability.fair => 'Fair',
        NightSuitability.poor => 'Poor',
        NightSuitability.daylight => 'Polar day',
      };
      return '$label ($score/100)';
    },
    darknessLabel: (Darkness d) => switch (d) {
      Darkness.astronomical => 'Astronomical dark',
      Darkness.nautical => 'Nautical twilight',
      Darkness.civil => 'Civil twilight',
      Darkness.bright => 'Bright night',
      Darkness.polarDay => 'Polar day',
    },
    moonSummary: (bool waxing, int pct) =>
        waxing ? 'Waxing $pct%' : 'Waning $pct%',
    bortleLabel: (int b) => 'Bortle $b',
  );

  /// Traditional Chinese fallback labels for pure-Dart unit tests.
  static final ExportLabels zhTw = ExportLabels(
    appTitle: '觀星手帖',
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
    suitabilitySummary: (NightSuitability rating, int score) {
      final String label = switch (rating) {
        NightSuitability.excellent => '極佳',
        NightSuitability.good => '良好',
        NightSuitability.fair => '普通',
        NightSuitability.poor => '偏弱',
        NightSuitability.daylight => '極晝',
      };
      return '$label ($score/100)';
    },
    darknessLabel: (Darkness d) => switch (d) {
      Darkness.astronomical => '天文黑夜',
      Darkness.nautical => '航海暮光',
      Darkness.civil => '民用暮光',
      Darkness.bright => '白夜',
      Darkness.polarDay => '極晝',
    },
    moonSummary: (bool waxing, int pct) => waxing ? '漸盈 $pct%' : '漸虧 $pct%',
    bortleLabel: (int b) => 'Bortle $b 級',
  );
}

/// One target row ready for CSV and PDF output.
class ExportTargetRow {
  const ExportTargetRow({
    required this.designation,
    required this.name,
    required this.objectType,
    required this.magnitude,
    required this.raJ2000,
    required this.decJ2000,
    required this.bestTime,
    required this.altitudeDeg,
    required this.azimuthDeg,
    required this.compass,
    required this.peakAltitudeDeg,
    required this.score,
    this.scheduleOrder,
    this.secondaryDesignation,
    this.alternateName,
    this.constellation,
    this.surfaceBrightness,
    this.angularSize,
    this.scheduledWindow,
    this.peakTime,
    this.airmass,
    this.visibleWindows,
    this.limitingFactor,
    this.note,
  });

  /// 1-based observing sequence number if scheduled, otherwise `null`.
  final int? scheduleOrder;
  final String designation;
  final String? secondaryDesignation;
  final String name;
  final String? alternateName;
  final String objectType;
  final String? constellation;
  final double magnitude;
  final double? surfaceBrightness;
  final String? angularSize;
  final String raJ2000;
  final String decJ2000;
  final String? scheduledWindow;
  final String bestTime;
  final double altitudeDeg;
  final double azimuthDeg;
  final String compass;
  final double peakAltitudeDeg;
  final String? peakTime;
  final double? airmass;
  final int score;
  final String? visibleWindows;
  final String? limitingFactor;
  final String? note;

  bool get isScheduled => scheduleOrder != null;
}

/// Complete, immutable snapshot of an observing sheet to export.
class ObservingSheetData {
  const ObservingSheetData({
    required this.plan,
    required this.equipmentLabel,
    required this.scopeLabel,
    required this.labels,
    required this.rows,
    required this.generatedAtUtc,
  });

  /// Helper for pure-Dart callers and tests to build [ObservingSheetData]
  /// directly from a [TonightPlan] without Flutter localization objects.
  factory ObservingSheetData.fromPlan({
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
        _buildRow(t, tz, preferChinese: preferChinese),
    ];
    return ObservingSheetData(
      plan: plan,
      equipmentLabel: equipmentLabel,
      scopeLabel: scopeLabel,
      labels: labels,
      rows: rows,
      generatedAtUtc: (generatedAtUtc ?? DateTime.now()).toUtc(),
    );
  }

  final TonightPlan plan;
  final String equipmentLabel;
  final String scopeLabel;
  final ExportLabels labels;
  final List<ExportTargetRow> rows;
  final DateTime generatedAtUtc;

  /// Scheduled rows in observing sequence order.
  List<ExportTargetRow> get scheduledRows {
    final List<ExportTargetRow> scheduled =
        <ExportTargetRow>[
          for (final ExportTargetRow r in rows)
            if (r.isScheduled) r,
        ]..sort(
          (ExportTargetRow a, ExportTargetRow b) =>
              a.scheduleOrder!.compareTo(b.scheduleOrder!),
        );
    return scheduled;
  }

  static ExportTargetRow _buildRow(
    PlannedTarget t,
    String timeZoneId, {
    required bool preferChinese,
  }) {
    final CatalogCandidate c = t.candidate;
    final String name = _plainDisplayName(c, preferChinese: preferChinese);
    final String? altName = _plainAlternateName(
      c,
      preferChinese: preferChinese,
    );
    final String? scheduledWindow = t.scheduled == null
        ? null
        : '${_localClock(t.scheduled!.start, timeZoneId)}–'
              '${_localClock(t.scheduled!.end, timeZoneId)}';
    final String? visibleWindows = t.visibleSpans.isEmpty
        ? null
        : t.visibleSpans
              .map(
                (s) =>
                    '${_localClock(s.start, timeZoneId)}–'
                    '${_localClock(s.end, timeZoneId)}',
              )
              .join('; ');
    return ExportTargetRow(
      scheduleOrder: t.scheduleIndex == null ? null : t.scheduleIndex! + 1,
      designation: c.designation,
      secondaryDesignation: c.secondaryDesignation,
      name: name,
      alternateName: altName,
      objectType: _plainObjectType(c, preferChinese: preferChinese),
      constellation: c.constellation,
      magnitude: t.magnitude,
      surfaceBrightness: t.surfaceBrightness,
      angularSize: _plainAngularSize(c.photometry),
      raJ2000: formatRaAscii(t.raHours),
      decJ2000: formatDec(t.decDeg),
      scheduledWindow: scheduledWindow,
      bestTime: _localClock(t.bestTime, timeZoneId),
      altitudeDeg: t.effectivePosition.altitudeDeg,
      azimuthDeg: t.effectivePosition.azimuthDeg,
      compass: _plainCompass(t.compassDirection, preferChinese: preferChinese),
      peakAltitudeDeg: t.peakAltitudeDeg,
      peakTime: t.peakTime == null
          ? null
          : _localClock(t.peakTime!, timeZoneId),
      airmass: t.bestAirmass,
      score: t.bestScore.round(),
      visibleWindows: visibleWindows,
      limitingFactor: _plainLimitingFactor(
        t.bestLimitingFactor,
        preferChinese: preferChinese,
      ),
    );
  }

  static String _localClock(DateTime utc, String timeZoneId) {
    final DateTime t = utc.toUtc();
    final DateTime local = t.add(TimeZoneRules.offsetAt(timeZoneId, t));
    final String hh = local.hour.toString().padLeft(2, '0');
    final String mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String formatRaAscii(double hours) {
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

  static String formatDec(double degrees) {
    final String sign = degrees < 0 ? '-' : '+';
    final int arcsec = (degrees.abs() * 3600).round();
    final int d = arcsec ~/ 3600;
    final int m = (arcsec % 3600) ~/ 60;
    final int s = arcsec % 60;
    return '$sign${d.toString().padLeft(2, '0')}° '
        '${m.toString().padLeft(2, '0')}′ '
        '${s.toString().padLeft(2, '0')}″';
  }

  static String _plainDisplayName(
    CatalogCandidate c, {
    required bool preferChinese,
  }) {
    if (c.solarSystemBody != null) {
      return _plainBodyName(c.solarSystemBody!, preferChinese: preferChinese);
    }
    if (preferChinese && c.chineseName != null && c.chineseName!.isNotEmpty) {
      return c.chineseName!;
    }
    if (c.englishName != null && c.englishName!.isNotEmpty) {
      return c.englishName!;
    }
    if (c.chineseName != null && c.chineseName!.isNotEmpty) {
      return c.chineseName!;
    }
    return c.designation;
  }

  static String? _plainAlternateName(
    CatalogCandidate c, {
    required bool preferChinese,
  }) {
    if (c.solarSystemBody != null) {
      return null;
    }
    final String? en = c.englishName?.trim();
    final String? zh = c.chineseName?.trim();
    if (en == null || en.isEmpty || zh == null || zh.isEmpty || en == zh) {
      return null;
    }
    return preferChinese ? en : zh;
  }

  static String _plainBodyName(Body body, {required bool preferChinese}) {
    if (preferChinese) {
      return switch (body) {
        Body.sun => '太陽',
        Body.moon => '月球',
        Body.mercury => '水星',
        Body.venus => '金星',
        Body.mars => '火星',
        Body.jupiter => '木星',
        Body.saturn => '土星',
        Body.uranus => '天王星',
        Body.neptune => '海王星',
        Body.pluto => '冥王星',
      };
    }
    return switch (body) {
      Body.sun => 'Sun',
      Body.moon => 'Moon',
      Body.mercury => 'Mercury',
      Body.venus => 'Venus',
      Body.mars => 'Mars',
      Body.jupiter => 'Jupiter',
      Body.saturn => 'Saturn',
      Body.uranus => 'Uranus',
      Body.neptune => 'Neptune',
      Body.pluto => 'Pluto',
    };
  }

  static String _plainObjectType(
    CatalogCandidate c, {
    required bool preferChinese,
  }) {
    if (c.solarSystemBody == Body.moon) {
      return preferChinese ? '月球' : 'Moon';
    }
    if (c.solarSystemBody != null) {
      return preferChinese ? '行星' : 'Planet';
    }
    if (preferChinese) {
      return switch (c.category) {
        TargetCategory.planet => '行星',
        TargetCategory.galaxy => '星系',
        TargetCategory.nebula => '星雲',
        TargetCategory.cluster => '星團',
        TargetCategory.star => '恆星',
      };
    }
    return switch (c.category) {
      TargetCategory.planet => 'Planet',
      TargetCategory.galaxy => 'Galaxy',
      TargetCategory.nebula => 'Nebula',
      TargetCategory.cluster => 'Cluster',
      TargetCategory.star => 'Star',
    };
  }

  static String? _plainAngularSize(TargetPhotometry? p) {
    if (p == null || !p.isExtended || p.majorArcmin == null) {
      return null;
    }
    String fmt(double arcmin) {
      if (arcmin >= 60) {
        return '${(arcmin / 60).toStringAsFixed(1)}°';
      }
      if (arcmin >= 10) {
        return '${arcmin.round()}′';
      }
      return '${arcmin.toStringAsFixed(1)}′';
    }

    final double maj = p.majorArcmin!;
    final double? min = p.minorArcmin;
    if (min != null && (maj - min).abs() >= 0.1) {
      return '${fmt(maj)} × ${fmt(min)}';
    }
    return fmt(maj);
  }

  static String _plainCompass(
    CompassDirection d, {
    required bool preferChinese,
  }) {
    if (preferChinese) {
      return switch (d) {
        CompassDirection.n => '北',
        CompassDirection.ne => '東北',
        CompassDirection.e => '東',
        CompassDirection.se => '東南',
        CompassDirection.s => '南',
        CompassDirection.sw => '西南',
        CompassDirection.w => '西',
        CompassDirection.nw => '西北',
      };
    }
    return switch (d) {
      CompassDirection.n => 'N',
      CompassDirection.ne => 'NE',
      CompassDirection.e => 'E',
      CompassDirection.se => 'SE',
      CompassDirection.s => 'S',
      CompassDirection.sw => 'SW',
      CompassDirection.w => 'W',
      CompassDirection.nw => 'NW',
    };
  }

  static String? _plainLimitingFactor(
    LimitingFactor f, {
    required bool preferChinese,
  }) => switch (f) {
    LimitingFactor.none => null,
    LimitingFactor.altitude => preferChinese ? '仰角偏低' : 'Low altitude',
    LimitingFactor.twilight => preferChinese ? '暮光影響' : 'Twilight',
    LimitingFactor.moonlight => preferChinese ? '月光干擾' : 'Moonlight',
    LimitingFactor.skyBrightness => preferChinese ? '光害較重' : 'Light pollution',
    LimitingFactor.aperture => preferChinese ? '口徑限制' : 'Aperture limit',
    LimitingFactor.weather => preferChinese ? '天氣受限' : 'Weather',
  };
}

/// Safe filename generation and sanitization for exported observing sheets.
abstract final class ExportFileNamer {
  static final RegExp _invalidChars = RegExp(r'[<>:"/\\|?*\x00-\x1F]');
  static final RegExp _multiSpace = RegExp(r'\s+');
  static final RegExp _multiUnderscore = RegExp(r'_+');

  /// Suggests a descriptive, cross-platform filename such as
  /// `star-note_2026-12-14_Taipei.csv`.
  static String suggest(TonightPlan plan, ExportFormat format) {
    final String date = plan.eveningDate.iso;
    final String sitePart = sanitizeSegment(plan.site.name);
    final String stem = sitePart.isEmpty
        ? 'star-note_$date'
        : 'star-note_${date}_$sitePart';
    return '$stem.${format.extension}';
  }

  /// Replaces or strips characters disallowed on Windows/Android filesystems.
  static String sanitizeSegment(String input, {int maxLength = 36}) {
    String cleaned = input
        .trim()
        .replaceAll(_invalidChars, '_')
        .replaceAll(_multiSpace, '_')
        .replaceAll(_multiUnderscore, '_');
    // Trim leading/trailing dots, spaces, and underscores (Windows forbids
    // trailing dots/spaces in file names).
    cleaned = cleaned.replaceAll(RegExp(r'^[._]+|[._]+$'), '');
    if (cleaned.length > maxLength) {
      cleaned = cleaned
          .substring(0, maxLength)
          .replaceAll(RegExp(r'[._]+$'), '');
    }
    return cleaned;
  }

  /// Ensures [rawFileName] is a safe base filename ending with
  /// `.<format.extension>`. Returns `null` if no usable name remains.
  static String? normalizeFileName(String rawFileName, ExportFormat format) {
    String trimmed = rawFileName.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    // Strip any path separators so callers cannot escape the target folder via
    // the filename field.
    trimmed = trimmed.replaceAll(RegExp(r'[/\\]'), '_');
    final String ext = '.${format.extension}';
    if (trimmed.toLowerCase().endsWith(ext)) {
      trimmed = trimmed.substring(0, trimmed.length - ext.length);
    } else if (trimmed.toLowerCase().endsWith('.csv') ||
        trimmed.toLowerCase().endsWith('.pdf')) {
      trimmed = trimmed.substring(0, trimmed.length - 4);
    }
    final String safeStem = sanitizeSegment(trimmed, maxLength: 80);
    if (safeStem.isEmpty) {
      return null;
    }
    return '$safeStem$ext';
  }
}
