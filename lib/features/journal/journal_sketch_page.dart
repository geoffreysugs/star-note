import 'dart:async' show unawaited;
import 'dart:typed_data' show ByteData, Uint8List;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/red_light_filter.dart';

/// One pen or eraser stroke, in canvas coordinates of 0..1.
class SketchStroke {
  SketchStroke(Offset start, {required this.erase}) : points = <Offset>[start];

  final bool erase;
  final List<Offset> points;
}

/// Paints a sketch: white strokes on black inside a circular eyepiece outline.
/// The outline is drawn last so the eraser never removes it.
void paintSketch(Canvas canvas, Size size, List<SketchStroke> strokes) {
  final double side = size.shortestSide;
  canvas
    ..save()
    ..clipRect(Offset.zero & size)
    ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFF000000));
  for (final SketchStroke s in strokes) {
    final double width = side * (s.erase ? 0.06 : 0.006);
    final Paint paint = Paint()
      ..color = s.erase ? const Color(0xFF000000) : const Color(0xFFFFFFFF)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final Offset first = s.points.first * side;
    if (s.points.length == 1) {
      canvas.drawCircle(first, width / 2, paint..style = PaintingStyle.fill);
      continue;
    }
    final Path path = Path()..moveTo(first.dx, first.dy);
    for (final Offset p in s.points.skip(1)) {
      path.lineTo(p.dx * side, p.dy * side);
    }
    canvas.drawPath(path, paint);
  }
  canvas
    ..drawCircle(
      Offset(side / 2, side / 2),
      side * 0.47,
      Paint()
        ..color = const Color(0xFF808080)
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.004,
    )
    ..restore();
}

/// Renders [strokes] to a square PNG.
Future<Uint8List> sketchToPng(
  List<SketchStroke> strokes, {
  int side = 1024,
}) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  paintSketch(Canvas(recorder), Size.square(side.toDouble()), strokes);
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(side, side);
  picture.dispose();
  final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

/// Draws a sketch of the view through the eyepiece. Pops with the PNG bytes,
/// or `null` when abandoned.
class JournalSketchPage extends StatefulWidget {
  const JournalSketchPage({super.key});

  @override
  State<JournalSketchPage> createState() => _JournalSketchPageState();
}

class _JournalSketchPageState extends State<JournalSketchPage> {
  final List<SketchStroke> _strokes = <SketchStroke>[];
  SketchStroke? _current;
  int? _pointer;
  bool _erase = false;
  bool _closing = false;
  bool _saving = false;

  void _down(PointerDownEvent e, double side) {
    if (_pointer != null || _saving) {
      return;
    }
    _pointer = e.pointer;
    setState(() {
      _current = SketchStroke(e.localPosition / side, erase: _erase);
      _strokes.add(_current!);
    });
  }

  void _move(PointerMoveEvent e, double side) {
    if (e.pointer == _pointer) {
      setState(() => _current?.points.add(e.localPosition / side));
    }
  }

  void _end(PointerEvent e) {
    if (e.pointer == _pointer) {
      _pointer = null;
      _current = null;
    }
  }

  void _undo() {
    setState(() {
      _pointer = null;
      _current = null;
      _strokes.removeLast();
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final Uint8List png = await sketchToPng(_strokes);
    if (!mounted) {
      return;
    }
    _closing = true;
    Navigator.of(context).pop(png);
  }

  Future<void> _confirmDiscard() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? discard = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.journalSketchDiscardTitle),
        content: Text(l10n.journalSketchDiscardBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.journalKeepEditing),
          ),
          TextButton(
            key: const ValueKey<String>('journal-sketch-discard'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.journalDiscard),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) {
      return;
    }
    // Let PopScope rebuild before popping.
    setState(() => _closing = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;

    Widget tool(String key, String label, {required bool erase}) => Semantics(
      selected: _erase == erase,
      child: OutlinedButton(
        key: ValueKey<String>(key),
        onPressed: () => setState(() => _erase = erase),
        style: OutlinedButton.styleFrom(
          foregroundColor: _erase == erase ? p.accent : p.text,
          side: BorderSide(
            color: _erase == erase ? p.accent : p.rule,
            width: _erase == erase ? 1.5 : 1,
          ),
        ),
        child: Text(label),
      ),
    );

    return PopScope<Object?>(
      canPop: _closing || _strokes.isEmpty,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && !_saving) {
          unawaited(_confirmDiscard());
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.journalSketchTitle)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: LayoutBuilder(
                        builder: (BuildContext _, BoxConstraints box) {
                          final double side = box.biggest.shortestSide;
                          return Listener(
                            key: const ValueKey<String>(
                              'journal-sketch-canvas',
                            ),
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (PointerDownEvent e) =>
                                _down(e, side),
                            onPointerMove: (PointerMoveEvent e) =>
                                _move(e, side),
                            onPointerUp: _end,
                            onPointerCancel: _end,
                            child: RedLightFilter(
                              child: CustomPaint(
                                painter: _SketchPainter(_strokes),
                                size: Size.square(side),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    tool(
                      'journal-sketch-pen',
                      l10n.journalSketchPen,
                      erase: false,
                    ),
                    tool(
                      'journal-sketch-eraser',
                      l10n.journalSketchEraser,
                      erase: true,
                    ),
                    TextButton(
                      key: const ValueKey<String>('journal-sketch-undo'),
                      onPressed: _strokes.isEmpty || _saving ? null : _undo,
                      child: Text(l10n.journalSketchUndo),
                    ),
                    FilledButton(
                      key: const ValueKey<String>('journal-sketch-save'),
                      onPressed: _strokes.isEmpty || _saving
                          ? null
                          : () => unawaited(_save()),
                      child: Text(l10n.journalSketchDone),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter(this.strokes);

  /// Mutated in place by the page, so every rebuild repaints.
  final List<SketchStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) => paintSketch(canvas, size, strokes);

  @override
  bool shouldRepaint(_SketchPainter oldDelegate) => true;
}
