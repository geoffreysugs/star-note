import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/events/events.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/events/events_format.dart';
import 'package:star_note/features/events/events_page.dart';
import 'package:star_note/features/events/messier_marathon.dart';
import 'package:star_note/features/journal/journal_achievements_page.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/solar/solar_safety_gate_view.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/palette.dart';

final ObservingSite _taipei = ObservingSite(
  id: 'taipei',
  name: 'Taipei',
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  elevationM: 20,
  timeZoneId: 'Asia/Taipei',
);

final ObservingSite _sydney = ObservingSite(
  id: 'sydney',
  name: 'Sydney',
  latitudeDeg: -33.868,
  longitudeDeg: 151.209,
  elevationM: 10,
  timeZoneId: 'Australia/Sydney',
);

const Observer _taipeiObs = Observer(
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  elevationM: 20,
);

CelestialEventsBundle _sampleBundle({bool includeCloseSun = false}) {
  final DateTime from = DateTime.utc(2026, 3, 20, 12);
  final DateTime to = from.add(const Duration(days: 90));
  return CelestialEventsBundle(
    observer: _taipeiObs,
    fromUtc: from,
    toUtc: to,
    meteorShowers: <MeteorShowerEvent>[
      MeteorShowerEvent(
        shower: MeteorShowerCatalog.major[1], // LYR
        peakUtc: DateTime.utc(2026, 4, 22, 14),
        activeStartUtc: DateTime.utc(2026, 4, 14),
        activeEndUtc: DateTime.utc(2026, 4, 30),
        moonIlluminationFraction: 0.30,
        moonUpFractionOfDarkNight: 0.45,
        moonInterference: MoonInterference.moderate,
        peakRadiantAltitudeDeg: 68.0,
        estimatedPeakRate: 12.0,
      ),
    ],
    lunarConjunctions: <ConjunctionEvent>[
      ConjunctionEvent(
        kind: ConjunctionKind.lunar,
        primary: Body.moon,
        secondary: Body.jupiter,
        closestApproachUtc: DateTime.utc(2026, 3, 25, 13, 30),
        separationDeg: 2.15,
        primaryAltitudeDeg: 45,
        secondaryAltitudeDeg: 44,
        sunAltitudeDeg: -22,
        sunElongationDeg: includeCloseSun ? 11.0 : 95.0,
      ),
    ],
    planetaryConjunctions: const <ConjunctionEvent>[],
    oppositions: <OppositionEvent>[
      OppositionEvent(
        body: Body.saturn,
        timeUtc: DateTime.utc(2026, 5, 10, 6),
        distanceAu: 8.95,
        magnitude: 0.6,
        apparentDiameterArcsec: 18.6,
      ),
    ],
    maxElongations: <MaxElongationEvent>[
      MaxElongationEvent(
        body: Body.mercury,
        timeUtc: DateTime.utc(2026, 4, 3, 18),
        side: ElongationSide.western,
        elongationDeg: includeCloseSun ? 17.5 : 27.8,
        eclipticSeparationDeg: 27.8,
        magnitude: 0.3,
        illuminatedFraction: 0.42,
        altitudeAtTwilightDeg: 11.4,
      ),
    ],
    lunarOccultations: <LunarOccultationEvent>[
      LunarOccultationEvent(
        star: BrightZodiacalStars.all.first,
        immersionUtc: DateTime.utc(2026, 4, 18, 12, 10),
        closestApproachUtc: DateTime.utc(2026, 4, 18, 12, 42),
        emersionUtc: DateTime.utc(2026, 4, 18, 13, 15),
        closestSeparationArcmin: 8.2,
        moonSemiDiameterArcmin: 15.6,
        starAltitudeAtImmersionDeg: 35,
        starAltitudeAtEmersionDeg: 24,
        sunAltitudeAtImmersionDeg: -15,
        sunAltitudeAtEmersionDeg: -28,
        moonIlluminatedFraction: 0.08,
        moonPhaseAngleDeg: 30,
      ),
    ],
    lunarEclipses: <LunarEclipseEvent>[
      LunarEclipseEvent(
        eclipse: LunarEclipse(
          kind: LunarEclipseKind.partial,
          obscuration: 0.45,
          peak: DateTime.utc(2026, 5, 2, 13, 30),
          penumbralSemiDurationMin: 150,
          partialSemiDurationMin: 90,
          totalSemiDurationMin: 0,
        ),
        moonAltitudeAtPeakDeg: 42,
        maxMoonAltitudeDeg: 50,
      ),
    ],
  );
}

