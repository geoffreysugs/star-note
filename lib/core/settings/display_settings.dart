import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../ui/theme/palette.dart';

/// Text sizing presets for desk planning and eyepiece observing.
enum TextSizeMode {
  /// Default type scale (100%); leaves the platform text scaler untouched.
  standard(1.0, 100),

  /// Large observing text (125%); easier to read in the dark or at arm's length.
  large(1.25, 125),

  /// Extra-large observing text (145%); highest legibility without reading glasses.
  extraLarge(1.45, 145);

  const TextSizeMode(this.scaleFactor, this.percent);

  /// Linear multiplier applied on top of the system text scale.
  final double scaleFactor;

  /// Human-readable percentage (100, 125, 145).
  final int percent;

  /// Whether a larger-than-standard observing text mode is active.
  bool get isLarge => this != TextSizeMode.standard;

  /// Upper bound on combined (system × in-app) linear text scaling so layouts
  /// remain legible without clipping.
  static const double maxEffectiveScale = 2.0;

  /// Composes this preset with the platform's [base] text scaler.
  ///
  /// [standard] returns [base] verbatim so system accessibility preferences
  /// and default rendering are never altered.
  TextScaler resolveTextScaler(TextScaler base) {
    if (this == TextSizeMode.standard) {
      return base;
    }
    const double referencePx = 14.0;
    final double baseScale = base.scale(referencePx) / referencePx;
    final double combined = (baseScale * scaleFactor).clamp(
      1.0,
      maxEffectiveScale,
    );
    return TextScaler.linear(combined);
  }

  static TextSizeMode? tryParse(String? raw) => switch (raw) {
    'standard' => TextSizeMode.standard,
    'large' => TextSizeMode.large,
    'extraLarge' => TextSizeMode.extraLarge,
    _ => null,
  };
}

/// Persisted display preferences: appearance (night / day / red-light),
/// adjustable red-light brightness, and large-text observing mode.
@immutable
class DisplaySettings {
  const DisplaySettings({
    this.appearance = Appearance.night,
    double redBrightness = Palette.maxRedBrightness,
    this.textSize = TextSizeMode.standard,
    Appearance lastNonRedAppearance = Appearance.night,
    this.weatherForecastEnabled = true,
  }) : redBrightness = redBrightness < Palette.minRedBrightness
           ? Palette.minRedBrightness
           : (redBrightness > Palette.maxRedBrightness
                 ? Palette.maxRedBrightness
                 : redBrightness),
       lastNonRedAppearance = lastNonRedAppearance == Appearance.red
           ? Appearance.night
           : lastNonRedAppearance;

  static const int schemaVersion = 1;

  /// Active appearance.
  final Appearance appearance;

  /// Red-light output brightness in `[Palette.minRedBrightness, 1.0]`.
  ///
  /// Preserved even when switching away from red-light mode so returning to
  /// red-light restores the observer's preferred dimming level.
  final double redBrightness;

  /// Observing text size preset.
  final TextSizeMode textSize;

  /// Last non-red appearance (`night` or `day`), restored when leaving
  /// red-light mode via the quick toggle.
  final Appearance lastNonRedAppearance;

  /// Whether the app fetches Open-Meteo weather forecasts for the active site
  /// using coordinates rounded to 0.01° (~1 km).
  final bool weatherForecastEnabled;

  /// Whether red-light mode is currently active.
  bool get isRedLight => appearance == Appearance.red;

  /// Whether large or extra-large text mode is currently active.
  bool get isLargeText => textSize.isLarge;

  /// Red-light brightness as a rounded integer percentage (35..100).
  int get redBrightnessPercent => (redBrightness * 100).round();

  /// Returns a copy with [next] selected as the active appearance, remembering
  /// the previous non-red appearance when entering red-light mode.
  DisplaySettings withAppearance(Appearance next) => DisplaySettings(
    appearance: next,
    redBrightness: redBrightness,
    textSize: textSize,
    lastNonRedAppearance: next == Appearance.red
        ? (appearance == Appearance.red ? lastNonRedAppearance : appearance)
        : next,
    weatherForecastEnabled: weatherForecastEnabled,
  );

  /// Toggles red-light mode on or off, restoring [lastNonRedAppearance] on exit.
  DisplaySettings toggleRedLight() =>
      withAppearance(isRedLight ? lastNonRedAppearance : Appearance.red);

