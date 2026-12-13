import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'palette.dart';

/// 4x5 color matrix that converts any RGB image or graphic into pure red-channel
/// monochrome using Rec.709 luminance, scaled by [brightness].
///
/// The green and blue rows are strictly zero, guaranteeing zero non-red light
/// emission under red-light mode (DESIGN.md §3).
List<double> redLightImageMatrix({
  double brightness = Palette.maxRedBrightness,
}) {
  final double b = brightness.isFinite
      ? brightness.clamp(Palette.minRedBrightness, Palette.maxRedBrightness)
      : Palette.maxRedBrightness;
  return <double>[
    0.2126 * b,
    0.7152 * b,
    0.0722 * b,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}

/// Wraps an image, chart, or visual media widget so that when red-light mode is
/// active it is rendered exclusively in the red channel at the current
/// [StarNoteTheme.redBrightness], emitting zero green or blue pixels.
///
/// In night and day modes [child] is returned unmodified.
class RedLightFilter extends StatelessWidget {
  const RedLightFilter({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme? sn = Theme.of(context).extension<StarNoteTheme>();
    if (sn == null || !sn.isRedLight) {
      return child;
    }
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(
        redLightImageMatrix(brightness: sn.redBrightness),
      ),
      child: child,
    );
  }
}
