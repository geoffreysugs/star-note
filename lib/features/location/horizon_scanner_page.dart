import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/geo/horizon_profile.dart';
import '../../core/sensors/sensors.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';

/// Guided 360° phone horizon scanner that records local skyline obstructions
/// (buildings, trees, terrain) into a [HorizonProfile] using the device
/// orientation sensor.
///
/// Pops with the scanned [HorizonProfile] when the user taps Apply, or `null`
/// if cancelled via Back. On platforms without gyro/compass sensors (such as
/// Windows), degrades cleanly to a manual slider preview so the scanner can
/// still be inspected and tested.
class HorizonScannerPage extends StatefulWidget {
  const HorizonScannerPage({
    super.key,
    this.initialProfile,
    this.siteName,
    this.latitudeDeg,
    this.longitudeDeg,
    this.elevationM = 0.0,
    this.sensor,
  });

  final HorizonProfile? initialProfile;
  final String? siteName;
  final double? latitudeDeg;
  final double? longitudeDeg;
  final double elevationM;

  /// Optional sensor override for tests or custom hardware sources.
  final OrientationSensor? sensor;

  @override
  State<HorizonScannerPage> createState() => _HorizonScannerPageState();
}

class _HorizonScannerPageState extends State<HorizonScannerPage> {
  static const double _smoothingAlpha = 0.30;

  late final OrientationSensor _sensor;
  late final HorizonScanner _scanner;
  StreamSubscription<OrientationReading>? _subscription;

  OrientationReading? _reading;
  bool _sensorUnavailable = false;
  bool _recording = false;

  // Manual preview sliders used when live orientation sensors are unavailable.
  double _manualAzimuthDeg = 0.0;
  double _manualAltitudeDeg = 15.0;

  @override
  void initState() {
    super.initState();
    ScreenKeepAwake.acquire();
    _sensor = widget.sensor ?? AndroidOrientationSensor();
    _scanner = HorizonScanner(baseProfile: widget.initialProfile);

    if (_sensor.isSupported) {
      _subscription = _sensor
          .readings(
            latitudeDeg: widget.latitudeDeg,
            longitudeDeg: widget.longitudeDeg,
            elevationM: widget.elevationM,
          )
          .listen(
            _onSensorReading,
            onError: (Object _) {
              if (!mounted) {
                return;
              }
              setState(() {
                _sensorUnavailable = true;
                _recording = false;
                _scanner.breakContinuity();
              });
            },
            cancelOnError: false,
          );
    } else {
      _sensorUnavailable = true;
    }
  }

  void _onSensorReading(OrientationReading next) {
    if (!mounted) {
      return;
    }
    final OrientationReading smoothed = _reading == null
        ? next
        : _reading!.smoothedToward(next, _smoothingAlpha);
    setState(() {
      _sensorUnavailable = false;
      _reading = smoothed;
      if (_recording) {
        _scanner.recordReading(smoothed);
      }
    });
  }

