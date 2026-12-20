import 'package:material_ui/material_ui.dart';

import '../../core/settings/display_settings.dart';
import 'palette.dart';
import 'type_scale.dart';

/// Tokens that Material's ColorScheme has no slot for. Read with
/// `StarNoteTheme.of(context)`.
@immutable
class StarNoteTheme extends ThemeExtension<StarNoteTheme> {
  const StarNoteTheme({
    required this.palette,
    required this.appearance,
    this.redBrightness = Palette.maxRedBrightness,
    this.textSize = TextSizeMode.standard,
  });

  final Palette palette;
  final Appearance appearance;
  final double redBrightness;
  final TextSizeMode textSize;

  bool get isRedLight => appearance == Appearance.red;
  bool get isLargeText => textSize.isLarge;

  /// Style for figures (times, coordinates, magnitudes).
  TextStyle figures({double size = 14, bool muted = false}) =>
      TypeScale.figures(muted ? palette.muted : palette.text, size: size);

  static StarNoteTheme of(BuildContext context) =>
      Theme.of(context).extension<StarNoteTheme>()!;

  @override
  StarNoteTheme copyWith({
    Palette? palette,
    Appearance? appearance,
    double? redBrightness,
    TextSizeMode? textSize,
  }) => StarNoteTheme(
    palette: palette ?? this.palette,
    appearance: appearance ?? this.appearance,
    redBrightness: redBrightness ?? this.redBrightness,
    textSize: textSize ?? this.textSize,
  );

  /// Appearances switch instantly; interpolating between a paper page and a
  /// red-light page would flash non-red colours, so there is no lerp.
  @override
  StarNoteTheme lerp(StarNoteTheme? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

/// Builds the ThemeData for each appearance.
///
/// Material is used for its widgets and accessibility, not its look: no
/// elevation shadows, small radii, hairline rules, one accent colour.
abstract final class AppTheme {
  static const double radius = 3;
  static const double hairline = 1;

  static ThemeData build(
    Appearance appearance, {
    double redBrightness = Palette.maxRedBrightness,
    TextSizeMode textSize = TextSizeMode.standard,
  }) {
    final double clampedRed = redBrightness.isFinite
        ? redBrightness.clamp(
            Palette.minRedBrightness,
            Palette.maxRedBrightness,
          )
        : Palette.maxRedBrightness;
    final Palette p = Palette.of(appearance, redBrightness: clampedRed);
    final TextTheme text = TypeScale.textTheme(p.text, p.muted);
    const BorderRadius corners = BorderRadius.all(Radius.circular(radius));

    final ColorScheme scheme = ColorScheme(
      brightness: p.brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      secondary: p.accent,
      onSecondary: p.onAccent,
      error: p.signal,
      onError: p.background,
      surface: p.background,
      onSurface: p.text,
      onSurfaceVariant: p.muted,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surface,
      surfaceContainerHighest: p.surface,
      outline: p.rule,
      outlineVariant: p.rule,
      shadow: const Color(0x00000000),
      scrim: p.background,
      inverseSurface: p.text,
      onInverseSurface: p.background,
      inversePrimary: p.accent,
      surfaceTint: const Color(0x00000000),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      textTheme: text,
      fontFamily: Fonts.sans,
      fontFamilyFallback: Fonts.sansFallback,
      dividerTheme: DividerThemeData(
        color: p.rule,
        thickness: hairline,
        space: hairline,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleMedium,
        shape: Border(bottom: BorderSide(color: p.rule)),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: p.rule),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          shape: const RoundedRectangleBorder(borderRadius: corners),
          textStyle: text.labelLarge,
          elevation: 0,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          shape: const RoundedRectangleBorder(borderRadius: corners),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.rule),
          shape: const RoundedRectangleBorder(borderRadius: corners),
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: corners,
          borderSide: BorderSide(color: p.rule),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: corners,
          borderSide: BorderSide(color: p.rule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: corners,
          borderSide: BorderSide(color: p.accent),
        ),
        labelStyle: text.bodySmall,
        hintStyle: text.bodyMedium?.copyWith(color: p.muted),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.background,
        selectedColor: p.surface,
        side: BorderSide(color: p.rule),
        shape: const RoundedRectangleBorder(borderRadius: corners),
        labelStyle: text.labelMedium,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: p.rule),
        ),
        titleTextStyle: text.titleMedium,
        contentTextStyle: text.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: p.rule),
        ),
        textStyle: text.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surface,
        contentTextStyle: text.bodyMedium,
        actionTextColor: p.accent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: p.rule),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.rule),
          borderRadius: corners,
        ),
        textStyle: text.bodySmall?.copyWith(color: p.text),
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: p.rule, width: 1.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(2)),
        ),
        fillColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? p.accent
              : const Color(0x00000000),
        ),
        checkColor: WidgetStatePropertyAll<Color>(p.onAccent),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? p.onAccent : p.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? p.accent : p.surface,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? p.accent : p.rule,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.accent,
        inactiveTrackColor: p.rule,
        thumbColor: p.accent,
        overlayColor: const Color(0x00000000),
        trackHeight: 2,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 6,
          elevation: 0,
          pressedElevation: 0,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        valueIndicatorColor: p.surface,
        valueIndicatorTextStyle: text.labelMedium?.copyWith(color: p.text),
      ),
      iconTheme: IconThemeData(color: p.muted, size: 20),
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.surface,
      hoverColor: p.surface,
      focusColor: p.accent.withValues(alpha: 0.18),
      extensions: <ThemeExtension<Object?>>[
        StarNoteTheme(
          palette: p,
          appearance: appearance,
          redBrightness: clampedRed,
          textSize: textSize,
        ),
      ],
    );
  }
}
