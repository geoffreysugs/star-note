// Eyepiece sketches: drawn in the app or attached from a file, stored and
// deleted like photos, and never emitting green or blue in red-light mode.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_editor_page.dart';
import 'package:star_note/features/journal/journal_media.dart';
import 'package:star_note/features/journal/journal_sketch_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

import 'journal_fixtures.dart';

/// Media store that never touches the disk (widget tests run in fake async).
class _FakeMedia extends JournalMediaStore {
  _FakeMedia() : super(Directory('Z:/star-note-test-none'));

  final List<Uint8List> drawings = <Uint8List>[];
  final List<String> deleted = <String>[];

  @override
  Future<String> savePng(Uint8List bytes, {required String id}) async {
    drawings.add(bytes);
    return 'journal_media/$id.png';
  }

  @override
  Future<bool> deleteOwned(String localPath) async {
    deleted.add(localPath);
    return true;
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  JournalController? journal,
  Appearance appearance = Appearance.night,
  Size size = const Size(360, 800),
  double textScale = 1.45,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(),
  );
  await equipment.load();
  Widget app = MaterialApp(
    theme: AppTheme.build(appearance),
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: RepaintBoundary(key: const ValueKey<String>('shot'), child: child),
    ),
    home: home,
  );
  app = EquipmentScope(equipment: equipment, child: app);
  if (journal != null) {
    app = JournalScope(controller: journal, child: app);
  }
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

Finder _key(String k) => find.byKey(ValueKey<String>(k));

