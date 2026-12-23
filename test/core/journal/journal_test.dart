import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/store/store.dart';
import 'package:star_note/core/weather/weather_models.dart';

class _FakeClock {
  _FakeClock(this.current);

  DateTime current;

  DateTime call() => current;

  void advance(Duration delta) {
    current = current.add(delta);
  }
}

ObservingSite _taipei({String id = 'site-taipei', String name = 'Taipei'}) =>
    ObservingSite(
      id: id,
      name: name,
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 12,
      timeZoneId: 'Asia/Taipei',
    );

ObservingSite _hehuan({
  String id = 'site-hehuan',
  String name = 'Hehuanshan',
}) => ObservingSite(
  id: id,
  name: name,
  latitudeDeg: 24.142,
  longitudeDeg: 121.275,
  elevationM: 3275,
  timeZoneId: 'Asia/Taipei',
);

EquipmentProfile _refractor() => EquipmentProfile(
  id: 'eq-apo80',
  name: '80mm APO',
  opticsKind: OpticsKind.telescope,
  apertureMm: 80,
  focalLengthMm: 480,
  filters: const <ObservingFilter>{ObservingFilter.uhc},
  spectrograph: SpectrographKind.transmissionGrating,
);

JournalEntry _sampleEntry({
  required String id,
  required DateTime observedAtUtc,
  String targetId = 'NGC1976',
  String designation = 'M42',
  String? secondaryDesignation = 'NGC 1976',
  String? englishName = 'Orion Nebula',
  String? chineseName = '獵戶座大星雲',
  TargetCategory? category = TargetCategory.nebula,
  int? messierNumber = 42,
  int? caldwellNumber,
  String? spectralType,
  JournalObservationKind observationKind = JournalObservationKind.night,
  ObservingSite? site,
  EquipmentProfile? equipment,
  JournalWeatherSnapshot? weather,
  int? seeingRating = 4,
  int? transparencyRating = 4,
  double? skyMpsas = 21.1,
  String notes = 'Trapezium split cleanly.',
  List<JournalAttachment> attachments = const <JournalAttachment>[],
}) {
  final ObservingSite s = site ?? _taipei();
  final EquipmentProfile eq = equipment ?? _refractor();
  return JournalEntry(
    id: id,
    observedAtUtc: observedAtUtc,
    target: JournalTarget(
      id: targetId,
      designation: designation,
      secondaryDesignation: secondaryDesignation,
      englishName: englishName,
      chineseName: chineseName,
      category: category,
      dsoType: category == TargetCategory.nebula ? 'HII' : null,
      messierNumber: messierNumber,
      caldwellNumber: caldwellNumber,
      spectralType: spectralType,
      observationKind: observationKind,
    ),
    site: JournalSiteSnapshot.fromSite(s),
    equipment: JournalEquipmentSnapshot.fromProfile(eq),
    moon: JournalMoonSnapshot(
      phaseAngleDeg: 42.5,
      illuminatedFraction: 0.13,
      isWaxing: true,
      isUp: false,
      altitudeDeg: -18.2,
    ),
    weather: weather,
    seeingRating: seeingRating,
    transparencyRating: transparencyRating,
    skyMpsas: skyMpsas,
    notes: notes,
    attachments: attachments,
  );
}

