// Solar and spectroscopic journal entries: the only paths that move the
// sunspot streak and (from the spectrum module) the spectral-class
// achievement.

import 'dart:io' show File, SocketException;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart' show Body;
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart'
    show LocalDate, TargetCategory;
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_day.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/core/spectrum/spectral_catalog.dart';
import 'package:star_note/core/spectrum/spectral_lines.dart';
import 'package:star_note/core/spectrum/spectrum_plan.dart';
import 'package:star_note/core/weather/weather.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_editor_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/solar/solar_page.dart';
import 'package:star_note/features/spectrum/spectrum_detail_page.dart';

final ObservingSite _site = ObservingSite(
  id: 'taipei',
  name: '陽明山',
  latitudeDeg: 25.166,
  longitudeDeg: 121.565,
  elevationM: 750,
  timeZoneId: 'Asia/Taipei',
);

/// Noon in Taipei.
final DateTime _noon = DateTime.utc(2026, 6, 21, 4);

EquipmentProfile _scope(Set<ObservingFilter> filters) => EquipmentProfile(
  id: 'scope',
  name: '102 mm',
  opticsKind: OpticsKind.telescope,
  apertureMm: 102,
  focalLengthMm: 714,
  filters: filters,
);

final EquipmentProfile _solarScope = _scope(<ObservingFilter>{
  ObservingFilter.solarWhiteLight,
});

SolarSafetyAssessment _assess(EquipmentProfile? p, {bool accepted = true}) =>
    SolarSafetyGate.evaluate(profile: p, safetyAcknowledged: accepted);

SolarDayWindow _window(DateTime noonUtc) {
  final SolarController solar = SolarController(
    activityService: SolarActivityService(
      get: (Uri _, Map<String, String> _) async =>
          throw const SocketException('offline'),
    ),
    clock: () => noonUtc,
  )..syncInputs(site: _site, profile: _solarScope);
  final SolarDayWindow window = solar.value.dayWindow!;
  solar.dispose();
  return window;
}

SpectralTargetSpec _star(SpectralClass cls) => SpectralTargetSpec(
  id: 'HYG-${cls.letter}',
  designation: 'α ${cls.letter}',
  category: SpectralTargetCategory.obafgkmTour,
  spectralClass: cls,
  spectralType: '${cls.letter}5V',
  raHours: 5.5,
  decDeg: 20,
  magnitude: 1,
  keyLines: SpectralLines.forClass(cls),
);

SpectrumPlan _spectrumPlan() => SpectrumPlanner.build(
  site: _site,
  eveningDate: const LocalDate(2026, 12, 14),
  darkSky: SkyBrightness.fromSqm(20.6),
  catalog: SpectrumCatalogData(
    tourCandidatesByClass: <SpectralClass, List<SpectralTargetSpec>>{
      for (final SpectralClass c in SpectralClass.values)
        c: <SpectralTargetSpec>[_star(c)],
    },
    a0vStandards: const <SpectralTargetSpec>[],
  ),
);

JournalController _journal(DateTime Function() clock) =>
    JournalController(clock: clock);

