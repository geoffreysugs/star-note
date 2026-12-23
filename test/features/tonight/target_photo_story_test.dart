import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/content/target_notes.dart';
import 'package:star_note/core/content/target_photos.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/settings/photo_credits_page.dart';
import 'package:star_note/features/tonight/target_extras.dart';
import 'package:star_note/ui/theme/palette.dart';

Finder _key(String k) => find.byKey(ValueKey<String>(k));

Future<GlobalKey> _pump(
  WidgetTester tester,
  Widget home, {
  Appearance appearance = Appearance.red,
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final AppearanceController controller = AppearanceController(appearance);
  addTearDown(controller.dispose);
  final GlobalKey boundary = GlobalKey();
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(
        size: Size(360, 1600),
        textScaler: TextScaler.linear(1.45),
      ),
      child: RepaintBoundary(
        key: boundary,
        child: StarNoteApp(
          localeController: LocaleController(const Locale('zh', 'TW')),
          appearanceController: controller,
          home: home,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return boundary;
}

void main() {
  final TargetNotesLibrary notes = TargetNotesLibrary.parse(
    File(targetNotesAssetPath).readAsStringSync(),
  );

  testWidgets('a deep-sky object outside the Messier list has a photo', (
    WidgetTester tester,
  ) async {
    final CatalogCandidate northAmerica = CatalogCandidate(
      id: 'NGC7000',
      designation: 'C20',
      category: TargetCategory.fromDsoType('HII'),
    );
    await _pump(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: TargetExtras(
            candidate: northAmerica,
            note: notes.lookup(id: 'NGC7000'),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(_key('target-detail-story'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('story and photo with credit, red only, 360dp at 145%', (
    WidgetTester tester,
  ) async {
    final CatalogCandidate jupiter = CatalogCandidate.fromBody(Body.jupiter);
    final GlobalKey boundary = await _pump(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: TargetExtras(
            candidate: jupiter,
            note: notes.lookup(id: jupiter.id),
          ),
        ),
      ),
    );
    final Image image = tester.widget<Image>(find.byType(Image));
    await tester.runAsync(
      () => precacheImage(image.image, tester.element(find.byType(Image))),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_key('target-detail-story'), findsOneWidget);
    expect(find.textContaining('1610'), findsOneWidget);
    expect(_key('target-detail-photo-credit'), findsOneWidget);
    expect(find.textContaining('目鏡裡看到的小得多'), findsOneWidget);

    await tester.runAsync(() async {
      final RenderRepaintBoundary render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image shot = await render.toImage();
      final Uint8List rgba = (await shot.toByteData())!.buffer.asUint8List();
      shot.dispose();
      int red = 0;
      int offending = 0;
      for (int i = 0; i < rgba.length; i += 4) {
        if (rgba[i] > 60) red++;
        if (rgba[i + 1] != 0 || rgba[i + 2] != 0) offending++;
      }
      expect(offending, 0);
      expect(red, greaterThan(1000), reason: 'the photo was not painted');
    });
  });

  testWidgets('a star with no photo and no story adds nothing', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const Scaffold(
        body: TargetExtras(
          candidate: CatalogCandidate(
            id: 'HYG1',
            designation: 'HYG 1',
            category: TargetCategory.star,
          ),
        ),
      ),
    );
    expect(_key('target-detail-story'), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('photo credits list at 360dp, 145% text', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(TargetPhotos.load);
    await _pump(tester, const PhotoCreditsPage());
    expect(tester.takeException(), isNull);
    expect(find.text('M1'), findsOneWidget);
    expect(find.textContaining('CC BY-SA'), findsWidgets);
    expect(
      find.textContaining('https://commons.wikimedia.org/wiki/File:'),
      findsWidgets,
    );
  });
}
