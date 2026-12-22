import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/imaging/imaging.dart';
import '../../core/plan/milky_way.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../equipment/equipment_controller.dart';

/// Starting exposure settings for one target with the selected equipment.
///
/// Shows nothing for the Sun or for a target close to it.
class ExposureAdvicePanel extends StatelessWidget {
  const ExposureAdvicePanel({
    required this.target,
    required this.plan,
    required this.equipment,
    super.key,
  });

  final PlannedTarget target;
  final TonightPlan plan;
  final EquipmentProfile? equipment;

  @override
  Widget build(BuildContext context) {
    final CatalogCandidate c = target.candidate;
    if (c.solarSystemBody == Body.sun || c.needsSunSafetyWarning) {
      return const SizedBox.shrink();
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    return _Frame(
      key: const ValueKey<String>('target-detail-exposure'),
      heading: l10n.exposureHeading,
      children: _content(context, l10n),
    );
  }

  List<Widget> _content(BuildContext context, AppLocalizations l10n) {
    final CatalogCandidate c = target.candidate;
    if (c.solarSystemBody != null) {
      return <Widget>[_Note(l10n.exposureVideoNote)];
    }
    final EquipmentProfile? eq = equipment;
    if (eq == null || eq.camera == null || eq.focalRatio == null) {
      return <Widget>[_Note(l10n.exposureAddCamera)];
    }
    final ImagingPlan imaging = ImagingCalculator.analyze(
      eq,
      declinationDeg: target.decDeg,
      bortleClass: plan.darkSky.bortle,
    );
    final ExposureRecommendation exposure = imaging.exposure!;
    final double untracked = imaging.npf!.fullSeconds;
    final Widget basis = _Note(
      l10n.exposureBasis(
        eq.name,
        plan.darkSky.bortle,
        _trackingLabel(l10n, imaging.trackingMode),
      ),
    );
    final Widget? tracks = imaging.trackingMode == TrackingMode.untracked
        ? _Note(l10n.exposureSmartNote)
        : null;
    final Widget longest = _Figure(
      label: l10n.exposureUntracked,
      value: l10n.exposureSeconds(_seconds(untracked)),
    );
    final bool isStar =
        c.category == TargetCategory.star ||
        c.category == TargetCategory.doubleStar ||
        c.category == TargetCategory.variableStar;
    if (isStar) {
      return <Widget>[
        basis,
        ?tracks,
        longest,
        _Note(l10n.exposureStarNote),
        _Note(l10n.exposureStartingNote),
      ];
    }
    final int visibleMinutes = target.visibleSpans.fold<int>(
      0,
      (int sum, span) => sum + span.duration.inMinutes,
    );
    return <Widget>[
      basis,
      ?tracks,
      ..._figures(l10n, exposure, plan.darkSky.bortle, visibleMinutes),
      longest,
      _Note(l10n.exposureStartingNote),
    ];
  }
}

/// Wide-field starting points for the Milky Way, using the camera of the
/// selected equipment with a few wide lenses.
class MilkyWayExposureAdvice extends StatelessWidget {
  const MilkyWayExposureAdvice({required this.bortle, super.key});

  /// Sky class of the site; `null` while unknown, which counts as 4.
  final int? bortle;

