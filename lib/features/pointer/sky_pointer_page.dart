import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/plan/tonight_plan.dart';
import '../../core/sensors/sensors.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../tonight/tonight_format.dart';
import 'sky_pointer_reticle.dart';

/// Live sky-pointing page using the device gyroscope and magnetometer to show
/// a directional arrow toward [target].
///
/// On platforms without orientation sensors (such as Windows desktops), the
/// page degrades cleanly to an explanatory notice with manual azimuth/altitude
/// preview sliders so the reticle remains inspectable.
class SkyPointerPage extends StatefulWidget {
  const SkyPointerPage({
    required this.target,
    required this.plan,
    super.key,
    this.sensor,
    this.now,
    this.liveClock = true,
  });

  final PlannedTarget target;
  final TonightPlan plan;

  /// Optional sensor override for tests or custom hardware sources.
  final OrientationSensor? sensor;

  /// Pinned instant for deterministic tests; defaults to `DateTime.now().toUtc()`.
  final DateTime? now;

  /// Whether to periodically refresh the interpolated target position.
  final bool liveClock;

  @override
  State<SkyPointerPage> createState() => _SkyPointerPageState();
}

class _SkyPointerPageState extends State<SkyPointerPage> {
  static const double _smoothingAlpha = 0.25;

  late final OrientationSensor _sensor;
  StreamSubscription<OrientationReading>? _subscription;
  Timer? _clockTimer;

  OrientationReading? _reading;
  bool _sensorUnavailable = false;
  late DateTime _referenceTimeUtc;

  // Manual preview orientation used when live sensors are unavailable.
  double _manualAzimuthDeg = 180.0;
  double _manualAltitudeDeg = 35.0;

