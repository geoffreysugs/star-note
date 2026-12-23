import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/journal/journal_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/equipment/equipment_editor_page.dart';
import 'package:star_note/features/equipment/equipment_page.dart';
import 'package:star_note/features/equipment/setup_wizard_page.dart';
import 'package:star_note/features/journal/journal_achievements_page.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_page.dart';
import 'package:star_note/features/location/locations_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/site_editor_page.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/privacy/privacy_controller.dart';
import 'package:star_note/features/privacy/privacy_page.dart';
import 'package:star_note/features/settings/about_page.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/solar/solar_page.dart';
import 'package:star_note/features/spectrum/spectrum_controller.dart';
import 'package:star_note/features/spectrum/spectrum_page.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_format.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tutorials/tutorials_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';

class _A11yDataSource implements TonightDataSource {
  _A11yDataSource(this.candidates);

  final List<CatalogCandidate> candidates;

  @override
  Future<List<CatalogCandidate>> loadCandidates() async => candidates;

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

List<CatalogCandidate> _sampleCandidates() => <CatalogCandidate>[
  CatalogCandidate.fromBody(Body.jupiter),
  const CatalogCandidate(
    id: 'NGC1976',
    designation: 'M42',
    secondaryDesignation: 'NGC 1976',
    englishName: 'Orion Nebula',
    chineseName: '獵戶座大星雲',
    category: TargetCategory.nebula,
    dsoType: 'HII',
    constellation: 'Ori',
    raHours: 5.588,
    decDeg: -5.391,
    photometry: TargetPhotometry(
      magnitude: 4.0,
      majorArcmin: 85,
      minorArcmin: 60,
    ),
    messierNumber: 42,
  ),
  const CatalogCandidate(
    id: 'NGC0224',
    designation: 'M31',
    secondaryDesignation: 'NGC 224',
    englishName: 'Andromeda Galaxy',
    chineseName: '仙女座大星系',
    category: TargetCategory.galaxy,
    dsoType: 'G',
    constellation: 'And',
    raHours: 0.712,
    decDeg: 41.269,
    photometry: TargetPhotometry(
      magnitude: 3.4,
      majorArcmin: 178,
      minorArcmin: 63,
    ),
    messierNumber: 31,
  ),
  const CatalogCandidate(
    id: 'M45',
    designation: 'M45',
    englishName: 'Pleiades',
    chineseName: '昴宿星團',
    category: TargetCategory.cluster,
    dsoType: 'OCl',
    constellation: 'Tau',
    raHours: 3.79,
    decDeg: 24.117,
    photometry: TargetPhotometry(
      magnitude: 1.6,
      majorArcmin: 110,
      minorArcmin: 110,
    ),
    messierNumber: 45,
  ),
];

Future<String> _diskReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

final ObservingSite _hehuanshan = ObservingSite(
  id: 'hehuan',
  name: '合歡山昆陽',
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
  timeZoneId: 'Asia/Taipei',
);

final DateTime _fixedNow = DateTime.utc(2026, 12, 14, 13);

class _Bundle {
  _Bundle({
    required this.sites,
    required this.equipment,
    required this.display,
    required this.tonight,
    required this.solarNotice,
    required this.solarReady,
    required this.spectrum,
    required this.journal,
    required this.privacy,
    required this.reminders,
  });

  final SiteController sites;
  final EquipmentController equipment;
  final DisplayController display;
  final TonightController tonight;
  final SolarController solarNotice;
  final SolarController solarReady;
  final SpectrumController spectrum;
  final JournalController journal;
  final PrivacyController privacy;
  final ReminderController reminders;

