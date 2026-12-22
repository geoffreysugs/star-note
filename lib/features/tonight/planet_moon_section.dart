import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/astro/astro_engine.dart';
import '../../core/astro/moon_features.dart';
import '../../core/astro/planet_details.dart';
import '../../core/astro/types.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'tonight_format.dart';

/// What to look for on Jupiter, Saturn or the Moon on the night of [plan].
class PlanetMoonSection extends StatelessWidget {
  const PlanetMoonSection({
    required this.target,
    required this.plan,
    super.key,
  });

  final PlannedTarget target;
  final TonightPlan plan;

  static bool appliesTo(CatalogCandidate c) => switch (c.solarSystemBody) {
    Body.jupiter || Body.saturn || Body.moon => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final Observer observer = Observer(
      latitudeDeg: plan.site.latitudeDeg,
      longitudeDeg: plan.site.longitudeDeg,
      elevationM: plan.site.elevationM,
    );
    return switch (target.candidate.solarSystemBody) {
      Body.jupiter => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _JupiterMoons(target: target, plan: plan, observer: observer),
          const SizedBox(height: 20),
          _RedSpot(plan: plan, observer: observer),
        ],
      ),
      Body.saturn => _SaturnRings(target: target, observer: observer),
      Body.moon => _MoonLandmarks(plan: plan, observer: observer),
      _ => const SizedBox.shrink(),
    };
  }
}

/// Sunset to sunrise, or the whole planning day when the Sun does neither.
({DateTime from, DateTime to}) _nightSpan(TonightPlan plan) => (
  from: plan.night.sunset ?? plan.night.start,
  to: plan.night.sunrise ?? plan.night.end,
);

class _Panel extends StatelessWidget {
  const _Panel({required this.heading, required this.children, super.key});

  final String heading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Text(
              heading,
              style: text.titleSmall?.copyWith(color: p.text),
            ),
          ),
          for (final Widget child in children) ...<Widget>[
            Divider(height: AppTheme.hairline, color: p.rule),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: child,
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.note});

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextStyle? small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Expanded(
              child: Text(label, style: small?.copyWith(color: p.text)),
            ),
            const SizedBox(width: 12),
            // Values here are short: a clock, an angle or a side.
            Text(value, style: sn.figures(size: 14)),
          ],
        ),
        if (note != null) Text(note!, style: small?.copyWith(color: p.muted)),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: StarNoteTheme.of(context).palette.muted),
  );
}

class _JupiterMoons extends StatefulWidget {
  const _JupiterMoons({
    required this.target,
    required this.plan,
    required this.observer,
  });

  final Observer observer;

  final PlannedTarget target;
  final TonightPlan plan;

  @override
  State<_JupiterMoons> createState() => _JupiterMoonsState();
}

class _JupiterMoonsState extends State<_JupiterMoons> {
  static const Duration _step = Duration(minutes: 10);

  /// Chosen step after sunset; `null` follows the target's best time.
  int? _chosen;

  static String _name(GalileanMoon moon, AppLocalizations l10n) =>
      switch (moon) {
        GalileanMoon.io => l10n.jupiterMoonIo,
        GalileanMoon.europa => l10n.jupiterMoonEuropa,
        GalileanMoon.ganymede => l10n.jupiterMoonGanymede,
        GalileanMoon.callisto => l10n.jupiterMoonCallisto,
      };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;

    final ({DateTime from, DateTime to}) night = _nightSpan(widget.plan);
    // Whole ten minutes, so the clock reads 21:50 rather than 21:47.
    final int stepMs = _step.inMilliseconds;
    final DateTime first = DateTime.fromMillisecondsSinceEpoch(
      (night.from.millisecondsSinceEpoch / stepMs).ceil() * stepMs,
      isUtc: true,
    );
    final int steps = math.max(
      1,
      night.to.difference(first).inMilliseconds ~/ stepMs,
    );
    final int index =
        (_chosen ??
                (widget.target.bestTime.difference(first).inMilliseconds /
                        stepMs)
                    .round())
            .clamp(0, steps);
    final DateTime time = first.add(_step * index);
    final String clock = TonightFormat.localClock(
      time,
      widget.plan.site.timeZoneId,
    );
    final JupiterView view = JupiterView.at(time, widget.observer);

