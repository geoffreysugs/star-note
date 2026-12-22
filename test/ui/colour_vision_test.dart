import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/data/sky_glow_tiles.dart';
import 'package:star_note/ui/theme/palette.dart';

/// Colour vision deficiency at severity 1.0, from Machado, Oliveira and
/// Fernandes, "A Physiologically-based Model for Simulation of Color Vision
/// Deficiency", IEEE TVCG 15(6), 2009, pp. 1291-1298
/// (https://www.inf.ufrgs.br/~oliveira/pubs_files/CVD_Simulation/CVD_Simulation.html).
/// Applied to linear RGB; rows of the 3x3 matrix.
const Map<String, List<double>?> _vision = <String, List<double>?>{
  'typical': null,
  'protanopia': <double>[
    0.152286, 1.052583, -0.204868, //
    0.114503, 0.786281, 0.099216,
    -0.003882, -0.048116, 1.051998,
  ],
  'deuteranopia': <double>[
    0.367322, 0.860646, -0.227968, //
    0.280085, 0.672501, 0.047413,
    -0.011820, 0.042940, 0.968881,
  ],
  'tritanopia': <double>[
    1.255528, -0.076749, -0.178779, //
    -0.078411, 0.930809, 0.147602,
    0.004733, 0.691367, 0.303900,
  ],
};

/// CIELAB (D65) of [colour] as seen through [matrix].
List<double> _lab(Color colour, List<double>? matrix) {
  double linear(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  List<double> rgb = <double>[
    linear(colour.r),
    linear(colour.g),
    linear(colour.b),
  ];
  if (matrix != null) {
    rgb = <double>[
      for (int row = 0; row < 3; row++)
        (matrix[row * 3] * rgb[0] +
                matrix[row * 3 + 1] * rgb[1] +
                matrix[row * 3 + 2] * rgb[2])
            .clamp(0.0, 1.0),
    ];
  }
  final double x =
      (0.4124564 * rgb[0] + 0.3575761 * rgb[1] + 0.1804375 * rgb[2]) / 0.95047;
  final double y = 0.2126729 * rgb[0] + 0.7151522 * rgb[1] + 0.0721750 * rgb[2];
  final double z =
      (0.0193339 * rgb[0] + 0.1191920 * rgb[1] + 0.9503041 * rgb[2]) / 1.08883;
  double f(double t) => t > 216 / 24389
      ? math.pow(t, 1 / 3).toDouble()
      : (24389 / 27 * t + 16) / 116;
  return <double>[116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

/// Smallest CIE76 colour difference between [a] and [b] over all four kinds
/// of vision.
double _worstDifference(Color a, Color b) {
  double worst = double.infinity;
  for (final List<double>? matrix in _vision.values) {
    final List<double> x = _lab(a, matrix);
    final List<double> y = _lab(b, matrix);
    double sum = 0;
    for (int i = 0; i < 3; i++) {
      sum += (x[i] - y[i]) * (x[i] - y[i]);
    }
    worst = math.min(worst, math.sqrt(sum));
  }
  return worst;
}

/// Pairs the interface may tell apart by colour alone: the two states of a
/// control border or indicator, and marks or text against what they sit on.
List<(String, Color, Color)> _soloPairs(Palette p) => <(String, Color, Color)>[
  ('selected border / plain border', p.accent, p.rule),
  ('selected mark / page', p.accent, p.background),
  ('selected mark / panel', p.accent, p.surface),
  ('text / page', p.text, p.background),
  ('secondary text / panel', p.muted, p.surface),
  ('warning rule / panel', p.signal, p.surface),
  ('good mark / panel', p.good, p.surface),
  ('text / secondary text', p.text, p.muted),
];

Color _onMap(int argb, Color page) =>
    Color.alphaBlend(Color(argb).withValues(alpha: 0.62), page);

void main() {
  test('the simulation makes red and green alike, not black and white', () {
    const Color red = Color(0xFFCC3311);
    const Color green = Color(0xFF667700);
    final double typical = _worstDifference(red, red);
    expect(typical, 0);
    expect(_worstDifference(red, green), lessThan(20));
    expect(
      _worstDifference(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      greaterThan(90),
    );
  });

  for (final (String name, Palette palette) in <(String, Palette)>[
    ('night', Palette.night),
    ('day', Palette.day),
    ('red', Palette.red),
  ]) {
    test('$name: pairs told apart by colour stay apart', () {
      for (final (String pair, Color a, Color b) in _soloPairs(palette)) {
        expect(_worstDifference(a, b), greaterThanOrEqualTo(20), reason: pair);
      }
    });
  }

  test('dimmest red: selection and text stay visible', () {
    final Palette p = Palette.redScaled(Palette.minRedBrightness);
    for (final (Color a, Color b) in <(Color, Color)>[
      (p.accent, p.rule),
      (p.accent, p.background),
      (p.text, p.background),
    ]) {
      expect(_worstDifference(a, b), greaterThanOrEqualTo(15));
    }
  });

  // These are why state colours always come with a label, a shape or a line
  // style. If a palette change makes one of them safe, move it above.
  test('state colours are not enough on their own', () {
    expect(
      _worstDifference(Palette.day.signal, Palette.day.accent),
      lessThan(20),
    );
    expect(
      _worstDifference(Palette.day.good, Palette.day.signal),
      lessThan(20),
    );
    expect(
      _worstDifference(Palette.night.signal, Palette.night.accent),
      lessThan(20),
    );
    expect(_worstDifference(Palette.red.signal, Palette.red.accent), 0);
    expect(_worstDifference(Palette.red.text, Palette.red.accent), lessThan(2));
  });

  test('light pollution ramp stays in order for every kind of vision', () {
    for (final (SkyGlowPalette glow, Color page) in <(SkyGlowPalette, Color)>[
      (SkyGlowPalette.colour, Palette.night.background),
      (SkyGlowPalette.colour, Palette.day.background),
      (SkyGlowPalette.red(1), Palette.red.background),
      (SkyGlowPalette.red(Palette.minRedBrightness), Palette.red.background),
    ]) {
      for (final MapEntry<String, List<double>?> kind in _vision.entries) {
        final List<double> lightness = <double>[
          for (final int band in glow.bands)
            _lab(_onMap(band, page), kind.value).first,
        ];
        for (int i = 1; i < lightness.length; i++) {
          expect(
            lightness[i],
            greaterThan(lightness[i - 1]),
            reason: '${kind.key}, band $i',
          );
        }
      }
    }
  });
}
