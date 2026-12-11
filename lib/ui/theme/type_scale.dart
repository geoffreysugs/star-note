import 'package:material_ui/material_ui.dart';

/// Font families bundled under assets/fonts (see tool/fonts/build_fonts.py).
abstract final class Fonts {
  /// Display serif for headings and object names.
  static const String serif = 'Fraunces';

  /// Chinese display serif, used as the fallback of [serif].
  static const String serifCjk = 'Noto Serif TC';

  /// Interface and body text.
  static const String sans = 'IBM Plex Sans';

  /// Coordinates, times and every other figure that must line up.
  static const String mono = 'IBM Plex Mono';

  /// Chinese sans comes from the system (Microsoft JhengHei on Windows,
  /// Noto Sans CJK on Android) to keep the install small.
  static const List<String> sansFallback = <String>[
    'Microsoft JhengHei UI',
    'Microsoft JhengHei',
    'Noto Sans CJK TC',
    'Noto Sans TC',
  ];

  static const List<String> serifFallback = <String>[serifCjk, ...sansFallback];
}

/// The type scale: few sizes, clearly separated (12 / 14 / 17 / 22 / 32).
abstract final class TypeScale {
  static TextTheme textTheme(Color text, Color muted) {
    TextStyle serif(double size, FontWeight weight, double height) => TextStyle(
      fontFamily: Fonts.serif,
      fontFamilyFallback: Fonts.serifFallback,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: text,
    );
    TextStyle sans(double size, FontWeight weight, Color color) => TextStyle(
      fontFamily: Fonts.sans,
      fontFamilyFallback: Fonts.sansFallback,
      fontSize: size,
      fontWeight: weight,
      height: 1.45,
      color: color,
    );

    return TextTheme(
      displaySmall: serif(32, FontWeight.w600, 1.15),
      headlineMedium: serif(32, FontWeight.w600, 1.15),
      headlineSmall: serif(22, FontWeight.w600, 1.25),
      titleLarge: serif(22, FontWeight.w400, 1.25),
      titleMedium: serif(17, FontWeight.w600, 1.3),
      titleSmall: sans(14, FontWeight.w600, text),
      bodyLarge: sans(17, FontWeight.w400, text),
      bodyMedium: sans(14, FontWeight.w400, text),
      bodySmall: sans(12, FontWeight.w400, muted),
      labelLarge: sans(14, FontWeight.w500, text),
      labelMedium: sans(12, FontWeight.w500, muted),
      labelSmall: sans(12, FontWeight.w400, muted).copyWith(letterSpacing: 0.4),
    );
  }

  /// Figures: monospaced with tabular numerals so columns align.
  static TextStyle figures(Color color, {double size = 14}) => TextStyle(
    fontFamily: Fonts.mono,
    fontFamilyFallback: Fonts.sansFallback,
    fontSize: size,
    height: 1.4,
    color: color,
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );
}