    return _Panel(
      key: const ValueKey<String>('target-detail-jupiter-moons'),
      heading: l10n.jupiterMoonsHeading,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Row(label: l10n.jupiterTimeLabel, value: clock),
            Slider(
              key: const ValueKey<String>('target-detail-jupiter-time'),
              value: index.toDouble(),
              max: steps.toDouble(),
              divisions: steps,
              semanticFormatterCallback: (double v) => TonightFormat.localClock(
                first.add(_step * v.round()),
                widget.plan.site.timeZoneId,
              ),
              onChanged: (double v) => setState(() => _chosen = v.round()),
            ),
            Semantics(
              label: l10n.jupiterDiagramLabel,
              child: SizedBox(
                height: 150,
                child: CustomPaint(
                  painter: _JupiterPainter(
                    view: view,
                    palette: p,
                    labelStyle: sn.figures(size: 11),
                    textScaler: MediaQuery.textScalerOf(context),
                  ),
                ),
              ),
            ),
          ],
        ),
        for (final JupiterMoonPosition m in view.moons)
          _Row(
            label: '${m.moon.index + 1}  ${_name(m.moon, l10n)}',
            value: m.eastRadii >= 0
                ? l10n.jupiterMoonEast(m.eastRadii.abs().toStringAsFixed(1))
                : l10n.jupiterMoonWest(m.eastRadii.abs().toStringAsFixed(1)),
            note: switch (m.event) {
              MoonEvent.clear => null,
              MoonEvent.transit => l10n.jupiterMoonTransit,
              MoonEvent.occulted => l10n.jupiterMoonOcculted,
              MoonEvent.eclipsed => l10n.jupiterMoonEclipsed,
            },
          ),
        _Note('${l10n.jupiterRadiiNote}\n${l10n.jupiterOrientation}'),
      ],
    );
  }
}

/// North up, east left. Moons are numbered 1 to 4 outwards; a hidden moon is
/// left out and one in shadow is drawn hollow.
class _JupiterPainter extends CustomPainter {
  _JupiterPainter({
    required this.view,
    required this.palette,
    required this.labelStyle,
    required this.textScaler,
  });

  final JupiterView view;
  final Palette palette;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  /// Half the width in Jupiter radii: Callisto reaches 26.4.
  static const double _halfSpan = 28;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 2 / _halfSpan;
    final Offset centre = size.center(Offset.zero);

    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    // East is left, so a position angle turns anticlockwise on screen.
    canvas.rotate(-view.poleAngleDeg * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: 2 * scale,
        height: 2 * scale * view.polarRatio,
      ),
      Paint()..color = palette.muted,
    );
    canvas.restore();

    for (final JupiterMoonPosition m in view.moons) {
      if (m.event == MoonEvent.occulted) continue;
      final Offset at =
          centre + Offset(-m.eastRadii * scale, -m.northRadii * scale);
      if (m.event == MoonEvent.transit) {
        canvas.drawCircle(at, 3, Paint()..color = palette.background);
      }
      canvas.drawCircle(
        at,
        m.event == MoonEvent.transit ? 1.8 : 2.5,
        Paint()
          ..color = m.event == MoonEvent.eclipsed ? palette.muted : palette.text
          ..style = m.event == MoonEvent.eclipsed
              ? PaintingStyle.stroke
              : PaintingStyle.fill,
      );
      final TextPainter number = TextPainter(
        text: TextSpan(text: '${m.moon.index + 1}', style: labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();
      // Alternate sides so neighbours do not print over each other.
      final bool above = m.moon.index.isEven;
      number.paint(
        canvas,
        at + Offset(-number.width / 2, above ? -number.height - 7 : 7),
      );
      number.dispose();
    }
  }

  @override
  bool shouldRepaint(_JupiterPainter old) =>
      old.view != view ||
      old.palette != palette ||
      old.textScaler != textScaler;
}

class _RedSpot extends StatelessWidget {
  const _RedSpot({required this.plan, required this.observer});

  final TonightPlan plan;
  final Observer observer;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String tz = plan.site.timeZoneId;
    final String measured = GreatRedSpot.epoch.toIso8601String().substring(
      0,
      10,
    );
    final ({DateTime from, DateTime to}) night = _nightSpan(plan);

