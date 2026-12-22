import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/imaging/exposure_advice_panel.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';

const CatalogCandidate _m42 = CatalogCandidate(
  id: 'NGC1976',
  designation: 'M42',
  category: TargetCategory.nebula,
  dsoType: 'HII',
  raHours: 5.588,
  decDeg: -5.391,
  photometry: TargetPhotometry(magnitude: 4, majorArcmin: 85),
);

final TonightPlan _plan = TonightPlanner.build(
  site: ObservingSite(
    id: 'hehuan',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  ),
  eveningDate: const LocalDate(2026, 12, 14),
  instrument: const Instrument.nakedEye(),
  darkSky: SkyBrightness.fromBortle(3),
  candidates: <CatalogCandidate>[_m42, CatalogCandidate.fromBody(Body.jupiter)],
);

EquipmentProfile _rig({bool camera = true, bool mount = false}) =>
    EquipmentProfile(
      id: 'rig',
      name: 'Rig',
      opticsKind: OpticsKind.telescope,
      apertureMm: 80,
      focalLengthMm: 480,
      camera: camera
          ? CameraSpec(
              sensorWidthMm: 23.5,
              sensorHeightMm: 15.7,
              pixelSizeUm: 3.76,
            )
          : null,
      hasEquatorialMount: mount,
    );

PlannedTarget _target(String id) =>
    _plan.targets.firstWhere((PlannedTarget t) => t.candidate.id == id);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  EquipmentProfile? selected,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(
      selected == null
          ? EquipmentBook()
          : EquipmentBook(
              profiles: <EquipmentProfile>[selected],
              selectedId: selected.id,
            ),
    ),
  );
  await equipment.load();
  addTearDown(equipment.dispose);
  await tester.pumpWidget(
    StarNoteApp(
      localeController: LocaleController(locale),
      displayController: DisplayController(
        null,
        const DisplaySettings(textSize: TextSizeMode.extraLarge),
      ),
      equipmentController: equipment,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('deep sky: single exposure, frames, total and untracked limit', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      ExposureAdvicePanel(
        target: _target('NGC1976'),
        plan: _plan,
        equipment: _rig(mount: true),
      ),
    );
    expect(find.text('Single exposure'), findsOneWidget);
    // Unguided equatorial at 480 mm: 18000 / 480 = 37.5 s, shown rounded down.
    expect(find.text('37 s'), findsOneWidget);
    // 60 minutes under Bortle 3.
    expect(find.text('98'), findsOneWidget);
    expect(find.text('about 60 min'), findsOneWidget);
    expect(find.text('Longest without tracking'), findsOneWidget);
    expect(find.textContaining('starting points'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a camera, one line says how to add it', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      ExposureAdvicePanel(
        target: _target('NGC1976'),
        plan: _plan,
        equipment: _rig(camera: false),
      ),
    );
    expect(find.textContaining('under Equipment'), findsOneWidget);
    expect(find.text('Single exposure'), findsNothing);
  });

  testWidgets('planets get the video note, not a long exposure', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      ExposureAdvicePanel(
        target: _target('body:jupiter'),
        plan: _plan,
        equipment: _rig(),
      ),
    );
    expect(find.textContaining('video clips'), findsOneWidget);
    expect(find.text('Single exposure'), findsNothing);
  });

  testWidgets('never shows an exposure for the Sun', (
    WidgetTester tester,
  ) async {
    final PlannedTarget jupiter = _target('body:jupiter');
    final PlannedTarget sun = PlannedTarget(
      candidate: CatalogCandidate.fromBody(Body.sun),
      raHours: jupiter.raHours,
      decDeg: jupiter.decDeg,
      magnitude: -26.7,
      bestScore: 0,
      bestTime: jupiter.bestTime,
      bestPosition: jupiter.bestPosition,
      bestLimitingFactor: jupiter.bestLimitingFactor,
      peakAltitudeDeg: 30,
      visibleSpans: jupiter.visibleSpans,
      track: jupiter.track,
    );
    await _pump(
      tester,
      ExposureAdvicePanel(target: sun, plan: _plan, equipment: _rig()),
    );
    expect(
      find.byKey(const ValueKey<String>('target-detail-exposure')),
      findsNothing,
    );
  });

  testWidgets('Milky Way: wide lenses with the selected camera, zh_TW', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const MilkyWayExposureAdvice(bortle: 3),
      selected: _rig(),
      locale: const Locale('zh', 'TW'),
    );
    expect(find.text('14 mm f/2.8（示範鏡頭）'), findsOneWidget);
    expect(find.text('24 mm f/2.8（示範鏡頭）'), findsOneWidget);
    expect(find.text('單張曝光'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Milky Way without equipment shows the one line', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const MilkyWayExposureAdvice(bortle: null));
    expect(find.textContaining('under Equipment'), findsOneWidget);
  });
}
