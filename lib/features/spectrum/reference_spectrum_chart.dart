import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/spectrum/spectral_lines.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/type_scale.dart';

/// Sampled synthetic intensity profile across `[minNm, maxNm]` for a
/// [SpectralReferenceProfile].
@immutable
class SampledSpectrumCurve {
  const SampledSpectrumCurve({
    required this.minNm,
    required this.maxNm,
    required this.wavelengthsNm,
    required this.flux,
  });

  final double minNm;
  final double maxNm;
  final List<double> wavelengthsNm;

  /// Normalized relative intensity in `[0.0, 1.0]`.
  final List<double> flux;

  /// Linearly interpolates the sampled flux at [wavelengthNm].
  double fluxAt(double wavelengthNm) {
    if (wavelengthsNm.isEmpty) {
      return 0;
    }
    if (wavelengthNm <= minNm) {
      return flux.first;
    }
    if (wavelengthNm >= maxNm) {
      return flux.last;
    }
    final double frac =
        (wavelengthNm - minNm) / (maxNm - minNm) * (wavelengthsNm.length - 1);
    final int lo = frac.floor().clamp(0, wavelengthsNm.length - 1);
    final int hi = (lo + 1).clamp(0, wavelengthsNm.length - 1);
    final double t = frac - lo;
    return flux[lo] + (flux[hi] - flux[lo]) * t;
  }
}

/// Pure-Dart physics sampler that synthesizes a normalized 380–720 nm
/// reference spectrum from a [SpectralReferenceProfile] using Planck's law for
/// the stellar continuum and Gaussian/bandhead profiles for key lines.
abstract final class SpectrumCurveSampler {
  /// Second radiation constant `hc / k_B` in `nm · K`.
  static const double _hcOverKbNmK = 1.438776877e7;

  static SampledSpectrumCurve sample(
    SpectralReferenceProfile profile, {
    int sampleCount = 171,
    bool highResolution = false,
  }) {
    final int count = math.max(16, sampleCount);
    const double minNm = SpectralLines.visibleMinNm;
    const double maxNm = SpectralLines.visibleMaxNm;
    final double step = (maxNm - minNm) / (count - 1);

    final List<double> wavelengths = List<double>.generate(
      count,
      (int i) => minNm + i * step,
      growable: false,
    );

    // 1. Continuum baseline from Planck's blackbody law (or near-zero for
    //    pure emission-line nebulae).
    final List<double> continuum = List<double>.filled(count, 0.03);
    if (profile.hasContinuum && profile.effectiveTempK > 0) {
      final double tempK = profile.effectiveTempK.toDouble();
      double peak = 0;
      for (int i = 0; i < count; i++) {
        final double nm = wavelengths[i];
        final double b = _planckRelative(nm, tempK);
        continuum[i] = b;
        if (b > peak) {
          peak = b;
        }
      }
      final bool hasStrongEmission = profile.lines.any(
        (SpectralLine l) =>
            l.kind == SpectralLineKind.emission ||
            l.kind == SpectralLineKind.pCygni,
      );
      final double targetPeak = hasStrongEmission ? 0.62 : 0.88;
      if (peak > 0) {
        for (int i = 0; i < count; i++) {
          continuum[i] = (continuum[i] / peak) * targetPeak;
        }
      }
    }

    // 2. Apply absorption troughs, molecular bands, emission peaks, and
    //    P Cygni wind profiles.
    final List<double> flux = List<double>.of(continuum, growable: false);
    final double baseSigma = highResolution ? 1.6 : 3.0;

    for (final SpectralLine line in profile.lines) {
      final double resScale = (!highResolution && line.requiresHighRes)
          ? 0.35
          : 1.0;
      final double strength = line.relativeStrength.clamp(0.1, 1.0) * resScale;
      if (strength <= 0) {
        continue;
      }

      switch (line.kind) {
        case SpectralLineKind.absorption:
          final double sigma = math.max(baseSigma, (line.widthNm ?? 0) * 0.45);
          for (int i = 0; i < count; i++) {
            final double d = (wavelengths[i] - line.wavelengthNm) / sigma;
            if (d.abs() > 4.5) {
              continue;
            }
            final double g = math.exp(-0.5 * d * d);
            flux[i] *= 1.0 - 0.72 * strength * g;
          }
        case SpectralLineKind.emission:
          final double sigma = line.bandEndNm != null
              ? math.max(
                  baseSigma,
                  (line.bandEndNm! - line.wavelengthNm).abs() * 0.6,
                )
              : baseSigma;
          final double amp = profile.hasContinuum
              ? 0.58 * strength
              : 0.94 * strength;
          for (int i = 0; i < count; i++) {
            final double d = (wavelengths[i] - line.wavelengthNm) / sigma;
            if (d.abs() > 4.5) {
              continue;
            }
            flux[i] += amp * math.exp(-0.5 * d * d);
          }
        case SpectralLineKind.molecularBand:
          final double head = line.wavelengthNm;
          final double end = line.bandEndNm ?? (head + 15.0);
          final double span = (end - head).abs();
          if (span < 0.5) {
            continue;
          }
          final double dir = end >= head ? 1.0 : -1.0;
          for (int i = 0; i < count; i++) {
            final double signed = (wavelengths[i] - head) * dir;
            if (signed < -3.0 || signed > span + 3.0) {
              continue;
            }
            final double envelope;
            if (signed < 0) {
              // Steep bandhead edge.
              envelope = math.exp(-0.5 * (signed / 1.2) * (signed / 1.2));
            } else if (signed <= span) {
              final double t = signed / span;
              envelope = math.pow(1.0 - t, 0.75).toDouble();
            } else {
              final double tail = signed - span;
              envelope = 0.08 * math.exp(-0.5 * (tail / 1.5) * (tail / 1.5));
            }
            flux[i] *= 1.0 - 0.68 * strength * envelope;
          }
        case SpectralLineKind.pCygni:
          final double sigma = highResolution ? 1.5 : 2.5;
          final double blueCenter = line.wavelengthNm - sigma * 1.6;
          final double redCenter = line.wavelengthNm + sigma * 1.1;
          for (int i = 0; i < count; i++) {
            final double db = (wavelengths[i] - blueCenter) / sigma;
            if (db.abs() <= 4.5) {
              flux[i] *= 1.0 - 0.65 * strength * math.exp(-0.5 * db * db);
            }
            final double dr = (wavelengths[i] - redCenter) / sigma;
            if (dr.abs() <= 4.5) {
              flux[i] += 0.62 * strength * math.exp(-0.5 * dr * dr);
            }
          }
      }
    }

    // 3. Normalize if emission peaks exceeded 1.0.
    double maxFlux = 0;
    for (final double v in flux) {
      if (v > maxFlux) {
        maxFlux = v;
      }
    }
    final double norm = maxFlux > 1.0 ? 1.0 / maxFlux : 1.0;
    for (int i = 0; i < count; i++) {
      flux[i] = (flux[i] * norm).clamp(0.0, 1.0);
    }

    return SampledSpectrumCurve(
      minNm: minNm,
      maxNm: maxNm,
      wavelengthsNm: wavelengths,
      flux: flux,
    );
  }

