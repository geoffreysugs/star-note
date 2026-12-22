import 'package:flutter/widgets.dart' show Locale;

import '../../core/astro/types.dart' show Body;
import '../../core/spectrum/spectral_catalog.dart';
import '../../core/spectrum/spectral_limits.dart';
import '../../core/spectrum/spectral_lines.dart';
import '../../l10n/generated/app_localizations.dart';
import '../tonight/tonight_format.dart';

/// Localised formatting and observatory-notebook copy helpers for the
/// spectroscopy module.
abstract final class SpectrumFormat {
  /// Primary human-readable name for [target] in [locale].
  static String displayName(SpectralTargetSpec target, Locale locale) {
    final Body? body = target.body;
    if (body != null) {
      return TonightFormat.bodyName(body, lookupAppLocalizations(locale));
    }
    final bool preferZh = locale.languageCode == 'zh';
    if (preferZh &&
        target.chineseName != null &&
        target.chineseName!.isNotEmpty) {
      return target.chineseName!;
    }
    if (target.englishName != null && target.englishName!.isNotEmpty) {
      return target.englishName!;
    }
    if (target.chineseName != null && target.chineseName!.isNotEmpty) {
      return target.chineseName!;
    }
    return target.designation;
  }

  /// Secondary name shown on the detail page when both Chinese and English
  /// names are present, or `null` when redundant.
  static String? alternateName(SpectralTargetSpec target, Locale locale) {
    final String primary = displayName(target, locale);
    final bool preferZh = locale.languageCode == 'zh';
    final String? other = preferZh ? target.englishName : target.chineseName;
    if (other == null || other.isEmpty || other == primary) {
      return null;
    }
    return other;
  }

  /// Concise label for a [SpectralTargetCategory].
  static String categoryLabel(
    SpectralTargetCategory category,
    AppLocalizations l10n,
  ) => switch (category) {
    SpectralTargetCategory.obafgkmTour => l10n.spectrumCategoryTour,
    SpectralTargetCategory.beStar => l10n.spectrumCategoryBeStar,
    SpectralTargetCategory.carbonStar => l10n.spectrumCategoryCarbonStar,
    SpectralTargetCategory.wolfRayet => l10n.spectrumCategoryWolfRayet,
    SpectralTargetCategory.mTypeStar => l10n.spectrumCategoryMType,
    SpectralTargetCategory.planetaryNebula =>
      l10n.spectrumCategoryPlanetaryNebula,
    SpectralTargetCategory.hiiRegion => l10n.spectrumCategoryHiiRegion,
    SpectralTargetCategory.planet => l10n.spectrumCategoryPlanet,
    SpectralTargetCategory.moonlight => l10n.spectrumCategoryMoonlight,
  };

  /// Concise label for a [SpectralLineKind].
  static String lineKindLabel(SpectralLineKind kind, AppLocalizations l10n) =>
      switch (kind) {
        SpectralLineKind.absorption => l10n.spectrumChartLegendAbsorption,
        SpectralLineKind.emission => l10n.spectrumChartLegendEmission,
        SpectralLineKind.molecularBand => l10n.spectrumChartLegendBand,
        SpectralLineKind.pCygni => l10n.spectrumChartLegendPCygni,
      };

  /// Resolving-power text (`100` or `1000+`) for [limits].
  static String resolvingPowerText(SpectralLimits limits) =>
      limits.approximateResolvingPower >= 1000 ? '1000+' : '100';

  /// Compact key-lines summary joined by middle dots (e.g. `Hα · Hβ · He I`),
  /// deduplicating repeated molecular band labels like `TiO`.
  static String keyLinesSummary(
    List<SpectralLine> lines, {
    int maxItems = 4,
    bool includeHighRes = true,
  }) {
    final List<String> labels = <String>[];
    for (final SpectralLine line in lines) {
      if (!includeHighRes && line.requiresHighRes) {
        continue;
      }
      if (!labels.contains(line.label)) {
        labels.add(line.label);
        if (labels.length >= maxItems) {
          break;
        }
      }
    }
    if (labels.isEmpty) {
      for (final SpectralLine line in lines) {
        if (!labels.contains(line.label)) {
          labels.add(line.label);
          if (labels.length >= maxItems) {
            break;
          }
        }
      }
    }
    return labels.join(' · ');
  }

  /// Plain-language observing note for [target], matching DESIGN.md tone.
  static String observingNote(
    SpectralTargetSpec target,
    AppLocalizations l10n,
  ) {
    final bool isPCygni = target.keyLines.any(
      (SpectralLine l) => l.kind == SpectralLineKind.pCygni,
    );
    if (isPCygni) {
      return l10n.spectrumNotePCygni;
    }
    return switch (target.category) {
      SpectralTargetCategory.obafgkmTour => switch (target.spectralClass) {
        SpectralClass.o => l10n.spectrumNoteClassO,
        SpectralClass.b => l10n.spectrumNoteClassB,
        SpectralClass.a => l10n.spectrumNoteClassA,
        SpectralClass.f => l10n.spectrumNoteClassF,
        SpectralClass.g => l10n.spectrumNoteClassG,
        SpectralClass.k => l10n.spectrumNoteClassK,
        SpectralClass.m => l10n.spectrumNoteClassM,
        null => l10n.spectrumNoteClassA,
      },
      SpectralTargetCategory.beStar => l10n.spectrumNoteBeStar,
      SpectralTargetCategory.carbonStar => l10n.spectrumNoteCarbonStar,
      SpectralTargetCategory.wolfRayet => l10n.spectrumNoteWolfRayet,
      SpectralTargetCategory.mTypeStar => l10n.spectrumNoteClassM,
      SpectralTargetCategory.planetaryNebula =>
        l10n.spectrumNotePlanetaryNebula,
      SpectralTargetCategory.hiiRegion => l10n.spectrumNoteHiiRegion,
      SpectralTargetCategory.planet =>
        target.body == Body.uranus || target.body == Body.neptune
            ? l10n.spectrumNoteIceGiant
            : l10n.spectrumNoteGasGiant,
      SpectralTargetCategory.moonlight => l10n.spectrumNoteMoonlight,
    };
  }

  /// Formats a visual magnitude as `V 2.1` or `V −0.1`.
  static String magnitude(double mag) {
    final String sign = mag < 0 ? '−' : '';
    return 'V $sign${mag.abs().toStringAsFixed(1)}';
  }

  /// Formats a signed magnitude margin (e.g. `+3.4 mag` or `−0.5 mag`).
  static String signedMargin(double margin) {
    final String sign = margin >= 0 ? '+' : '−';
    return '$sign${margin.abs().toStringAsFixed(1)} mag';
  }

  /// Formats angular size in arcminutes for nebulae (e.g. `1.4′`).
  static String sizeArcmin(double arcmin) {
    if (arcmin >= 10) {
      return '${arcmin.toStringAsFixed(0)}′';
    }
    return '${arcmin.toStringAsFixed(1)}′';
  }

  /// Formats wavelength in nm with 1 decimal place (e.g. `656.3`).
  static String wavelength(double nm) => nm.toStringAsFixed(1);

  /// Formats an apparent altitude as whole degrees (e.g. `48°`).
  static String altitude(double degrees) => '${degrees.round()}°';
}
