import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/apparent_disc.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/star_colour.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/difficulty_badge.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';

final ObservingSite _site = ObservingSite(
  id: 'hehuan',
  name: 'Hehuanshan',
  latitudeDeg: 24.142,
  longitudeDeg: 121.275,
  elevationM: 3275,
  timeZoneId: 'Asia/Taipei',
);

/// Albireo as the catalogue gives it.
const CatalogCandidate _albireo = CatalogCandidate(
  id: 'HYG95619',
  designation: 'β Cyg',
  englishName: 'Albireo',
  chineseName: '輦道增七',
  category: TargetCategory.doubleStar,
  spectralType: 'K3II+...',
  colorIndex: 1.09,
  raHours: 19.512,
  decDeg: 27.96,
  photometry: TargetPhotometry(magnitude: 3.05),
  doublePairs: <DoublePair>[
    DoublePair(
      disc: 'STFA 43',
      component: 'AB',
      mag1: 3.2,
      mag2: 4.7,
      separationArcsec: 34.3,
      spectralType: 'K3II+B9.5V',
    ),
  ],
);

TonightPlan _plan() => TonightPlanner.build(
  site: _site,
  eveningDate: const LocalDate(2026, 12, 14),
  instrument: const Instrument.nakedEye(),
  darkSky: SkyBrightness.fromBortle(3),
  candidates: <CatalogCandidate>[
    _albireo,
    CatalogCandidate.fromBody(Body.jupiter),
    CatalogCandidate.fromBody(Body.moon),
  ],
);

void main() {
  group('against JPL Horizons (topocentric, Hehuanshan)', () {
    final Observer observer = Observer(
      latitudeDeg: _site.latitudeDeg,
      longitudeDeg: _site.longitudeDeg,
      elevationM: _site.elevationM,
    );

    // Horizons quantities 10, 13 and 25, queried 2026-12-22.
    void check(
      Body body,
      DateTime time, {
      required double diameter,
      required double lit,
      required double moonAngle,
    }) {
      final BodyPosition position = AstroEngine.position(body, time, observer);
      expect(
        ApparentDisc.diameterArcsec(body, position.distanceAu),
        closeTo(diameter, 0.1),
      );
      expect(
        AstroEngine.illumination(body, time).illuminatedFraction * 100,
        closeTo(lit, 0.5),
      );
      expect(
        MoonState.at(time, observer).separationFromDeg(position.j2000),
        closeTo(moonAngle, 0.5),
      );
    }

    test('Jupiter 2026-12-14 13:00 UTC', () {
      check(
        Body.jupiter,
        DateTime.utc(2026, 12, 14, 13),
        diameter: 40.80,
        lit: 99.30,
        moonAngle: 174.2,
      );
    });

    test('Venus 2026-12-14 22:00 UTC', () {
      check(
        Body.venus,
        DateTime.utc(2026, 12, 14, 22),
        diameter: 31.78,
        lit: 38.28,
        moonAngle: 109.2,
      );
    });
  });

  test('the plan carries size, phase and Moon distance', () {
    final TonightPlan plan = _plan();
    PlannedTarget of(String id) =>
        plan.targets.firstWhere((PlannedTarget t) => t.candidate.id == id);
    final PlannedTarget jupiter = of('body:jupiter');
    expect(jupiter.apparentDiameterArcsec, inInclusiveRange(38, 43));
    expect(jupiter.illuminatedFraction, greaterThan(0.98));
    expect(jupiter.moonSeparationDeg, isNotNull);
    expect(of('body:moon').moonSeparationDeg, isNull);
    final PlannedTarget star = of('HYG95619');
    expect(star.moonSeparationDeg, isNotNull);
    expect(star.apparentDiameterArcsec, isNull);
  });

  test('star colour comes only from the catalogue', () {
    expect(StarColour.fromSpectralType('M1.5Iab'), StarColour.red);
    expect(StarColour.fromSpectralType('sdB3'), StarColour.blueWhite);
    expect(StarColour.fromSpectralType('C5,4'), isNull);
    expect(StarColour.fromSpectralType('kA5hA8mF4'), isNull);
    expect(StarColour.fromColorIndex(null), isNull);
    expect(StarColour.fromColorIndex(0.0), StarColour.white);
    expect(StarColour.fromColorIndex(1.85), StarColour.red);
    expect(StarColour.ofPair('K3II+B9.5V'), (
      primary: StarColour.orange,
      companion: StarColour.blueWhite,
    ));
    expect(StarColour.ofPair('A1V').companion, isNull);
  });

  testWidgets('detail page: both names, colour contrast and difficulty icon', (
    WidgetTester tester,
  ) async {
    final TonightPlan plan = _plan();
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(EquipmentBook()),
    );
    await equipment.load();
    addTearDown(equipment.dispose);
    tester.view.physicalSize = const Size(360, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final String id in <String>['HYG95619', 'body:jupiter']) {
      await tester.pumpWidget(
        StarNoteApp(
          key: ValueKey<String>(id),
          localeController: LocaleController(const Locale('zh', 'TW')),
          displayController: DisplayController(
            null,
            const DisplaySettings(textSize: TextSizeMode.extraLarge),
          ),
          equipmentController: equipment,
          home: TargetDetailPage(
            target: plan.targets.firstWhere(
              (PlannedTarget t) => t.candidate.id == id,
            ),
            plan: plan,
            now: DateTime.utc(2026, 12, 14, 13),
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(DifficultyBadge), findsOneWidget);
      expect(find.text('與月亮角距'), findsOneWidget);
      if (id == 'HYG95619') {
        expect(find.text('橙色配藍白色'), findsOneWidget);
        expect(find.text('Albireo'), findsWidgets);
      } else {
        expect(find.text('Jupiter'), findsOneWidget);
        expect(find.text('視直徑'), findsOneWidget);
        expect(find.text('相位（受光）'), findsOneWidget);
      }
    }
  });
}
