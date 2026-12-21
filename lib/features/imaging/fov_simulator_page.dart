import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/data/catalog_database.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/imaging/imaging.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/type_scale.dart';
import '../equipment/equipment_controller.dart';
import 'fov_canvas.dart';

/// Function that returns catalog stars for plotting in [FovSimulatorPage].
typedef FovStarsLoader = Future<List<FovStar>> Function();

/// Field-of-view simulator page displaying real catalog stars behind a
/// rotatable camera frame or eyepiece field stop.
class FovSimulatorPage extends StatefulWidget {
  const FovSimulatorPage({
    required this.targetLabel,
    required this.centerRaDeg,
    required this.centerDecDeg,
    super.key,
    this.targetShape,
    this.starsLoader,
    this.initialMode,
  });

  final String targetLabel;
  final double centerRaDeg;
  final double centerDecDeg;
  final FovTargetShape? targetShape;

  /// Optional override for loading catalog stars (used in widget tests).
  final FovStarsLoader? starsLoader;

  final FovMode? initialMode;

  @override
  State<FovSimulatorPage> createState() => _FovSimulatorPageState();
}

class _FovSimulatorPageState extends State<FovSimulatorPage> {
  static const double _fallbackFocalLengthMm = 400;
  static const double _fallbackApertureMm = 80;
  static final CameraSpec _fallbackCameraSpec = CameraSpec(
    sensorWidthMm: 36,
    sensorHeightMm: 24,
    pixelSizeUm: 5.9,
  );
  static const List<double> _defaultEyepiecesMm = <double>[25, 10, 6];
  static const List<double> _afovPresetsDeg = <double>[50, 68, 82];

  late FovMode _mode;
  bool _modeInitialized = false;
  double _rotationDeg = 0;
  double _selectedAfovDeg = 68;
  double? _selectedEyepieceMm;