  void dispose() {
    sites.dispose();
    equipment.dispose();
    display.dispose();
    tonight.dispose();
    solarNotice.dispose();
    solarReady.dispose();
    spectrum.dispose();
    journal.dispose();
    privacy.dispose();
    reminders.dispose();
  }
}

Future<_Bundle> _buildBundle({
  TextSizeMode textSize = TextSizeMode.extraLarge,
}) async {
  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_hehuanshan], selectedId: _hehuanshan.id),
    ),
  );
  await sites.load();

  final EquipmentProfile dob = EquipmentPresets.dobsonian150.toProfile(
    profileId: 'dob-150',
    name: '150 mm 杜布森反射鏡',
  );
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(
      EquipmentBook(profiles: <EquipmentProfile>[dob], selectedId: dob.id),
    ),
  );
  await equipment.load();

  final DisplayController display = DisplayController(
    MemoryDisplayStore(DisplaySettings(textSize: textSize)),
    DisplaySettings(textSize: textSize),
  );

  final TonightController tonight = TonightController(
    dataSource: _A11yDataSource(_sampleCandidates()),
    clock: () => _fixedNow,
    useIsolate: false,
  );

  final SolarController solarNotice = SolarController(
    safetyStore: MemorySolarSafetyStore(),
    activityService: SolarActivityService(
      get: (Uri _, Map<String, String> _) async => (status: 200, body: '[]'),
    ),
    imageryService: SolarImageryService(
      getBytes: (Uri _, Map<String, String> _) async =>
          (status: 503, bytes: Uint8List(0)),
    ),
    clock: () => _fixedNow,
  );

  final SolarController solarReady = SolarController(
    safetyStore: MemorySolarSafetyStore(SolarSafetyRecord.confirm(_fixedNow)),
    activityService: SolarActivityService(
      get: (Uri _, Map<String, String> _) async => (status: 200, body: '[]'),
    ),
    imageryService: SolarImageryService(
      getBytes: (Uri _, Map<String, String> _) async =>
          (status: 503, bytes: Uint8List(0)),
    ),
    clock: () => _fixedNow,
  );

  final SpectrumController spectrum = SpectrumController(
    clock: () => _fixedNow,
    useIsolate: false,
  );

  final JournalController journal = JournalController(
    store: MemoryJournalStore(<JournalEntry>[
      JournalEntry(
        id: 'j1',
        observedAtUtc: _fixedNow,
        target: JournalTarget(
          id: 'NGC1976',
          designation: 'M42',
          englishName: 'Orion Nebula',
          chineseName: '獵戶座大星雲',
          category: TargetCategory.nebula,
          messierNumber: 42,
        ),
        site: JournalSiteSnapshot.fromSite(_hehuanshan),
        equipment: JournalEquipmentSnapshot.fromProfile(dob),
        moon: JournalMoonSnapshot(
          phaseAngleDeg: 60,
          illuminatedFraction: 0.25,
          isWaxing: true,
        ),
        seeingRating: 4,
        transparencyRating: 4,
        notes: 'Trapezium resolved cleanly.',
      ),
    ]),
    clock: () => _fixedNow,
  );
  await journal.load();

  final PrivacyController privacy = PrivacyController();
  await privacy.load();

  final ReminderController reminders = ReminderController(
    clock: () => _fixedNow,
  );
  await reminders.load();

  return _Bundle(
    sites: sites,
    equipment: equipment,
    display: display,
    tonight: tonight,
    solarNotice: solarNotice,
    solarReady: solarReady,
    spectrum: spectrum,
    journal: journal,
    privacy: privacy,
    reminders: reminders,
  );
}

