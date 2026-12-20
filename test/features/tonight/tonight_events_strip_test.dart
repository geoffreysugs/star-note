import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/events.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/events/events_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/tonight_events_strip.dart';
import 'package:star_note/ui/theme/palette.dart';

import '../journal/journal_fixtures.dart';

const Observer _obs = Observer(
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
);

CelestialEventsBundle _emptyBundle() => CelestialEventsBundle(
  observer: _obs,
  fromUtc: DateTime.utc(2026, 12, 14, 10),
  toUtc: DateTime.utc(2026, 12, 14, 22),
  meteorShowers: const <MeteorShowerEvent>[],
  lunarConjunctions: const <ConjunctionEvent>[],
  planetaryConjunctions: const <ConjunctionEvent>[],
  oppositions: const <OppositionEvent>[],
  maxElongations: const <MaxElongationEvent>[],
  lunarOccultations: const <LunarOccultationEvent>[],
  lunarEclipses: const <LunarEclipseEvent>[],
);

CelestialEventsBundle _busyBundle({bool includeCloseSun = false}) =>
    CelestialEventsBundle(
      observer: _obs,
      fromUtc: DateTime.utc(2026, 12, 14, 10),
      toUtc: DateTime.utc(2026, 12, 14, 22),
      meteorShowers: <MeteorShowerEvent>[
        MeteorShowerEvent(
          shower: MeteorShowerCatalog.major[10], // GEM
          peakUtc: DateTime.utc(2026, 12, 14, 14),
          activeStartUtc: DateTime.utc(2026, 12, 4),
          activeEndUtc: DateTime.utc(2026, 12, 17),
          moonIlluminationFraction: 0.25,
          moonUpFractionOfDarkNight: 0.3,
          moonInterference: MoonInterference.minimal,
          peakRadiantAltitudeDeg: 80,
          estimatedPeakRate: 90,
        ),
      ],
      lunarConjunctions: <ConjunctionEvent>[
        ConjunctionEvent(
          kind: ConjunctionKind.lunar,
          primary: Body.moon,
          secondary: Body.mars,
          closestApproachUtc: DateTime.utc(2026, 12, 14, 15),
          separationDeg: 1.8,
          primaryAltitudeDeg: 50,
          secondaryAltitudeDeg: 49,
          sunAltitudeDeg: -30,
          sunElongationDeg: includeCloseSun ? 10.0 : 80.0,
        ),
      ],
      planetaryConjunctions: const <ConjunctionEvent>[],
      oppositions: <OppositionEvent>[
        OppositionEvent(
          body: Body.jupiter,
          timeUtc: DateTime.utc(2026, 12, 14, 16),
          distanceAu: 4.1,
          magnitude: -2.8,
          apparentDiameterArcsec: 48.0,
        ),
      ],
      maxElongations: const <MaxElongationEvent>[],
      lunarOccultations: const <LunarOccultationEvent>[],
      lunarEclipses: <LunarEclipseEvent>[
        LunarEclipseEvent(
          eclipse: LunarEclipse(
            kind: LunarEclipseKind.total,
            obscuration: 1.0,
            peak: DateTime.utc(2026, 12, 14, 17),
            penumbralSemiDurationMin: 160,
            partialSemiDurationMin: 100,
            totalSemiDurationMin: 40,
          ),
          moonAltitudeAtPeakDeg: 65,
          maxMoonAltitudeDeg: 65,
        ),
      ],
    );

Future<void> _pumpStrip(
  WidgetTester tester, {
  required CelestialEventsBundle bundle,
  Appearance appearance = Appearance.night,
  Size size = const Size(360, 800),
  GlobalKey? boundaryKey,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[journalSite], selectedId: journalSite.id),
    ),
  );
  await sites.load();
  final AppearanceController appearances = AppearanceController(appearance);
  final LocaleController locales = LocaleController(const Locale('en'));
  addTearDown(() {
    sites.dispose();
    appearances.dispose();
    locales.dispose();
  });

  final TonightPlan plan = buildPlan();
  Widget strip = Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: TonightEventsStrip(
        plan: plan,
        bundleOverride: bundle,
        now: DateTime.utc(2026, 12, 14, 13),
      ),
    ),
  );
  if (boundaryKey != null) {
    strip = RepaintBoundary(key: boundaryKey, child: strip);
  }

  await tester.pumpWidget(
    StarNoteApp(
      appearanceController: appearances,
      localeController: locales,
      siteController: sites,
      home: strip,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows empty message when no events tonight', (
    WidgetTester tester,
  ) async {
    await _pumpStrip(tester, bundle: _emptyBundle());
    expect(find.text('No special events listed for tonight.'), findsOneWidget);
  });

  testWidgets(
    'prioritizes events, shows overflow count, and opens EventsPage',
    (WidgetTester tester) async {
      await _pumpStrip(tester, bundle: _busyBundle());
      expect(find.text('Total lunar eclipse'), findsOneWidget);
      expect(find.text('Jupiter at opposition'), findsOneWidget);
      expect(find.text('Moon · Mars'), findsOneWidget);
      expect(find.text('1 more'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('tonight-events-view-all')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EventsPage), findsOneWidget);
    },
  );

  testWidgets('shows solar safety warning when any event is close to Sun', (
    WidgetTester tester,
  ) async {
    await _pumpStrip(tester, bundle: _busyBundle(includeCloseSun: true));
    expect(find.textContaining('close to the Sun'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('tonight-events-solar-safety')),
      findsOneWidget,
    );
  });

  testWidgets('red-light mode emits zero green/blue pixels', (
    WidgetTester tester,
  ) async {
    final GlobalKey key = GlobalKey();
    await _pumpStrip(
      tester,
      bundle: _busyBundle(includeCloseSun: true),
      appearance: Appearance.red,
      boundaryKey: key,
    );
    final RenderRepaintBoundary boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = (await tester.runAsync<ui.Image>(boundary.toImage))!;
    try {
      final ByteData? data = await tester.runAsync<ByteData?>(image.toByteData);
      final Uint8List bytes = data!.buffer.asUint8List();
      for (int i = 0; i < bytes.length; i += 4) {
        expect(bytes[i + 1], 0, reason: 'Non-zero green channel at byte $i');
        expect(bytes[i + 2], 0, reason: 'Non-zero blue channel at byte $i');
      }
    } finally {
      image.dispose();
    }
  });
}