    final List<Widget> rows = <Widget>[];
    if (!GreatRedSpot.isUsable(night.from)) {
      rows.add(_Note(l10n.redSpotStale(measured)));
    } else {
      for (final DateTime t in GreatRedSpot.transits(
        night.from,
        night.to,
        observer,
      )) {
        final double altitude = AstroEngine.position(
          Body.jupiter,
          t,
          observer,
        ).horizontal.altitudeDeg;
        if (altitude <= 0) continue;
        rows.add(
          _Row(
            label: l10n.redSpotTransit(altitude.round()),
            value: TonightFormat.localClock(t, tz),
          ),
        );
      }
      if (rows.isEmpty) rows.add(_Note(l10n.redSpotNone));
      rows.add(
        _Note(
          l10n.redSpotCaveat(
            GreatRedSpot.longitudeAtEpochDeg.round(),
            measured,
            '${GreatRedSpot.driftDegPer30Days}',
          ),
        ),
      );
    }
    return _Panel(
      key: const ValueKey<String>('target-detail-red-spot'),
      heading: l10n.redSpotHeading,
      children: rows,
    );
  }
}

class _SaturnRings extends StatelessWidget {
  const _SaturnRings({required this.target, required this.observer});

  final PlannedTarget target;
  final Observer observer;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double tilt = saturnRingTiltDeg(target.bestTime, observer);
    return _Panel(
      key: const ValueKey<String>('target-detail-saturn-rings'),
      heading: l10n.saturnRingsHeading,
      children: <Widget>[
        _Row(
          label: l10n.saturnTiltLabel,
          value: '${tilt.abs().toStringAsFixed(1)}°',
        ),
        _Row(
          label: l10n.saturnFaceLabel,
          value: tilt >= 0 ? l10n.saturnFaceNorth : l10n.saturnFaceSouth,
        ),
        if (tilt.abs() < 2) _Note(l10n.saturnEdgeOn),
      ],
    );
  }
}

class _MoonLandmarks extends StatelessWidget {
  const _MoonLandmarks({required this.plan, required this.observer});

  final TonightPlan plan;
  final Observer observer;

  /// When the Moon is highest (at least 10°) with the Sun below -6°.
  DateTime? _bestTime() {
    final ({DateTime from, DateTime to}) night = _nightSpan(plan);
    DateTime? best;
    double highest = 10;
    for (
      DateTime t = night.from;
      !t.isAfter(night.to);
      t = t.add(const Duration(minutes: 30))
    ) {
      final double sun = AstroEngine.position(
        Body.sun,
        t,
        observer,
      ).horizontal.altitudeDeg;
      if (sun > -6) continue;
      final double moon = AstroEngine.position(
        Body.moon,
        t,
        observer,
      ).horizontal.altitudeDeg;
      if (moon >= highest) {
        highest = moon;
        best = t;
      }
    }
    return best;
  }

  static String _direction(double east, double north) {
    const double off = 0.3;
    final String vertical = north > off ? 'n' : (north < -off ? 's' : '');
    final String across = east > off ? 'e' : (east < -off ? 'w' : '');
    final String both = '$vertical$across';
    return both.isEmpty ? 'centre' : both;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime? time = _bestTime();
    final List<TerminatorFeature> features = time == null
        ? const <TerminatorFeature>[]
        : featuresNearTerminator(MoonFace.at(time, observer));

    return _Panel(
      key: const ValueKey<String>('target-detail-moon-features'),
      heading: l10n.moonFeaturesHeading,
      children: <Widget>[
        if (time == null)
          _Note(l10n.moonFeaturesMoonDown)
        else ...<Widget>[
          _Note(
            l10n.moonFeaturesTime(
              TonightFormat.localClock(time, plan.site.timeZoneId),
            ),
          ),
          if (features.isEmpty) _Note(l10n.moonFeaturesNone),
          for (final TerminatorFeature f in features)
            _Feature(
              name: Localizations.localeOf(context).languageCode == 'zh'
                  ? '${f.feature.zhName} · ${f.feature.name}'
                  : f.feature.name,
              detail:
                  '${l10n.moonFeaturePlace(_direction(f.eastOfCentre, f.northOfCentre))}'
                  ' · ${f.feature.diameterKm} km\n'
                  '${f.morning ? l10n.moonFeatureSunrise(f.sunAltitudeDeg.round()) : l10n.moonFeatureSunset(f.sunAltitudeDeg.round())}',
            ),
          _Note('${l10n.moonFeaturesOrientation}\n${l10n.moonFeaturesSource}'),
        ],
      ],
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.name, required this.detail});

  final String name;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(name, style: text.titleSmall?.copyWith(color: p.text)),
        Text(detail, style: text.bodySmall?.copyWith(color: p.muted)),
      ],
    );
  }
}
