import 'package:material_ui/material_ui.dart';

/// The three appearances described in docs/design/DESIGN.md.
enum Appearance {
  /// Default: warm ink on near-black, one brass accent.
  night,

  /// Paper: for planning at a desk in daylight.
  day,

  /// Red light: preserves dark adaptation at the eyepiece. Only red pixels.
  red,
}

/// Colour tokens. Every colour in the UI must come from one of these fields;
/// nothing else in the app defines a colour literal.
@immutable
class Palette {
  const Palette({
    required this.background,
    required this.surface,
    required this.rule,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.signal,
    required this.good,
    required this.brightness,
  });

  /// Page background.
  final Color background;

  /// Raised areas (panels, sheets). Separated from [background] by tone,
  /// not by shadow.
  final Color surface;

  /// Hairlines, grid lines, dividers.
  final Color rule;

  /// Primary text.
  final Color text;

  /// Secondary text, units, captions.
  final Color muted;

  /// The single accent (brass): selection, key figures, primary action.
  final Color accent;

  /// Text drawn on [accent].
  final Color onAccent;

  /// Warnings: solar safety, bad weather.
  final Color signal;

  /// Good conditions.
  final Color good;

  final Brightness brightness;

  static const Palette night = Palette(
    background: Color(0xFF0F1214),
    surface: Color(0xFF171B1E),
    rule: Color(0xFF2A3034),
    text: Color(0xFFD9D2C3),
    muted: Color(0xFF8A8579),
    accent: Color(0xFFC9A15B),
    onAccent: Color(0xFF0F1214),
    signal: Color(0xFFC8553D),
    good: Color(0xFF7E9F7A),
    brightness: Brightness.dark,
  );

  static const Palette day = Palette(
    background: Color(0xFFF3EEE3),
    surface: Color(0xFFEAE3D4),
    rule: Color(0xFFD4CBB8),
    text: Color(0xFF1E2124),
    muted: Color(0xFF5E5A52),
    accent: Color(0xFF7D5C24),
    onAccent: Color(0xFFF3EEE3),
    signal: Color(0xFFA8402B),
    good: Color(0xFF4E6B4A),
    brightness: Brightness.light,
  );

  /// Minimum red-light brightness fraction (35%). Keeps hairlines and secondary
  /// labels visible in total darkness while letting observers dim bright
  /// displays at dark-sky sites.
  static const double minRedBrightness = 0.35;

  /// Maximum red-light brightness fraction (100%).
  static const double maxRedBrightness = 1.0;

  /// Pure red ramp: every token has zero green and zero blue, so no
  /// non-red light ever leaves the screen. Hierarchy comes from brightness.
  static const Palette red = Palette(
    background: Color(0xFF000000),
    surface: Color(0xFF140000),
    rule: Color(0xFF3A0000),
    text: Color(0xFFF00000),
    muted: Color(0xFF8B0000),
    accent: Color(0xFFFF0000),
    onAccent: Color(0xFF000000),
    signal: Color(0xFFFF0000),
    good: Color(0xFFB00000),
    brightness: Brightness.dark,
  );

  /// Returns the pure-red palette scaled to [brightness] (clamped to
  /// `[minRedBrightness, maxRedBrightness]`). Green and blue remain strictly 0
  /// for every token.
  static Palette redScaled(double brightness) {
    final double factor = brightness.isFinite
        ? brightness.clamp(minRedBrightness, maxRedBrightness)
        : maxRedBrightness;
    if (factor >= maxRedBrightness) {
      return red;
    }
    Color scale(Color c) {
      final int r = (c.r * 255.0 * factor).round().clamp(0, 255);
      return Color.fromARGB(255, r, 0, 0);
    }

    return Palette(
      background: red.background,
      surface: scale(red.surface),
      rule: scale(red.rule),
      text: scale(red.text),
      muted: scale(red.muted),
      accent: scale(red.accent),
      onAccent: red.onAccent,
      signal: scale(red.signal),
      good: scale(red.good),
      brightness: Brightness.dark,
    );
  }

  static Palette of(
    Appearance appearance, {
    double redBrightness = maxRedBrightness,
  }) => switch (appearance) {
    Appearance.night => night,
    Appearance.day => day,
    Appearance.red => redScaled(redBrightness),
  };

  /// All tokens, for tests and audits.
  List<Color> get all => <Color>[
    background,
    surface,
    rule,
    text,
    muted,
    accent,
    onAccent,
    signal,
    good,
  ];
}