void main() {
  test('solar entries on consecutive days move the streak', () async {
    DateTime now = _noon;
    final JournalController journal = _journal(() => now);
    for (int day = 0; day < 3; day++) {
      now = _noon.add(Duration(days: day));
      final LocalDate date = LocalDate(2026, 6, 21 + day);
      final JournalEntry entry = (await journal.logSolar(
        site: _site,
        window: _window(now),
        date: date,
        safety: _assess(_solarScope),
        equipment: _solarScope,
      ))!;
      expect(entry.observedAtUtc, now);
      expect(entry.observingDate, date);
      expect(entry.target.observationKind, JournalObservationKind.solar);
      expect(entry.equipment.name, '102 mm');
      expect(entry.skyMpsas, isNull);
    }
    final AchievementReport report = AchievementReport.compute(
      journal.entries,
      today: const LocalDate(2026, 6, 23),
    );
    expect(report.solarStreak.longestDays, 3);
    expect(report.solarStreak.currentDays, 3);
  });

  test('a second solar log on the same day returns the first entry', () async {
    final JournalController journal = _journal(() => _noon);
    Future<JournalEntry?> log() => journal.logSolar(
      site: _site,
      window: _window(_noon),
      date: const LocalDate(2026, 6, 21),
      safety: _assess(_solarScope),
      equipment: _solarScope,
    );
    final List<JournalEntry?> both = await Future.wait(<Future<JournalEntry?>>[
      log(),
      log(),
    ]);
    expect(both.nonNulls, hasLength(1));
    expect((await log())!.id, both.nonNulls.single.id);
    expect(journal.entries, hasLength(1));
  });

  test('solar logging is refused without the notice or the filter', () async {
    final JournalController journal = _journal(() => _noon);
    for (final SolarSafetyAssessment blocked in <SolarSafetyAssessment>[
      _assess(_solarScope, accepted: false),
      _assess(_scope(<ObservingFilter>{ObservingFilter.hAlpha})),
      _assess(null),
    ]) {
      expect(
        await journal.logSolar(
          site: _site,
          window: _window(_noon),
          date: const LocalDate(2026, 6, 21),
          safety: blocked,
        ),
        isNull,
      );
    }
    expect(journal.entries, isEmpty);
  });

  test(
    'a past day is stamped at solar noon; before sunrise is refused',
    () async {
      final JournalController journal = _journal(() => _noon);
      final SolarDayWindow yesterday = _window(
        _noon.subtract(const Duration(days: 1)),
      );
      final JournalEntry entry = (await journal.logSolar(
        site: _site,
        window: yesterday,
        date: const LocalDate(2026, 6, 20),
        safety: _assess(_solarScope),
      ))!;
      expect(entry.observedAtUtc, yesterday.solarNoon.time);
      expect(
        journal.canLogSolar(_window(_noon.add(const Duration(days: 1)))),
        isFalse,
      );
    },
  );

  test('spectrum entries of all seven classes complete the set', () async {
    final SpectrumPlan plan = _spectrumPlan();
    expect(plan.obafgkmTour, hasLength(7));
    final JournalController journal = _journal(() => _noon);
    for (final PlannedSpectrumTarget item in plan.obafgkmTour) {
      final JournalEntry entry = (await journal.logSpectrum(
        plan: plan,
        item: item,
      ))!;
      // Logged outside that night, so stamped with the target's best time.
      expect(entry.observedAtUtc, item.bestTime);
      expect(entry.observingDate, plan.eveningDate);
      expect(entry.target.observationKind, JournalObservationKind.spectrum);
      // Low altitude, moonlight and twilight only brighten the site's dark sky.
      expect(entry.skyMpsas, inInclusiveRange(15.0, plan.darkSky.mpsas));
      expect((await journal.logSpectrum(plan: plan, item: item))!.id, entry.id);
    }
    expect(journal.entries, hasLength(7));
    expect(
      AchievementReport.compute(journal.entries).spectralClasses.isComplete,
      isTrue,
    );
  });

  test('a visual entry does not stand in for a spectrum one', () async {
    final SpectrumPlan plan = _spectrumPlan();
    final PlannedSpectrumTarget item = plan.obafgkmTour.first;
    final JournalController journal = _journal(() => _noon);
    final JournalEntry spectrum = (await journal.logSpectrum(
      plan: plan,
      item: item,
    ))!;
    await journal.delete(spectrum.id);
    await journal.save(
      spectrum.copyWith(
        id: 'visual',
        target: spectrum.target.copyWith(
          observationKind: JournalObservationKind.night,
        ),
      ),
    );
    final JournalEntry second = (await journal.logSpectrum(
      plan: plan,
      item: item,
    ))!;
    expect(second.id, isNot('visual'));
    expect(journal.entries, hasLength(2));
  });

  test('a planet spectrum is logged as a planet without a star class', () {
    final JournalTarget t = JournalEntryBuilder.spectrumTarget(
      const SpectralTargetSpec(
        id: 'body:jupiter',
        designation: '\u2643',
        body: Body.jupiter,
        category: SpectralTargetCategory.planet,
        spectralType: 'G2V',
        raHours: 5,
        decDeg: 22,
        magnitude: -2.5,
        keyLines: SpectralLines.gasGiantLines,
      ),
    );
    expect(t.category, TargetCategory.planet);
    expect(t.spectralType, isNull);
  });

  test('only a recent stored forecast fills the weather', () async {
    final SpectrumPlan plan = _spectrumPlan();
    final PlannedSpectrumTarget item = plan.obafgkmTour.first;
    WeatherForecast forecast(DateTime fetched) => WeatherForecast(
      latitudeDeg: _site.latitudeDeg,
      longitudeDeg: _site.longitudeDeg,
      fetchedAtUtc: fetched,
      hourly: <HourlyWeather>[
        for (int h = -12; h <= 12; h++)
          HourlyWeather(
            timeUtc: item.bestTime.add(Duration(hours: h)),
            cloudCoverPct: 30,
            cloudLowPct: 30,
            cloudMidPct: 0,
            cloudHighPct: 0,
            relativeHumidityPct: 60,
            dewPointC: 10,
            windSpeedKmh: 5,
          ),
      ],
    );
    Future<JournalEntry> logWith(DateTime fetched) async =>
        (await JournalController(
          clock: () => _noon,
          cachedForecast: (double _, double _) async => forecast(fetched),
        ).logSpectrum(plan: plan, item: item))!;

    expect((await logWith(item.bestTime)).weather?.cloudCoverPct, 30);
    expect(
      (await logWith(item.bestTime.subtract(const Duration(days: 3)))).weather,
      isNull,
    );
  });

  Future<JournalController> pump(
    WidgetTester tester,
    Widget home, {
    EquipmentProfile? profile,
    SolarController? solar,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final SiteController sites = SiteController(
      MemorySiteStore(
        SiteBook(sites: <ObservingSite>[_site], selectedId: _site.id),
      ),
    );
    await sites.load();
    final EquipmentProfile p = profile ?? _solarScope;
    final EquipmentController equipment = EquipmentController(
      MemoryEquipmentStore(
        EquipmentBook(profiles: <EquipmentProfile>[p], selectedId: p.id),
      ),
    );
    await equipment.load();
    final JournalController journal = _journal(() => _noon);
    await journal.load();
    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        siteController: sites,
        equipmentController: equipment,
        journalController: journal,
        solarController: solar,
        contentReader: (String path) async => File(path).readAsStringSync(),
        home: home,
      ),
    );
    await tester.pumpAndSettle();
    return journal;
  }

  SolarController solarController({bool accepted = true}) => SolarController(
    initialSafetyRecord: accepted
        ? SolarSafetyRecord.confirm(_noon)
        : const SolarSafetyRecord(),
    activityService: SolarActivityService(
      clock: () => _noon,
      get: (Uri _, Map<String, String> _) async =>
          throw const SocketException('offline'),
    ),
    imageryService: SolarImageryService(
      clock: () => _noon,
      getBytes: (Uri _, Map<String, String> _) async =>
          throw const SocketException('offline'),
    ),
    clock: () => _noon,
  );

  const ValueKey<String> logKey = ValueKey<String>('journal-log-observation');

  Future<void> tapLog(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(logKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(logKey));
    await tester.pumpAndSettle();
  }

  testWidgets('the solar page logs once and opens the editor', (
    WidgetTester tester,
  ) async {
    final JournalController journal = await pump(
      tester,
      SolarPage(now: _noon),
      solar: solarController(),
    );
    await tapLog(tester);
    expect(find.byType(JournalEditorPage), findsOneWidget);
    expect(journal.entries.single.target.id, AchievementMatcher.sunTargetId);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Open the journal entry'), findsOneWidget);
    await tapLog(tester);
    expect(find.byType(JournalEditorPage), findsOneWidget);
    expect(journal.entries, hasLength(1));
  });

  testWidgets('no solar log action before the safety notice', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      SolarPage(now: _noon),
      solar: solarController(accepted: false),
    );
    expect(find.byKey(logKey), findsNothing);
  });

  testWidgets('no solar log action without a solar filter', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      SolarPage(now: _noon),
      profile: _scope(const <ObservingFilter>{}),
      solar: solarController(),
    );
    expect(
      find.byKey(const ValueKey<String>('solar-filter-blocked-banner')),
      findsOneWidget,
    );
    expect(find.byKey(logKey), findsNothing);
  });

  testWidgets('a spectrum target logs from its detail page', (
    WidgetTester tester,
  ) async {
    final SpectrumPlan plan = _spectrumPlan();
    final JournalController journal = await pump(
      tester,
      SpectrumTargetDetailPage(
        plan: plan,
        item: plan.obafgkmTour.first,
        liveNow: false,
      ),
    );
    await tapLog(tester);
    expect(find.byType(JournalEditorPage), findsOneWidget);
    expect(
      journal.entries.single.target.observationKind,
      JournalObservationKind.spectrum,
    );
    expect(tester.takeException(), isNull);
  });
}
