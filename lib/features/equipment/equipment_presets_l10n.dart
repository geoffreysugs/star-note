import '../../core/equipment/equipment_presets.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/sky/observability.dart';
import '../../l10n/generated/app_localizations.dart';

/// Localised labels and concise optical figure strings for equipment UI.
abstract final class EquipmentFormat {
  static String opticsKind(OpticsKind kind, AppLocalizations l10n) =>
      switch (kind) {
        OpticsKind.nakedEye => l10n.opticsNakedEye,
        OpticsKind.binoculars => l10n.opticsBinoculars,
        OpticsKind.telescope => l10n.opticsTelescope,
      };

  static String filter(ObservingFilter f, AppLocalizations l10n) => switch (f) {
    ObservingFilter.solarWhiteLight => l10n.filterSolarWhiteLight,
    ObservingFilter.solarHAlpha => l10n.filterSolarHAlpha,
    ObservingFilter.solarCaK => l10n.filterSolarCaK,
    ObservingFilter.lightPollution => l10n.filterLightPollution,
    ObservingFilter.uhc => l10n.filterUhc,
    ObservingFilter.oiii => l10n.filterOiii,
    ObservingFilter.dualBand => l10n.filterDualBand,
    ObservingFilter.hAlpha => l10n.filterHAlpha,
    ObservingFilter.sII => l10n.filterSii,
  };

  static String spectrograph(SpectrographKind kind, AppLocalizations l10n) =>
      switch (kind) {
        SpectrographKind.none => l10n.spectrographNone,
        SpectrographKind.transmissionGrating => l10n.spectrographGrating,
        SpectrographKind.highResSpectrograph => l10n.spectrographHighRes,
      };

  static String experience(ExperienceLevel level, AppLocalizations l10n) =>
      switch (level) {
        ExperienceLevel.beginner => l10n.experienceBeginner,
        ExperienceLevel.advanced => l10n.experienceAdvanced,
      };

  static String presetName(EquipmentPreset preset, AppLocalizations l10n) =>
      switch (preset.id) {
        'naked_eye' => l10n.presetNakedEye,
        'bino_7x50' => l10n.presetBino7x50,
        'bino_10x50' => l10n.presetBino10x50,
        'refractor_70_700' => l10n.presetRefractor70,
        'refractor_80_480_ed' => l10n.presetRefractor80Ed,
        'refractor_102_714_ed' => l10n.presetRefractor102Ed,
        'newtonian_130_650' => l10n.presetNewtonian130,
        'dobsonian_150_1200' => l10n.presetDobsonian150,
        'dobsonian_200_1200' => l10n.presetDobsonian200,
        'sct_203_2032' => l10n.presetSct203,
        'dobsonian_254_1200' => l10n.presetDobsonian254,
        'smart_50_250' => l10n.presetSmart50,
        _ => preset.id,
      };

  /// Compact figure string for a profile row (e.g. `200 mm  f/6.0  +6.9 mag`).
  static String profileFigures(EquipmentProfile profile) {
    final List<String> parts = <String>[];
    switch (profile.opticsKind) {
      case OpticsKind.nakedEye:
        parts.add('7 mm');
        parts.add('1×');
      case OpticsKind.binoculars:
        parts.add(
          '${_trim(profile.magnification!)}×${_trim(profile.apertureMm!)}',
        );
      case OpticsKind.telescope:
        parts.add('${_trim(profile.apertureMm!)} mm');
        if (profile.focalLengthMm != null) {
          parts.add('${_trim(profile.focalLengthMm!)} mm');
        }
        final double? fr = profile.focalRatio;
        if (fr != null) {
          parts.add('f/${fr.toStringAsFixed(1)}');
        }
    }
    final double gain = profile.toInstrument().pointGainMag;
    parts.add('${gain >= 0 ? '+' : '−'}${gain.abs().toStringAsFixed(1)} mag');
    return parts.join('  ');
  }

  /// Compact figure string for a preset row.
  static String presetFigures(EquipmentPreset preset) {
    final List<String> parts = <String>[];
    switch (preset.opticsKind) {
      case OpticsKind.nakedEye:
        parts.add('7 mm');
        parts.add('1×');
      case OpticsKind.binoculars:
        parts.add(
          '${_trim(preset.magnification!)}×${_trim(preset.apertureMm!)}',
        );
      case OpticsKind.telescope:
        parts.add('${_trim(preset.apertureMm!)} mm');
        if (preset.focalLengthMm != null) {
          parts.add('${_trim(preset.focalLengthMm!)} mm');
          final double fr = preset.focalLengthMm! / preset.apertureMm!;
          parts.add('f/${fr.toStringAsFixed(1)}');
        }
    }
    final Instrument inst = preset.toInstrument();
    final double gain = inst.pointGainMag;
    parts.add('${gain >= 0 ? '+' : '−'}${gain.abs().toStringAsFixed(1)} mag');
    return parts.join('  ');
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
}
