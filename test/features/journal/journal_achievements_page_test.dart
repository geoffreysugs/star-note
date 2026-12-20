import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_achievements_page.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

import 'journal_fixtures.dart';

Future<void> _pumpAchievements(
  WidgetTester tester, {
  required Widget home,
  List<JournalEntry> entries = const <JournalEntry>[],
  Appearance appearance = Appearance.night,
  Locale locale = const Locale('en'),
  Size size = const Size(1440, 900),
  double textScale = 1,
  GlobalKey? boundaryKey,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[journalSite], selectedId: 'hehuan'),
    ),
  );
  await sites.load();
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(
      EquipmentBook(
        profiles: <EquipmentProfile>[
          EquipmentProfile(
            id: 'newton150',
            name: '150 mm f/5',
            opticsKind: OpticsKind.telescope,
            apertureMm: 150,
            focalLengthMm: 750,
          ),
        ],
        selectedId: 'newton150',
      ),
    ),
  );
  await equipment.load();
  final JournalController journal = JournalController(
    store: MemoryJournalStore(entries),
    clock: () => journalNow,
  );
  await journal.load();
  final AppearanceController appCtrl = AppearanceController(appearance);
  final LocaleController localeCtrl = LocaleController(locale);
  addTearDown(() {
    sites.dispose();
    equipment.dispose();
    journal.dispose();
    appCtrl.dispose();
    localeCtrl.dispose();
  });

  Widget app = StarNoteApp(
    appearanceController: appCtrl,
    localeController: localeCtrl,
    siteController: sites,
    equipmentController: equipment,
    journalController: journal,
    home: home,
  );
  if (textScale != 1) {
    app = MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: app,
    );
  }
  if (boundaryKey != null) {
    app = RepaintBoundary(key: boundaryKey, child: app);
  }
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

List<JournalEntry> _sampleEntries() {
  final ObservingSite secondSite = ObservingSite(
    id: 'lulin',
    name: '鹿林天文台',
    latitudeDeg: 23.469,
    longitudeDeg: 120.873,
    elevationM: 2862,
    timeZoneId: 'Asia/Taipei',
  );
  final List<JournalEntry> list = <JournalEntry>[
    journalEntry(
      id: 'm42-1',
      at: DateTime.utc(2026, 12, 13, 13),
      seeing: 4,
      transparency: 5,
      sky: 21.6,
      attachments: <JournalAttachment>[
        JournalAttachment(
          id: 'p1',
          kind: JournalAttachmentKind.photo,
          localPath: 'journal_media/p1.jpg',
        ),
      ],
    ),
    journalEntry(
      id: 'm42-2',
      at: DateTime.utc(2026, 12, 14, 13, 30),
      seeing: 3,
      transparency: 4,
      sky: 21.2,
    ),
    JournalEntry(
      id: 'c14',
      observedAtUtc: DateTime.utc(2026, 11, 20, 14),
      target: JournalTarget(
        id: 'NGC0869',
        designation: 'C14',
        secondaryDesignation: 'NGC 869',
        englishName: 'Double Cluster',
        category: TargetCategory.cluster,
        caldwellNumber: 14,
      ),
      site: JournalSiteSnapshot.fromSite(secondSite),
      equipment: JournalEquipmentSnapshot(
        name: '100 mm APO',
        opticsKind: OpticsKind.telescope,
        apertureMm: 100,
      ),
      moon: JournalMoonSnapshot(
        phaseAngleDeg: 180,
        illuminatedFraction: 0.1,
        isWaxing: false,
        isUp: false,
      ),
      seeingRating: 5,
    ),
    // Herschel 400 double row (NGC 650/651) counted from NGC 650.
    JournalEntry(
      id: 'h-650',
      observedAtUtc: DateTime.utc(2026, 12, 12, 13),
      target: JournalTarget(
        id: 'NGC0650',
        designation: 'M76',
        secondaryDesignation: 'NGC 650',
        englishName: 'Little Dumbbell Nebula',
        category: TargetCategory.nebula,
        messierNumber: 76,
      ),
      site: JournalSiteSnapshot.fromSite(journalSite),
      equipment: JournalEquipmentSnapshot(
        name: '150 mm f/5',
        opticsKind: OpticsKind.telescope,
        apertureMm: 150,
      ),
      moon: JournalMoonSnapshot(
        phaseAngleDeg: 180,
        illuminatedFraction: 0.2,
        isWaxing: false,
        isUp: false,
      ),
    ),
  ];

  // Add all 7 spectral classes O..M so that collection is complete.
  const List<String> classes = <String>[
    'O9V',
    'B8V',
    'A0V',
    'F5IV',
    'G2V',
    'K1III',
    'M2Iab',
  ];
  for (int i = 0; i < classes.length; i++) {
    list.add(
      JournalEntry(
        id: 'sp-$i',
        observedAtUtc: DateTime.utc(2026, 12, 10, 12 + i),
        target: JournalTarget(
          id: 'HIP${100 + i}',
          designation: 'Star ${classes[i]}',
          category: TargetCategory.star,
          observationKind: JournalObservationKind.spectrum,
          spectralType: classes[i],
        ),
        site: JournalSiteSnapshot.fromSite(journalSite),
        equipment: JournalEquipmentSnapshot(
          name: 'SA100',
          opticsKind: OpticsKind.telescope,
          apertureMm: 80,
        ),
        moon: JournalMoonSnapshot(
          phaseAngleDeg: 90,
          illuminatedFraction: 0.5,
          isWaxing: true,
        ),
      ),
    );
  }

  // Add a 3-day solar streak ending on 2026-12-14.
  for (final int day in <int>[12, 13, 14]) {
    list.add(
      JournalEntry(
        id: 'sun-$day',
        observedAtUtc: DateTime.utc(2026, 12, day, 4),
        target: JournalTarget(
          id: 'body:sun',
          designation: 'Sun',
          englishName: 'Sun',
          observationKind: JournalObservationKind.solar,
        ),
        site: JournalSiteSnapshot.fromSite(journalSite),
        equipment: JournalEquipmentSnapshot(
          name: 'White light',
          opticsKind: OpticsKind.telescope,
          apertureMm: 80,
        ),
        moon: JournalMoonSnapshot(
          phaseAngleDeg: 90,
          illuminatedFraction: 0.3,
          isWaxing: false,
        ),
      ),
    );
  }
  return list;
}