Future<void> _tap(WidgetTester tester, String key) async {
  if (_key(key).evaluate().isEmpty) {
    // The editor list builds lazily.
    await tester.scrollUntilVisible(
      _key(key),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(_key(key));
  await tester.pumpAndSettle();
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

Future<void> _draw(WidgetTester tester) async {
  await tester.drag(_key('journal-sketch-canvas'), const Offset(60, 40));
  await tester.pumpAndSettle();
}

/// Keeps the drawing: the PNG is encoded outside the fake clock.
Future<void> _keep(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.tap(_key('journal-sketch-save'));
    await Future<void>.delayed(const Duration(milliseconds: 500));
  });
  await tester.pumpAndSettle();
}

Future<({JournalController journal, _FakeMedia media})> _editor(
  WidgetTester tester,
) async {
  final _FakeMedia media = _FakeMedia();
  final JournalController journal = JournalController(
    store: MemoryJournalStore(<JournalEntry>[journalEntry(id: 'e1')]),
    media: media,
    clock: () => journalNow,
  );
  await journal.load();
  await _pump(tester, const JournalEditorPage(entryId: 'e1'), journal: journal);
  return (journal: journal, media: media);
}

void main() {
  testWidgets('pen, eraser and undo render white on black with the outline', (
    WidgetTester tester,
  ) async {
    final SketchStroke pen = SketchStroke(const Offset(0.3, 0.5), erase: false)
      ..points.add(const Offset(0.7, 0.5));
    final SketchStroke eraser = SketchStroke(const Offset(0.5, 0), erase: true)
      ..points.add(const Offset(0.5, 1));
    late ui.Image image;
    late ByteData rgba;
    await tester.runAsync(() async {
      final Uint8List png = await sketchToPng(<SketchStroke>[
        pen,
        eraser,
      ], side: 1000);
      final ui.Codec codec = await ui.instantiateImageCodec(png);
      image = (await codec.getNextFrame()).image;
      rgba = (await image.toByteData())!;
    });
    int red(int x, int y) => rgba.getUint8((y * image.width + x) * 4);
    expect(image.width, 1000);
    expect(red(25, 25), 0, reason: 'black background');
    expect(red(350, 500), greaterThan(200), reason: 'white pen stroke');
    expect(red(500, 500), 0, reason: 'erased');
    // The eraser crossed the top of the outline; it is still there.
    expect(red(500, 30), greaterThan(40));
  });

  testWidgets('a drawing becomes a sketch attachment on save', (
    WidgetTester tester,
  ) async {
    final ({JournalController journal, _FakeMedia media}) h = await _editor(
      tester,
    );
    await _tap(tester, 'journal-draw-sketch');
    expect(find.byType(JournalSketchPage), findsOneWidget);
    await _draw(tester);
    await _keep(tester);
    expect(find.byType(JournalSketchPage), findsNothing);
    expect(h.media.drawings.single.sublist(1, 4), 'PNG'.codeUnits);

    await _tap(tester, 'journal-save');
    final JournalAttachment saved = h.journal.byId('e1')!.sketches.single;
    expect(saved.localPath, endsWith('.png'));

    expect(await h.journal.delete('e1'), isTrue);
    expect(h.media.deleted, <String>[saved.localPath]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving the canvas or the editor asks before discarding', (
    WidgetTester tester,
  ) async {
    final ({JournalController journal, _FakeMedia media}) h = await _editor(
      tester,
    );
    await _tap(tester, 'journal-draw-sketch');
    await _draw(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard this sketch?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(JournalSketchPage), findsOneWidget);

    await _keep(tester);
    // The editor is the first route here, so use the system back button.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, 'journal-discard-confirm');
    expect(h.journal.byId('e1')!.attachments, isEmpty);
    expect(h.media.deleted, hasLength(1));
  });

  testWidgets('an undone drawing leaves without asking', (
    WidgetTester tester,
  ) async {
    await _editor(tester);
    await _tap(tester, 'journal-draw-sketch');
    await _draw(tester);
    await _tap(tester, 'journal-sketch-undo');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(JournalSketchPage), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('the canvas emits no green or blue in red-light mode', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const JournalSketchPage(), appearance: Appearance.red);
    await _draw(tester);
    expect(tester.takeException(), isNull);
    final RenderRepaintBoundary boundary = tester.renderObject(_key('shot'));
    late Uint8List rgba;
    await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage();
      rgba = (await image.toByteData())!.buffer.asUint8List();
      image.dispose();
    });
    int other = 0;
    for (int i = 0; i < rgba.length; i += 4) {
      if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
        other++;
      }
    }
    expect(other, 0);
  });

  test('attaching an image file copies it and leaves the original', () async {
    final Directory temp = Directory.systemTemp.createTempSync('sn-sketch');
    addTearDown(() => temp.deleteSync(recursive: true));
    final File original = File('${temp.path}/drawing.png')
      ..writeAsBytesSync(<int>[0xFF, 0xD8, 0xFF]);
    final JournalMediaStore media = JournalMediaStore(
      Directory('${temp.path}/app'),
    );
    final JournalController journal = JournalController(
      store: MemoryJournalStore(),
      media: media,
      picker: _FilePicker(original.path),
    );
    final JournalAttachment a = (await journal.pickPhoto(
      kind: JournalAttachmentKind.sketch,
    ))!;
    final JournalAttachment drawn = await journal.saveDrawing(
      Uint8List.fromList(<int>[4, 5]),
    );
    expect(a.kind, JournalAttachmentKind.sketch);
    expect(media.resolve(a.localPath).readAsBytesSync(), <int>[
      0xFF,
      0xD8,
      0xFF,
    ]);
    expect(media.resolve(drawn.localPath).readAsBytesSync(), <int>[4, 5]);

    await journal.save(
      journalEntry(id: 'e1', attachments: <JournalAttachment>[a, drawn]),
    );
    await journal.delete('e1');
    expect(media.resolve(a.localPath).existsSync(), isFalse);
    expect(media.resolve(drawn.localPath).existsSync(), isFalse);
    expect(original.existsSync(), isTrue);
  });
}

class _FilePicker implements JournalPhotoPicker {
  _FilePicker(this.path);

  final String path;

  @override
  Future<PickedImage?> pickImage({String? title, String? filterLabel}) async =>
      PickedImage(path: path);
}