  /// Returns a copy with [brightness] clamped to valid red-light bounds.
  DisplaySettings withRedBrightness(double brightness) {
    final double safe = brightness.isFinite
        ? brightness.clamp(Palette.minRedBrightness, Palette.maxRedBrightness)
        : Palette.maxRedBrightness;
    // Snap to 1% increments so persisted JSON stays tidy.
    final double rounded = (safe * 100).round() / 100.0;
    return DisplaySettings(
      appearance: appearance,
      redBrightness: rounded,
      textSize: textSize,
      lastNonRedAppearance: lastNonRedAppearance,
      weatherForecastEnabled: weatherForecastEnabled,
    );
  }

  /// Returns a copy with [next] text size.
  DisplaySettings withTextSize(TextSizeMode next) => DisplaySettings(
    appearance: appearance,
    redBrightness: redBrightness,
    textSize: next,
    lastNonRedAppearance: lastNonRedAppearance,
    weatherForecastEnabled: weatherForecastEnabled,
  );

  /// Returns a copy with [enabled] controlling Open-Meteo weather fetches.
  DisplaySettings withWeatherForecastEnabled(bool enabled) => DisplaySettings(
    appearance: appearance,
    redBrightness: redBrightness,
    textSize: textSize,
    lastNonRedAppearance: lastNonRedAppearance,
    weatherForecastEnabled: enabled,
  );

  /// One-tap toggle between [TextSizeMode.standard] and [TextSizeMode.large].
  DisplaySettings toggleLargeText() =>
      withTextSize(isLargeText ? TextSizeMode.standard : TextSizeMode.large);

  Map<String, Object?> toJson() => <String, Object?>{
    'schemaVersion': schemaVersion,
    'appearance': appearance.name,
    'redBrightness': redBrightness,
    'textSize': textSize.name,
    'lastNonRedAppearance': lastNonRedAppearance.name,
    'weatherForecastEnabled': weatherForecastEnabled,
  };

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());

  static DisplaySettings parse(String source) {
    final Object? decoded = jsonDecode(source);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException(
        'Display settings root must be a JSON object',
      );
    }
    return fromJson(decoded);
  }

  static DisplaySettings fromJson(Map<String, Object?> json) {
    final Object? rawVersion = json['schemaVersion'];
    if (rawVersion != null && rawVersion is! int) {
      throw const FormatException('schemaVersion must be an integer');
    }
    final Appearance appearance =
        _tryParseAppearance(json['appearance']) ?? Appearance.night;
    final Appearance lastNonRed =
        _tryParseAppearance(json['lastNonRedAppearance']) ??
        (appearance == Appearance.red ? Appearance.night : appearance);
    final Object? rawBrightness = json['redBrightness'];
    double brightness = Palette.maxRedBrightness;
    if (rawBrightness is num && rawBrightness.isFinite) {
      brightness = rawBrightness.toDouble();
    }
    final TextSizeMode textSize =
        TextSizeMode.tryParse(
          json['textSize'] is String ? json['textSize']! as String : null,
        ) ??
        TextSizeMode.standard;
    final bool weatherForecastEnabled = json['weatherForecastEnabled'] is bool
        ? json['weatherForecastEnabled']! as bool
        : true;
    return DisplaySettings(
      appearance: appearance,
      redBrightness: brightness,
      textSize: textSize,
      lastNonRedAppearance: lastNonRed,
      weatherForecastEnabled: weatherForecastEnabled,
    );
  }

  static Appearance? _tryParseAppearance(Object? raw) => switch (raw) {
    'night' => Appearance.night,
    'day' => Appearance.day,
    'red' => Appearance.red,
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is DisplaySettings &&
      other.appearance == appearance &&
      other.redBrightness == redBrightness &&
      other.textSize == textSize &&
      other.lastNonRedAppearance == lastNonRedAppearance &&
      other.weatherForecastEnabled == weatherForecastEnabled;

  @override
  int get hashCode => Object.hash(
    appearance,
    redBrightness,
    textSize,
    lastNonRedAppearance,
    weatherForecastEnabled,
  );

  @override
  String toString() =>
      'DisplaySettings(appearance: $appearance, '
      'redBrightness: $redBrightness, textSize: $textSize, '
      'weatherForecastEnabled: $weatherForecastEnabled)';
}