  @override
  void dispose() {
    ScreenKeepAwake.release();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  OrientationReading? get _effectiveReading {
    if (_sensorUnavailable) {
      return OrientationReading.fromAim(
        azimuthDeg: _manualAzimuthDeg,
        altitudeDeg: _manualAltitudeDeg,
      );
    }
    return _reading;
  }

  void _toggleRecording() {
    setState(() {
      if (_recording) {
        _recording = false;
        _scanner.breakContinuity();
      } else {
        _recording = true;
        final OrientationReading? current = _reading;
        if (current != null) {
          _scanner.recordReading(current);
        }
      }
    });
  }

  void _recordSinglePoint() {
    final OrientationReading? current = _effectiveReading;
    if (current == null) {
      return;
    }
    setState(() {
      if (_sensorUnavailable) {
        _scanner.recordSample(
          azimuthDeg: _manualAzimuthDeg,
          altitudeDeg: _manualAltitudeDeg,
          allowBridge: false,
        );
      } else {
        _scanner.recordReading(current);
        _scanner.breakContinuity();
      }
    });
  }

  void _resetScan() {
    setState(() {
      _recording = false;
      _scanner.reset();
    });
  }

  void _apply() {
    Navigator.of(context).pop(_scanner.buildProfile());
  }

  String _compassLabel(AppLocalizations l10n, double azDeg) {
    final double wrapped = HorizonProfile.normalizeAzimuth(azDeg);
    final int sector = ((wrapped + 22.5) ~/ 45) % 8;
    return switch (sector) {
      0 => l10n.compassN,
      1 => l10n.compassNE,
      2 => l10n.compassE,
      3 => l10n.compassSE,
      4 => l10n.compassS,
      5 => l10n.compassSW,
      6 => l10n.compassW,
      _ => l10n.compassNW,
    };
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

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final HorizonScanSnapshot snap = _scanner.snapshot();
    final OrientationReading? reading = _effectiveReading;
    final int coveragePct = (snap.coverageFraction * 100).round();
    final int missingPct = 100 - coveragePct;
    final bool hasBaseObstructions =
        widget.initialProfile != null && widget.initialProfile!.hasObstructions;
    final bool unreliableActive =
        !_sensorUnavailable &&
        reading != null &&
        reading.accuracy == OrientationAccuracy.unreliable;
    final bool missingCoordsForDeclination =
        _sensor.isSupported &&
        !_sensorUnavailable &&
        (widget.latitudeDeg == null || widget.longitudeDeg == null);

    final String statusText = _recording
        ? l10n.horizonScanStatusRecording
        : (snap.hasSamples
              ? l10n.horizonScanStatusPaused
              : l10n.horizonScanStatusIdle);

    final String toggleLabel = _recording
        ? l10n.horizonScanPause
        : (snap.hasSamples ? l10n.horizonScanResume : l10n.horizonScanStart);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.horizonScanTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              key: const ValueKey<String>('horizonScanApply'),
              onPressed: snap.hasSamples ? _apply : null,
              child: Text(l10n.horizonScanApply),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.siteName != null &&
                    widget.siteName!.trim().isNotEmpty) ...<Widget>[
                  Text(widget.siteName!.trim(), style: text.titleMedium),
                  const SizedBox(height: 4),
                ],
                Text(l10n.horizonScanHint, style: text.bodySmall),

                if (_sensorUnavailable) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    key: const ValueKey<String>('horizon-scan-unsupported'),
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
                          l10n.horizonScanUnsupportedTitle,
                          style: text.titleMedium?.copyWith(color: p.text),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.horizonScanUnsupportedBody,
                          style: text.bodyMedium?.copyWith(color: p.muted),
                        ),
                      ],
                    ),
                  ),
                ],

                if (!_sensorUnavailable && reading == null) ...<Widget>[
                  const SizedBox(height: 12),
                  _ScanNotice(
                    text: l10n.skyPointerWaitingSensor,
                    color: p.muted,
                    palette: p,
                  ),
                ],

                if (unreliableActive) ...<Widget>[
                  const SizedBox(height: 12),
                  _ScanNotice(
                    key: const ValueKey<String>('horizon-scan-unreliable'),
                    text: l10n.horizonScanStatusUnreliable,
                    color: p.signal,
                    palette: p,
                  ),
                ] else if (!_sensorUnavailable &&
                    reading != null &&
                    reading.accuracy.needsCalibration) ...<Widget>[
                  const SizedBox(height: 12),
                  _ScanNotice(
                    key: const ValueKey<String>('horizon-scan-calibration'),
                    text: l10n.skyPointerCalibrationHint,
                    color: p.signal,
                    palette: p,
                  ),
                ],

                const SizedBox(height: 16),

                // 360-degree azimuth coverage dial.
                Center(
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final double dialSize = box.maxWidth.clamp(190.0, 236.0);
                      return Semantics(
                        label: l10n.horizonScanDialSemantics(coveragePct),
                        child: SizedBox(
                          key: const ValueKey<String>('horizon-scan-dial'),
                          width: dialSize,
                          height: dialSize,
                          child: CustomPaint(
                            painter: _HorizonScanDialPainter(
                              snapshot: snap,
                              reading: reading,
                              palette: p,
                              labelStyle: sn.figures(size: 11, muted: true),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // Primary live readout & coverage status box.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(
                      color: snap.isComplete
                          ? p.good
                          : (_recording ? p.accent : p.rule),
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 4,
                        children: <Widget>[
                          Text(
                            statusText,
                            key: const ValueKey<String>('horizon-scan-status'),
                            style: text.labelMedium?.copyWith(
                              color: _recording ? p.accent : p.muted,
                            ),
                          ),
                          Text(
                            l10n.horizonScanCoverage(
                              snap.coveredBinCount,
                              HorizonProfile.binCount,
                              coveragePct,
                            ),
                            key: const ValueKey<String>(
                              'horizon-scan-coverage',
                            ),
                            style: sn
                                .figures(size: 13)
                                .copyWith(
                                  color: snap.isComplete ? p.good : p.text,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        runSpacing: 4,
                        children: <Widget>[
                          Text(
                            reading == null
                                ? '—'
                                : '${reading.altitudeDeg.clamp(0.0, 90.0).toStringAsFixed(1)}°',
                            key: const ValueKey<String>('horizon-scan-alt'),
                            style: sn
                                .figures(size: 28)
                                .copyWith(
                                  color: _recording ? p.accent : p.text,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                          Text(
                            reading == null
                                ? '—'
                                : '${SkyFormat.azimuth(reading.azimuthDeg)} ${_compassLabel(l10n, reading.azimuthDeg)}',
                            key: const ValueKey<String>('horizon-scan-az'),
                            style: sn.figures(size: 15),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Controls row.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (!_sensorUnavailable)
                      FilledButton(
                        key: const ValueKey<String>('horizonScanToggle'),
                        onPressed: reading == null ? null : _toggleRecording,
                        child: Text(toggleLabel),
                      ),
                    if (_sensorUnavailable)
                      FilledButton(
                        key: const ValueKey<String>('horizonScanRecordPoint'),
                        onPressed: _recordSinglePoint,
                        child: Text(l10n.horizonScanRecordPoint),
                      )
                    else
                      TextButton(
                        key: const ValueKey<String>('horizonScanRecordPoint'),
                        onPressed: reading == null || unreliableActive
                            ? null
                            : _recordSinglePoint,
                        child: Text(l10n.horizonScanRecordPoint),
                      ),
                    TextButton(
                      key: const ValueKey<String>('horizonScanReset'),
                      onPressed: snap.hasSamples || _recording
                          ? _resetScan
                          : null,
                      child: Text(l10n.horizonScanReset),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Live 0..360° panoramic horizon silhouette strip.
                Semantics(
                  label: l10n.horizonScanPanoramaSemantics,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.surface,
                      border: Border.all(color: p.rule),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: SizedBox(
                      key: const ValueKey<String>('horizon-scan-panorama'),
                      height: 144,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _HorizonScanPanoramaPainter(
                          snapshot: snap,
                          baseProfile: widget.initialProfile,
                          reading: reading,
                          palette: p,
                          labelStyle: sn.figures(size: 11, muted: true),
                          compassLabels: <String>[
                            l10n.compassN,
                            l10n.compassE,
                            l10n.compassS,
                            l10n.compassW,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                if (snap.isComplete) ...<Widget>[
                  const SizedBox(height: 10),
                  _ScanNotice(
                    key: const ValueKey<String>('horizon-scan-complete'),
                    text: l10n.horizonScanComplete,
                    color: p.good,
                    palette: p,
                  ),
                ] else if (snap.hasSamples && missingPct > 0) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    hasBaseObstructions
                        ? l10n.horizonScanPartialMergeNote(missingPct)
                        : l10n.horizonScanPartialNote(missingPct),
                    key: const ValueKey<String>('horizon-scan-partial-note'),
                    style: text.bodySmall?.copyWith(color: p.muted),
                  ),
                ],

                const SizedBox(height: 14),

                // Instrument ledger (aim, peak, sensor accuracy, declination).
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: p.rule),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _LedgerRow(
                        label: l10n.horizonScanCurrentAim,
                        value: reading == null
                            ? '—'
                            : '${SkyFormat.azimuth(reading.azimuthDeg)} ${_compassLabel(l10n, reading.azimuthDeg)} · ${SkyFormat.signedDeg(reading.altitudeDeg)}',
                        palette: p,
                        mono: sn.figures(size: 13),
                      ),
                      Divider(height: 1, thickness: 1, color: p.rule),
                      _LedgerRow(
                        label: l10n.horizonScanRecordedPeak,
                        value: snap.hasSamples
                            ? '${snap.rawProfile.maxObstructionDeg.toStringAsFixed(1)}°'
                            : '—',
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
                              'horizon-scan-declination',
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
                      if (missingCoordsForDeclination) ...<Widget>[
                        Divider(height: 1, thickness: 1, color: p.rule),
                        Padding(
                          key: const ValueKey<String>(
                            'horizon-scan-no-declination',
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Text(
                            l10n.horizonScanNoDeclination,
                            style: text.bodySmall?.copyWith(color: p.signal),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (_sensorUnavailable) ...<Widget>[
                  const SizedBox(height: 14),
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
                        const SizedBox(height: 10),
                        _ManualSliderRow(
                          label: l10n.skyPointerPreviewAzimuth,
                          valueText: SkyFormat.azimuth(_manualAzimuthDeg),
                          value: _manualAzimuthDeg,
                          min: 0,
                          max: 359,
                          palette: p,
                          mono: sn.figures(size: 13),
                          sliderKey: const ValueKey<String>(
                            'horizon-scan-manual-az',
                          ),
                          onChanged: (double v) =>
                              setState(() => _manualAzimuthDeg = v),
                        ),
                        const SizedBox(height: 8),
                        _ManualSliderRow(
                          label: l10n.skyPointerPreviewAltitude,
                          valueText: '${_manualAltitudeDeg.round()}°',
                          value: _manualAltitudeDeg,
                          min: 0,
                          max: 90,
                          palette: p,
                          mono: sn.figures(size: 13),
                          sliderKey: const ValueKey<String>(
                            'horizon-scan-manual-alt',
                          ),
                          onChanged: (double v) =>
                              setState(() => _manualAltitudeDeg = v),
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

class _HorizonScanDialPainter extends CustomPainter {
  _HorizonScanDialPainter({
    required this.snapshot,
    required this.reading,
    required this.palette,
    required this.labelStyle,
  });

  final HorizonScanSnapshot snapshot;
  final OrientationReading? reading;
  final Palette palette;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double outerR = math.min(size.width, size.height) / 2 - 22;
    if (outerR <= 16) {
      return;
    }
    final double coverageR = outerR;
    final double plotOuterR = outerR - 10;

    // Concentric altitude reference rings: 0° (horizon), 30°, 60°.
    final Paint ringPaint = Paint()
      ..color = palette.rule
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(center, plotOuterR, ringPaint);
    canvas.drawCircle(center, plotOuterR * (2 / 3), ringPaint);
    canvas.drawCircle(center, plotOuterR * (1 / 3), ringPaint);

    // Crosshair cardinal axes.
    canvas.drawLine(
      Offset(center.dx, center.dy - plotOuterR),
      Offset(center.dx, center.dy + plotOuterR),
      ringPaint,
    );
    canvas.drawLine(
      Offset(center.dx - plotOuterR, center.dy),
      Offset(center.dx + plotOuterR, center.dy),
      ringPaint,
    );

    // 72-sector coverage ring around outer perimeter.
    final Rect arcRect = Rect.fromCircle(center: center, radius: coverageR);
    final Color sampledColor = snapshot.isComplete
        ? palette.good
        : palette.accent;
    final Paint unscannedArc = Paint()
      ..color = palette.rule
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    final Paint sampledArc = Paint()
      ..color = sampledColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    final Paint interpArc = Paint()
      ..color = sampledColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    const double sectorRad = (2 * math.pi) / HorizonProfile.binCount;
    for (int i = 0; i < HorizonProfile.binCount; i++) {
      // Azimuth 0° = North = -pi/2 on screen canvas.
      final double startAngle = -math.pi / 2 + (i - 0.5) * sectorRad;
      final Paint paint = switch (snapshot.statuses[i]) {
        HorizonBinStatus.sampled => sampledArc,
        HorizonBinStatus.interpolated => interpArc,
        HorizonBinStatus.unscanned => unscannedArc,
      };
      canvas.drawArc(arcRect, startAngle, sectorRad * 0.84, false, paint);
    }

    // Polar silhouette of recorded obstruction altitudes (0° = perimeter,
    // 90° = center).
    if (snapshot.hasSamples) {
      final Path poly = Path();
      for (int i = 0; i < HorizonProfile.binCount; i++) {
        final double azRad = -math.pi / 2 + i * sectorRad;
        final double alt = snapshot.altitudesDeg[i];
        final double r = plotOuterR * (1.0 - (alt / 90.0).clamp(0.0, 1.0));
        final double x = center.dx + r * math.cos(azRad);
        final double y = center.dy + r * math.sin(azRad);
        if (i == 0) {
          poly.moveTo(x, y);
        } else {
          poly.lineTo(x, y);
        }
      }
      poly.close();
      canvas.drawPath(
        poly,
        Paint()
          ..color = sampledColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Cardinal degree labels (0°, 90°, 180°, 270°) in tabular mono.
    _drawLabel(canvas, '0°', Offset(center.dx, center.dy - coverageR - 11));
    _drawLabel(canvas, '90°', Offset(center.dx + coverageR + 14, center.dy));
    _drawLabel(canvas, '180°', Offset(center.dx, center.dy + coverageR + 11));
    _drawLabel(canvas, '270°', Offset(center.dx - coverageR - 14, center.dy));

    // Live aiming radial ray and altitude marker dot.
    final OrientationReading? r = reading;
    if (r != null) {
      final double azRad = -math.pi / 2 + r.azimuthDeg * math.pi / 180.0;
      final Offset tip = Offset(
        center.dx + plotOuterR * math.cos(azRad),
        center.dy + plotOuterR * math.sin(azRad),
      );
      canvas.drawLine(
        center,
        tip,
        Paint()
          ..color = palette.accent.withValues(alpha: 0.7)
          ..strokeWidth = 1.2,
      );
      final double altClamped = r.altitudeDeg.clamp(0.0, 90.0);
      final double dotR = plotOuterR * (1.0 - altClamped / 90.0);
      final Offset dot = Offset(
        center.dx + dotR * math.cos(azRad),
        center.dy + dotR * math.sin(azRad),
      );
      canvas.drawCircle(dot, 4.0, Paint()..color = palette.accent);
    }

    // Center pivot.
    canvas.drawCircle(center, 2.5, Paint()..color = palette.muted);
  }

  void _drawLabel(Canvas canvas, String text, Offset center) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _HorizonScanDialPainter old) =>
      old.snapshot != snapshot ||
      old.reading != reading ||
      old.palette != palette ||
      old.labelStyle != labelStyle;
}

class _HorizonScanPanoramaPainter extends CustomPainter {
  _HorizonScanPanoramaPainter({
    required this.snapshot,
    required this.baseProfile,
    required this.reading,
    required this.palette,
    required this.labelStyle,
    required this.compassLabels,
  });

  final HorizonScanSnapshot snapshot;
  final HorizonProfile? baseProfile;
  final OrientationReading? reading;
  final Palette palette;
  final TextStyle labelStyle;
  final List<String> compassLabels;

  @override
  void paint(Canvas canvas, Size size) {
    const double left = 32;
    const double right = 10;
    const double top = 10;
    const double bottom = 26;
    final Rect plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    if (plot.width <= 0 || plot.height <= 0) {
      return;
    }

    final Paint gridPaint = Paint()
      ..color = palette.rule
      ..strokeWidth = 0.6;
    for (final int alt in const <int>[0, 30, 60, 90]) {
      final double y = plot.bottom - (alt / 90.0) * plot.height;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _drawText(
        canvas,
        '$alt°',
        Offset(plot.left - 4, y),
        alignRight: true,
        centerVertical: true,
      );
    }

    for (int az = 0; az <= 360; az += 90) {
      final double x = plot.left + (az / 360.0) * plot.width;
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
      final int idx = (az ~/ 90) % 4;
      final String label = az == 360 ? '360°' : compassLabels[idx];
      _drawText(
        canvas,
        label,
        Offset(x, plot.bottom + 6),
        centerHorizontal: az > 0 && az < 360,
        alignRight: az == 360,
      );
    }

    // Optional reference baseline if re-scanning an existing profile.
    final HorizonProfile? base = baseProfile;
    if (base != null && base.hasObstructions) {
      final Path basePath = Path();
      for (int i = 0; i <= HorizonProfile.binCount; i++) {
        final double frac = i / HorizonProfile.binCount;
        final double alt = base.altitudesDeg[i % HorizonProfile.binCount];
        final double x = plot.left + frac * plot.width;
        final double y = plot.bottom - (alt / 90.0) * plot.height;
        if (i == 0) {
          basePath.moveTo(x, y);
        } else {
          basePath.lineTo(x, y);
        }
      }
      canvas.drawPath(
        basePath,
        Paint()
          ..color = palette.muted.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    // Live silhouette fill and stroke.
    final Path linePath = Path();
    final Path fillPath = Path();
    for (int i = 0; i <= HorizonProfile.binCount; i++) {
      final double frac = i / HorizonProfile.binCount;
      final double alt = snapshot.altitudesDeg[i % HorizonProfile.binCount];
      final double x = plot.left + frac * plot.width;
      final double y = plot.bottom - (alt / 90.0) * plot.height;
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(plot.left, plot.bottom);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath
      ..lineTo(plot.right, plot.bottom)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()..color = palette.muted.withValues(alpha: 0.20),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = snapshot.isComplete ? palette.good : palette.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );

    // Bottom 3px coverage strip per 5° bin.
    final double binW = plot.width / HorizonProfile.binCount;
    final Color sampledColor = snapshot.isComplete
        ? palette.good
        : palette.accent;
    for (int i = 0; i < HorizonProfile.binCount; i++) {
      final HorizonBinStatus st = snapshot.statuses[i];
      if (st == HorizonBinStatus.unscanned) {
        continue;
      }
      final Rect bar = Rect.fromLTWH(
        plot.left + i * binW,
        plot.bottom - 3,
        binW + 0.5,
        3,
      );
      canvas.drawRect(
        bar,
        Paint()
          ..color = st == HorizonBinStatus.sampled
              ? sampledColor
              : sampledColor.withValues(alpha: 0.45),
      );
    }

    // Live azimuth/altitude cursor.
    final OrientationReading? r = reading;
    if (r != null) {
      final double az = HorizonProfile.normalizeAzimuth(r.azimuthDeg);
      final double alt = r.altitudeDeg.clamp(0.0, 90.0);
      final double x = plot.left + (az / 360.0) * plot.width;
      final double y = plot.bottom - (alt / 90.0) * plot.height;
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = palette.accent.withValues(alpha: 0.65)
          ..strokeWidth = 0.9,
      );
      canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = palette.accent);
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool alignRight = false,
    bool centerHorizontal = false,
    bool centerVertical = false,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    double dx = anchor.dx;
    if (alignRight) {
      dx -= tp.width;
    } else if (centerHorizontal) {
      dx -= tp.width / 2;
    }
    final double dy = centerVertical ? anchor.dy - tp.height / 2 : anchor.dy;
    tp.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _HorizonScanPanoramaPainter old) =>
      old.snapshot != snapshot ||
      old.baseProfile != baseProfile ||
      old.reading != reading ||
      old.palette != palette ||
      old.labelStyle != labelStyle;
}

class _ScanNotice extends StatelessWidget {
  const _ScanNotice({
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

class _ManualSliderRow extends StatelessWidget {
  const _ManualSliderRow({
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