  static double _planckRelative(double wavelengthNm, double tempK) {
    final double x = _hcOverKbNmK / (wavelengthNm * tempK);
    if (x > 700) {
      return 0;
    }
    // Scale wavelength by 1e-3 (µm) to avoid double underflow on λ^5.
    final double um = wavelengthNm * 1e-3;
    final double denom = math.pow(um, 5).toDouble() * (math.exp(x) - 1.0);
    if (denom <= 0 || !denom.isFinite) {
      return 0;
    }
    return 1.0 / denom;
  }
}

/// Custom-painted 380–720 nm reference spectrum chart displaying a Planck
/// continuum + key spectral lines intensity plot paired with a 1-D synthetic
/// monochrome spectrogram strip.
///
/// Uses only [Palette] tokens so Night, Day, and Red-Light modes (strictly
/// zero green and zero blue channels) stay consistent with DESIGN.md.
class ReferenceSpectrumChart extends StatelessWidget {
  const ReferenceSpectrumChart({
    required this.profile,
    super.key,
    this.highResolution = false,
    this.compact = false,
    this.showLegend = true,
  });

  final SpectralReferenceProfile profile;

  /// When true, renders sharper line profiles matching a slit spectrograph
  /// (`R ≈ 1000+`) instead of an entry-level transmission grating (`R ≈ 100`).
  final bool highResolution;

  /// Compact mode for target list rows (intensity profile + spectrogram strip
  /// without axis labels or legend).
  final bool compact;

  /// Whether to show the line-kind legend below the full chart.
  final bool showLegend;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SampledSpectrumCurve curve = SpectrumCurveSampler.sample(
      profile,
      sampleCount: compact ? 115 : 171,
      highResolution: highResolution,
    );

    final double chartHeight = compact ? 42 : 168;
    final Widget canvas = Semantics(
      label: l10n.spectrumChartSemantics(profile.lines.length),
      child: SizedBox(
        width: double.infinity,
        height: chartHeight,
        child: CustomPaint(
          painter: _ReferenceSpectrumPainter(
            profile: profile,
            curve: curve,
            palette: p,
            compact: compact,
            highResolution: highResolution,
          ),
        ),
      ),
    );

