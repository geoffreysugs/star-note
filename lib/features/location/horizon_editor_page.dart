import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/geo/horizon_profile.dart';
import '../../core/sensors/orientation_sensor.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'horizon_scanner_page.dart';

/// Interactive panoramic editor for a site's local horizon obstruction profile
/// (azimuth `0°..360°` → obstruction altitude `0°..90°`).
///
/// Pops with a [HorizonProfile] when the user taps Apply (an all-zero profile
/// represents a clear horizon), or `null` if cancelled via Back.
class HorizonEditorPage extends StatefulWidget {
  const HorizonEditorPage({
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

  /// Optional orientation sensor override forwarded to [HorizonScannerPage].
  final OrientationSensor? sensor;

  @override
  State<HorizonEditorPage> createState() => _HorizonEditorPageState();
}

class _HorizonEditorPageState extends State<HorizonEditorPage> {
  static const int _maxHistory = 25;

  late HorizonProfile _profile;
  final List<HorizonProfile> _history = <HorizonProfile>[];

  ({double azDeg, double altDeg})? _pointer;
  ({double azDeg, double altDeg})? _dragLast;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile ?? HorizonProfile.clear();
  }

  void _pushHistory() {
    if (_history.isNotEmpty && _history.last == _profile) {
      return;
    }
    _history.add(_profile);
    if (_history.length > _maxHistory) {
      _history.removeAt(0);
    }
  }

  void _undo() {
    if (_history.isEmpty) {
      return;
    }
    setState(() {
      _profile = _history.removeLast();
    });
  }

  void _applyPreset(HorizonProfile preset) {
    if (preset == _profile) {
      return;
    }
    _pushHistory();
    setState(() => _profile = preset);
  }

  Future<void> _openScanner() async {
    final HorizonProfile? scanned = await Navigator.of(context)
        .push<HorizonProfile>(
          MaterialPageRoute<HorizonProfile>(
            builder: (BuildContext _) => HorizonScannerPage(
              initialProfile: _profile.hasObstructions ? _profile : null,
              siteName: widget.siteName,
              latitudeDeg: widget.latitudeDeg,
              longitudeDeg: widget.longitudeDeg,
              elevationM: widget.elevationM,
              sensor: widget.sensor,
            ),
          ),
        );
    if (scanned == null || !mounted || scanned == _profile) {
      return;
    }
    _pushHistory();
    setState(() => _profile = scanned);
  }

  void _adjustSector(int sectorIndex, double deltaDeg) {
    final double current = _profile.compassSectorAltitude(sectorIndex);
    final double target = (current + deltaDeg).clamp(
      HorizonProfile.minAltitudeDeg,
      HorizonProfile.maxAltitudeDeg,
    );
    final HorizonProfile next = _profile.withCompassSector(sectorIndex, target);
    if (next == _profile) {
      return;
    }
    _pushHistory();
    setState(() => _profile = next);
  }

  void _handleStrokeStart(({double azDeg, double altDeg}) pt) {
    _pushHistory();
    setState(() {
      _pointer = pt;
      _dragLast = pt;
      _profile = _profile.withPanoramicSegment(
        fromAzimuthDeg: pt.azDeg,
        fromAltitudeDeg: pt.altDeg,
        toAzimuthDeg: pt.azDeg,
        toAltitudeDeg: pt.altDeg,
      );
    });
  }

  void _handleStrokeUpdate(({double azDeg, double altDeg}) pt) {
    final ({double azDeg, double altDeg}) from = _dragLast ?? pt;
    setState(() {
      _pointer = pt;
      _dragLast = pt;
      _profile = _profile.withPanoramicSegment(
        fromAzimuthDeg: from.azDeg,
        fromAltitudeDeg: from.altDeg,
        toAzimuthDeg: pt.azDeg,
        toAltitudeDeg: pt.altDeg,
      );
    });
  }

  void _handleStrokeEnd() {
    setState(() {
      _dragLast = null;
      _pointer = null;
    });
  }

  String _compassLabel(AppLocalizations l10n, int sectorIndex) =>
      switch (((sectorIndex % 8) + 8) % 8) {
        0 => l10n.compassN,
        1 => l10n.compassNE,
        2 => l10n.compassE,
        3 => l10n.compassSE,
        4 => l10n.compassS,
        5 => l10n.compassSW,
        6 => l10n.compassW,
        _ => l10n.compassNW,
      };

  String _compassLabelForAzimuth(AppLocalizations l10n, double azDeg) {
    final double wrapped = HorizonProfile.normalizeAzimuth(azDeg);
    final int sector = ((wrapped + 22.5) ~/ 45) % 8;
    return _compassLabel(l10n, sector);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final ({double azDeg, double altDeg})? ptr = _pointer;
    final String readoutText = ptr != null
        ? l10n.horizonEditorReadout(
            ptr.azDeg.round() % 360,
            _compassLabelForAzimuth(l10n, ptr.azDeg),
            ptr.altDeg.round(),
          )
        : l10n.horizonEditorSummary(
            _profile.maxObstructionDeg.round(),
            _profile.meanObstructionDeg.round(),
            (_profile.obstructedFraction * 100).round(),
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.horizonEditorTitle),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              key: const ValueKey<String>('horizonApply'),
              onPressed: () => Navigator.of(context).pop(_profile),
              child: Text(l10n.horizonEditorApply),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: <Widget>[
              if (widget.siteName != null &&
                  widget.siteName!.trim().isNotEmpty) ...<Widget>[
                Text(widget.siteName!.trim(), style: text.titleMedium),
                const SizedBox(height: 4),
              ],
              Text(l10n.horizonEditorHint, style: text.bodySmall),
              const SizedBox(height: 12),
              _HorizonCanvas(
                key: const ValueKey<String>('horizonCanvas'),
                profile: _profile,
                pointerAzDeg: ptr?.azDeg,
                semanticsLabel: l10n.horizonEditorChartSemantics,
                compassLabels: <String>[
                  l10n.compassN,
                  l10n.compassE,
                  l10n.compassS,
                  l10n.compassW,
                ],
                onHover: (({double azDeg, double altDeg})? pt) =>
                    setState(() => _pointer = pt),
                onStrokeStart: _handleStrokeStart,
                onStrokeUpdate: _handleStrokeUpdate,
                onStrokeEnd: _handleStrokeEnd,
              ),
              const SizedBox(height: 10),
              Text(
                readoutText,
                key: const ValueKey<String>('horizonReadout'),
                style: sn.figures(size: 13),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('horizonOpenScanner'),
                    onPressed: _openScanner,
                    child: Text(l10n.horizonScanOpen),
                  ),
                  TextButton(
                    key: const ValueKey<String>('horizonUndo'),
                    onPressed: _history.isEmpty ? null : _undo,
                    child: Text(l10n.horizonEditorUndo),
                  ),
                  TextButton(
                    key: const ValueKey<String>('horizonClear'),
                    onPressed: _profile.hasObstructions
                        ? () => _applyPreset(HorizonProfile.clear())
                        : null,
                    child: Text(l10n.horizonEditorClear),
                  ),
                  TextButton(
                    key: const ValueKey<String>('horizonFlat15'),
                    onPressed: () => _applyPreset(HorizonProfile.uniform(15)),
                    child: Text(l10n.horizonEditorPresetFlat(15)),
                  ),
                  TextButton(
                    key: const ValueKey<String>('horizonFlat30'),
                    onPressed: () => _applyPreset(HorizonProfile.uniform(30)),
                    child: Text(l10n.horizonEditorPresetFlat(30)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
              const SizedBox(height: 12),
              Text(l10n.horizonEditorSectorsTitle, style: text.labelMedium),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double width = constraints.maxWidth;
                  final int columns = width >= 600 ? 4 : 2;
                  const double spacing = 8;
                  final double itemWidth =
                      (width - spacing * (columns - 1)) / columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: <Widget>[
                      for (int s = 0; s < 8; s++)
                        SizedBox(
                          width: itemWidth,
                          child: _SectorControlTile(
                            sectorIndex: s,
                            label: _compassLabel(l10n, s),
                            azimuthDeg: s * 45,
                            altitudeDeg: _profile.compassSectorAltitude(s),
                            onDecrease: () => _adjustSector(s, -5),
                            onIncrease: () => _adjustSector(s, 5),
                            decreaseTooltip: l10n.horizonEditorDecreaseSector(
                              _compassLabel(l10n, s),
                            ),
                            increaseTooltip: l10n.horizonEditorIncreaseSector(
                              _compassLabel(l10n, s),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact non-interactive silhouette preview for [SiteEditorPage].
class HorizonProfilePreview extends StatelessWidget {
  const HorizonProfilePreview({
    super.key,
    required this.profile,
    this.height = 44,
  });

  final HorizonProfile profile;
  final double height;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _HorizonMiniPainter(profile: profile, palette: p),
        ),
      ),
    );
  }
}

class _HorizonMiniPainter extends CustomPainter {
  _HorizonMiniPainter({required this.profile, required this.palette});

  final HorizonProfile profile;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    const double padH = 4;
    const double padV = 4;
    final Rect plot = Rect.fromLTRB(
      padH,
      padV,
      size.width - padH,
      size.height - padV,
    );
    if (plot.width <= 0 || plot.height <= 0) {
      return;
    }

    // 30° and 60° subtle horizontal reference lines.
    final Paint gridPaint = Paint()
      ..color = palette.rule
      ..strokeWidth = 0.5;
    for (final double alt in const <double>[30, 60]) {
      final double y = plot.bottom - (alt / 90.0) * plot.height;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
    }

    final Path linePath = Path();
    final Path fillPath = Path();
    for (int i = 0; i <= HorizonProfile.binCount; i++) {
      final double frac = i / HorizonProfile.binCount;
      final double alt = profile.altitudesDeg[i % HorizonProfile.binCount];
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
      Paint()..color = palette.muted.withValues(alpha: 0.22),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = palette.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _HorizonMiniPainter old) =>
      old.profile != profile || old.palette != palette;
}

class _HorizonCanvas extends StatefulWidget {
  const _HorizonCanvas({
    super.key,
    required this.profile,
    required this.pointerAzDeg,
    required this.semanticsLabel,
    required this.compassLabels,
    required this.onHover,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
  });

  final HorizonProfile profile;
  final double? pointerAzDeg;
  final String semanticsLabel;

  /// `[N, E, S, W]` labels for the horizontal axis.
  final List<String> compassLabels;

  final ValueChanged<({double azDeg, double altDeg})?> onHover;
  final ValueChanged<({double azDeg, double altDeg})> onStrokeStart;
  final ValueChanged<({double azDeg, double altDeg})> onStrokeUpdate;
  final VoidCallback onStrokeEnd;

  static const double _leftMargin = 34;
  static const double _rightMargin = 12;
  static const double _topMargin = 12;
  static const double _bottomMargin = 28;
  static const double _chartHeight = 240;

  static Rect _plotRect(Size size) => Rect.fromLTRB(
    _leftMargin,
    _topMargin,
    size.width - _rightMargin,
    size.height - _bottomMargin,
  );

  static ({double azDeg, double altDeg})? _pointFromLocal(
    Offset local,
    Size size,
  ) {
    final Rect plot = _plotRect(size);
    if (plot.width <= 0 || plot.height <= 0) {
      return null;
    }
    final double fx = ((local.dx - plot.left) / plot.width).clamp(0.0, 1.0);
    final double fy = ((plot.bottom - local.dy) / plot.height).clamp(0.0, 1.0);
    return (azDeg: fx * 360.0, altDeg: fy * 90.0);
  }

  @override
  State<_HorizonCanvas> createState() => _HorizonCanvasState();
}

class _HorizonCanvasState extends State<_HorizonCanvas> {
  int? _activePointer;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextStyle labelStyle = sn.figures(size: 11, muted: true);

    return Semantics(
      label: widget.semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.rule),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: SizedBox(
          height: _HorizonCanvas._chartHeight,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final Size size = Size(
                constraints.maxWidth,
                _HorizonCanvas._chartHeight,
              );
              return MouseRegion(
                cursor: SystemMouseCursors.precise,
                onHover: (PointerHoverEvent e) {
                  final ({double azDeg, double altDeg})? pt =
                      _HorizonCanvas._pointFromLocal(e.localPosition, size);
                  if (pt != null) {
                    widget.onHover((
                      azDeg: pt.azDeg,
                      altDeg: widget.profile.altitudeAt(pt.azDeg),
                    ));
                  }
                },
                onExit: (_) => widget.onHover(null),
                // EagerGestureRecognizer claims the touch immediately in the
                // gesture arena so the enclosing ListView does not steal
                // vertical drags on mobile; Listener drives the single stroke
                // from pointer down to up without duplicate tap/pan history.
                child: RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  gestures: <Type, GestureRecognizerFactory>{
                    EagerGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          EagerGestureRecognizer
                        >(
                          EagerGestureRecognizer.new,
                          (EagerGestureRecognizer instance) {},
                        ),
                  },
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (PointerDownEvent e) {
                      if (_activePointer != null) {
                        return;
                      }
                      if (e.kind == PointerDeviceKind.mouse &&
                          (e.buttons & kPrimaryMouseButton) == 0) {
                        return;
                      }
                      final ({double azDeg, double altDeg})? pt =
                          _HorizonCanvas._pointFromLocal(e.localPosition, size);
                      if (pt != null) {
                        _activePointer = e.pointer;
                        widget.onStrokeStart(pt);
                      }
                    },
                    onPointerMove: (PointerMoveEvent e) {
                      if (e.pointer != _activePointer) {
                        return;
                      }
                      final ({double azDeg, double altDeg})? pt =
                          _HorizonCanvas._pointFromLocal(e.localPosition, size);
                      if (pt != null) {
                        widget.onStrokeUpdate(pt);
                      }
                    },
                    onPointerUp: (PointerUpEvent e) {
                      if (e.pointer != _activePointer) {
                        return;
                      }
                      _activePointer = null;
                      widget.onStrokeEnd();
                    },
                    onPointerCancel: (PointerCancelEvent e) {
                      if (e.pointer != _activePointer) {
                        return;
                      }
                      _activePointer = null;
                      widget.onStrokeEnd();
                    },
                    child: CustomPaint(
                      size: size,
                      painter: _HorizonChartPainter(
                        profile: widget.profile,
                        palette: p,
                        labelStyle: labelStyle,
                        compassLabels: widget.compassLabels,
                        pointerAzDeg: widget.pointerAzDeg,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HorizonChartPainter extends CustomPainter {
  _HorizonChartPainter({
    required this.profile,
    required this.palette,
    required this.labelStyle,
    required this.compassLabels,
    required this.pointerAzDeg,
  });

  final HorizonProfile profile;
  final Palette palette;
  final TextStyle labelStyle;
  final List<String> compassLabels;
  final double? pointerAzDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect plot = _HorizonCanvas._plotRect(size);
    if (plot.width <= 0 || plot.height <= 0) {
      return;
    }

    final Paint majorGrid = Paint()
      ..color = palette.rule
      ..strokeWidth = 0.8;
    final Paint minorGrid = Paint()
      ..color = palette.rule.withValues(alpha: 0.5)
      ..strokeWidth = 0.5;

    // Horizontal altitude lines: 0, 15, 30, 45, 60, 75, 90.
    for (int alt = 0; alt <= 90; alt += 15) {
      final double y = plot.bottom - (alt / 90.0) * plot.height;
      final bool isMajor = alt % 30 == 0;
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        isMajor ? majorGrid : minorGrid,
      );
      if (isMajor) {
        _drawText(
          canvas,
          '$alt°',
          Offset(plot.left - 4, y),
          alignRight: true,
          centerVertical: true,
        );
      }
    }

    // Vertical azimuth lines every 45°; labels at N/E/S/W/N (0/90/180/270/360).
    for (int az = 0; az <= 360; az += 45) {
      final double x = plot.left + (az / 360.0) * plot.width;
      final bool isCardinal = az % 90 == 0;
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        isCardinal ? majorGrid : minorGrid,
      );
      if (isCardinal) {
        final int idx = (az ~/ 90) % 4;
        final String dir = compassLabels[idx];
        final String label = az == 360 ? '360°' : '$dir $az°';
        _drawText(
          canvas,
          label,
          Offset(x, plot.bottom + 6),
          centerHorizontal: az > 0 && az < 360,
          alignRight: az == 360,
        );
      }
    }

    // Horizon silhouette fill + top stroke.
    final Path linePath = Path();
    final Path fillPath = Path();
    for (int i = 0; i <= HorizonProfile.binCount; i++) {
      final double frac = i / HorizonProfile.binCount;
      final double alt = profile.altitudesDeg[i % HorizonProfile.binCount];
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
      Paint()..color = palette.muted.withValues(alpha: 0.22),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = palette.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );

    // Optional hover/drag crosshair indicator.
    if (pointerAzDeg != null) {
      final double az = pointerAzDeg!.clamp(0.0, 360.0);
      final double alt = profile.altitudeAt(az);
      final double x = plot.left + (az / 360.0) * plot.width;
      final double y = plot.bottom - (alt / 90.0) * plot.height;
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = palette.muted.withValues(alpha: 0.7)
          ..strokeWidth = 0.8,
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
  bool shouldRepaint(covariant _HorizonChartPainter old) =>
      old.profile != profile ||
      old.palette != palette ||
      old.pointerAzDeg != pointerAzDeg ||
      old.labelStyle != labelStyle;
}

class _SectorControlTile extends StatelessWidget {
  const _SectorControlTile({
    required this.sectorIndex,
    required this.label,
    required this.azimuthDeg,
    required this.altitudeDeg,
    required this.onDecrease,
    required this.onIncrease,
    required this.decreaseTooltip,
    required this.increaseTooltip,
  });

  final int sectorIndex;
  final String label;
  final int azimuthDeg;
  final double altitudeDeg;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final String decreaseTooltip;
  final String increaseTooltip;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final int rounded = altitudeDeg.round();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    '$label $azimuthDeg°',
                    style: text.labelMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$rounded°',
                    key: ValueKey<String>('horizonSectorAlt_$sectorIndex'),
                    style: sn
                        .figures(size: 13)
                        .copyWith(color: rounded > 0 ? p.accent : p.muted),
                  ),
                ],
              ),
            ),
            Tooltip(
              message: decreaseTooltip,
              child: InkWell(
                key: ValueKey<String>('horizonSectorDec_$sectorIndex'),
                onTap: altitudeDeg > 0 ? onDecrease : null,
                child: SizedBox(
                  width: 32,
                  height: 36,
                  child: Center(
                    child: Text(
                      '−',
                      style: sn
                          .figures(size: 16)
                          .copyWith(color: altitudeDeg > 0 ? p.text : p.rule),
                    ),
                  ),
                ),
              ),
            ),
            Tooltip(
              message: increaseTooltip,
              child: InkWell(
                key: ValueKey<String>('horizonSectorInc_$sectorIndex'),
                onTap: altitudeDeg < HorizonProfile.maxAltitudeDeg
                    ? onIncrease
                    : null,
                child: SizedBox(
                  width: 32,
                  height: 36,
                  child: Center(
                    child: Text(
                      '+',
                      style: sn
                          .figures(size: 16)
                          .copyWith(
                            color: altitudeDeg < HorizonProfile.maxAltitudeDeg
                                ? p.text
                                : p.rule,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
