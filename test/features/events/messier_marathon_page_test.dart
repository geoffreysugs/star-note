import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/events/messier_marathon_page.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

final ObservingSite _taipei = ObservingSite(
  id: 'taipei',
  name: 'Taipei',
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  elevationM: 20,
  timeZoneId: 'Asia/Taipei',
);

/// Three objects: one western, one of the dawn sky, one far south.
Future<List<MessierInfo>> _catalog() async => <MessierInfo>[
  (
    target: (number: 74, raHours: 1.6116, decDeg: 15.78),
    englishName: 'Phantom Galaxy',
    chineseName: null,
  ),
  (
    target: (number: 13, raHours: 16.6949, decDeg: 36.46),
    englishName: null,
    chineseName: null,
  ),
  (
    target: (number: 99, raHours: 6, decDeg: -80),
    englishName: null,
    chineseName: null,
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Size size = const Size(1440, 900),
  double textScale = 1,
  Appearance appearance = Appearance.night,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_taipei], selectedId: _taipei.id),
    ),
  );
  await sites.load();
  final JournalController journal = JournalController(
    store: MemoryJournalStore(<JournalEntry>[
      JournalEntry(
        id: 'a',
        observedAtUtc: DateTime.utc(2027, 3, 8, 12),
        observingDate: const LocalDate(2027, 3, 8),
        target: JournalTarget(
          id: 'NGC0628',
          designation: 'M74',
          englishName: 'Phantom Galaxy',
          category: TargetCategory.galaxy,
          messierNumber: 74,
        ),
        site: JournalSiteSnapshot.fromSite(_taipei),
        equipment: JournalEquipmentSnapshot(
          name: '150 mm f/5',
          opticsKind: OpticsKind.telescope,
          apertureMm: 150,
        ),
        moon: JournalMoonSnapshot(
          phaseAngleDeg: 0,
          illuminatedFraction: 0,
          isWaxing: true,
        ),
      ),
    ]),
  );
  await journal.load();
  addTearDown(sites.dispose);
  addTearDown(journal.dispose);

  await tester.pumpWidget(
    StarNoteApp(
      appearanceController: AppearanceController(appearance),
      localeController: LocaleController(locale),
      siteController: sites,
      journalController: journal,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MessierMarathonPage(
          now: DateTime.utc(2027, 3, 8, 11),
          loader: _catalog,
          planner: (MessierOrderRequest r) async => r.run(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists the order, ticks tonight and marks the unreachable', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    expect(find.text('2027-03-08'), findsOneWidget);
    expect(find.text('2 of 3 reachable · 1 logged this night'), findsOneWidget);
    expect(find.text('M74  Phantom Galaxy'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Not visible on this night'), findsOneWidget);
    expect(
      find.textContaining('never high enough from this latitude'),
      findsOneWidget,
    );
    // M74 is caught before M13.
    expect(
      tester
          .getTopLeft(find.byKey(const ValueKey<String>('marathon-row-74')))
          .dy,
      lessThan(
        tester
            .getTopLeft(find.byKey(const ValueKey<String>('marathon-row-13')))
            .dy,
      ),
    );

    // Another night: the tick goes, the record stays.
    await tester.tap(find.byKey(const ValueKey<String>('marathon-next-day')));
    await tester.pumpAndSettle();
    expect(find.text('2027-03-09'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.textContaining('logged before'), findsOneWidget);
  });

  testWidgets('fits a 360 dp phone at 145% text in Chinese red light', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      locale: const Locale('zh', 'TW'),
      size: const Size(360, 800),
      textScale: 1.45,
      appearance: Appearance.red,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('觀測順序'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