void main() {
  testWidgets('empty journal shows calm notice and zero collections', (
    WidgetTester tester,
  ) async {
    await _pumpAchievements(tester, home: const JournalAchievementsPage());

    expect(
      find.byKey(const ValueKey<String>('journal-achievements-empty')),
      findsOneWidget,
    );
    expect(find.text('0 / 110'), findsOneWidget);
    expect(find.text('0 / 109'), findsOneWidget);
    expect(find.text('0 / 400'), findsOneWidget);
    expect(find.text('0 / 7'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('journal-statistics')),
      findsNothing,
    );
  });

  testWidgets('shows progress, completion date, missing list and statistics', (
    WidgetTester tester,
  ) async {
    await _pumpAchievements(
      tester,
      entries: _sampleEntries(),
      home: const JournalAchievementsPage(),
    );

    // Collections: M42 + M76 = 2/110, C14 = 1/109,
    // NGC 869 + NGC 650/651 = 2/400, O..M = 7/7.
    expect(find.text('2 / 110'), findsOneWidget);
    expect(find.text('1 / 109'), findsOneWidget);
    expect(find.text('2 / 400'), findsOneWidget);
    expect(find.text('7 / 7'), findsOneWidget);
    expect(find.text('Completed 2026-12-10'), findsOneWidget);

    // Expand missing Messier items and verify M1 is shown, M42 is absent.
    expect(
      find.byKey(const ValueKey<String>('achievement-missing-messier')),
      findsNothing,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('achievement-toggle-messier')),
    );
    await tester.pumpAndSettle();
    final Finder missingFinder = find.byKey(
      const ValueKey<String>('achievement-missing-messier'),
    );
    expect(missingFinder, findsOneWidget);
    expect(
      find.descendant(of: missingFinder, matching: find.text('M1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: missingFinder, matching: find.text('M42')),
      findsNothing,
    );

    // Collapse it again.
    await tester.tap(
      find.byKey(const ValueKey<String>('achievement-toggle-messier')),
    );
    await tester.pumpAndSettle();
    expect(missingFinder, findsNothing);

    // Solar streak milestones: 3 d reached, next is 7 consecutive days.
    expect(find.text('Next milestone: 7 consecutive days'), findsOneWidget);

    // Statistics section is present with monthly activity and most observed.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('journal-statistics')),
      200,
    );
    expect(find.text('2026-12'), findsOneWidget);
    expect(find.text('2026-11'), findsOneWidget);
    expect(find.text('Orion Nebula'), findsOneWidget);
    expect(find.text('21.6 mag/arcsec²'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('JournalPage opens JournalAchievementsPage', (
    WidgetTester tester,
  ) async {
    await _pumpAchievements(
      tester,
      entries: _sampleEntries(),
      home: const JournalPage(),
    );

    final Finder button = find.byKey(
      const ValueKey<String>('journal-open-achievements'),
    );
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byType(JournalAchievementsPage), findsOneWidget);
    expect(find.text('2 / 110'), findsOneWidget);
  });

  for (final Locale locale in <Locale>[
    const Locale('en'),
    const Locale('zh', 'TW'),
  ]) {
    testWidgets(
      '360dp 145% text scale has no overflow (${locale.toLanguageTag()})',
      (WidgetTester tester) async {
        await _pumpAchievements(
          tester,
          entries: _sampleEntries(),
          locale: locale,
          size: const Size(360, 800),
          textScale: 1.45,
          home: const JournalAchievementsPage(),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('achievement-toggle-messier')),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -1500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('red-light mode emits zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    final GlobalKey boundaryKey = GlobalKey();
    await _pumpAchievements(
      tester,
      entries: _sampleEntries(),
      appearance: Appearance.red,
      size: const Size(360, 800),
      boundaryKey: boundaryKey,
      home: const JournalAchievementsPage(),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('achievement-toggle-messier')),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ui.Image image =
        (await tester.runAsync<ui.Image>(boundary.toImage))!;
    final ByteData? bytes = await tester.runAsync<ByteData?>(image.toByteData);
    expect(bytes, isNotNull);
    final Uint8List pixels = bytes!.buffer.asUint8List();
    int bad = 0;
    for (int i = 0; i < pixels.length; i += 4) {
      if (pixels[i + 1] != 0 || pixels[i + 2] != 0) {
        bad++;
      }
    }
    expect(bad, 0);
  });
}