void main() {
  group('Accessibility: 145% text scale overflow audit', () {
    for (final ({String label, Size size, Locale locale}) cfg
        in <({String label, Size size, Locale locale})>[
          (
            label: 'phone-360-zh-145%',
            size: const Size(360, 800),
            locale: const Locale('zh', 'TW'),
          ),
          (
            label: 'phone-360-en-145%',
            size: const Size(360, 800),
            locale: const Locale('en'),
          ),
          (
            label: 'desktop-1440-zh-145%',
            size: const Size(1440, 900),
            locale: const Locale('zh', 'TW'),
          ),
          (
            label: 'desktop-1440-en-145%',
            size: const Size(1440, 900),
            locale: const Locale('en'),
          ),
        ]) {
      testWidgets('All primary screens have zero overflow at ${cfg.label}', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = cfg.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _Bundle b = await _buildBundle();
        final LocaleController localeCtrl = LocaleController(cfg.locale);
        addTearDown(() {
          b.dispose();
          localeCtrl.dispose();
        });

        final List<({String name, Widget page, SolarController? solar})>
        pages = <({String name, Widget page, SolarController? solar})>[
          (
            name: 'AppShell',
            page: AppShell(
              tonightController: b.tonight,
              contentReader: _diskReader,
              now: _fixedNow,
              liveNow: false,
            ),
            solar: b.solarReady,
          ),
          (
            name: 'TonightPage',
            page: TonightPage(
              controller: b.tonight,
              now: _fixedNow,
              liveNow: false,
            ),
            solar: b.solarReady,
          ),
          (
            name: 'SolarNotice',
            page: SolarPage(now: _fixedNow),
            solar: b.solarNotice,
          ),
          (
            name: 'SolarReady',
            page: SolarPage(now: _fixedNow),
            solar: b.solarReady,
          ),
          (
            name: 'SpectrumPage',
            page: SpectrumPage(now: _fixedNow, liveNow: false),
            solar: b.solarReady,
          ),
          (
            name: 'TutorialsPage',
            page: const TutorialsPage(contentReader: _diskReader),
            solar: b.solarReady,
          ),
          (name: 'JournalPage', page: const JournalPage(), solar: b.solarReady),
          (
            name: 'JournalAchievementsPage',
            page: const JournalAchievementsPage(),
            solar: b.solarReady,
          ),
          (
            name: 'ReminderCenterPage',
            page: const ReminderCenterPage(),
            solar: b.solarReady,
          ),
          (name: 'PrivacyPage', page: const PrivacyPage(), solar: b.solarReady),
          (name: 'DisplayPage', page: const DisplayPage(), solar: b.solarReady),
          (name: 'AboutPage', page: const AboutPage(), solar: b.solarReady),
          (
            name: 'LocationsPage',
            page: LocationsPage(now: _fixedNow),
            solar: b.solarReady,
          ),
          (
            name: 'SiteEditorPage',
            page: const SiteEditorPage(),
            solar: b.solarReady,
          ),
          (
            name: 'EquipmentPage',
            page: const EquipmentPage(),
            solar: b.solarReady,
          ),
          (
            name: 'EquipmentEditorPage',
            page: const EquipmentEditorPage(),
            solar: b.solarReady,
          ),
          (
            name: 'SetupWizardPage',
            page: const SetupWizardPage(),
            solar: b.solarReady,
          ),
        ];

        for (final ({String name, Widget page, SolarController? solar}) entry
            in pages) {
          await tester.pumpWidget(
            StarNoteApp(
              key: UniqueKey(),
              localeController: localeCtrl,
              siteController: b.sites,
              equipmentController: b.equipment,
              displayController: b.display,
              solarController: entry.solar,
              spectrumController: b.spectrum,
              journalController: b.journal,
              privacyController: b.privacy,
              reminderController: b.reminders,
              contentReader: _diskReader,
              home: entry.page,
            ),
          );
          await tester.pumpAndSettle();
          final Object? ex = tester.takeException();
          if (ex is FlutterError) {
            expect(
              ex,
              isNull,
              reason:
                  '${entry.name} overflowed at ${cfg.label}:\n${ex.toStringDeep()}',
            );
          } else {
            expect(
              ex,
              isNull,
              reason: '${entry.name} overflowed at ${cfg.label}',
            );
          }
        }

        // Also open TargetDetailPage for M42 at 145%.
        await tester.pumpWidget(
          StarNoteApp(
            key: UniqueKey(),
            localeController: localeCtrl,
            siteController: b.sites,
            equipmentController: b.equipment,
            displayController: b.display,
            solarController: b.solarReady,
            spectrumController: b.spectrum,
            journalController: b.journal,
            privacyController: b.privacy,
            reminderController: b.reminders,
            contentReader: _diskReader,
            home: TonightPage(
              controller: b.tonight,
              now: _fixedNow,
              liveNow: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final Finder m42 = find.byKey(
          const ValueKey<String>('tonight-target-NGC1976'),
        );
        await tester.scrollUntilVisible(
          m42,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(m42);
        await tester.pumpAndSettle();
        expect(find.byType(TargetDetailPage), findsOneWidget);
        expect(
          tester.takeException(),
          isNull,
          reason: 'TargetDetailPage overflowed at ${cfg.label}',
        );
      });
    }
  });

  group('Accessibility: keyboard focus order on Windows desktop', () {
    testWidgets('Tab traverses AppShell navigation items cleanly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final _Bundle b = await _buildBundle(textSize: TextSizeMode.standard);
      final LocaleController localeCtrl = LocaleController(
        const Locale('zh', 'TW'),
      );
      addTearDown(() {
        b.dispose();
        localeCtrl.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: localeCtrl,
          siteController: b.sites,
          equipmentController: b.equipment,
          displayController: b.display,
          solarController: b.solarReady,
          spectrumController: b.spectrum,
          journalController: b.journal,
          privacyController: b.privacy,
          reminderController: b.reminders,
          contentReader: _diskReader,
          home: AppShell(
            tonightController: b.tonight,
            contentReader: _diskReader,
            now: _fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      bool isWithin(BuildContext focusContext, Finder ancestorFinder) {
        final Element ancestor = tester.element(ancestorFinder);
        if (focusContext == ancestor) {
          return true;
        }
        bool found = false;
        focusContext.visitAncestorElements((Element element) {
          if (element == ancestor) {
            found = true;
            return false;
          }
          return true;
        });
        return found;
      }

      final Finder railFinder = find.byKey(
        const ValueKey<String>('shell-rail'),
      );
      final Finder tonightNavFinder = find.byKey(
        const ValueKey<String>('shell-nav-tonight'),
      );

      // Press Tab repeatedly and verify focus stays inside the navigation rail
      // for all AppSection items first, starting with the tonight nav item.
      final Set<FocusNode> visited = <FocusNode>{};
      for (int i = 0; i < AppSection.values.length; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final FocusNode? current = FocusManager.instance.primaryFocus;
        expect(current, isNotNull);
        expect(current!.context, isNotNull);
        expect(
          isWithin(current.context!, railFinder),
          isTrue,
          reason: 'Tab #$i focus should be inside shell-rail',
        );
        if (i == 0) {
          expect(
            isWithin(current.context!, tonightNavFinder),
            isTrue,
            reason: 'First Tab focus should land on shell-nav-tonight',
          );
        }
        visited.add(current);
      }
      expect(visited.length, AppSection.values.length);
    });
  });

  group('Accessibility: screen reader semantics & colorblind safety', () {
    testWidgets('AppShell navigation exposes selected & button semantics', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final _Bundle b = await _buildBundle(textSize: TextSizeMode.standard);
      final LocaleController localeCtrl = LocaleController(
        const Locale('zh', 'TW'),
      );
      addTearDown(() {
        b.dispose();
        localeCtrl.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          localeController: localeCtrl,
          siteController: b.sites,
          equipmentController: b.equipment,
          displayController: b.display,
          solarController: b.solarReady,
          spectrumController: b.spectrum,
          journalController: b.journal,
          privacyController: b.privacy,
          reminderController: b.reminders,
          contentReader: _diskReader,
          home: AppShell(
            tonightController: b.tonight,
            contentReader: _diskReader,
            now: _fixedNow,
            liveNow: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder tonightNav = find.byKey(
        const ValueKey<String>('shell-nav-tonight'),
      );
      expect(tonightNav, findsOneWidget);
      final SemanticsNode semantics = tester.getSemantics(tonightNav);
      expect(semantics.label, isNotEmpty);

      final Finder solarNav = find.byKey(
        const ValueKey<String>('shell-nav-solar'),
      );
      expect(solarNav, findsOneWidget);
      expect(tester.getSemantics(solarNav).label, isNotEmpty);

      // Rail utility tiles keep tap action even with excludeSemantics: true.
      final Finder journalRail = find.byKey(
        const ValueKey<String>('shell-rail-journal'),
      );
      expect(journalRail, findsOneWidget);
      final SemanticsData railData = tester
          .getSemantics(journalRail)
          .getSemanticsData();
      expect(railData.hasAction(SemanticsAction.tap), isTrue);
      expect(railData.flagsCollection.isButton, isTrue);

      // Top-pick chips expose localized semantics and tap action.
      final TonightPlan plan = b.tonight.value.plan!;
      expect(plan.topRecommendations, isNotEmpty);
      final String topId = plan.topRecommendations.first.candidate.id;
      final Finder topChip = find.byKey(
        ValueKey<String>('tonight-top-pick-$topId'),
      );
      expect(topChip, findsOneWidget);
      final SemanticsData zhChipData = tester
          .getSemantics(topChip)
          .getSemanticsData();
      expect(zhChipData.hasAction(SemanticsAction.tap), isTrue);
      expect(zhChipData.flagsCollection.isButton, isTrue);
      expect(zhChipData.label, contains('評分'));

      // Verify English localization of top-pick chip semantics.
      await localeCtrl.select(const Locale('en'));
      await tester.pumpAndSettle();
      final SemanticsData enChipData = tester
          .getSemantics(topChip)
          .getSemanticsData();
      expect(enChipData.hasAction(SemanticsAction.tap), isTrue);
      expect(enChipData.flagsCollection.isButton, isTrue);
      expect(enChipData.label, contains('score'));

      handle.dispose();
    });

    testWidgets(
      'TonightTargetRow shows numeric score and text difficulty (not color only)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _Bundle b = await _buildBundle(textSize: TextSizeMode.standard);
        final LocaleController localeCtrl = LocaleController(
          const Locale('zh', 'TW'),
        );
        addTearDown(() {
          b.dispose();
          localeCtrl.dispose();
        });

        await tester.pumpWidget(
          StarNoteApp(
            localeController: localeCtrl,
            siteController: b.sites,
            equipmentController: b.equipment,
            displayController: b.display,
            tonightController: b.tonight,
            home: TonightPage(
              controller: b.tonight,
              now: _fixedNow,
              liveNow: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder m42 = find.byKey(
          const ValueKey<String>('tonight-target-NGC1976'),
        );
        await tester.scrollUntilVisible(
          m42,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Numeric score and plain-language difficulty label are both rendered.
        expect(
          find.descendant(of: m42, matching: find.byType(Text)),
          findsWidgets,
        );
        final Iterable<Text> texts = tester.widgetList<Text>(
          find.descendant(of: m42, matching: find.byType(Text)),
        );
        final bool hasNumericScore = texts.any(
          (Text t) => t.data != null && RegExp(r'^\d{1,3}$').hasMatch(t.data!),
        );
        expect(hasNumericScore, isTrue);

        final PlannedTarget m42Target = b.tonight.value.plan!.targets
            .firstWhere((PlannedTarget t) => t.candidate.id == 'NGC1976');
        final AppLocalizations l10n = AppLocalizations.of(tester.element(m42));
        final String expectedDifficulty = TonightFormat.difficultyLabel(
          m42Target.bestScore,
          l10n,
        );
        expect(
          texts.any((Text t) => t.data == expectedDifficulty),
          isTrue,
          reason:
              'Expected difficulty label "$expectedDifficulty" inside M42 row',
        );
      },
    );
  });
}
