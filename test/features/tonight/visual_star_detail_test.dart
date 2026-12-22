import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/ui/theme/palette.dart';

const CatalogCandidate _star = CatalogCandidate(
  id: 'WDS-test',
  designation: 'β Cyg',
  secondaryDesignation: 'STFA 43',
  category: TargetCategory.doubleStar,
  raHours: 5.588,
  decDeg: -5.39,
  photometry: TargetPhotometry(magnitude: 3.1),
  doublePairs: <DoublePair>[
    DoublePair(
      disc: 'STFA 43',
      component: 'AB',
      mag1: 3.1,
      mag2: 4.7,
      separationArcsec: 34.3,
      positionAngleDeg: 54,
      year: 2024,
    ),
    DoublePair(
      disc: 'MCA 55',
      component: 'Aa',
      mag1: 3.4,
      mag2: 5.2,
      separationArcsec: 0.4,
    ),
  ],
  variable: VariableInfo(
    name: 'bet Cyg',
    type: 'M',
    maxMagnitude: 3.0,
    minMagnitude: 5.0,
    periodDays: 332,
    epochJulian: 2460000,
  ),
);

void main() {
  final ObservingSite site = ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  );

  for (final (Locale locale, String doubleHeading, String variableHeading)
      in <(Locale, String, String)>[
        (const Locale('zh', 'TW'), '雙星資料', '變星資料'),
        (const Locale('en'), 'Double star', 'Variable star'),
      ]) {
    testWidgets(
      'double and variable sections fit 360dp in red light ($locale)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 4200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final TonightPlan plan = TonightPlanner.build(
          site: site,
          eveningDate: const LocalDate(2026, 12, 14),
          instrument: Instrument.telescope(apertureMm: 100),
          darkSky: SkyBrightness.fromBortle(3),
          candidates: const <CatalogCandidate>[_star],
        );
        final AppearanceController appearance = AppearanceController(
          Appearance.red,
        );
        addTearDown(appearance.dispose);
        final GlobalKey boundaryKey = GlobalKey();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 4200),
              textScaler: TextScaler.linear(1.45),
            ),
            child: RepaintBoundary(
              key: boundaryKey,
              child: StarNoteApp(
                localeController: LocaleController(locale),
                appearanceController: appearance,
                home: TargetDetailPage(
                  target: plan.targets.single,
                  plan: plan,
                  now: DateTime.utc(2026, 12, 14, 13),
                  liveNow: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining(doubleHeading), findsWidgets);
        expect(find.textContaining(variableHeading), findsWidgets);
        expect(find.text('34″'), findsOneWidget);
        expect(find.textContaining('MCA 55 Aa'), findsOneWidget);
        expect(
          find.textContaining('Washington Double Star Catalog'),
          findsOneWidget,
        );
        expect(find.textContaining('VSX'), findsWidgets);
        expect(tester.takeException(), isNull);

        await tester.runAsync(() async {
          final RenderRepaintBoundary boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final ui.Image image = await boundary.toImage();
          final ByteData bytes = (await image.toByteData())!;
          image.dispose();
          final Uint8List rgba = bytes.buffer.asUint8List();
          int nonRed = 0;
          for (int i = 0; i < rgba.length; i += 4) {
            if (rgba[i + 1] != 0 || rgba[i + 2] != 0) nonRed++;
          }
          expect(nonRed, 0);
        });
      },
    );
  }
}