Future<void> _pumpEventsPage(
  WidgetTester tester, {
  ObservingSite? site,
  bool omitSite = false,
  List<JournalEntry> journalEntries = const <JournalEntry>[],
  CelestialEventsLoader? loader,
  DateTime? now,
  Appearance appearance = Appearance.night,
  Locale locale = const Locale('en'),
  Size size = const Size(1440, 900),
  double textScale = 1.0,
  GlobalKey? boundaryKey,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final ObservingSite? activeSite = omitSite ? null : (site ?? _taipei);
  final SiteBook book = activeSite == null
      ? SiteBook()
      : SiteBook(sites: <ObservingSite>[activeSite], selectedId: activeSite.id);
  final SiteController sites = SiteController(MemorySiteStore(book));
  await sites.load();

  final JournalController journal = JournalController(
    store: MemoryJournalStore(journalEntries),
    clock: () => now ?? DateTime.utc(2026, 3, 20, 12),
  );
  await journal.load();

  final AppearanceController appearances = AppearanceController(appearance);
  final LocaleController locales = LocaleController(locale);
  addTearDown(() {
    sites.dispose();
    journal.dispose();
    appearances.dispose();
    locales.dispose();
  });

  Widget child = EventsPage(
    now: now ?? DateTime.utc(2026, 3, 20, 12),
    loader: loader ?? (_, _, _, _) async => _sampleBundle(),
  );
  if (boundaryKey != null) {
    child = RepaintBoundary(key: boundaryKey, child: child);
  }

  await tester.pumpWidget(
    StarNoteApp(
      appearanceController: appearances,
      localeController: locales,
      siteController: sites,
      journalController: journal,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _assertRedLightPure(
  WidgetTester tester,
  GlobalKey boundaryKey,
) async {
  final RenderRepaintBoundary boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image image = (await tester.runAsync<ui.Image>(boundary.toImage))!;
  try {
    final ByteData? data = await tester.runAsync<ByteData?>(image.toByteData);
    expect(data, isNotNull);
    final Uint8List bytes = data!.buffer.asUint8List();
    for (int i = 0; i < bytes.length; i += 4) {
      expect(bytes[i + 1], 0, reason: 'Non-zero green channel at byte $i');
      expect(bytes[i + 2], 0, reason: 'Non-zero blue channel at byte $i');
    }
  } finally {
    image.dispose();
  }
}

JournalEntry _messierEntry(int num) => JournalEntry(
  id: 'm$num',
  observedAtUtc: DateTime.utc(2026, 3, 1, 14),
  observingDate: const LocalDate(2026, 3, 1),
  target: JournalTarget(
    id: 'M$num',
    designation: 'M$num',
    englishName: 'Messier $num',
    category: TargetCategory.nebula,
    messierNumber: num,
  ),
  site: JournalSiteSnapshot.fromSite(_taipei),
  equipment: JournalEquipmentSnapshot(
    name: '150 mm f/5',
    opticsKind: OpticsKind.telescope,
    apertureMm: 150,
  ),
  moon: JournalMoonSnapshot(
    phaseAngleDeg: 300,
    illuminatedFraction: 0.27,
    isWaxing: false,
    isUp: false,
    altitudeDeg: -20,
  ),
);

void main() {
  group('MessierMarathonStatus', () {
    test('detects prime window, shoulder window, and off-season dates', () {
      final MessierMarathonStatus prime = MessierMarathonStatus.evaluate(
        const LocalDate(2026, 3, 22),
        latitudeDeg: 25.0,
        moonIlluminationFraction: 0.05,
      );
      expect(prime.phase, MessierMarathonPhase.primeWindow);
      expect(prime.daysUntilWindow, 0);
      expect(prime.isSouthernHemisphere, isFalse);
      expect(prime.moonRating, MessierMarathonMoonRating.good);

      final MessierMarathonStatus shoulderBefore =
          MessierMarathonStatus.evaluate(
            const LocalDate(2026, 3, 10),
            latitudeDeg: 25.0,
            moonIlluminationFraction: 0.30,
          );
      expect(shoulderBefore.phase, MessierMarathonPhase.shoulderWindow);
      expect(shoulderBefore.daysUntilWindow, 5);
      expect(shoulderBefore.moonRating, MessierMarathonMoonRating.fair);

      final MessierMarathonStatus shoulderAfter =
          MessierMarathonStatus.evaluate(
            const LocalDate(2026, 4, 10),
            latitudeDeg: 25.0,
            moonIlluminationFraction: 0.80,
          );
      expect(shoulderAfter.phase, MessierMarathonPhase.shoulderWindow);
      expect(shoulderAfter.nextWindowStart, const LocalDate(2027, 3, 15));
      expect(shoulderAfter.moonRating, MessierMarathonMoonRating.bright);

      final MessierMarathonStatus off = MessierMarathonStatus.evaluate(
        const LocalDate(2026, 10, 1),
        latitudeDeg: -33.8,
      );
      expect(off.phase, MessierMarathonPhase.offSeason);
      expect(off.isSouthernHemisphere, isTrue);
      expect(off.nextWindowStart, const LocalDate(2027, 3, 15));
      expect(off.daysUntilWindow, greaterThan(150));
    });
  });

  group('EventsFormat', () {
    test(
      'formats titles, sun warnings, and local timezone timestamps',
      () async {
        final AppLocalizations en = await AppLocalizations.delegate.load(
          const Locale('en'),
        );
        final AppLocalizations zh = await AppLocalizations.delegate.load(
          const Locale('zh', 'TW'),
        );
        expect(EventsFormat.showerName('PER', en), 'Perseids');
        expect(EventsFormat.showerName('PER', zh), '英仙座流星雨');
        expect(EventsFormat.showerName('STA', zh), '金牛座南流星雨');
        expect(EventsFormat.showerName('NTA', zh), '金牛座北流星雨');
        expect(
          EventsFormat.localDateTime(
            DateTime.utc(2026, 3, 20, 18, 5),
            'Asia/Taipei',
          ),
          '2026-03-21 02:05',
        );
        final CelestialEventsBundle unsafe = _sampleBundle(
          includeCloseSun: true,
        );
        expect(
          EventsFormat.needsSunSafetyWarning(
            ConjunctionEventItem(unsafe.lunarConjunctions.first),
          ),
          isTrue,
        );
        expect(
          EventsFormat.needsSunSafetyWarning(
            MaxElongationEventItem(unsafe.maxElongations.first),
          ),
          isTrue,
        );

        final OppositionEventItem opp = OppositionEventItem(
          unsafe.oppositions.first,
        );
        expect(
          EventsFormat.title(opp, en, const Locale('en')),
          'Saturn at opposition',
        );
        expect(EventsFormat.title(opp, zh, const Locale('zh', 'TW')), '土星衝日');

        final LunarOccultationEventItem occ = LunarOccultationEventItem(
          unsafe.lunarOccultations.first,
        );
        expect(
          EventsFormat.title(occ, en, const Locale('en')),
          'Moon occults ${unsafe.lunarOccultations.first.star.name}',
        );
        expect(
          EventsFormat.title(occ, zh, const Locale('zh', 'TW')),
          startsWith('月掩'),
        );
        expect(EventsFormat.summary(occ, en), contains('65 min'));
        expect(EventsFormat.summary(occ, zh), contains('65 分鐘'));
      },
    );
  });

  group('EventsPage', () {
    testWidgets('renders Messier Marathon card, events, filter, and detail', (
      WidgetTester tester,
    ) async {
      final List<Duration> requestedHorizons = <Duration>[];
      await _pumpEventsPage(
        tester,
        journalEntries: <JournalEntry>[_messierEntry(1), _messierEntry(42)],
        loader: (_, _, Duration horizon, _) async {
          requestedHorizons.add(horizon);
          return _sampleBundle();
        },
      );

      expect(requestedHorizons, <Duration>[const Duration(days: 90)]);
      expect(
        find.byKey(const ValueKey<String>('events-messier-marathon-card')),
        findsOneWidget,
      );
      expect(find.text('Logged 2 / 110'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('events-milky-way-card')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Lyrids'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Lyrids'), findsOneWidget);
      expect(find.text('Moon · Jupiter'), findsOneWidget);

      // Expand meteor shower detail.
      await tester.tap(find.text('Lyrids'));
      await tester.pumpAndSettle();
      expect(find.text('Est. visible rate'), findsOneWidget);

      // Switch horizon to 30 days.
      await tester.tap(find.byKey(const ValueKey<String>('events-horizon-30')));
      await tester.pumpAndSettle();
      expect(requestedHorizons.last, const Duration(days: 30));

      // Filter by oppositions.
      await tester.tap(
        find.byKey(const ValueKey<String>('events-filter-opposition')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saturn at opposition'), findsOneWidget);
      expect(find.text('Lyrids'), findsNothing);

      // Filter by occultations and verify immersion limb & duration labels.
      await tester.tap(
        find.byKey(const ValueKey<String>('events-filter-occultation')),
      );
      await tester.pumpAndSettle();
      final String starName = BrightZodiacalStars.all.first.name;
      await tester.tap(find.text('Moon occults $starName'));
      await tester.pumpAndSettle();
      expect(find.text('Immersion limb'), findsOneWidget);
      expect(find.text('dark limb'), findsOneWidget);
      expect(find.text('65 min'), findsOneWidget);

      // Open achievements from Messier Marathon card.
      await tester.tap(
        find.byKey(const ValueKey<String>('events-marathon-achievements-btn')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(JournalAchievementsPage), findsOneWidget);
    });

    testWidgets('shows Southern Hemisphere note on Messier Marathon card', (
      WidgetTester tester,
    ) async {
      await _pumpEventsPage(tester, site: _sydney);
      expect(find.textContaining('Southern Hemisphere'), findsOneWidget);
    });

    testWidgets(
      'shows solar safety warning and guide link for close-to-Sun events',
      (WidgetTester tester) async {
        await _pumpEventsPage(
          tester,
          loader: (_, _, _, _) async => _sampleBundle(includeCloseSun: true),
        );
        expect(find.textContaining('close to the Sun'), findsWidgets);
        expect(find.textContaining('sunrise'), findsWidgets);
        expect(find.textContaining('horizon'), findsWidgets);

        await tester.tap(find.text('Moon · Jupiter'));
        await tester.pumpAndSettle();
        final Finder safetyBtn = find.text('Read solar safety guide');
        expect(safetyBtn, findsOneWidget);
        await tester.ensureVisible(safetyBtn);
        await tester.pumpAndSettle();
        await tester.tap(safetyBtn);
        await tester.pumpAndSettle();
        expect(find.byType(SolarSafetyGuidePage), findsOneWidget);
      },
    );

    testWidgets(
      'shows localized zh_TW solar safety warning with sunrise and horizon',
      (WidgetTester tester) async {
        await _pumpEventsPage(
          tester,
          locale: const Locale('zh', 'TW'),
          loader: (_, _, _, _) async => _sampleBundle(includeCloseSun: true),
        );
        expect(find.textContaining('日出'), findsWidgets);
        expect(find.textContaining('地平線'), findsWidgets);
      },
    );

    testWidgets('lists a planet occultation with its contacts', (
      WidgetTester tester,
    ) async {
      final CelestialEventsBundle bundle = CelestialEventsService.upcoming(
        const Observer(latitudeDeg: 51.5, longitudeDeg: -0.11667),
        DateTime.utc(2023, 11, 8),
        horizon: const Duration(days: 3),
      );
      await _pumpEventsPage(
        tester,
        loader: (_, _, _, _) async => bundle,
        now: DateTime.utc(2023, 11, 8),
        size: const Size(360, 800),
        textScale: 1.45,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('events-filter-occultation')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('events-filter-occultation')),
      );
      await tester.pumpAndSettle();
      final Finder title = find.text('Moon occults Venus');
      await tester.scrollUntilVisible(
        title,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      expect(find.textContaining('Do not point binoculars'), findsOneWidget);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.text('Disappears'), findsOneWidget);
      expect(find.text('Reappears'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows no-site prompt when no site is selected', (
      WidgetTester tester,
    ) async {
      await _pumpEventsPage(tester, omitSite: true);
      expect(find.text('No observing site selected'), findsOneWidget);
    });

    testWidgets('shows retryable error state when loader fails', (
      WidgetTester tester,
    ) async {
      int attempts = 0;
      await _pumpEventsPage(
        tester,
        loader: (_, _, _, _) async {
          attempts++;
          if (attempts == 1) {
            throw StateError('boom');
          }
          return _sampleBundle();
        },
      );
      expect(
        find.text('Could not calculate celestial events. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      await tester.scrollUntilVisible(
        find.text('Lyrids'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Lyrids'), findsOneWidget);
    });

    testWidgets(
      'fits 360dp at 145% text scale in en and zh_TW without overflow',
      (WidgetTester tester) async {
        for (final Locale locale in <Locale>[
          const Locale('en'),
          const Locale('zh', 'TW'),
        ]) {
          await _pumpEventsPage(
            tester,
            locale: locale,
            size: const Size(360, 800),
            textScale: 1.45,
            journalEntries: <JournalEntry>[_messierEntry(31)],
            loader: (_, _, _, _) async => _sampleBundle(includeCloseSun: true),
          );
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets('red-light mode emits zero green/blue pixels', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      await _pumpEventsPage(
        tester,
        appearance: Appearance.red,
        size: const Size(360, 800),
        boundaryKey: key,
        loader: (_, _, _, _) async => _sampleBundle(includeCloseSun: true),
      );
      await _assertRedLightPure(tester, key);
    });
  });
}