    if (compact || !showLegend) {
      return canvas;
    }

    final Set<SpectralLineKind> kinds = <SpectralLineKind>{
      for (final SpectralLine line in profile.lines) line.kind,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        canvas,
        if (kinds.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: <Widget>[
              if (kinds.contains(SpectralLineKind.absorption))
                _LegendItem(
                  label: l10n.spectrumChartLegendAbsorption,
                  color: p.muted,
                  kind: SpectralLineKind.absorption,
                ),
              if (kinds.contains(SpectralLineKind.emission))
                _LegendItem(
                  label: l10n.spectrumChartLegendEmission,
                  color: p.accent,
                  kind: SpectralLineKind.emission,
                ),
              if (kinds.contains(SpectralLineKind.molecularBand))
                _LegendItem(
                  label: l10n.spectrumChartLegendBand,
                  color: p.text,
                  kind: SpectralLineKind.molecularBand,
                ),
              if (kinds.contains(SpectralLineKind.pCygni))
                _LegendItem(
                  label: l10n.spectrumChartLegendPCygni,
                  color: p.accent,
                  kind: SpectralLineKind.pCygni,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
    required this.kind,
  });

  final String label;
  final Color color;
  final SpectralLineKind kind;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 14,
          height: 10,
          child: CustomPaint(
            painter: _LegendGlyphPainter(color: color, kind: kind),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: p.muted, height: 1.2),
        ),
      ],
    );
  }
}

class _LegendGlyphPainter extends CustomPainter {
  const _LegendGlyphPainter({required this.color, required this.kind});

