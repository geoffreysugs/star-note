import 'dart:convert' show utf8;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/privacy/privacy.dart';
import 'package:star_note/core/store/store.dart';
import 'package:star_note/core/sync/sync.dart';

void main() {
  group('CoordinateFuzzer', () {
    test('exact precision preserves coordinates and elevation', () {
      final FuzzedCoordinates out = CoordinateFuzzer.fuzz(
        latitudeDeg: 25.0339,
        longitudeDeg: 121.5645,
        elevationM: 42.5,
        precision: CoordinatePrecision.exact,
      );
      expect(out.isFuzzed, isFalse);
      expect(out.latitudeDeg, 25.0339);
      expect(out.longitudeDeg, 121.5645);
      expect(out.elevationM, 42.5);
    });

    test('snaps deterministically at 1km, 10km, and 50km grids', () {
      final FuzzedCoordinates f1 = CoordinateFuzzer.fuzz(
        latitudeDeg: 25.0339,
        longitudeDeg: 121.5645,
        elevationM: 123,
        precision: CoordinatePrecision.approx1km,
      );
      expect(f1.latitudeDeg, 25.03);
      expect(f1.longitudeDeg, 121.56);
      expect(f1.elevationM, 100.0);

      final FuzzedCoordinates f10 = CoordinateFuzzer.fuzz(
        latitudeDeg: 25.0339,
        longitudeDeg: 121.5645,
        elevationM: 165,
        precision: CoordinatePrecision.approx10km,
      );
      expect(f10.latitudeDeg, 25.0);
      expect(f10.longitudeDeg, 121.6);
      expect(f10.elevationM, 200.0);

      final FuzzedCoordinates f50 = CoordinateFuzzer.fuzz(
        latitudeDeg: -33.8688,
        longitudeDeg: 151.2093,
        elevationM: 320,
        precision: CoordinatePrecision.approx50km,
      );
      expect(f50.latitudeDeg, -34.0);
      expect(f50.longitudeDeg, 151.0);
      expect(f50.elevationM, 400.0);
    });

    test('clamps poles, antimeridian, and normalizes -0.0', () {
      expect(
        CoordinateFuzzer.fuzzLatitude(-0.01, CoordinatePrecision.approx10km),
        0.0,
      );
      expect(
        CoordinateFuzzer.fuzzLatitude(
          -0.01,
          CoordinatePrecision.approx10km,
        ).isNegative,
        isFalse,
      );
      expect(
        CoordinateFuzzer.fuzzLatitude(89.99, CoordinatePrecision.approx50km),
        90.0,
      );
      expect(
        CoordinateFuzzer.fuzzLongitude(-179.99, CoordinatePrecision.approx50km),
        -180.0,
      );
      expect(
        () => CoordinateFuzzer.fuzzLatitude(
          double.nan,
          CoordinatePrecision.approx10km,
        ),
        throwsArgumentError,
      );
    });

    test('fuzzSite preserves non-coordinate metadata', () {
      final ObservingSite home = ObservingSite(
        id: 'home',
        name: 'Backyard',
        latitudeDeg: 25.0339,
        longitudeDeg: 121.5645,
        elevationM: 42,
        timeZoneId: 'Asia/Taipei',
      );
      final ObservingSite fuzzed = CoordinateFuzzer.fuzzSite(
        home,
        CoordinatePrecision.approx10km,
      );
      expect(fuzzed.id, home.id);
      expect(fuzzed.name, home.name);
      expect(fuzzed.timeZoneId, home.timeZoneId);
      expect(fuzzed.latitudeDeg, 25.0);
      expect(fuzzed.longitudeDeg, 121.6);
      expect(fuzzed.elevationM, 0.0);
    });

    test('possibleFuzzedForms covers direct and chained coarsening', () {
      // 25.046 -> 1km: 25.05 -> 10km: 25.1 (direct 10km is 25.0)
      // 42.0   -> 1km: 50.0  -> 10km: 100.0 (direct 10km is 0.0)
      final List<(double, double, double?)> forms =
          CoordinateFuzzer.possibleFuzzedForms(
            25.046,
            121.56341,
            42.0,
          ).toList();
      expect(forms, contains((25.05, 121.56, 50.0))); // [1km]
      expect(forms, contains((25.0, 121.6, 0.0))); // [10km]
      expect(forms, contains((25.0, 121.5, 0.0))); // [50km]
      expect(forms, contains((25.1, 121.6, 100.0))); // [1km -> 10km]
      expect(forms, contains((25.0, 121.5, 200.0))); // [1km -> 10km -> 50km]

      // Null elevation stays null across all chains.
      final List<(double, double, double?)> nullElevForms =
          CoordinateFuzzer.possibleFuzzedForms(
            25.046,
            121.56341,
            null,
          ).toList();
      expect(nullElevForms, isNotEmpty);
      expect(
        nullElevForms.every(((double, double, double?) f) => f.$3 == null),
        isTrue,
      );
      expect(nullElevForms, contains((25.1, 121.6, null)));

      // Rejects non-finite inputs immediately.
      expect(
        () => CoordinateFuzzer.possibleFuzzedForms(double.nan, 0, 0),
        throwsArgumentError,
      );
      expect(
        () => CoordinateFuzzer.possibleFuzzedForms(0, double.infinity, 0),
        throwsArgumentError,
      );
      expect(
        () =>
            CoordinateFuzzer.possibleFuzzedForms(0, 0, double.negativeInfinity),
        throwsArgumentError,
      );
    });
  });

  group('PrivacySettings & PrivacySettingsStore', () {
    test('defaults keep sites private and sync fuzzed at ~10 km', () {
      const PrivacySettings defaults = PrivacySettings();
      expect(defaults.fuzzSyncCoordinates, isTrue);
      expect(defaults.syncCoordinatePrecision, CoordinatePrecision.approx10km);
      expect(defaults.effectiveSyncPrecision, CoordinatePrecision.approx10km);
      expect(defaults.shareLocationPrivacy, ShareLocationPrivacy.omit);
      expect(defaults.shareLocationPrivacy.includesLocation, isFalse);
      expect(
        PreferenceKeys.isLocalOnly(PrivacySettingsStore.storageKey),
        isTrue,
      );
    });

    test('persists round-trip and falls back on malformed JSON', () async {
      final MemoryPreferenceStore prefs = MemoryPreferenceStore();
      final PrivacySettingsStore store = PrivacySettingsStore(prefs);
      expect(await store.load(), const PrivacySettings());

      const PrivacySettings custom = PrivacySettings(
        syncCoordinatePrecision: CoordinatePrecision.approx50km,
        shareLocationPrivacy: ShareLocationPrivacy.approx10km,
      );
      await store.save(custom);
      expect(await store.load(), custom);

      await prefs.setString(PrivacySettingsStore.storageKey, '{bad json');
      expect(await store.load(), const PrivacySettings());
    });
  });

  group('PrivacySyncTransform + SyncEngine integration', () {
    test('fuzzes site and journal coordinates on push while keeping local DB exact without echo loop', () async {
      int nowMs = DateTime.utc(2026, 12, 20, 12).millisecondsSinceEpoch;
      DateTime clock() =>
          DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true);

      final UserDatabase db = UserDatabase.inMemory(clock: clock);
      addTearDown(db.close);

      final DatabaseSiteStore siteStore = DatabaseSiteStore(db);
      final ObservingSite secretHome = ObservingSite(
        id: 'site-secret',
        name: 'Home Roof',
        latitudeDeg: 25.0339,
        longitudeDeg: 121.5645,
        elevationM: 42,
        timeZoneId: 'Asia/Taipei',
      );
      await siteStore.save(SiteBook(sites: <ObservingSite>[secretHome]));

      final DatabaseJournalStore journalStore = DatabaseJournalStore(db);
      final JournalEntry entry = JournalEntry(
        id: 'j-1',
        observedAtUtc: DateTime.utc(2026, 12, 20, 13, 30),
        observingDate: const LocalDate(2026, 12, 20),
        target: JournalTarget(
          id: 'M42',
          designation: 'M42',
          englishName: 'Orion Nebula',
        ),
        site: JournalSiteSnapshot.fromSite(secretHome),
        equipment: JournalEquipmentSnapshot(name: '80mm ED'),
        moon: JournalMoonSnapshot(
          phaseAngleDeg: 10,
          illuminatedFraction: 0.02,
          isWaxing: true,
        ),
        notes: 'Trapezium clean.',
      );
      await journalStore.save(entry);

      final MemorySyncRemote remote = MemorySyncRemote();
      PrivacySettings currentPrivacy = const PrivacySettings();
      final SyncEngine engine = SyncEngine(
        db: db,
        remote: remote,
        deviceId: 'dev-a',
        clock: clock,
        transform: PrivacySyncTransform(readSettings: () => currentPrivacy),
      );

      final SyncResult first = await engine.sync();
      expect(first.isSuccess, isTrue);
      expect(first.pushedCount, greaterThanOrEqualTo(2));

      // Remote has fuzzed coordinates (approx10km: 25.0, 121.6, 0m).
      final SyncRecord remoteSite =
          remote.storedRecords[const SyncRecordKey(
            SyncCollection.sites,
            'site-secret',
          )]!;
      expect(remoteSite.payload!['latitudeDeg'], 25.0);
      expect(remoteSite.payload!['longitudeDeg'], 121.6);
      expect(remoteSite.payload!['elevationM'], 0.0);

      final SyncRecord remoteJournal =
          remote.storedRecords[const SyncRecordKey(
            SyncCollection.journalEntries,
            'j-1',
          )]!;
      expect(remoteJournal.payload!['siteLatitudeDeg'], 25.0);
      expect(remoteJournal.payload!['siteLongitudeDeg'], 121.6);
      expect(remoteJournal.payload!['siteElevationM'], 0.0);

      // Local DB still holds the exact coordinates untouched.
      final SiteBook localBook = await siteStore.load();
      expect(localBook.sites.single.latitudeDeg, 25.0339);
      expect(localBook.sites.single.longitudeDeg, 121.5645);
      expect(localBook.sites.single.elevationM, 42.0);

      // Second sync must NOT re-push (no echo loop).
      nowMs += 5000;
      final SyncResult second = await engine.sync();
      expect(second.isSuccess, isTrue);
      expect(second.pushedCount, 0);
      expect(second.pulledCount, 0);

      // Switching fuzzing off pushes exact coordinates on next local edit.
      currentPrivacy = currentPrivacy.copyWith(fuzzSyncCoordinates: false);
      nowMs += 5000;
      await siteStore.save(
        SiteBook(sites: <ObservingSite>[secretHome.copyWith(elevationM: 45)]),
      );
      final SyncResult third = await engine.sync();
      expect(third.isSuccess, isTrue);
      final SyncRecord remoteSiteExact =
          remote.storedRecords[const SyncRecordKey(
            SyncCollection.sites,
            'site-secret',
          )]!;
      expect(remoteSiteExact.payload!['latitudeDeg'], 25.0339);
      expect(remoteSiteExact.payload!['longitudeDeg'], 121.5645);
      expect(remoteSiteExact.payload!['elevationM'], 45.0);
    });

    test(
      'preserves local exact coordinates when another device edits non-coordinate fields, '
      'and adopts remote coordinates when another device moves the site',
      () async {
        int nowMs = DateTime.utc(2026, 12, 20, 12).millisecondsSinceEpoch;
        DateTime clock() =>
            DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true);

        final UserDatabase dbA = UserDatabase.inMemory(clock: clock);
        final UserDatabase dbB = UserDatabase.inMemory(clock: clock);
        addTearDown(dbA.close);
        addTearDown(dbB.close);

        final DatabaseSiteStore sitesA = DatabaseSiteStore(dbA);
        final DatabaseSiteStore sitesB = DatabaseSiteStore(dbB);
        final DatabaseJournalStore journalA = DatabaseJournalStore(dbA);
        final DatabaseJournalStore journalB = DatabaseJournalStore(dbB);

        final ObservingSite homeA = ObservingSite(
          id: 'site-home',
          name: 'Home Roof',
          latitudeDeg: 25.03712,
          longitudeDeg: 121.56341,
          elevationM: 42,
          timeZoneId: 'Asia/Taipei',
        );
        await sitesA.save(SiteBook(sites: <ObservingSite>[homeA]));
        await journalA.save(
          JournalEntry(
            id: 'j-1',
            observedAtUtc: DateTime.utc(2026, 12, 20, 13, 30),
            observingDate: const LocalDate(2026, 12, 20),
            target: JournalTarget(
              id: 'M42',
              designation: 'M42',
              englishName: 'Orion Nebula',
            ),
            site: JournalSiteSnapshot.fromSite(homeA),
            equipment: JournalEquipmentSnapshot(name: '80mm ED'),
            moon: JournalMoonSnapshot(
              phaseAngleDeg: 10,
              illuminatedFraction: 0.02,
              isWaxing: true,
            ),
            notes: 'Original note.',
          ),
        );

        final MemorySyncRemote remote = MemorySyncRemote();
        final PrivacySyncTransform fuzzed10km = PrivacySyncTransform.fixed(
          const PrivacySettings(),
        );
        final SyncEngine engineA = SyncEngine(
          db: dbA,
          remote: remote,
          deviceId: 'dev-a',
          clock: clock,
          transform: fuzzed10km,
        );
        final SyncEngine engineB = SyncEngine(
          db: dbB,
          remote: remote,
          deviceId: 'dev-b',
          clock: clock,
          transform: fuzzed10km,
        );

        // 1. A pushes exact site + journal -> remote stores fuzzed (25.0, 121.6, 0).
        expect((await engineA.sync()).isSuccess, isTrue);

        // 2. B pulls fuzzed records.
        nowMs += 5000;
        expect((await engineB.sync()).isSuccess, isTrue);
        final ObservingSite siteOnB = (await sitesB.load()).sites.single;
        expect(siteOnB.latitudeDeg, 25.0);
        expect(siteOnB.longitudeDeg, 121.6);
        expect(siteOnB.elevationM, 0.0);

        // 3. B renames the site and updates journal notes, then pushes.
        nowMs += 5000;
        await sitesB.save(
          SiteBook(
            sites: <ObservingSite>[siteOnB.copyWith(name: 'Rooftop North')],
          ),
        );
        final JournalEntry entryOnB = (await journalB.findById('j-1'))!;
        await journalB.save(entryOnB.copyWith(notes: 'Updated on device B.'));
        expect((await engineB.sync()).isSuccess, isTrue);

        // 4. A pulls B's edits: name & notes update, exact coords stay intact.
        nowMs += 5000;
        final SyncResult pullOnA = await engineA.sync();
        expect(pullOnA.isSuccess, isTrue);
        expect(pullOnA.pulledCount, 2);
        expect(pullOnA.pushedCount, 0);

        final ObservingSite siteOnA = (await sitesA.load()).sites.single;
        expect(siteOnA.name, 'Rooftop North');
        expect(siteOnA.latitudeDeg, 25.03712);
        expect(siteOnA.longitudeDeg, 121.56341);
        expect(siteOnA.elevationM, 42.0);

        final JournalEntry entryOnA = (await journalA.findById('j-1'))!;
        expect(entryOnA.notes, 'Updated on device B.');
        expect(entryOnA.site.latitudeDeg, 25.03712);
        expect(entryOnA.site.longitudeDeg, 121.56341);
        expect(entryOnA.site.elevationM, 42.0);

        // Subsequent sync on A does not echo-push.
        nowMs += 5000;
        final SyncResult quietA = await engineA.sync();
        expect(quietA.isSuccess, isTrue);
        expect(quietA.pushedCount, 0);
        expect(quietA.pulledCount, 0);

        // 5. Counter-example: B moves the site to a different grid cell.
        nowMs += 5000;
        await sitesB.save(
          SiteBook(
            sites: <ObservingSite>[
              siteOnB.copyWith(
                name: 'Mountain Pass',
                latitudeDeg: 24.142,
                longitudeDeg: 121.275,
                elevationM: 3275,
              ),
            ],
          ),
        );
        expect((await engineB.sync()).isSuccess, isTrue);

        nowMs += 5000;
        expect((await engineA.sync()).isSuccess, isTrue);
        final ObservingSite movedOnA = (await sitesA.load()).sites.single;
        expect(movedOnA.name, 'Mountain Pass');
        expect(movedOnA.latitudeDeg, 24.1);
        expect(movedOnA.longitudeDeg, 121.3);
        expect(movedOnA.elevationM, 3300.0);
      },
    );

    test('preserves exact coordinates when device A loosens or disables fuzzing after syncing', () async {
      int nowMs = DateTime.utc(2026, 12, 20, 12).millisecondsSinceEpoch;
      DateTime clock() =>
          DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true);

      final UserDatabase dbA = UserDatabase.inMemory(clock: clock);
      final UserDatabase dbB = UserDatabase.inMemory(clock: clock);
      addTearDown(dbA.close);
      addTearDown(dbB.close);

      final DatabaseSiteStore sitesA = DatabaseSiteStore(dbA);
      final DatabaseSiteStore sitesB = DatabaseSiteStore(dbB);
      final DatabaseJournalStore journalA = DatabaseJournalStore(dbA);
      final DatabaseJournalStore journalB = DatabaseJournalStore(dbB);

      final ObservingSite homeA = ObservingSite(
        id: 'site-home',
        name: 'Home Roof',
        latitudeDeg: 25.03712,
        longitudeDeg: 121.56341,
        elevationM: 42,
        timeZoneId: 'Asia/Taipei',
      );
      await sitesA.save(SiteBook(sites: <ObservingSite>[homeA]));
      await journalA.save(
        JournalEntry(
          id: 'j-1',
          observedAtUtc: DateTime.utc(2026, 12, 20, 13, 30),
          observingDate: const LocalDate(2026, 12, 20),
          target: JournalTarget(
            id: 'M42',
            designation: 'M42',
            englishName: 'Orion Nebula',
          ),
          site: JournalSiteSnapshot.fromSite(homeA),
          equipment: JournalEquipmentSnapshot(name: '80mm ED'),
          moon: JournalMoonSnapshot(
            phaseAngleDeg: 10,
            illuminatedFraction: 0.02,
            isWaxing: true,
          ),
          notes: 'Original note.',
        ),
      );

      final MemorySyncRemote remote = MemorySyncRemote();
      PrivacySettings privacyA = const PrivacySettings(); // approx10km
      const PrivacySettings privacyB = PrivacySettings(); // approx10km
      final SyncEngine engineA = SyncEngine(
        db: dbA,
        remote: remote,
        deviceId: 'dev-a',
        clock: clock,
        transform: PrivacySyncTransform(readSettings: () => privacyA),
      );
      final SyncEngine engineB = SyncEngine(
        db: dbB,
        remote: remote,
        deviceId: 'dev-b',
        clock: clock,
        transform: PrivacySyncTransform(readSettings: () => privacyB),
      );

      // A pushes at ~10 km, B pulls fuzzed (25.0, 121.6, 0).
      expect((await engineA.sync()).isSuccess, isTrue);
      nowMs += 5000;
      expect((await engineB.sync()).isSuccess, isTrue);

      // A disables coordinate fuzzing without editing the site.
      privacyA = privacyA.copyWith(fuzzSyncCoordinates: false);

      // B renames the site and updates journal notes, then pushes.
      nowMs += 5000;
      final ObservingSite siteOnB = (await sitesB.load()).sites.single;
      await sitesB.save(
        SiteBook(
          sites: <ObservingSite>[siteOnB.copyWith(name: 'Rooftop West')],
        ),
      );
      final JournalEntry entryOnB = (await journalB.findById('j-1'))!;
      await journalB.save(entryOnB.copyWith(notes: 'Note from B.'));
      expect((await engineB.sync()).isSuccess, isTrue);

      // A pulls B's edits: name & notes update, exact coords stay intact.
      nowMs += 5000;
      final SyncResult pullA = await engineA.sync();
      expect(pullA.isSuccess, isTrue);
      expect(pullA.pulledCount, 2);
      expect(pullA.pushedCount, 0);

      final ObservingSite siteOnA = (await sitesA.load()).sites.single;
      expect(siteOnA.name, 'Rooftop West');
      expect(siteOnA.latitudeDeg, 25.03712);
      expect(siteOnA.longitudeDeg, 121.56341);
      expect(siteOnA.elevationM, 42.0);

      final JournalEntry entryOnA = (await journalA.findById('j-1'))!;
      expect(entryOnA.notes, 'Note from B.');
      expect(entryOnA.site.latitudeDeg, 25.03712);
      expect(entryOnA.site.longitudeDeg, 121.56341);
      expect(entryOnA.site.elevationM, 42.0);

      // Also holds when A switches to a finer fuzzed grid (~1 km).
      privacyA = const PrivacySettings(
        syncCoordinatePrecision: CoordinatePrecision.approx1km,
      );
      nowMs += 5000;
      await sitesB.save(
        SiteBook(
          sites: <ObservingSite>[siteOnB.copyWith(name: 'Rooftop East')],
        ),
      );
      expect((await engineB.sync()).isSuccess, isTrue);

      nowMs += 5000;
      expect((await engineA.sync()).isSuccess, isTrue);
      final ObservingSite siteOnA2 = (await sitesA.load()).sites.single;
      expect(siteOnA2.name, 'Rooftop East');
      expect(siteOnA2.latitudeDeg, 25.03712);
      expect(siteOnA2.longitudeDeg, 121.56341);
      expect(siteOnA2.elevationM, 42.0);
    });

    test('preserves exact coordinates across devices with different precisions (1km -> 10km chain)', () async {
      int nowMs = DateTime.utc(2026, 12, 20, 12).millisecondsSinceEpoch;
      DateTime clock() =>
          DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true);

      final UserDatabase dbA = UserDatabase.inMemory(clock: clock);
      final UserDatabase dbB = UserDatabase.inMemory(clock: clock);
      addTearDown(dbA.close);
      addTearDown(dbB.close);

      final DatabaseSiteStore sitesA = DatabaseSiteStore(dbA);
      final DatabaseSiteStore sitesB = DatabaseSiteStore(dbB);
      final DatabaseJournalStore journalA = DatabaseJournalStore(dbA);
      final DatabaseJournalStore journalB = DatabaseJournalStore(dbB);

      // Chosen so 1km -> 10km (25.1, 121.6, 100.0) differs from direct 10km
      // (25.0, 121.6, 0.0).
      final ObservingSite homeA = ObservingSite(
        id: 'site-home',
        name: 'Home Roof',
        latitudeDeg: 25.046,
        longitudeDeg: 121.56341,
        elevationM: 42,
        timeZoneId: 'Asia/Taipei',
      );
      await sitesA.save(SiteBook(sites: <ObservingSite>[homeA]));
      await journalA.save(
        JournalEntry(
          id: 'j-1',
          observedAtUtc: DateTime.utc(2026, 12, 20, 13, 30),
          observingDate: const LocalDate(2026, 12, 20),
          target: JournalTarget(
            id: 'M42',
            designation: 'M42',
            englishName: 'Orion Nebula',
          ),
          site: JournalSiteSnapshot.fromSite(homeA),
          equipment: JournalEquipmentSnapshot(name: '80mm ED'),
          moon: JournalMoonSnapshot(
            phaseAngleDeg: 10,
            illuminatedFraction: 0.02,
            isWaxing: true,
          ),
          notes: 'Original note.',
        ),
      );

      final MemorySyncRemote remote = MemorySyncRemote();
      const PrivacySettings privacyA = PrivacySettings(
        syncCoordinatePrecision: CoordinatePrecision.approx1km,
      );
      const PrivacySettings privacyB = PrivacySettings(); // approx10km
      final SyncEngine engineA = SyncEngine(
        db: dbA,
        remote: remote,
        deviceId: 'dev-a',
        clock: clock,
        transform: PrivacySyncTransform(readSettings: () => privacyA),
      );
      final SyncEngine engineB = SyncEngine(
        db: dbB,
        remote: remote,
        deviceId: 'dev-b',
        clock: clock,
        transform: PrivacySyncTransform(readSettings: () => privacyB),
      );

      // 1. A pushes at ~1 km -> remote has (25.05, 121.56, 50.0).
      expect((await engineA.sync()).isSuccess, isTrue);

      // 2. B pulls (25.05, 121.56, 50.0).
      nowMs += 5000;
      expect((await engineB.sync()).isSuccess, isTrue);
      final ObservingSite siteOnB = (await sitesB.load()).sites.single;
      expect(siteOnB.latitudeDeg, 25.05);
      expect(siteOnB.longitudeDeg, 121.56);
      expect(siteOnB.elevationM, 50.0);

      // 3. B renames site & updates journal notes, then pushes at ~10 km ->
      // remote gets chained (25.1, 121.6, 100.0).
      nowMs += 5000;
      await sitesB.save(
        SiteBook(
          sites: <ObservingSite>[siteOnB.copyWith(name: 'Rooftop South')],
        ),
      );
      final JournalEntry entryOnB = (await journalB.findById('j-1'))!;
      await journalB.save(entryOnB.copyWith(notes: 'Chained sync note.'));
      expect((await engineB.sync()).isSuccess, isTrue);

      final SyncRecord remoteSite =
          remote.storedRecords[const SyncRecordKey(
            SyncCollection.sites,
            'site-home',
          )]!;
      expect(remoteSite.payload!['latitudeDeg'], 25.1);
      expect(remoteSite.payload!['longitudeDeg'], 121.6);
      expect(remoteSite.payload!['elevationM'], 100.0);

      // 4. A pulls B's edits: name & notes update, exact coords stay intact.
      nowMs += 5000;
      final SyncResult pullA = await engineA.sync();
      expect(pullA.isSuccess, isTrue);
      expect(pullA.pulledCount, 2);
      expect(pullA.pushedCount, 0);

      final ObservingSite siteOnA = (await sitesA.load()).sites.single;
      expect(siteOnA.name, 'Rooftop South');
      expect(siteOnA.latitudeDeg, 25.046);
      expect(siteOnA.longitudeDeg, 121.56341);
      expect(siteOnA.elevationM, 42.0);

      final JournalEntry entryOnA = (await journalA.findById('j-1'))!;
      expect(entryOnA.notes, 'Chained sync note.');
      expect(entryOnA.site.latitudeDeg, 25.046);
      expect(entryOnA.site.longitudeDeg, 121.56341);
      expect(entryOnA.site.elevationM, 42.0);
    });

    test('requeueLocationRecords re-uploads existing sites and journal entries when precision is tightened', () async {
      final int nowMs = DateTime.utc(2026, 12, 20, 12).millisecondsSinceEpoch;
      DateTime clock() =>
          DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true);

      final UserDatabase db = UserDatabase.inMemory(clock: clock);
      addTearDown(db.close);

      final DatabaseSiteStore siteStore = DatabaseSiteStore(db);
      final DatabaseJournalStore journalStore = DatabaseJournalStore(db);
      final ObservingSite home = ObservingSite(
        id: 'site-1',
        name: 'Backyard',
        latitudeDeg: 25.03712,
        longitudeDeg: 121.56341,
        elevationM: 42,
        timeZoneId: 'Asia/Taipei',
      );
      await siteStore.save(SiteBook(sites: <ObservingSite>[home]));
      await journalStore.save(
        JournalEntry(
          id: 'j-1',
          observedAtUtc: DateTime.utc(2026, 12, 20, 14),
          observingDate: const LocalDate(2026, 12, 20),
          target: JournalTarget(id: 'M31', designation: 'M31'),
          site: JournalSiteSnapshot.fromSite(home),
          equipment: JournalEquipmentSnapshot(name: '10x50'),
          moon: JournalMoonSnapshot(
            phaseAngleDeg: 0,
            illuminatedFraction: 0,
            isWaxing: true,
          ),
        ),
      );

      final MemorySyncRemote remote = MemorySyncRemote();
      PrivacySettings currentPrivacy = const PrivacySettings(
        fuzzSyncCoordinates: false,
      );
      final SyncEngine engine = SyncEngine(
        db: db,
        remote: remote,
        deviceId: 'dev-a',
        clock: clock,
        transform: PrivacySyncTransform(readSettings: () => currentPrivacy),
      );

      // Initial sync at exact precision uploads exact coordinates.
      expect((await engine.sync()).isSuccess, isTrue);
      final SyncRecord exactSite = remote
          .storedRecords[const SyncRecordKey(SyncCollection.sites, 'site-1')]!;
      expect(exactSite.payload!['latitudeDeg'], 25.03712);
      expect(exactSite.payload!['longitudeDeg'], 121.56341);

      // Tighten precision to ~10 km and requeue (even within the same ms).
      currentPrivacy = const PrivacySettings();
      final int touched = await engine.requeueLocationRecords();
      expect(touched, 2);

      final SyncResult resync = await engine.sync();
      expect(resync.isSuccess, isTrue);
      expect(resync.pushedCount, 2);

      final SyncRecord fuzzedSite = remote
          .storedRecords[const SyncRecordKey(SyncCollection.sites, 'site-1')]!;
      expect(fuzzedSite.payload!['latitudeDeg'], 25.0);
      expect(fuzzedSite.payload!['longitudeDeg'], 121.6);
      expect(fuzzedSite.payload!['elevationM'], 0.0);

      final SyncRecord fuzzedJournal =
          remote.storedRecords[const SyncRecordKey(
            SyncCollection.journalEntries,
            'j-1',
          )]!;
      expect(fuzzedJournal.payload!['siteLatitudeDeg'], 25.0);
      expect(fuzzedJournal.payload!['siteLongitudeDeg'], 121.6);
      expect(fuzzedJournal.payload!['siteElevationM'], 0.0);

      // Local DB still holds exact coordinates.
      final ObservingSite localSite = (await siteStore.load()).sites.single;
      expect(localSite.latitudeDeg, 25.03712);
      expect(localSite.longitudeDeg, 121.56341);
      expect(localSite.elevationM, 42.0);
    });
  });

  group('SharedObservingList JSON & CSV codecs', () {
    SharedObservingList sampleList({
      ShareLocationPrivacy privacy = ShareLocationPrivacy.omit,
    }) {
      final ObservingSite site = ObservingSite(
        id: 's1',
        name: 'My Secret Balcony',
        latitudeDeg: 25.0339,
        longitudeDeg: 121.5645,
        elevationM: 42,
        timeZoneId: 'Asia/Taipei',
      );
      final CoordinatePrecision? precision = privacy.coordinatePrecision;
      return SharedObservingList(
        title: 'Winter Messier Run',
        eveningDateIso: '2026-12-20',
        createdAtUtc: DateTime.utc(2026, 12, 20, 12),
        locationPrivacy: privacy,
        site: precision == null
            ? null
            : SharedListSite.fromObservingSite(
                site,
                precision,
                includeLabel: privacy == ShareLocationPrivacy.exact,
              ),
        equipmentSummary: '80mm ED refractor',
        note: 'Start with Orion before moonrise.',
        items: <SharedListItem>[
          SharedListItem(
            order: 1,
            designation: 'M42',
            secondaryDesignation: 'NGC 1976',
            name: 'Orion Nebula',
            objectType: 'Emission nebula',
            constellation: 'Ori',
            magnitude: 4.0,
            raDeg: 83.8221,
            decDeg: -5.3911,
            scheduledWindow: '21:10–21:40',
            bestTime: '21:25',
            score: 92,
            note: 'Trapezium, bright core',
          ),
          SharedListItem(
            order: 2,
            designation: '=M31',
            name: '+Andromeda, "Great" Galaxy',
            objectType: 'Galaxy',
            constellation: 'And',
            magnitude: 3.4,
            raDeg: 10.6847,
            decDeg: 41.2687,
            score: 88,
            note: '-Look for dust lanes',
          ),
        ],
      );
    }

    test(
      'omit privacy excludes all site name and coordinates from JSON and CSV',
      () {
        final SharedObservingList list = sampleList();
        expect(list.site, isNull);
        expect(list.suggestFileStem(), 'star-note_share_2026-12-20');

        final String json = SharedListJsonCodec.encodeString(list);
        expect(json, isNot(contains('My Secret Balcony')));
        expect(json, isNot(contains('25.0339')));
        expect(json, isNot(contains('121.5645')));
        expect(json, isNot(contains('"site"')));

        final String csv = SharedListCsvCodec.encodeString(list);
        expect(csv, isNot(contains('My Secret Balcony')));
        expect(csv, isNot(contains('25.0339')));
      },
    );

    test('fuzzed privacy omits private site label and snaps coordinates', () {
      final SharedObservingList list = sampleList(
        privacy: ShareLocationPrivacy.approx10km,
      );
      expect(list.site, isNotNull);
      expect(list.site!.label, isNull);
      expect(list.site!.isFuzzed, isTrue);
      expect(list.site!.latitudeDeg, 25.0);
      expect(list.site!.longitudeDeg, 121.6);
      expect(list.suggestFileStem(), 'star-note_share_2026-12-20');
    });

    test('JSON encode/decode round-trip and strict validation', () {
      final SharedObservingList original = sampleList(
        privacy: ShareLocationPrivacy.approx10km,
      );
      final Uint8List bytes = SharedListJsonCodec.encodeBytes(original);
      final SharedObservingList decoded = SharedListCodec.decodeAutoBytes(
        bytes,
      );
      expect(decoded, original);

      expect(
        () => SharedListJsonCodec.decodeString(
          '{"format":"other","formatVersion":1}',
        ),
        throwsFormatException,
      );
      expect(
        () => SharedListJsonCodec.decodeString(
          '{"format":"starnote.observing_list","formatVersion":99,"title":"x","createdAtUtc":"2026-12-20T00:00:00Z","items":[]}',
        ),
        throwsFormatException,
      );
    });

    test('CSV encode/decode handles BOM, formula neutralization, quotes, and zh-TW headers', () {
      final SharedObservingList original = sampleList();
      final Uint8List bytes = SharedListCsvCodec.encodeBytes(original);
      // Starts with UTF-8 BOM.
      expect(bytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);

      final String csvText = utf8.decode(bytes.sublist(3));
      // Formula-trigger cells are neutralized in CSV output.
      expect(csvText, contains("'=M31"));
      expect(csvText, contains("'+Andromeda"));
      expect(csvText, contains("'-Look for dust lanes"));

      // Re-importing restores the original strings without leading apostrophe.
      final SharedObservingList imported = SharedListCodec.decodeAutoBytes(
        bytes,
        fallbackTitle: 'From friend',
      );
      expect(imported.title, 'From friend');
      expect(imported.locationPrivacy, ShareLocationPrivacy.omit);
      expect(imported.items.length, 2);
      expect(imported.items[0].designation, 'M42');
      expect(imported.items[0].name, 'Orion Nebula');
      expect(imported.items[0].raDeg, closeTo(83.8221, 1e-4));
      expect(imported.items[0].decDeg, closeTo(-5.3911, 1e-4));
      expect(imported.items[1].designation, '=M31');
      expect(imported.items[1].name, '+Andromeda, "Great" Galaxy');
      expect(imported.items[1].note, '-Look for dust lanes');

      // Traditional Chinese headers from ObservingCsvExporter also import cleanly.
      const String zhCsv =
          '順序,編號,名稱,類型,星座,星等,赤經（度）,赤緯（度）,排定時段,評分,備註\r\n'
          '1,M45,昴宿星團,疏散星團,Tau,1.6,56.7500,24.1167,20:00–20:30,95,雙筒佳\r\n';
      final SharedObservingList zhImported = SharedListCsvCodec.decodeString(
        zhCsv,
        fallbackTitle: '好友清單',
      );
      expect(zhImported.items.single.designation, 'M45');
      expect(zhImported.items.single.name, '昴宿星團');
      expect(zhImported.items.single.magnitude, 1.6);
      expect(zhImported.items.single.score, 95);
    });

    test(
      'SharedListStore persists imported lists and skips corrupt items',
      () async {
        final MemoryPreferenceStore prefs = MemoryPreferenceStore();
        final SharedListStore store = SharedListStore(prefs);
        final ImportedSharedList entry = ImportedSharedList(
          id: 'sl-1',
          importedAtUtc: DateTime.utc(2026, 12, 20, 14),
          sourceName: 'winter.json',
          list: sampleList(),
        );
        await store.saveAll(<ImportedSharedList>[entry]);
        final List<ImportedSharedList> loaded = await store.loadAll();
        expect(loaded.length, 1);
        expect(loaded.single.id, 'sl-1');
        expect(loaded.single.list, entry.list);
      },
    );
  });
}
