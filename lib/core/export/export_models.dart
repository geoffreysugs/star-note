// Data models, localized label bundle, and filename helpers for exporting
// Tonight's observing list and schedule to CSV and printable PDF.

import 'dart:io';

import '../astro/night.dart';
import '../plan/tonight_plan.dart';

/// Supported observing-list export and share file formats.
enum ExportFormat {
  csv('csv'),
  pdf('pdf'),
  json('json'),
  stellarium('sol'),
  skysafari('skylist'),
  ninaJson('json');

  const ExportFormat(this.extension);

  /// Lowercase file extension without leading dot.
  final String extension;
}

/// Language-independent coarse astronomical object kind for external
/// observing-list exporters (SkySafari `ObjectID`, Stellarium `type`).
enum ExportObjectKind {
  /// Planets, Moon, Sun, comets, and minor planets.
  solarSystem,

  /// Field stars, double stars, variable stars, and spectral stars.
  star,

  /// Deep-sky objects (galaxies, nebulae, planetary nebulae, star clusters).
  deepSky;

  /// Derives the coarse object kind from a [CatalogCandidate] without
  /// inspecting localized display strings.
  static ExportObjectKind fromCandidate(CatalogCandidate candidate) {
    if (candidate.solarSystemBody != null ||
        candidate.category == TargetCategory.planet ||
        candidate.category == TargetCategory.minorBody) {
      return ExportObjectKind.solarSystem;
    }
    if (candidate.category == TargetCategory.star ||
        candidate.category == TargetCategory.doubleStar ||
        candidate.category == TargetCategory.variableStar) {
      return ExportObjectKind.star;
    }
    return ExportObjectKind.deepSky;
  }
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
    required this.colRaDeg,
    required this.colDecDeg,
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
  final String colRaDeg;
  final String colDecDeg;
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
    this.kind,
    this.raDeg,
    this.decDeg,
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

  /// Language-independent object kind used by external format exporters.
  final ExportObjectKind? kind;
  final String? constellation;
  final double magnitude;
  final double? surfaceBrightness;
  final String? angularSize;
  final String raJ2000;
  final String decJ2000;
  final double? raDeg;
  final double? decDeg;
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
    } else if (const <String>[
      '.csv',
      '.pdf',
      '.json',
      '.sol',
      '.skylist',
    ].any((String known) => trimmed.toLowerCase().endsWith(known))) {
      final int dot = trimmed.lastIndexOf('.');
      trimmed = trimmed.substring(0, dot);
    }
    final String safeStem = sanitizeSegment(trimmed, maxLength: 80);
    if (safeStem.isEmpty) {
      return null;
    }
    return '$safeStem$ext';
  }

  /// Returns a non-colliding filename using [exists] (pure helper for tests).
  ///
  /// If [fileName] does not exist, returns [fileName] unchanged. Otherwise
  /// appends `_2`, `_3`, ... before the file extension until an unused name is
  /// found.
  static String uniqueFileName(
    String fileName,
    bool Function(String candidate) exists,
  ) {
    if (!exists(fileName)) {
      return fileName;
    }
    final int dot = fileName.lastIndexOf('.');
    final String stem = dot > 0 ? fileName.substring(0, dot) : fileName;
    final String ext = dot > 0 ? fileName.substring(dot) : '';
    int suffix = 2;
    while (true) {
      final String candidate = '${stem}_$suffix$ext';
      if (!exists(candidate)) {
        return candidate;
      }
      suffix++;
    }
  }

  /// Returns a filename inside [dir] that does not collide with an existing
  /// file on disk.
  static String uniqueName(Directory dir, String fileName) {
    final String sep = Platform.pathSeparator;
    final String base = dir.path.endsWith(sep)
        ? dir.path.substring(0, dir.path.length - 1)
        : dir.path;
    return uniqueFileName(
      fileName,
      (String candidate) => File('$base$sep$candidate').existsSync(),
    );
  }
}