  @override
  void initState() {
    super.initState();
    ScreenKeepAwake.acquire();
    _sensor = widget.sensor ?? AndroidOrientationSensor();
    _referenceTimeUtc = (widget.now ?? DateTime.now()).toUtc();

    final InterpolatedTargetPosition initialTarget = _targetPosition;
    // Offset initial preview slightly from the target so the arrow is visible.
    _manualAzimuthDeg = SkyPointerMath.normalizeAzimuth(
      initialTarget.position.azimuthDeg - 20.0,
    );
    _manualAltitudeDeg = (initialTarget.position.altitudeDeg - 12.0).clamp(
      -10.0,
      90.0,
    );

    if (_sensor.isSupported) {
      _subscription = _sensor
          .readings(
            latitudeDeg: widget.plan.site.latitudeDeg,
            longitudeDeg: widget.plan.site.longitudeDeg,
            elevationM: widget.plan.site.elevationM,
          )
          .listen(
            _onSensorReading,
            onError: (Object _) {
              if (!mounted) return;
              setState(() {
                _sensorUnavailable = true;
              });
            },
            cancelOnError: false,
          );
    } else {
      _sensorUnavailable = true;
    }

    if (widget.liveClock && widget.now == null) {
      _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        if (!mounted) return;
        setState(() {
          _referenceTimeUtc = DateTime.now().toUtc();
        });
      });
    }
  }

  void _onSensorReading(OrientationReading next) {
    if (!mounted) return;
    setState(() {
      _sensorUnavailable = false;
      _reading = _reading == null
          ? next
          : _reading!.smoothedToward(next, _smoothingAlpha);
    });
  }

  @override
  void dispose() {
    ScreenKeepAwake.release();
    unawaited(_subscription?.cancel());
    _clockTimer?.cancel();
    super.dispose();
  }

  InterpolatedTargetPosition get _targetPosition =>
      TargetPositionInterpolator.at(
        target: widget.target,
        plan: widget.plan,
        utcTime: widget.now?.toUtc() ?? _referenceTimeUtc,
      );

  OrientationReading? get _effectiveReading {
    if (_sensorUnavailable) {
      return OrientationReading.fromAim(
        azimuthDeg: _manualAzimuthDeg,
        altitudeDeg: _manualAltitudeDeg,
      );
    }
    return _reading;
  }

  String _accuracyLabel(OrientationAccuracy accuracy, AppLocalizations l10n) =>
      switch (accuracy) {
        OrientationAccuracy.high => l10n.skyPointerAccuracyHigh,
        OrientationAccuracy.medium => l10n.skyPointerAccuracyMedium,
        OrientationAccuracy.low => l10n.skyPointerAccuracyLow,
        OrientationAccuracy.unreliable => l10n.skyPointerAccuracyUnreliable,
        OrientationAccuracy.unknown => l10n.skyPointerAccuracyUnknown,
      };

  String _sourceLabel(OrientationSensorSource source, AppLocalizations l10n) =>
      switch (source) {
        OrientationSensorSource.rotationVector =>
          l10n.skyPointerSourceRotationVector,
        OrientationSensorSource.geomagneticRotationVector =>
          l10n.skyPointerSourceGeomagnetic,
        OrientationSensorSource.accelMagnetometer =>
          l10n.skyPointerSourceAccelMag,
        OrientationSensorSource.simulated => l10n.skyPointerSourceSimulated,
      };

  String _cueText(SkyPointerGuidance guidance, AppLocalizations l10n) {
    if (guidance.isOnTarget) {
      return l10n.skyPointerOnTarget;
    }
    final List<String> parts = <String>[];
    final double absAz = guidance.deltaAzimuthDeg.abs();
    final double absAlt = guidance.deltaAltitudeDeg.abs();
    if (absAz >= 2.0) {
      final String degStr = absAz.round().toString();
      parts.add(
        guidance.deltaAzimuthDeg > 0
            ? l10n.skyPointerTurnRight(degStr)
            : l10n.skyPointerTurnLeft(degStr),
      );
    }
    if (absAlt >= 2.0) {
      final String degStr = absAlt.round().toString();
      parts.add(
        guidance.deltaAltitudeDeg > 0
            ? l10n.skyPointerRaise(degStr)
            : l10n.skyPointerLower(degStr),
      );
    }
    if (parts.isEmpty) {
      return l10n.skyPointerAligned;
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final CatalogCandidate c = widget.target.candidate;
    final String primaryName = TonightFormat.displayName(c, l10n, locale);
    final InterpolatedTargetPosition targetPos = _targetPosition;
    final double targetAz = targetPos.position.azimuthDeg;
    final double targetAlt = targetPos.position.altitudeDeg;
    final String targetCompass = TonightFormat.compassLabel(
      CompassDirection.fromAzimuth(targetAz),
      l10n,
    );

    final OrientationReading? reading = _effectiveReading;
    final SkyPointerGuidance? guidance = reading == null
        ? null
        : SkyPointerMath.computeGuidance(
            reading: reading,
            targetAzimuthDeg: targetAz,
            targetAltitudeDeg: targetAlt,
          );

    final String sepText = guidance == null
        ? '—'
        : '${guidance.separationDeg.toStringAsFixed(1)}°';
    final Color statusColor = guidance == null
        ? p.muted
        : (guidance.isOnTarget
              ? p.good
              : (guidance.isBehindObserver ? p.signal : p.accent));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.skyPointerTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Target identity header.
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(color: p.rule),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            primaryName,
                            style: text.titleLarge?.copyWith(color: p.text),
                          ),
                          if (primaryName != c.designation)
                            Text(c.designation, style: sn.figures(muted: true)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.skyPointerHint,
                        style: text.bodyMedium?.copyWith(color: p.muted),
                      ),
                    ],
                  ),
                ),

                if (targetPos.isBelowHorizon) ...<Widget>[
                  const SizedBox(height: 12),
                  _NoticeBanner(
                    text: l10n.skyPointerBelowHorizon,
                    color: p.signal,
                    palette: p,
                    key: const ValueKey<String>('sky-pointer-below-horizon'),
                  ),
                ],

                if (!targetPos.isLiveInWindow) ...<Widget>[
                  const SizedBox(height: 12),
                  _NoticeBanner(
                    text: l10n.skyPointerOutsideWindow,
                    color: p.muted,
                    palette: p,
                    key: const ValueKey<String>('sky-pointer-outside-window'),
                  ),
                ],

                if (_sensorUnavailable) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    key: const ValueKey<String>('sky-pointer-unsupported'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surface,
                      border: Border.all(color: p.rule),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.skyPointerUnsupportedTitle,
                          style: text.titleMedium?.copyWith(color: p.text),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.skyPointerUnsupportedBody,
                          style: text.bodyMedium?.copyWith(color: p.muted),
                        ),
                      ],
                    ),
                  ),
                ],

                if (!_sensorUnavailable && reading == null) ...<Widget>[
                  const SizedBox(height: 12),
                  _NoticeBanner(
                    text: l10n.skyPointerWaitingSensor,
                    color: p.muted,
                    palette: p,
                  ),
                ],

                if (!_sensorUnavailable &&
                    reading != null &&
                    reading.accuracy.needsCalibration) ...<Widget>[
                  const SizedBox(height: 12),
                  _NoticeBanner(
                    text: l10n.skyPointerCalibrationHint,
                    color: p.signal,
                    palette: p,
                    key: const ValueKey<String>('sky-pointer-calibration'),
                  ),
                ],

                const SizedBox(height: 20),

                // Centered precision reticle.
                Center(
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final double reticleSize = box.maxWidth.clamp(
                        200.0,
                        260.0,
                      );
                      return SkyPointerReticle(
                        key: const ValueKey<String>('sky-pointer-reticle'),
                        guidance: guidance,
                        palette: p,
                        size: reticleSize,
                        semanticLabel: l10n.skyPointerReticleSemantics(
                          guidance == null
                              ? '—'
                              : guidance.separationDeg.toStringAsFixed(1),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Primary angular separation readout & directional cue.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(
                      color: guidance != null && guidance.isOnTarget
                          ? p.good
                          : p.rule,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        l10n.skyPointerSeparationLabel,
                        style: text.labelMedium?.copyWith(color: p.muted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sepText,
                        key: const ValueKey<String>('sky-pointer-separation'),
                        style: sn
                            .figures(size: 32)
                            .copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      if (guidance != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          _cueText(guidance, l10n),
                          key: const ValueKey<String>('sky-pointer-cue'),
                          textAlign: TextAlign.center,
                          style: text.bodyLarge?.copyWith(
                            color: guidance.isOnTarget ? p.good : p.text,
                          ),
                        ),
                        if (guidance.isBehindObserver) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            l10n.skyPointerBehindNote,
                            textAlign: TextAlign.center,
                            style: text.bodySmall?.copyWith(color: p.signal),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Coordinate ledger table.
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: p.rule),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    children: <Widget>[
                      _LedgerRow(
                        label: l10n.skyPointerTargetLabel,
                        value:
                            '${SkyFormat.azimuth(targetAz)} $targetCompass · ${SkyFormat.signedDeg(targetAlt)}',
                        palette: p,
                        mono: sn.figures(size: 13),
                      ),
                      Divider(height: 1, thickness: 1, color: p.rule),
                      _LedgerRow(
                        label: l10n.skyPointerAimLabel,
                        value: reading == null
                            ? '—'
                            : '${SkyFormat.azimuth(reading.azimuthDeg)} ${TonightFormat.compassLabel(CompassDirection.fromAzimuth(reading.azimuthDeg), l10n)} · ${SkyFormat.signedDeg(reading.altitudeDeg)}',
                        palette: p,
                        mono: sn.figures(size: 13),
                      ),
                      if (reading != null) ...<Widget>[
                        Divider(height: 1, thickness: 1, color: p.rule),
                        _LedgerRow(
                          label: l10n.skyPointerAccuracyLabel,
                          value:
                              '${_accuracyLabel(reading.accuracy, l10n)} · ${_sourceLabel(reading.source, l10n)}',
                          valueColor: reading.accuracy.needsCalibration
                              ? p.signal
                              : p.text,
                          palette: p,
                          mono: sn.figures(size: 13),
                        ),
                        if (reading.declinationDeg != null) ...<Widget>[
                          Divider(height: 1, thickness: 1, color: p.rule),
                          _LedgerRow(
                            key: const ValueKey<String>(
                              'sky-pointer-declination',
                            ),
                            label: l10n.skyPointerDeclinationLabel,
                            value: l10n.skyPointerDeclinationApplied(
                              SkyFormat.signedDeg(reading.declinationDeg!),
                            ),
                            palette: p,
                            mono: sn.figures(size: 13),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),

                if (_sensorUnavailable) ...<Widget>[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      border: Border.all(color: p.rule),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.skyPointerPreviewHeading,
                          style: text.titleMedium?.copyWith(color: p.text),
                        ),
                        const SizedBox(height: 12),
                        _SliderRow(
                          label: l10n.skyPointerPreviewAzimuth,
                          valueText: SkyFormat.azimuth(_manualAzimuthDeg),
                          value: _manualAzimuthDeg,
                          min: 0,
                          max: 359,
                          palette: p,
                          mono: sn.figures(size: 13),
                          sliderKey: const ValueKey<String>(
                            'sky-pointer-manual-az',
                          ),
                          onChanged: (double v) {
                            setState(() {
                              _manualAzimuthDeg = v;
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        _SliderRow(
                          label: l10n.skyPointerPreviewAltitude,
                          valueText: SkyFormat.signedDeg(
                            _manualAltitudeDeg,
                            digits: 0,
                          ),
                          value: _manualAltitudeDeg,
                          min: -10,
                          max: 90,
                          palette: p,
                          mono: sn.figures(size: 13),
                          sliderKey: const ValueKey<String>(
                            'sky-pointer-manual-alt',
                          ),
                          onChanged: (double v) {
                            setState(() {
                              _manualAltitudeDeg = v;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Text(
                  l10n.skyPointerMagneticNote,
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.text,
    required this.color,
    required this.palette,
    super.key,
  });

  final String text;
  final Color color;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: color == palette.muted ? palette.text : color),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.label,
    required this.value,
    required this.palette,
    required this.mono,
    this.valueColor,
    super.key,
  });

  final String label;
  final String value;
  final Palette palette;
  final TextStyle mono;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 2,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: palette.muted),
          ),
          Text(
            value,
            style: mono.copyWith(
              fontSize: 13,
              color: valueColor ?? palette.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.palette,
    required this.mono,
    required this.sliderKey,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final Palette palette;
  final TextStyle mono;
  final Key sliderKey;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: palette.muted),
              ),
            ),
            Text(
              valueText,
              style: mono.copyWith(fontSize: 13, color: palette.text),
            ),
          ],
        ),
        Slider(
          key: sliderKey,
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
