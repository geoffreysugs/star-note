import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/ui/theme/palette.dart';

final ObservingSite _site = ObservingSite(
  id: 'taipei',
  name: 'Taipei',
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  elevationM: 10,
  timeZoneId: 'Asia/Taipei',
);

Finder _key(String k) => find.byKey(ValueKey<String>(k));

Future<GlobalKey> _pump(
  WidgetTester tester,
  Body body,
  LocalDate evening, {
  Locale locale = const Locale('zh', 'TW'),
  double width = 360,
}) async {
  tester.view.physicalSize = Size(width, 4200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final TonightPlan plan = TonightPlanner.build(
    site: _site,
    eveningDate: evening,
    instrument: Instrument.telescope(apertureMm: 100),
    darkSky: SkyBrightness.fromBortle(5),
    candidates: <CatalogCandidate>[CatalogCandidate.fromBody(body)],
  );
  final AppearanceController appearance = AppearanceController(Appearance.red);
  addTearDown(appearance.dispose);
  final GlobalKey boundary = GlobalKey();
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, 4200),
        textScaler: const TextScaler.linear(1.45),
      ),
      child: RepaintBoundary(
        key: boundary,
        child: StarNoteApp(
          localeController: LocaleController(locale),
          appearanceController: appearance,
          home: TargetDetailPage(
            target: plan.targets.single,
            plan: plan,
            now: DateTime.utc(evening.year, evening.month, evening.day, 13),
            liveNow: false,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return boundary;
}

Future<void> _expectOnlyRed(WidgetTester tester, GlobalKey key) async {
  await tester.runAsync(() async {
    final RenderRepaintBoundary boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage();
    final Uint8List rgba = (await image.toByteData())!.buffer.asUint8List();
    image.dispose();
    int offending = 0;
    for (int i = 0; i < rgba.length; i += 4) {
      if (rgba[i + 1] != 0 || rgba[i + 2] != 0) offending++;
    }
    expect(offending, 0);
  });
}

Iterable<String> _texts(WidgetTester tester, String key) => tester
    .widgetList<Text>(
      find.descendant(of: _key(key), matching: find.byType(Text)),
    )
    .map((Text t) => t.data ?? '');

void main() {
  // Real fonts make the overflow check meaningful.
  setUpAll(() async {
    for (final (String family, String file) in <(String, String)>[
      ('IBM Plex Sans', 'IBMPlexSans-Regular.ttf'),
      ('IBM Plex Mono', 'IBMPlexMono-Regular.ttf'),
      ('Noto Serif TC', 'NotoSerifTC-Medium.ttf'),
    ]) {
      final Uint8List bytes = File('assets/fonts/$file').readAsBytesSync();
      final FontLoader loader = FontLoader(family)
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });

  for (final Locale locale in <Locale>[
    const Locale('zh', 'TW'),
    const Locale('en'),
  ]) {
    testWidgets('Jupiter moons and red spot, 360dp red light ($locale)', (
      WidgetTester tester,
    ) async {
      final GlobalKey boundary = await _pump(
        tester,
        Body.jupiter,
        const LocalDate(2026, 12, 22),
        locale: locale,
      );
      expect(tester.takeException(), isNull);

      expect(_key('target-detail-jupiter-moons'), findsOneWidget);
      expect(
        _texts(tester, 'target-detail-jupiter-moons'),
        contains(locale.languageCode == 'en' ? '2  Europa' : '2  木衛二'),
      );
      // Five transits fit in two days, so a winter night has at least one.
      expect(
        _texts(tester, 'target-detail-red-spot'),
        contains(matches(RegExp(r'^\d\d:\d\d$'))),
      );
      expect(
        _texts(tester, 'target-detail-red-spot').join(),
        contains('2026-05-08'),
      );
      await _expectOnlyRed(tester, boundary);
    });

    testWidgets('Saturn ring tilt, 360dp red light ($locale)', (
      WidgetTester tester,
    ) async {
      final GlobalKey boundary = await _pump(
        tester,
        Body.saturn,
        const LocalDate(2026, 12, 22),
        locale: locale,
      );
      expect(tester.takeException(), isNull);
      // JPL Horizons: planetodetic sub-observer latitude -7.6°, which is
      // -6.2° from the ring plane.
      final Iterable<String> texts = _texts(
        tester,
        'target-detail-saturn-rings',
      );
      expect(texts, contains('6.2°'));
      expect(
        texts,
        contains(locale.languageCode == 'en' ? 'South face' : '南面'),
      );
      await _expectOnlyRed(tester, boundary);
    });

    testWidgets('Moon landmarks, 360dp red light ($locale)', (
      WidgetTester tester,
    ) async {
      final GlobalKey boundary = await _pump(
        tester,
        Body.moon,
        const LocalDate(2026, 12, 18),
        locale: locale,
      );
      expect(tester.takeException(), isNull);
      expect(
        _texts(tester, 'target-detail-moon-features').join('\n'),
        contains(locale.languageCode == 'en' ? 'local sunrise' : '當地剛日出'),
      );
      await _expectOnlyRed(tester, boundary);
    });
  }

  testWidgets('the time slider moves the moons', (WidgetTester tester) async {
    await _pump(tester, Body.jupiter, const LocalDate(2026, 12, 22));
    final List<String> before = _texts(
      tester,
      'target-detail-jupiter-moons',
    ).toList();
    final Slider slider = tester.widget<Slider>(
      _key('target-detail-jupiter-time'),
    );
    slider.onChanged!(slider.value == 0 ? slider.max : 0);
    await tester.pumpAndSettle();
    expect(
      _texts(tester, 'target-detail-jupiter-moons').toList(),
      isNot(before),
    );
  });

  testWidgets('a night far from the measured longitude gives no spot times', (
    WidgetTester tester,
  ) async {
    await _pump(tester, Body.jupiter, const LocalDate(2028, 2, 10));
    expect(
      _texts(tester, 'target-detail-red-spot'),
      isNot(contains(matches(RegExp(r'^\d\d:\d\d$')))),
    );
    expect(
      _texts(tester, 'target-detail-red-spot').join(),
      contains('2026-05-08'),
    );
  });

  testWidgets('other planets have no extra section', (
    WidgetTester tester,
  ) async {
    await _pump(tester, Body.mars, const LocalDate(2026, 12, 22));
    expect(_key('target-detail-jupiter-moons'), findsNothing);
    expect(_key('target-detail-moon-features'), findsNothing);
  });

  testWidgets('desktop width lays out', (WidgetTester tester) async {
    await _pump(
      tester,
      Body.jupiter,
      const LocalDate(2026, 12, 22),
      width: 1440,
    );
    expect(tester.takeException(), isNull);
  });
}