  final Color color;
  final SpectralLineKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final double midY = size.height / 2;
    switch (kind) {
      case SpectralLineKind.absorption:
        final Path path = Path()
          ..moveTo(0, midY - 2)
          ..lineTo(size.width * 0.35, midY - 2)
          ..lineTo(size.width * 0.5, size.height - 1)
          ..lineTo(size.width * 0.65, midY - 2)
          ..lineTo(size.width, midY - 2);
        canvas.drawPath(path, stroke);
      case SpectralLineKind.emission:
        final Path path = Path()
          ..moveTo(0, size.height - 2)
          ..lineTo(size.width * 0.35, size.height - 2)
          ..lineTo(size.width * 0.5, 1)
          ..lineTo(size.width * 0.65, size.height - 2)
          ..lineTo(size.width, size.height - 2);
        canvas.drawPath(path, stroke);
      case SpectralLineKind.molecularBand:
        canvas.drawRect(
          Rect.fromLTWH(1, 2, size.width - 2, size.height - 4),
          Paint()..color = color.withValues(alpha: 0.25),
        );
        canvas.drawLine(const Offset(1, 2), Offset(1, size.height - 2), stroke);
      case SpectralLineKind.pCygni:
        final Path path = Path()
          ..moveTo(0, midY)
          ..lineTo(size.width * 0.35, size.height - 1)
          ..lineTo(size.width * 0.65, 1)
          ..lineTo(size.width, midY);
        canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(_LegendGlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.kind != kind;
}

class _ReferenceSpectrumPainter extends CustomPainter {
  const _ReferenceSpectrumPainter({
    required this.profile,
    required this.curve,
    required this.palette,
    required this.compact,
    required this.highResolution,
  });

  final SpectralReferenceProfile profile;
  final SampledSpectrumCurve curve;
  final Palette palette;
  final bool compact;
  final bool highResolution;

  static const List<int> _majorTicksNm = <int>[
    400,
    450,
    500,
    550,
    600,
    650,
    700,
  ];

  double _xForNm(double nm, Rect plot) {
    final double t = ((nm - curve.minNm) / (curve.maxNm - curve.minNm)).clamp(
      0.0,
      1.0,
    );
    return plot.left + t * plot.width;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    final double topLabelHeight = compact ? 0 : 30;
    final double axisHeight = compact ? 0 : 22;
    final double stripHeight = compact ? 10 : 18;
    final double stripGap = compact ? 3 : 6;
    final double padX = compact ? 0 : 4;

    final double plotTop = topLabelHeight;
    final double plotBottom = math.max(
      plotTop + 12,
      size.height - axisHeight - stripHeight - stripGap,
    );
    final Rect plot = Rect.fromLTRB(
      padX,
      plotTop,
      size.width - padX,
      plotBottom,
    );
    final Rect strip = Rect.fromLTRB(
      plot.left,
      plot.bottom + stripGap,
      plot.right,
      plot.bottom + stripGap + stripHeight,
    );

    // 1. Plot background & frame.
    canvas.drawRect(plot, Paint()..color = palette.surface);
    final Paint rulePaint = Paint()
      ..color = palette.rule
      ..strokeWidth = 1;
    canvas.drawRect(plot, rulePaint..style = PaintingStyle.stroke);

    // 2. Vertical major wavelength gridlines (full mode).
    if (!compact) {
      final Paint gridPaint = Paint()
        ..color = palette.rule.withValues(alpha: 0.65)
        ..strokeWidth = 0.75;
      for (final int tick in _majorTicksNm) {
        final double x = _xForNm(tick.toDouble(), plot);
        canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
      }
    }

    // 3. Shaded molecular band spans.
    for (final SpectralLine line in profile.lines) {
      if (line.kind != SpectralLineKind.molecularBand ||
          line.bandEndNm == null) {
        continue;
      }
      final double x1 = _xForNm(line.wavelengthNm, plot);
      final double x2 = _xForNm(line.bandEndNm!, plot);
      final Rect bandRect = Rect.fromLTRB(
        math.min(x1, x2),
        plot.top + 1,
        math.max(x1, x2),
        plot.bottom - 1,
      );
      canvas.drawRect(
        bandRect,
        Paint()..color = palette.muted.withValues(alpha: 0.14),
      );
    }

    // 4. Key spectral line vertical markers inside plot.
    for (final SpectralLine line in profile.lines) {
      if (compact && !highResolution && line.requiresHighRes) {
        continue;
      }
      // A band centred beyond the chart still shows its wing in the curve.
      if (line.wavelengthNm > curve.maxNm) {
        continue;
      }
      final double x = _xForNm(line.wavelengthNm, plot);
      final bool isEmissionLike =
          line.kind == SpectralLineKind.emission ||
          line.kind == SpectralLineKind.pCygni;
      final Paint markerPaint = Paint()
        ..color = isEmissionLike
            ? palette.accent.withValues(alpha: compact ? 0.55 : 0.7)
            : palette.muted.withValues(alpha: compact ? 0.35 : 0.5)
        ..strokeWidth = isEmissionLike ? 1.0 : 0.8;
      // Dashed for absorption, solid for emission: by colour alone the two
      // are alike to a colour-blind reader on paper.
      if (isEmissionLike) {
        canvas.drawLine(
          Offset(x, plot.top),
          Offset(x, plot.bottom),
          markerPaint,
        );
      } else {
        for (double y = plot.top; y < plot.bottom; y += 7) {
          canvas.drawLine(
            Offset(x, y),
            Offset(x, math.min(y + 4, plot.bottom)),
            markerPaint,
          );
        }
      }
    }

    // 5. Intensity curve stroke.
    final Path curvePath = Path();
    final double innerPadY = compact ? 3 : 6;
    final double usableH = math.max(4, plot.height - innerPadY * 2);
    for (int i = 0; i < curve.wavelengthsNm.length; i++) {
      final double x = _xForNm(curve.wavelengthsNm[i], plot);
      final double y =
          plot.bottom - innerPadY - curve.flux[i].clamp(0.0, 1.0) * usableH;
      if (i == 0) {
        curvePath.moveTo(x, y);
      } else {
        curvePath.lineTo(x, y);
      }
    }
    final Paint curvePaint = Paint()
      ..color = profile.hasContinuum ? palette.text : palette.accent
      ..strokeWidth = compact ? 1.2 : 1.5
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(curvePath, curvePaint);

    // 6. 1-D monochrome synthetic spectrogram strip.
    //    Uses strictly palette tokens (zero non-red channels in red mode).
    final bool lightPaper = palette.brightness == Brightness.light;
    final Color stripDark = lightPaper ? palette.text : palette.background;
    final Color stripBright = lightPaper ? palette.background : palette.text;
    final Color stripPeak = palette.accent;
    canvas.drawRect(strip, Paint()..color = stripDark);

    final int bins = curve.wavelengthsNm.length;
    final double binW = strip.width / math.max(1, bins - 1);
    for (int i = 0; i < bins; i++) {
      final double v = curve.flux[i].clamp(0.0, 1.0);
      if (v <= 0.01) {
        continue;
      }
      final double x = strip.left + (i / math.max(1, bins - 1)) * strip.width;
      final Color cellColor = !profile.hasContinuum && v > 0.25
          ? Color.lerp(stripDark, stripPeak, v)!
          : Color.lerp(stripDark, stripBright, v)!;
      canvas.drawRect(
        Rect.fromLTWH(
          x - binW * 0.5,
          strip.top,
          binW + 0.5,
          strip.height,
        ).intersect(strip),
        Paint()..color = cellColor,
      );
    }
    canvas.drawRect(
      strip,
      Paint()
        ..color = palette.rule
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );

    if (compact) {
      return;
    }

    // 7. Non-overlapping line labels in the top label lane (2 staggered rows).
    _paintLineLabels(canvas, plot, topLabelHeight);

    // 8. Wavelength tick marks & tabular mono labels along bottom axis.
    final TextStyle tickStyle = TypeScale.figures(palette.muted, size: 11);
    final bool denseAxis = plot.width < 320;
    for (final int tick in _majorTicksNm) {
      final double x = _xForNm(tick.toDouble(), plot);
      canvas.drawLine(
        Offset(x, strip.bottom),
        Offset(x, strip.bottom + 4),
        Paint()
          ..color = palette.rule
          ..strokeWidth = 1,
      );
      if (denseAxis && tick % 100 != 0) {
        continue;
      }
      final TextPainter tp = TextPainter(
        text: TextSpan(text: '$tick', style: tickStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final double dx = (x - tp.width / 2).clamp(
        plot.left,
        plot.right - tp.width,
      );
      tp.paint(canvas, Offset(dx, strip.bottom + 6));
    }
    // Unit suffix `nm` at far right of axis when space permits.
    final TextPainter unitTp = TextPainter(
      text: TextSpan(text: 'nm', style: tickStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    if (plot.right - _xForNm(700, plot) >= unitTp.width + 6) {
      unitTp.paint(canvas, Offset(plot.right - unitTp.width, strip.bottom + 6));
    }
  }

  void _paintLineLabels(Canvas canvas, Rect plot, double topLabelHeight) {
    // Prioritize stronger lines so crowded wavelengths always keep primary
    // features visible (e.g. [O III] 500.7 over 495.9, Hα over [N II]).
    final List<SpectralLine> prioritized = List<SpectralLine>.of(profile.lines)
      ..sort((SpectralLine a, SpectralLine b) {
        final int highResCmp = (a.requiresHighRes ? 1 : 0).compareTo(
          b.requiresHighRes ? 1 : 0,
        );
        if (!highResolution && highResCmp != 0) {
          return highResCmp;
        }
        return b.relativeStrength.compareTo(a.relativeStrength);
      });

    // Two horizontal rows in the top lane to avoid collisions.
    final List<List<(double, double)>> occupied = <List<(double, double)>>[
      <(double, double)>[],
      <(double, double)>[],
    ];
    const double minGap = 4;

    for (final SpectralLine line in prioritized) {
      if (line.wavelengthNm > curve.maxNm) {
        continue;
      }
      final double x = _xForNm(line.wavelengthNm, plot);
      final bool isEmissionLike =
          line.kind == SpectralLineKind.emission ||
          line.kind == SpectralLineKind.pCygni;
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: line.label,
          style: TextStyle(
            fontFamily: Fonts.mono,
            fontSize: 10.5,
            fontWeight: isEmissionLike ? FontWeight.w600 : FontWeight.w400,
            color: isEmissionLike ? palette.accent : palette.text,
            height: 1.1,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

      final double left = (x - tp.width / 2).clamp(
        plot.left,
        math.max(plot.left, plot.right - tp.width),
      );
      final double right = left + tp.width;

      int chosenRow = -1;
      for (int row = 0; row < 2; row++) {
        final bool collides = occupied[row].any(
          ((double, double) span) =>
              !(right + minGap <= span.$1 || left - minGap >= span.$2),
        );
        if (!collides) {
          chosenRow = row;
          occupied[row].add((left, right));
          break;
        }
      }
      if (chosenRow < 0) {
        continue;
      }

      final double y = chosenRow == 0
          ? topLabelHeight - tp.height - 3
          : math.max(0, topLabelHeight - tp.height * 2 - 5);
      tp.paint(canvas, Offset(left, y));

      // Subtle leader tick down to the plot top border.
      canvas.drawLine(
        Offset(x, y + tp.height + 1),
        Offset(x, plot.top),
        Paint()
          ..color = (isEmissionLike ? palette.accent : palette.muted)
              .withValues(alpha: 0.6)
          ..strokeWidth = 0.75,
      );
    }
  }

  @override
  bool shouldRepaint(_ReferenceSpectrumPainter oldDelegate) =>
      oldDelegate.profile != profile ||
      oldDelegate.palette != palette ||
      oldDelegate.compact != compact ||
      oldDelegate.highResolution != highResolution;
}