WeatherForecast _sampleForecast(DateTime centerUtc) {
  final DateTime base = DateTime.utc(
    centerUtc.year,
    centerUtc.month,
    centerUtc.day,
    centerUtc.hour,
  ).subtract(const Duration(hours: 12));
  return WeatherForecast(
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    fetchedAtUtc: base,
    hourly: <HourlyWeather>[
      for (int i = 0; i <= 36; i++)
        HourlyWeather(
          timeUtc: base.add(Duration(hours: i)),
          cloudCoverPct: 12.0,
          cloudLowPct: 5.0,
          cloudMidPct: 8.0,
          cloudHighPct: 10.0,
          relativeHumidityPct: 58.0,
          dewPointC: 6.0,
          temperatureC: 14.5,
          windSpeedKmh: 9.0,
          windGustsKmh: 14.0,
          windSpeed250hPaKmh: 55.0,
        ),
    ],
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(TimeZoneRules.ensureInitialized);

  group('JournalEntry models & serialization', () {
    test('round-trips full entry including weather and attachments', () {
      final JournalEntry entry = _sampleEntry(
        id: 'log-1',
        observedAtUtc: DateTime.utc(2026, 12, 14, 14, 30),
        weather: JournalWeatherSnapshot(
          cloudCoverPct: 15,
          effectiveCloudPct: 12,
          relativeHumidityPct: 60,
          temperatureC: 11.5,
          dewPointC: 4.0,
          windSpeedKmh: 8.5,
          transparency: TransparencyLevel.aboveAverage,
          seeing: SeeingLevel.good,
          dewRisk: false,
        ),
        attachments: <JournalAttachment>[
          JournalAttachment(
            id: 'att-1',
            kind: JournalAttachmentKind.photo,
            localPath: 'journal_media/log-1/m42.jpg',
            caption: '30s stack',
            capturedAtUtc: DateTime.utc(2026, 12, 14, 14, 32),
          ),
          JournalAttachment(
            id: 'att-2',
            kind: JournalAttachmentKind.sketch,
            localPath: 'journal_media/log-1/m42_sketch.png',
          ),
        ],
      );

      final JournalEntry decoded = JournalEntry.fromJson(entry.toJson());
      expect(decoded, entry);
      expect(decoded.observedAtUtc.isUtc, isTrue);
      expect(decoded.photos.length, 1);
      expect(decoded.sketches.length, 1);
      expect(decoded.photoPaths, <String>['journal_media/log-1/m42.jpg']);
      expect(decoded.sketchPaths, <String>[
        'journal_media/log-1/m42_sketch.png',
      ]);
    });

    test('derives observingDate using site IANA timezone and 06:00 cutoff', () {
      // 2026-12-14 17:30 UTC = 2026-12-15 01:30 Asia/Taipei -> evening of Dec 14
      final JournalEntry afterMidnight = _sampleEntry(
        id: 'log-midnight',
        observedAtUtc: DateTime.utc(2026, 12, 14, 17, 30),
      );
      expect(afterMidnight.observingDate, const LocalDate(2026, 12, 14));

      // 2026-12-14 23:00 UTC = 2026-12-15 07:00 Asia/Taipei -> Dec 15
      final JournalEntry morning = _sampleEntry(
        id: 'log-morning',
        observedAtUtc: DateTime.utc(2026, 12, 14, 23),
      );
      expect(morning.observingDate, const LocalDate(2026, 12, 15));

      // Unknown timezone falls back cleanly to UTC evening date.
      expect(
        JournalEntry.deriveObservingDate(
          DateTime.utc(2026, 12, 15, 2),
          'Mars/Olympus',
        ),
        const LocalDate(2026, 12, 14),
      );
    });

    test('rejects invalid constructor arguments and malformed JSON', () {
      expect(
        () =>
            _sampleEntry(id: '', observedAtUtc: DateTime.utc(2026, 12, 14, 14)),
        throwsArgumentError,
      );
      expect(
        () => _sampleEntry(
          id: 'bad-seeing',
          observedAtUtc: DateTime.utc(2026, 12, 14, 14),
          seeingRating: 6,
        ),
        throwsArgumentError,
      );
      expect(
        () => _sampleEntry(
          id: 'bad-trans',
          observedAtUtc: DateTime.utc(2026, 12, 14, 14),
          transparencyRating: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => JournalAttachment(
          id: 'a1',
          kind: JournalAttachmentKind.photo,
          localPath: 'bad\x00path.jpg',
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            JournalTarget(id: 'M999', designation: 'M999', messierNumber: 111),
        throwsArgumentError,
      );
      expect(
        () => JournalMoonSnapshot(
          phaseAngleDeg: 361,
          illuminatedFraction: 0.5,
          isWaxing: false,
        ),
        throwsArgumentError,
      );

      expect(
        () => JournalEntry.fromJson(<String, Object?>{'id': ''}),
        throwsFormatException,
      );
      expect(() => JournalEntry.parse('not json'), throwsFormatException);
    });
  });

  group('JournalEntryBuilder.fromTonightTarget', () {
    late TonightPlan planWithWeather;
    late TonightPlan planWithoutWeather;
    late WeatherForecast forecast;
    final DateTime sampleTimeUtc = DateTime.utc(2026, 12, 14, 14);

    setUpAll(() {
      forecast = _sampleForecast(sampleTimeUtc);
      final List<CatalogCandidate> candidates = <CatalogCandidate>[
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
        CatalogCandidate.fromBody(Body.jupiter),
      ];
      planWithWeather = TonightPlanner.build(
        site: _taipei(),
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: _refractor().toInstrument(),
        darkSky: SkyBrightness.fromSqm(20.4),
        candidates: candidates,
        weatherForecast: forecast,
      );
      planWithoutWeather = TonightPlanner.build(
        site: _taipei(),
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: _refractor().toInstrument(),
        darkSky: SkyBrightness.fromSqm(20.4),
        candidates: candidates,
      );
    });

    test(
      'auto-populates target, site, equipment, exact moon, and hourly weather',
      () {
        final PlannedTarget m42 = planWithWeather.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == 'NGC1976',
        );
        final JournalEntry entry = JournalEntryBuilder.fromTonightTarget(
          id: 'log-m42',
          plan: planWithWeather,
          target: m42,
          observedAtUtc: sampleTimeUtc,
          equipment: _refractor(),
          weatherForecast: forecast,
          moonProvider: MoonState.at,
          seeingRating: 4,
          transparencyRating: 5,
          notes: 'Bright core and wings.',
        );

        expect(entry.id, 'log-m42');
        expect(entry.observedAtUtc, sampleTimeUtc);
        expect(entry.observingDate, const LocalDate(2026, 12, 14));
        expect(entry.target.id, 'NGC1976');
        expect(entry.target.designation, 'M42');
        expect(entry.target.secondaryDesignation, 'NGC 1976');
        expect(entry.target.chineseName, '獵戶座大星雲');
        expect(entry.target.messierNumber, 42);
        expect(entry.site.siteId, 'site-taipei');
        expect(entry.site.name, 'Taipei');
        expect(entry.equipment.equipmentId, 'eq-apo80');
        expect(entry.equipment.apertureMm, 80);
        expect(entry.equipment.filters, <ObservingFilter>[ObservingFilter.uhc]);
        expect(entry.moon.altitudeDeg, isNotNull);
        expect(entry.moon.isUp, isNotNull);
        expect(entry.moon.illuminatedFraction, inInclusiveRange(0.0, 1.0));
        expect(entry.weather, isNotNull);
        expect(entry.weather!.cloudCoverPct, closeTo(12.0, 0.1));
        expect(entry.weather!.temperatureC, closeTo(14.5, 0.1));
        expect(entry.weather!.seeing, isNotNull);
        expect(entry.skyMpsas, isNotNull);
      },
    );

    test('sky brightness is for the moment observed, not the best time', () {
      double skyAt(DateTime utc) => JournalEntryBuilder.fromTonightTarget(
        id: 'sky',
        plan: planWithoutWeather,
        target: planWithoutWeather.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == 'NGC1976',
        ),
        observedAtUtc: utc,
      ).skyMpsas!;
      // 22:00 in Taipei.
      expect(skyAt(sampleTimeUtc), inInclusiveRange(18.0, 20.4));
      // Not up: the best-time estimate stays.
      expect(
        skyAt(DateTime.utc(2026, 12, 14, 4)),
        planWithoutWeather.targets
            .firstWhere((PlannedTarget t) => t.candidate.id == 'NGC1976')
            .bestSkyMpsas,
      );
      double pole(DateTime utc) => TonightPlanner.skyMpsasToward(
        site: _taipei(),
        darkSky: planWithoutWeather.darkSky,
        time: utc,
        body: null,
        raHours: 0,
        decDeg: 89,
      )!;
      // Twilight at 17:35 is far brighter than the night.
      expect(
        pole(DateTime.utc(2026, 12, 14, 9, 35)),
        lessThan(pole(sampleTimeUtc) - 3),
      );
    });

    test('any target can be logged at any time of day', () {
      final DateTime noon = DateTime.utc(2026, 12, 14, 4);
      int withoutSky = 0;
      for (int half = 0; half < 48; half++) {
        for (final PlannedTarget t in planWithoutWeather.targets) {
          final JournalEntry e = JournalEntryBuilder.fromTonightTarget(
            id: 'any',
            plan: planWithoutWeather,
            target: t,
            observedAtUtc: noon.add(Duration(minutes: 30 * half)),
          );
          if (e.skyMpsas == null) {
            withoutSky++;
          }
        }
      }
      expect(withoutSky, greaterThan(0), reason: 'daylight has no reading');
    });

    test('falls back to plan.weather, plan.moon, and plan.instrument when extras omitted', () {
      final PlannedTarget jupiter = planWithWeather.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'body:jupiter',
      );
      final JournalEntry entry = JournalEntryBuilder.fromTonightTarget(
        id: 'log-jup',
        plan: planWithWeather,
        target: jupiter,
        observedAtUtc: sampleTimeUtc,
      );

      expect(entry.equipment.equipmentId, isNull);
      expect(entry.equipment.apertureMm, 80);
      expect(entry.moon.phaseAngleDeg, planWithWeather.moon.phaseAngleDeg);
      expect(
        entry.moon.illuminatedFraction,
        planWithWeather.moon.illuminatedFraction,
      );
      expect(entry.weather, isNotNull);
      expect(entry.weather!.cloudCoverPct, closeTo(12.0, 0.5));
    });

    test(
      'leaves weather null when neither forecast nor plan.weather exists',
      () {
        final PlannedTarget m42 = planWithoutWeather.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == 'NGC1976',
        );
        final JournalEntry entry = JournalEntryBuilder.fromTonightTarget(
          id: 'log-no-weather',
          plan: planWithoutWeather,
          target: m42,
          observedAtUtc: sampleTimeUtc,
        );
        expect(entry.weather, isNull);
      },
    );
  });

  // Shared behavioral contract run against both MemoryJournalStore and
  // DatabaseJournalStore so query semantics stay 100% consistent.
  void runJournalStoreContract(
    String name,
    Future<JournalStore> Function() createStore,
  ) {
    group('JournalStore contract ($name)', () {
      late JournalStore store;

      setUp(() async {
        store = await createStore();
      });

      test(
        'microsecond observation time is truncated to milliseconds',
        () async {
          final JournalEntry entry = _sampleEntry(
            id: 'micro',
            observedAtUtc: DateTime.utc(2026, 12, 15, 12, 0, 0, 123, 456),
          );
          expect(
            entry.observedAtUtc,
            DateTime.utc(2026, 12, 15, 12, 0, 0, 123),
          );
          await store.save(entry);
          expect(await store.findById('micro'), entry);
        },
      );

      test('save, findById, update, soft-delete, and restore', () async {
        final JournalEntry e1 = _sampleEntry(
          id: 'e1',
          observedAtUtc: DateTime.utc(2026, 12, 14, 13),
        );
        await store.save(e1);
        expect(await store.findById('e1'), e1);

        final JournalEntry updated = e1.copyWith(
          notes: 'Added OIII filter, much higher contrast.',
          seeingRating: 5,
        );
        await store.save(updated);
        expect(await store.findById('e1'), updated);

        expect(await store.delete('e1'), isTrue);
        expect(await store.delete('e1'), isFalse);
        expect(await store.findById('e1'), isNull);
        expect(await store.count(), 0);

        // Re-saving a deleted id restores it.
        await store.save(updated);
        expect(await store.findById('e1'), updated);
        expect(await store.count(), 1);
      });

      test(
        'queries by target, date, UTC range, site, search, and pagination',
        () async {
          final JournalEntry m42Taipei = _sampleEntry(
            id: 'e-m42-1',
            observedAtUtc: DateTime.utc(2026, 12, 14, 13),
            site: _taipei(),
            notes: 'Great view from balcony',
            attachments: <JournalAttachment>[
              JournalAttachment(
                id: 'p1',
                kind: JournalAttachmentKind.photo,
                localPath: 'photos/m42.jpg',
              ),
            ],
          );
          final JournalEntry m31Hehuan = _sampleEntry(
            id: 'e-m31-2',
            observedAtUtc: DateTime.utc(
              2026,
              12,
              14,
              17,
              30,
            ), // Dec 15 01:30 TST -> Dec 14 evening
            targetId: 'NGC0224',
            designation: 'M31',
            secondaryDesignation: 'NGC 224',
            englishName: 'Andromeda Galaxy',
            chineseName: '仙女座星系',
            category: TargetCategory.galaxy,
            messierNumber: 31,
            site: _hehuan(),
            notes: 'Two dust lanes visible',
          );
          final JournalEntry sunTaipei = _sampleEntry(
            id: 'e-sun-3',
            observedAtUtc: DateTime.utc(
              2026,
              12,
              15,
              2,
            ), // Dec 15 10:00 TST -> Dec 15
            targetId: 'body:sun',
            designation: 'Sun',
            secondaryDesignation: null,
            englishName: 'Sun',
            chineseName: '太陽',
            category: null,
            messierNumber: null,
            observationKind: JournalObservationKind.solar,
            site: _taipei(),
            notes: 'AR 3901 group in white light',
          );

          await store.save(m42Taipei);
          await store.save(m31Hehuan);
          await store.save(sunTaipei);

          // Default ordering: newestFirst
          final List<JournalEntry> all = await store.query();
          expect(all.map((JournalEntry e) => e.id).toList(), <String>[
            'e-sun-3',
            'e-m31-2',
            'e-m42-1',
          ]);

          // oldestFirst
          final List<JournalEntry> oldest = await store.query(
            const JournalQuery(sortOrder: JournalSortOrder.oldestFirst),
          );
          expect(oldest.map((JournalEntry e) => e.id).toList(), <String>[
            'e-m42-1',
            'e-m31-2',
            'e-sun-3',
          ]);

          // Filter by targetId (case-insensitive)
          final List<JournalEntry> byTarget = await store.query(
            const JournalQuery(targetId: 'ngc1976'),
          );
          expect(byTarget.map((JournalEntry e) => e.id).toList(), <String>[
            'e-m42-1',
          ]);

          // Filter by targetIds
          final List<JournalEntry> byTargets = await store.query(
            const JournalQuery(targetIds: <String>{'ngc1976', 'NGC0224'}),
          );
          expect(byTargets.length, 2);
          expect(
            await store.query(const JournalQuery(targetIds: <String>{})),
            isEmpty,
          );

          // Filter by site
          final List<JournalEntry> bySite = await store.query(
            const JournalQuery(siteId: 'site-hehuan'),
          );
          expect(bySite.map((JournalEntry e) => e.id).toList(), <String>[
            'e-m31-2',
          ]);

          // Filter by observingDate (Dec 14 evening includes both 21:00 and 01:30 TST)
          final List<JournalEntry> dec14 = await store.query(
            const JournalQuery(observingDate: LocalDate(2026, 12, 14)),
          );
          expect(dec14.map((JournalEntry e) => e.id).toList(), <String>[
            'e-m31-2',
            'e-m42-1',
          ]);

          // Filter by date range
          final List<JournalEntry> dec15Only = await store.query(
            const JournalQuery(
              fromObservingDate: LocalDate(2026, 12, 15),
              toObservingDate: LocalDate(2026, 12, 15),
            ),
          );
          expect(dec15Only.map((JournalEntry e) => e.id).toList(), <String>[
            'e-sun-3',
          ]);

          // Filter by UTC range
          final List<JournalEntry> utcSlice = await store.query(
            JournalQuery(
              fromUtc: DateTime.utc(2026, 12, 14, 15),
              toUtc: DateTime.utc(2026, 12, 15),
            ),
          );
          expect(utcSlice.map((JournalEntry e) => e.id).toList(), <String>[
            'e-m31-2',
          ]);

          // Filter by category & observationKind
          expect(
            (await store.query(
              const JournalQuery(category: TargetCategory.galaxy),
            )).single.id,
            'e-m31-2',
          );
          expect(
            (await store.query(
              const JournalQuery(observationKind: JournalObservationKind.solar),
            )).single.id,
            'e-sun-3',
          );

          // Filter by hasAttachments
          expect(
            (await store.query(const JournalQuery(hasAttachments: true)))
                .single
                .id,
            'e-m42-1',
          );
          expect(
            (await store.query(const JournalQuery(hasAttachments: false)))
                .length,
            2,
          );

          // Search text (Chinese name, notes, site)
          expect(
            (await store.query(const JournalQuery(searchText: '仙女座')))
                .single
                .id,
            'e-m31-2',
          );
          expect(
            (await store.query(const JournalQuery(searchText: 'AR 3901')))
                .single
                .id,
            'e-sun-3',
          );

          // Pagination
          final List<JournalEntry> page = await store.query(
            const JournalQuery(limit: 1, offset: 1),
          );
          expect(page.map((JournalEntry e) => e.id).toList(), <String>[
            'e-m31-2',
          ]);
          expect(await store.query(const JournalQuery(limit: 0)), isEmpty);
          expect(await store.query(const JournalQuery(offset: 10)), isEmpty);

          // count & observedTargetIds ignore limit/offset
          expect(
            await store.count(
              const JournalQuery(
                observingDate: LocalDate(2026, 12, 14),
                limit: 1,
              ),
            ),
            2,
          );
          expect(
            await store.observedTargetIds(
              filter: const JournalQuery(siteId: 'site-taipei'),
            ),
            <String>{'NGC1976', 'body:sun'},
          );
        },
      );
    });
  }

  runJournalStoreContract(
    'MemoryJournalStore',
    () async => MemoryJournalStore(),
  );

  runJournalStoreContract('DatabaseJournalStore', () async {
    final UserDatabase db = UserDatabase.inMemory();
    addTearDown(db.close);
    return DatabaseJournalStore(db);
  });

  group('DatabaseJournalStore sync metadata & v1->v2 migration', () {
    test(
      'tracks updatedAt on change and records deletedAt tombstone',
      () async {
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 14, 15));
        final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
        addTearDown(db.close);
        final DatabaseJournalStore store = DatabaseJournalStore(db);

        final JournalEntry entry = _sampleEntry(
          id: 'sync-1',
          observedAtUtc: DateTime.utc(2026, 12, 14, 14),
        );
        await store.save(entry);
        final UserJournalEntryRow firstRow = (await db.journalEntryRow(
          'sync-1',
        ))!;
        final int t0 = clock.current.millisecondsSinceEpoch;
        expect(firstRow.updatedAt, t0);
        expect(firstRow.deletedAt, isNull);

        // Saving identical entry does not bump updatedAt.
        clock.advance(const Duration(minutes: 5));
        await store.save(entry);
        final UserJournalEntryRow unchangedRow = (await db.journalEntryRow(
          'sync-1',
        ))!;
        expect(unchangedRow.updatedAt, t0);

        // Modifying notes bumps updatedAt.
        clock.advance(const Duration(minutes: 5));
        await store.save(entry.copyWith(notes: 'Updated notes'));
        final int t2 = clock.current.millisecondsSinceEpoch;
        final UserJournalEntryRow updatedRow = (await db.journalEntryRow(
          'sync-1',
        ))!;
        expect(updatedRow.updatedAt, t2);
        expect(updatedRow.deletedAt, isNull);

        // Soft-delete preserves tombstone row.
        clock.advance(const Duration(minutes: 5));
        expect(await store.delete('sync-1'), isTrue);
        final int t3 = clock.current.millisecondsSinceEpoch;
        final UserJournalEntryRow deletedRow = (await db.journalEntryRow(
          'sync-1',
        ))!;
        expect(deletedRow.updatedAt, t3);
        expect(deletedRow.deletedAt, t3);
        expect(await db.activeJournalEntries(), isEmpty);
        expect(await db.allJournalEntriesIncludingDeleted(), hasLength(1));
      },
    );

    test(
      'migrates v1 user.sqlite to v2 without losing existing data',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_v1_to_v2_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final File dbFile = File(
          '${dir.path}${Platform.pathSeparator}${UserDatabase.fileName}',
        );
        // Create a genuine schema v1 database (4 tables, no user_journal_entries).
        final sqlite.Database raw = sqlite.sqlite3.open(dbFile.path);
        raw.execute('''
        CREATE TABLE user_sites (
          id TEXT NOT NULL PRIMARY KEY,
          name TEXT NOT NULL,
          latitude_deg REAL NOT NULL,
          longitude_deg REAL NOT NULL,
          elevation_m REAL NOT NULL,
          time_zone_id TEXT NOT NULL,
          time_zone_manual INTEGER NOT NULL DEFAULT 0,
          unknown_time_zone_id TEXT,
          sort_order INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
      ''');
        raw.execute('''
        CREATE TABLE user_equipment (
          id TEXT NOT NULL PRIMARY KEY,
          name TEXT NOT NULL,
          optics_kind TEXT NOT NULL,
          aperture_mm REAL,
          magnification REAL,
          focal_length_mm REAL,
          light_loss_mag REAL NOT NULL,
          eyepieces_json TEXT NOT NULL DEFAULT '[]',
          camera_json TEXT,
          has_equatorial_mount INTEGER NOT NULL DEFAULT 0,
          has_guider INTEGER NOT NULL DEFAULT 0,
          filters_json TEXT NOT NULL DEFAULT '[]',
          spectrograph TEXT NOT NULL DEFAULT 'none',
          sort_order INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
      ''');
        raw.execute('''
        CREATE TABLE user_display_settings (
          id TEXT NOT NULL PRIMARY KEY,
          appearance TEXT NOT NULL,
          red_brightness REAL NOT NULL,
          text_size TEXT NOT NULL,
          last_non_red_appearance TEXT NOT NULL,
          weather_forecast_enabled INTEGER NOT NULL DEFAULT 1,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
      ''');
        raw.execute('''
        CREATE TABLE user_preferences (
          id TEXT NOT NULL PRIMARY KEY,
          value TEXT,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
      ''');
        raw.execute('''
        INSERT INTO user_sites
          (id, name, latitude_deg, longitude_deg, elevation_m, time_zone_id, updated_at)
        VALUES
          ('site-taipei', 'Taipei', 25.033, 121.565, 12, 'Asia/Taipei', 1700000000000);
      ''');
        raw.execute('PRAGMA user_version = 1;');
        raw.close();

        // Open with current UserDatabase (v2) and verify migration.
        final UserDatabase migrated = UserDatabase.openDirectory(dir);
        addTearDown(migrated.close);

        final SiteBook sites = await DatabaseSiteStore(migrated).load();
        expect(sites.sites, hasLength(1));
        expect(sites.sites.single.name, 'Taipei');

        final int version =
            (await migrated.customSelect('PRAGMA user_version').getSingle())
                .read<int>('user_version');
        expect(version, UserDatabase.currentSchemaVersion);

        // Verify journal indexes were created and entries can be persisted.
        final List<QueryRow> indexes = await migrated
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' "
              "AND tbl_name = 'user_journal_entries' "
              "AND name LIKE 'idx_journal_%' ORDER BY name",
            )
            .get();
        expect(
          indexes.map((QueryRow r) => r.read<String>('name')).toList(),
          <String>[
            'idx_journal_observed_at',
            'idx_journal_observing_date',
            'idx_journal_site_id',
            'idx_journal_target_id',
          ],
        );

        final DatabaseJournalStore journalStore = DatabaseJournalStore(
          migrated,
        );
        final JournalEntry entry = _sampleEntry(
          id: 'post-migrate-1',
          observedAtUtc: DateTime.utc(2026, 12, 14, 14),
        );
        await journalStore.save(entry);
        expect(await journalStore.findById('post-migrate-1'), entry);
      },
    );
  });

  group('DatabaseJournalStore precision and unreadable rows', () {
    test('re-saving a microsecond entry does not bump updatedAt', () async {
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 18, 1));
      final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
      addTearDown(db.close);
      final DatabaseJournalStore store = DatabaseJournalStore(db);
      final JournalEntry entry = _sampleEntry(
        id: 'micro',
        observedAtUtc: DateTime.utc(2026, 12, 15, 12, 0, 0, 123, 456),
      );
      await store.save(entry);
      final int t0 = (await db.journalEntryRow('micro'))!.updatedAt;

      clock.advance(const Duration(minutes: 5));
      await store.save(entry);
      expect((await db.journalEntryRow('micro'))!.updatedAt, t0);
    });

    test('an unreadable row is skipped and can be overwritten', () async {
      final UserDatabase db = UserDatabase.inMemory();
      addTearDown(db.close);
      final DatabaseJournalStore store = DatabaseJournalStore(db);
      final JournalEntry good = _sampleEntry(
        id: 'good',
        observedAtUtc: DateTime.utc(2026, 12, 14, 13),
      );
      final JournalEntry bad = _sampleEntry(
        id: 'bad',
        observedAtUtc: DateTime.utc(2026, 12, 14, 14),
      );
      await store.save(good);
      await store.save(bad);
      await db.customStatement(
        'UPDATE user_journal_entries SET attachments_json = '
        """'[{"id":"a","kind":"hologram","localPath":"x.jpg"}]' """
        "WHERE id = 'bad'",
      );

      expect(await store.query(), <JournalEntry>[good]);
      expect(await store.count(), 1);
      expect(await store.findById('bad'), isNull);
      expect((await db.journalEntryRow('bad'))!.deletedAt, isNull);

      await store.save(bad);
      expect(await store.findById('bad'), bad);
      expect(await store.count(), 2);
    });
  });
}