  List<FovStar> _stars = const <FovStar>[];
  bool _loadingStars = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode ?? FovMode.camera;
    unawaited(_loadStars());
  }

  Future<void> _loadStars() async {
    try {
      final List<FovStar> loaded;
      if (widget.starsLoader != null) {
        loaded = await widget.starsLoader!();
      } else {
        final CatalogDatabase db = await CatalogDatabase.openAsset();
        try {
          final List<StarRow> rows = await db.starsBrighterThan(6.5);
          loaded = <FovStar>[
            for (final StarRow row in rows) FovStar.fromStarRow(row),
          ];
        } finally {
          await db.close();
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _stars = loaded;
        _loadingStars = false;
        _loadFailed = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingStars = false;
        _loadFailed = true;
      });
    }
  }

  void _setRotation(double value) {
    double wrapped = ((value % 360) + 360) % 360;
    if (wrapped >= 360) {
      wrapped = 0;
    }
    setState(() {
      _rotationDeg = wrapped;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final EquipmentController equipment = EquipmentScope.of(context);

    return ListenableBuilder(
      listenable: equipment,
      builder: (BuildContext context, Widget? _) {
        final EquipmentProfile? active = equipment.value.selected;
        final bool hasOptics =
            active?.focalLengthMm != null && active?.apertureMm != null;
        final double focalLengthMm =
            active?.focalLengthMm ?? _fallbackFocalLengthMm;
        final double apertureMm = active?.apertureMm ?? _fallbackApertureMm;
        final bool hasCamera = active?.camera != null;
        final CameraSpec camera = active?.camera ?? _fallbackCameraSpec;

        if (!_modeInitialized) {
          _modeInitialized = true;
          if (widget.initialMode == null) {
            _mode = hasCamera ? FovMode.camera : FovMode.eyepiece;
          }
        }

        final List<double> eyepieces =
            (active != null && active.eyepieceFocalLengthsMm.isNotEmpty)
            ? active.eyepieceFocalLengthsMm
            : _defaultEyepiecesMm;
        final double activeEyepieceMm =
            (_selectedEyepieceMm != null &&
                eyepieces.contains(_selectedEyepieceMm))
            ? _selectedEyepieceMm!
            : eyepieces.first;

        final FieldOfView cameraFov = FieldOfView.fromOptics(
          focalLengthMm: focalLengthMm,
          apertureMm: apertureMm,
          sensorWidthMm: camera.sensorWidthMm,
          sensorHeightMm: camera.sensorHeightMm,
          pixelSizeUm: camera.pixelSizeUm,
        );
        final EyepieceFov eyepieceFov = EyepieceFov.compute(
          focalLengthMm: focalLengthMm,
          eyepieceFocalLengthMm: activeEyepieceMm,
          apparentFovDeg: _selectedAfovDeg,
        );

        final double displayRadiusArcmin = FovProjection.displayRadiusArcmin(
          mode: _mode,
          cameraFov: cameraFov,
          eyepieceFov: eyepieceFov,
          target: widget.targetShape,
        );
        final FovProjection projection = FovProjection(
          centerRaDeg: widget.centerRaDeg,
          centerDecDeg: widget.centerDecDeg,
        );
        final List<ProjectedFovStar> projectedStars = projection.filterStars(
          _stars,
          radiusArcmin: displayRadiusArcmin * 1.45,
          rotationDeg: _rotationDeg,
        );

        final bool fitsTarget = widget.targetShape == null
            ? true
            : (_mode == FovMode.camera
                  ? cameraFov.fitsTarget(
                      majorArcmin: widget.targetShape!.majorArcmin,
                      minorArcmin: widget.targetShape!.minorArcmin,
                    )
                  : widget.targetShape!.majorArcmin <=
                        eyepieceFov.trueFovArcmin);

        final String degLabel = '${_rotationDeg.round() % 360}';

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '${l10n.fovSimTitle} · ${widget.targetLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    // Mode selector (Camera / Eyepiece)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        _ModeChip(
                          key: const ValueKey<String>('fov-mode-camera'),
                          label: l10n.fovSimModeCamera,
                          selected: _mode == FovMode.camera,
                          onTap: () => setState(() => _mode = FovMode.camera),
                        ),
                        _ModeChip(
                          key: const ValueKey<String>('fov-mode-eyepiece'),
                          label: l10n.fovSimModeEyepiece,
                          selected: _mode == FovMode.eyepiece,
                          onTap: () => setState(() => _mode = FovMode.eyepiece),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Hints for missing optics/camera or load failure
                    if (!hasOptics)
                      _NoticeStrip(text: l10n.fovSimNoOpticsHint, palette: p),
                    if (_mode == FovMode.camera && !hasCamera)
                      _NoticeStrip(text: l10n.fovSimNoCameraHint, palette: p),
                    if (_loadFailed)
                      _NoticeStrip(text: l10n.fovSimLoadError, palette: p),

                    // Finding chart canvas
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: FovCanvas(
                          mode: _mode,
                          displayRadiusArcmin: displayRadiusArcmin,
                          projectedStars: projectedStars,
                          rotationDeg: _rotationDeg,
                          cameraFov: cameraFov,
                          eyepieceFov: eyepieceFov,
                          targetShape: widget.targetShape,
                          northLabel: l10n.fovSimNorth,
                          eastLabel: l10n.fovSimEast,
                          semanticsLabel: l10n.fovSimCanvasSemantics(
                            widget.targetLabel,
                            degLabel,
                            projectedStars.length,
                          ),
                          onRotationDeltaDeg: (double delta) =>
                              _setRotation(_rotationDeg + delta),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.fovSimDragHint,
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                    const SizedBox(height: 16),

                    // Rotation control
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.fovSimRotationLabel,
                            style: TextStyle(fontSize: 14, color: p.text),
                          ),
                        ),
                        Text(
                          '$degLabel°',
                          key: const ValueKey<String>('fov-rotation-readout'),
                          style: TextStyle(
                            fontFamily: Fonts.mono,
                            fontSize: 14,
                            color: p.accent,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      key: const ValueKey<String>('fov-rotation-slider'),
                      value: _rotationDeg,
                      min: 0,
                      max: 360,
                      onChanged: _setRotation,
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        OutlinedButton(
                          key: const ValueKey<String>('fov-rotate-reset'),
                          onPressed: () => _setRotation(0),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: p.rule),
                            foregroundColor: p.text,
                            minimumSize: const Size(0, 36),
                          ),
                          child: Text(l10n.fovSimRotateReset),
                        ),
                        OutlinedButton(
                          key: const ValueKey<String>('fov-rotate-90'),
                          onPressed: () => _setRotation(_rotationDeg + 90),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: p.rule),
                            foregroundColor: p.text,
                            minimumSize: const Size(0, 36),
                          ),
                          child: Text(l10n.fovSimRotate90),
                        ),
                      ],
                    ),

                    // Eyepiece selectors when in Eyepiece mode
                    if (_mode == FovMode.eyepiece) ...<Widget>[
                      const SizedBox(height: 16),
                      Text(
                        l10n.fovSimEyepieceLabel,
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final double ep in eyepieces)
                            _ModeChip(
                              label: '${ep.toStringAsFixed(0)} mm',
                              selected: ep == activeEyepieceMm,
                              onTap: () =>
                                  setState(() => _selectedEyepieceMm = ep),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.fovSimAfovLabel,
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final double afov in _afovPresetsDeg)
                            _ModeChip(
                              label: '${afov.toStringAsFixed(0)}°',
                              selected: afov == _selectedAfovDeg,
                              onTap: () =>
                                  setState(() => _selectedAfovDeg = afov),
                            ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 20),
                    Divider(color: p.rule, height: 1),

                    // Readout ledger
                    if (_mode == FovMode.camera) ...<Widget>[
                      _LedgerRow(
                        label: l10n.fovSimFovSizeLabel,
                        value:
                            '${_formatAngle(cameraFov.widthArcmin)} × ${_formatAngle(cameraFov.heightArcmin)}',
                      ),
                      _LedgerRow(
                        label: l10n.fovSimImageScaleLabel,
                        value:
                            '${cameraFov.imageScaleArcsecPerPx.toStringAsFixed(2)}″/px',
                      ),
                      _LedgerRow(
                        label: l10n.fovSimSamplingLabel,
                        value: switch (cameraFov.assessSampling()) {
                          SamplingAssessment.optimal =>
                            l10n.fovSimSamplingOptimal,
                          SamplingAssessment.oversampled =>
                            l10n.fovSimSamplingOversampled,
                          SamplingAssessment.undersampled =>
                            l10n.fovSimSamplingUndersampled,
                        },
                      ),
                    ] else ...<Widget>[
                      _LedgerRow(
                        label: l10n.fovSimFovSizeLabel,
                        value: _formatAngle(eyepieceFov.trueFovArcmin),
                      ),
                      _LedgerRow(
                        label: l10n.fovSimMagnificationLabel,
                        value:
                            '${eyepieceFov.magnification.toStringAsFixed(0)}×',
                      ),
                    ],
                    if (widget.targetShape != null)
                      _LedgerRow(
                        label: l10n.fovSimFitsLabel,
                        value: fitsTarget
                            ? l10n.fovSimFitsYes
                            : l10n.fovSimFitsTight,
                        highlight: fitsTarget,
                      ),
                    _LedgerRow(
                      label: l10n.fovSimStarCountLabel,
                      value: _loadingStars ? '…' : '${projectedStars.length}',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatAngle(double arcmin) {
    if (arcmin >= 60) {
      return '${(arcmin / 60).toStringAsFixed(2)}°';
    }
    return '${arcmin.toStringAsFixed(1)}′';
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? p.surface : null,
        side: BorderSide(color: selected ? p.accent : p.rule),
        foregroundColor: selected ? p.accent : p.text,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: const Size(0, 36),
      ),
      child: Text(label),
    );
  }
}

class _NoticeStrip extends StatelessWidget {
  const _NoticeStrip({required this.text, required this.palette});

  final String text;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.rule),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(text, style: TextStyle(fontSize: 12, color: palette.muted)),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule, width: 0.75)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 14, color: p.muted),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontFamily: Fonts.mono,
                  fontSize: 14,
                  color: highlight ? p.accent : p.text,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