  /// Example lenses as (focal length mm, focal ratio). Equipment profiles
  /// start at 50 mm, so a wide lens cannot be saved as one.
  static const List<(double, double)> _lenses = <(double, double)>[
    (14, 2.8),
    (24, 2.8),
  ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EquipmentProfile? eq = context
        .dependOnInheritedWidgetOfExactType<EquipmentScope>()
        ?.equipment
        .value
        .selected;
    final CameraSpec? camera = eq?.camera;
    final List<Widget> children = <Widget>[];
    if (eq == null || camera == null) {
      children.add(_Note(l10n.exposureAddCamera));
    } else {
      final int sky = bortle ?? 4;
      final TrackingMode mode = ImagingCalculator.trackingModeFor(eq);
      children.add(
        _Note(l10n.exposureBasis(eq.name, sky, _trackingLabel(l10n, mode))),
      );
      for (final (double focal, double ratio) in _lenses) {
        final FieldOfView fov = FieldOfView.fromOptics(
          focalLengthMm: focal,
          apertureMm: focal / ratio,
          sensorWidthMm: camera.sensorWidthMm,
          sensorHeightMm: camera.sensorHeightMm,
          pixelSizeUm: camera.pixelSizeUm,
        );
        final NpfResult npf = NpfResult.compute(
          focalRatio: ratio,
          focalLengthMm: focal,
          pixelSizeUm: camera.pixelSizeUm,
          declinationDeg: ImagingCalculator.fieldMinimumDeclination(
            GalacticCoordinates.coreDecDeg,
            fov.diagonalDeg,
          ),
        );
        final ExposureRecommendation exposure = ExposureRecommendation.suggest(
          focalRatio: ratio,
          focalLengthMm: focal,
          trackingMode: mode,
          npf: npf,
          bortleClass: sky,
        );
        children.add(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.exposureMilkyWayExample('${focal.round()}', '$ratio'),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: StarNoteTheme.of(context).palette.text),
              ),
              ..._figures(l10n, exposure, sky, 0),
              _Figure(
                label: l10n.exposureUntracked,
                value: l10n.exposureSeconds(_seconds(npf.fullSeconds)),
              ),
            ],
          ),
        );
      }
      children.add(_Note(l10n.exposureStartingNote));
    }
    return _Frame(
      key: const ValueKey<String>('milky-way-exposure'),
      heading: l10n.exposureMilkyWayHeading,
      children: children,
    );
  }
}

/// Rounded down, so the shown figure never exceeds the calculated limit.
double _shownSeconds(double seconds) => seconds >= 10
    ? seconds.floorToDouble()
    : (seconds * 10).floor().clamp(1, 100) / 10;

String _seconds(double seconds) {
  final double shown = _shownSeconds(seconds);
  return shown.toStringAsFixed(shown >= 10 ? 0 : 1);
}

String _trackingLabel(AppLocalizations l10n, TrackingMode mode) =>
    switch (mode) {
      TrackingMode.untracked => l10n.exposureTrackingNone,
      TrackingMode.equatorialMount => l10n.exposureTrackingEq,
      TrackingMode.guidedEquatorial => l10n.exposureTrackingGuided,
    };

List<Widget> _figures(
  AppLocalizations l10n,
  ExposureRecommendation exposure,
  int bortle,
  int visibleMinutes,
) {
  final double sub = _shownSeconds(exposure.recommendedSubSec);
  final int minutes = ImagingCalculator.suggestedTotalMinutes(
    trackingMode: exposure.trackingMode,
    bortleClass: bortle,
    visibleMinutes: visibleMinutes,
  );
  return <Widget>[
    _Figure(
      label: l10n.exposureSingle,
      value: l10n.exposureSeconds(_seconds(exposure.recommendedSubSec)),
      note: switch (exposure.limitReason) {
        ExposureLimitReason.starTrailing => l10n.exposureLimitTrails,
        ExposureLimitReason.trackingDrift => l10n.exposureLimitDrift,
        ExposureLimitReason.skyBackground => l10n.exposureLimitSky,
        ExposureLimitReason.filterPassband => l10n.exposureLimitFilter,
      },
    ),
    _Figure(
      label: l10n.exposureFrames,
      value: l10n.exposureCount((minutes * 60 / sub).ceil()),
    ),
    _Figure(label: l10n.exposureTotal, value: l10n.exposureMinutes(minutes)),
  ];
}

class _Frame extends StatelessWidget {
  const _Frame({required this.heading, required this.children, super.key});

  final String heading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            heading,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: p.text),
          ),
          for (final Widget child in children) ...<Widget>[
            const SizedBox(height: 8),
            child,
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.note});

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextStyle? small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: <Widget>[
              Text(label, style: small?.copyWith(color: p.text)),
              Text(value, style: sn.figures(size: 14)),
            ],
          ),
          if (note != null) Text(note!, style: small?.copyWith(color: p.muted)),
        ],
      ),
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
