import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/core/store/store.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeClock {
  _FakeClock(this.current);

  DateTime current;

  DateTime call() => current;

  void advance(Duration delta) {
    current = current.add(delta);
  }
}

ObservingSite _taipei({String id = 'site-1', String name = 'Taipei'}) =>
    ObservingSite(
      id: id,
      name: name,
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 12,
      timeZoneId: 'Asia/Taipei',
    );

ObservingSite _hehuan({String id = 'site-2', String name = 'Hehuanshan'}) =>
    ObservingSite(
      id: id,
      name: name,
      latitudeDeg: 24.142,
      longitudeDeg: 121.275,
      elevationM: 3275,
      timeZoneId: 'Asia/Taipei',
      timeZoneManual: true,
    );

EquipmentProfile _refractor({String id = 'eq-1', String name = '80mm APO'}) =>
    EquipmentProfile(
      id: id,
      name: name,
      opticsKind: OpticsKind.telescope,
      apertureMm: 80,
      focalLengthMm: 480,
      lightLossMag: 0.35,
      eyepieceFocalLengthsMm: const <double>[24, 10],
      camera: CameraSpec(
        sensorWidthMm: 23.5,
        sensorHeightMm: 15.6,
        pixelSizeUm: 3.76,
      ),
      hasEquatorialMount: true,
      hasGuider: true,
      filters: const <ObservingFilter>{
        ObservingFilter.solarWhiteLight,
        ObservingFilter.dualBand,
      },
      spectrograph: SpectrographKind.transmissionGrating,
    );

EquipmentProfile _binos({String id = 'eq-2', String name = '10x50 Binos'}) =>
    EquipmentProfile(
      id: id,
      name: name,
      opticsKind: OpticsKind.binoculars,
      apertureMm: 50,
      magnification: 10,
      filters: const <ObservingFilter>{ObservingFilter.solarHAlpha},
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('UserDatabase schema and migrations', () {
    test(
      'creates all five tables with sync columns at current schemaVersion',
      () async {
        final UserDatabase db = UserDatabase.inMemory();
        addTearDown(db.close);

        final List<QueryRow> tables = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' "
              "AND name NOT LIKE 'sqlite_%' ORDER BY name",
            )
            .get();
        expect(
          tables.map((QueryRow r) => r.read<String>('name')).toList(),
          <String>[
            'user_display_settings',
            'user_equipment',
            'user_journal_entries',
            'user_preferences',
            'user_sites',
          ],
        );

        final int userVersion =
            (await db.customSelect('PRAGMA user_version').getSingle())
                .read<int>('user_version');
        expect(userVersion, UserDatabase.currentSchemaVersion);

        for (final String table in <String>[
          'user_sites',
          'user_equipment',
          'user_display_settings',
          'user_preferences',
          'user_journal_entries',
        ]) {
          final List<QueryRow> cols = await db
              .customSelect('PRAGMA table_info($table)')
              .get();
          final Set<String> names = cols
              .map((QueryRow r) => r.read<String>('name'))
              .toSet();
          expect(
            names,
            containsAll(<String>['id', 'updated_at', 'deleted_at']),
            reason: '$table must include sync metadata columns',
          );
        }
      },
    );

    test(
      'reopening an on-disk user.sqlite preserves data across sessions',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_db_reopen_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final UserDatabase first = UserDatabase.openDirectory(dir);
        await DatabaseSiteStore(first)
            .save(SiteBook(sites: <ObservingSite>[_taipei()]));
        await DatabaseEquipmentStore(first).save(
          EquipmentBook(
            profiles: <EquipmentProfile>[_refractor()],
            experienceLevel: ExperienceLevel.advanced,
            setupCompleted: true,
          ),
        );
        await DatabaseDisplayStore(first).save(
          const DisplaySettings(
            appearance: Appearance.red,
            redBrightness: 0.55,
            textSize: TextSizeMode.large,
            lastNonRedAppearance: Appearance.day,
            weatherForecastEnabled: false,
          ),
        );
        await DatabasePreferenceStore(first)
            .setString('custom_key', 'custom_val');
        await first.close();

        expect(
          File('${dir.path}${Platform.pathSeparator}${UserDatabase.fileName}')
              .existsSync(),
          isTrue,
        );

        final UserDatabase second = UserDatabase.openDirectory(dir);
        addTearDown(second.close);

        final SiteBook loadedSites = await DatabaseSiteStore(second).load();
        expect(loadedSites.sites, <ObservingSite>[_taipei()]);
        expect(loadedSites.selectedId, 'site-1');

        final EquipmentBook loadedEq = await DatabaseEquipmentStore(second)
            .load();
        expect(loadedEq.profiles, <EquipmentProfile>[_refractor()]);
        expect(loadedEq.experienceLevel, ExperienceLevel.advanced);
        expect(loadedEq.setupCompleted, isTrue);

        final DisplaySettings loadedDisplay = await DatabaseDisplayStore(second)
            .load();
        expect(loadedDisplay.appearance, Appearance.red);
        expect(loadedDisplay.redBrightness, 0.55);
        expect(loadedDisplay.textSize, TextSizeMode.large);
        expect(loadedDisplay.lastNonRedAppearance, Appearance.day);
        expect(loadedDisplay.weatherForecastEnabled, isFalse);

        expect(
          await DatabasePreferenceStore(second).getString('custom_key'),
          'custom_val',
        );
      },
    );

    test(
      'refuses to open a database created by a newer schema version',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_db_future_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final File dbFile = File(
          '${dir.path}${Platform.pathSeparator}${UserDatabase.fileName}',
        );
        final sqlite.Database raw = sqlite.sqlite3.open(dbFile.path);
        raw.execute(
          'PRAGMA user_version = ${UserDatabase.currentSchemaVersion + 1};',
        );
        raw.close();

        final UserDatabase db = UserDatabase.openFile(dbFile);
        addTearDown(db.close);

        await expectLater(
          db.activeSites(),
          throwsA(isA<UserDatabaseVersionException>()),
        );
      },
    );

    test(
      'upgrades an empty user_version=0 file to currentSchemaVersion',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_db_v0_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final File dbFile = File(
          '${dir.path}${Platform.pathSeparator}${UserDatabase.fileName}',
        );
        final sqlite.Database raw = sqlite.sqlite3.open(dbFile.path);
        raw.execute('PRAGMA user_version = 0;');
        raw.close();

        final UserDatabase db = UserDatabase.openFile(dbFile);
        addTearDown(db.close);

        expect(await db.activeSites(), isEmpty);
        final int version =
            (await db.customSelect('PRAGMA user_version').getSingle())
                .read<int>('user_version');
        expect(version, UserDatabase.currentSchemaVersion);
      },
    );

    test('a version 3 file keeps its sites after the upgrade', () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'star_note_db_v3_',
      );
      addTearDown(() => dir.delete(recursive: true));
      final File dbFile = File(
        '${dir.path}${Platform.pathSeparator}${UserDatabase.fileName}',
      );
      final UserDatabase before = UserDatabase.openFile(dbFile);
      await DatabaseSiteStore(before).save(
        SiteBook(
          sites: <ObservingSite>[_taipei(), _hehuan()],
          selectedId: 'site-2',
        ),
      );
      await before.close();
      final sqlite.Database raw = sqlite.sqlite3.open(dbFile.path)
        ..execute('ALTER TABLE user_sites DROP COLUMN sky_override;')
        ..execute('PRAGMA user_version = 3;');
      raw.close();

      final UserDatabase db = UserDatabase.openFile(dbFile);
      addTearDown(db.close);
      final SiteBook loaded = await DatabaseSiteStore(db).load();
      expect(loaded.sites, <ObservingSite>[_taipei(), _hehuan()]);
      expect(loaded.selectedId, 'site-2');
      expect(loaded.sites.first.skyOverride, isNull);
    });
  });

  group('DatabaseSiteStore CRUD and sync tombstones', () {
    test(
      'tracks updatedAt per record and soft-deletes removed sites',
      () async {
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 15, 1));
        final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
        addTearDown(db.close);

        final DatabaseSiteStore store = DatabaseSiteStore(db);
        final int t1 = clock.current.millisecondsSinceEpoch;
        await store.save(
          SiteBook(
            sites: <ObservingSite>[_taipei(), _hehuan()],
            selectedId: 'site-2',
          ),
        );

        final SiteBook loaded = await store.load();
        expect(loaded.sites, <ObservingSite>[_taipei(), _hehuan()]);
        expect(loaded.selectedId, 'site-2');

        // Update site-1 only; site-2's updatedAt must stay at t1.
        clock.advance(const Duration(minutes: 5));
        final int t2 = clock.current.millisecondsSinceEpoch;
        final ObservingSite renamedTaipei = _taipei(name: 'Taipei Rooftop');
        await store.save(
          SiteBook(
            sites: <ObservingSite>[renamedTaipei, _hehuan()],
            selectedId: 'site-2',
          ),
        );

        final Map<String, UserSiteRow> afterEdit = <String, UserSiteRow>{
          for (final UserSiteRow r in await db.allSitesIncludingDeleted())
            r.id: r,
        };
        expect(afterEdit['site-1']!.updatedAt, t2);
        expect(afterEdit['site-1']!.deletedAt, isNull);
        expect(afterEdit['site-2']!.updatedAt, t1);
        expect(afterEdit['site-2']!.deletedAt, isNull);

        // Remove site-2 -> tombstone created; site-1 untouched.
        clock.advance(const Duration(minutes: 5));
        final int t3 = clock.current.millisecondsSinceEpoch;
        await store.save(SiteBook(sites: <ObservingSite>[renamedTaipei]));

        final SiteBook afterRemove = await store.load();
        expect(afterRemove.sites, <ObservingSite>[renamedTaipei]);
        expect(afterRemove.selectedId, 'site-1');

        final Map<String, UserSiteRow> rows = <String, UserSiteRow>{
          for (final UserSiteRow r in await db.allSitesIncludingDeleted())
            r.id: r,
        };
        expect(rows['site-1']!.updatedAt, t2);
        expect(rows['site-1']!.deletedAt, isNull);
        expect(rows['site-2']!.updatedAt, t3);
        expect(rows['site-2']!.deletedAt, t3);

        // Re-adding site-2 clears its tombstone.
        clock.advance(const Duration(minutes: 5));
        final int t4 = clock.current.millisecondsSinceEpoch;
        await store.save(
          SiteBook(sites: <ObservingSite>[renamedTaipei, _hehuan()]),
        );
        final Map<String, UserSiteRow> restored = <String, UserSiteRow>{
          for (final UserSiteRow r in await db.allSitesIncludingDeleted())
            r.id: r,
        };
        expect(restored['site-2']!.deletedAt, isNull);
        expect(restored['site-2']!.updatedAt, t4);
      },
    );

    test(
      'handles unknown time zones in user_sites identically to JSON store',
      () async {
        final UserDatabase db = UserDatabase.inMemory();
        addTearDown(db.close);

        await db
            .into(db.userSites)
            .insert(
              UserSitesCompanion.insert(
                id: 's-old',
                name: 'Old Zone Site',
                latitudeDeg: 25.0,
                longitudeDeg: 121.5,
                elevationM: 10,
                timeZoneId: 'Mars/Olympus_Mons',
                updatedAt: 1000,
              ),
            );

        final List<(ObservingSite, String)> replaced =
            <(ObservingSite, String)>[];
        final SiteBook book = await DatabaseSiteStore(db).load(
          onZoneReplaced: (ObservingSite site, String unknown) =>
              replaced.add((site, unknown)),
        );
        expect(book.sites.length, 1);
        expect(book.sites.single.unknownTimeZoneId, 'Mars/Olympus_Mons');
        expect(book.sites.single.timeZoneManual, isFalse);
        expect(replaced.length, 1);
        expect(replaced.single.$2, 'Mars/Olympus_Mons');
      },
    );
  });

  group('DatabaseEquipmentStore CRUD and sync tombstones', () {
    test(
      'round-trips all profile fields, solar filters, and tombstones',
      () async {
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 15, 2));
        final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
        addTearDown(db.close);

        final DatabaseEquipmentStore store = DatabaseEquipmentStore(db);
        final int t1 = clock.current.millisecondsSinceEpoch;
        final EquipmentBook initial = EquipmentBook(
          profiles: <EquipmentProfile>[_refractor(), _binos()],
          selectedId: 'eq-2',
          experienceLevel: ExperienceLevel.advanced,
          setupCompleted: true,
        );
        await store.save(initial);

        final EquipmentBook loaded = await store.load();
        expect(loaded.profiles, initial.profiles);
        expect(loaded.selectedId, 'eq-2');
        expect(loaded.experienceLevel, ExperienceLevel.advanced);
        expect(loaded.setupCompleted, isTrue);
        expect(loaded.byId('eq-1')!.hasSolarFilter, isTrue);
        expect(loaded.byId('eq-1')!.solarFilters, <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
        });
        expect(loaded.byId('eq-1')!.camera, _refractor().camera);

        // Remove eq-2 and change experienceLevel to beginner.
        clock.advance(const Duration(minutes: 10));
        final int t2 = clock.current.millisecondsSinceEpoch;
        await store.save(
          loaded.remove('eq-2').withExperienceLevel(ExperienceLevel.beginner),
        );

        final EquipmentBook after = await store.load();
        expect(after.profiles, <EquipmentProfile>[_refractor()]);
        expect(after.selectedId, 'eq-1');
        expect(after.experienceLevel, ExperienceLevel.beginner);

        final Map<String, UserEquipmentRow> rows = <String, UserEquipmentRow>{
          for (final UserEquipmentRow r
              in await db.allEquipmentIncludingDeleted())
            r.id: r,
        };
        expect(rows['eq-1']!.updatedAt, t1);
        expect(rows['eq-1']!.deletedAt, isNull);
        expect(rows['eq-2']!.updatedAt, t2);
        expect(rows['eq-2']!.deletedAt, t2);

        // setup_completed preference was unchanged, so its updatedAt stayed at t1.
        final UserPreferenceRow? setupPref = await db.preferenceRow(
          PreferenceKeys.setupCompleted,
        );
        final UserPreferenceRow? expPref = await db.preferenceRow(
          PreferenceKeys.experienceLevel,
        );
        expect(setupPref!.updatedAt, t1);
        expect(expPref!.updatedAt, t2);
      },
    );
  });

  group('DatabaseDisplayStore and PreferenceStore', () {
    test(
      'DisplaySettings round-trip and unchanged save does not bump updatedAt',
      () async {
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 15, 3));
        final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
        addTearDown(db.close);

        final DatabaseDisplayStore store = DatabaseDisplayStore(db);
        expect(await store.load(), const DisplaySettings());

        final int t1 = clock.current.millisecondsSinceEpoch;
        const DisplaySettings custom = DisplaySettings(
          appearance: Appearance.red,
          redBrightness: 0.45,
          textSize: TextSizeMode.extraLarge,
          lastNonRedAppearance: Appearance.day,
          weatherForecastEnabled: false,
        );
        await store.save(custom);
        expect(await store.load(), custom);
        expect((await db.activeDisplaySettings())!.updatedAt, t1);

        clock.advance(const Duration(minutes: 5));
        await store.save(custom);
        expect((await db.activeDisplaySettings())!.updatedAt, t1);

        clock.advance(const Duration(minutes: 5));
        final int t3 = clock.current.millisecondsSinceEpoch;
        await store.save(custom.withWeatherForecastEnabled(true));
        expect((await db.activeDisplaySettings())!.updatedAt, t3);
        expect((await store.load()).weatherForecastEnabled, isTrue);
      },
    );

    test(
      'DatabasePreferenceStore supports typed values and tombstones',
      () async {
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 15, 4));
        final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
        addTearDown(db.close);

        final DatabasePreferenceStore prefs = DatabasePreferenceStore(db);
        final int t1 = clock.current.millisecondsSinceEpoch;
        await prefs.setString('locale', 'zh_TW');
        await prefs.setBool('compact', true);
        await prefs.setInt('limit', 42);

        expect(await prefs.getString('locale'), 'zh_TW');
        expect(await prefs.getBool('compact'), isTrue);
        expect(await prefs.getInt('limit'), 42);

        // Re-setting same value does not bump updatedAt.
        clock.advance(const Duration(minutes: 1));
        await prefs.setString('locale', 'zh_TW');
        expect((await db.preferenceRow('locale'))!.updatedAt, t1);

        // Removing creates a tombstone.
        clock.advance(const Duration(minutes: 1));
        final int t3 = clock.current.millisecondsSinceEpoch;
        await prefs.remove('locale');
        expect(await prefs.getString('locale'), isNull);
        final UserPreferenceRow? removed = await db.preferenceRow('locale');
        expect(removed!.deletedAt, t3);
        expect(removed.updatedAt, t3);

        expect(
          PreferenceKeys.isLocalOnly(PreferenceKeys.legacyImportSites),
          isTrue,
        );
        expect(
          PreferenceKeys.isLocalOnly(PreferenceKeys.selectedSiteId),
          isFalse,
        );
      },
    );

    test('MemoryPreferenceStore round-trips typed values', () async {
      final MemoryPreferenceStore prefs = MemoryPreferenceStore();
      await prefs.setString('a', 'hello');
      await prefs.setBool('b', false);
      await prefs.setInt('c', 7);
      expect(await prefs.getString('a'), 'hello');
      expect(await prefs.getBool('b'), isFalse);
      expect(await prefs.getInt('c'), 7);
      await prefs.remove('a');
      expect(await prefs.getString('a'), isNull);
    });
  });

  group('Legacy JSON migration on first launch', () {
    test('imports valid sites.json, equipment.json, display.json and keeps original files', () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'star_note_legacy_import_',
      );
      addTearDown(() => dir.delete(recursive: true));

      final SiteBook legacySites = SiteBook(
        sites: <ObservingSite>[_taipei(), _hehuan()],
        selectedId: 'site-2',
      );
      final EquipmentBook legacyEq = EquipmentBook(
        profiles: <EquipmentProfile>[_refractor()],
        selectedId: 'eq-1',
        experienceLevel: ExperienceLevel.advanced,
        setupCompleted: true,
      );
      const DisplaySettings legacyDisplay = DisplaySettings(
        appearance: Appearance.day,
        redBrightness: 0.7,
        textSize: TextSizeMode.large,
        weatherForecastEnabled: false,
      );

      final FileSiteStore oldSiteStore = FileSiteStore(dir);
      final FileEquipmentStore oldEqStore = FileEquipmentStore(dir);
      final FileDisplayStore oldDisplayStore = FileDisplayStore(dir);
      await oldSiteStore.save(legacySites);
      await oldEqStore.save(legacyEq);
      await oldDisplayStore.save(legacyDisplay);

      final String sitesBefore = oldSiteStore.file.readAsStringSync();
      final String eqBefore = oldEqStore.file.readAsStringSync();
      final String displayBefore = oldDisplayStore.file.readAsStringSync();

      // First launch with user.sqlite.
      final UserDatabase db = UserDatabase.openDirectory(dir);
      final SiteController siteCtrl = SiteController(
        DatabaseSiteStore(db, legacyDirectory: dir),
      );
      final EquipmentController eqCtrl = EquipmentController(
        DatabaseEquipmentStore(db, legacyDirectory: dir),
      );
      final DisplayController displayCtrl = DisplayController(
        DatabaseDisplayStore(db, legacyDirectory: dir),
      );

      await siteCtrl.load();
      await eqCtrl.load();
      await displayCtrl.load();

      expect(siteCtrl.value.sites, legacySites.sites);
      expect(siteCtrl.value.selectedId, 'site-2');
      expect(eqCtrl.value.profiles, legacyEq.profiles);
      expect(eqCtrl.value.experienceLevel, ExperienceLevel.advanced);
      expect(eqCtrl.value.setupCompleted, isTrue);
      expect(displayCtrl.value, legacyDisplay);

      // Original JSON files are preserved untouched.
      expect(oldSiteStore.file.readAsStringSync(), sitesBefore);
      expect(oldEqStore.file.readAsStringSync(), eqBefore);
      expect(oldDisplayStore.file.readAsStringSync(), displayBefore);

      // Delete all sites in SQLite, change display to night, close and reopen.
      await siteCtrl.remove('site-1');
      await siteCtrl.remove('site-2');
      await displayCtrl.setAppearance(Appearance.night);
      await displayCtrl.flush();
      siteCtrl.dispose();
      eqCtrl.dispose();
      displayCtrl.dispose();
      await db.close();

      // Second launch must NOT re-import the old JSON files.
      final UserDatabase db2 = UserDatabase.openDirectory(dir);
      addTearDown(db2.close);
      final SiteController siteCtrl2 = SiteController(
        DatabaseSiteStore(db2, legacyDirectory: dir),
      );
      final DisplayController displayCtrl2 = DisplayController(
        DatabaseDisplayStore(db2, legacyDirectory: dir),
      );
      addTearDown(siteCtrl2.dispose);
      addTearDown(displayCtrl2.dispose);

      await siteCtrl2.load();
      await displayCtrl2.load();
      expect(siteCtrl2.value.sites, isEmpty);
      expect(displayCtrl2.value.appearance, Appearance.night);
    });

    test(
      'sets aside corrupt legacy JSON files and preserves controller behaviour',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_legacy_corrupt_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final File sitesFile = FileSiteStore(dir).file;
        final File eqFile = FileEquipmentStore(dir).file;
        final File displayFile = FileDisplayStore(dir).file;
        await sitesFile.writeAsString('{broken json');
        await eqFile.writeAsBytes(<int>[0xFF, 0xFE, 0x00]);
        await displayFile.writeAsString('not-an-object');

        final UserDatabase db = UserDatabase.openDirectory(dir);
        final SiteController siteCtrl = SiteController(
          DatabaseSiteStore(db, legacyDirectory: dir),
        );
        final EquipmentController eqCtrl = EquipmentController(
          DatabaseEquipmentStore(db, legacyDirectory: dir),
        );
        final DisplayController displayCtrl = DisplayController(
          DatabaseDisplayStore(db, legacyDirectory: dir),
        );

        await siteCtrl.load();
        await eqCtrl.load();
        await displayCtrl.load();

        expect(siteCtrl.readFailed, isFalse);
        expect(siteCtrl.setAsidePath, isNotNull);
        expect(File(siteCtrl.setAsidePath!).existsSync(), isTrue);
        expect(sitesFile.existsSync(), isFalse);
        expect(siteCtrl.value.sites, isEmpty);

        expect(eqCtrl.readFailed, isFalse);
        expect(eqCtrl.setAsidePath, isNotNull);
        expect(File(eqCtrl.setAsidePath!).existsSync(), isTrue);
        expect(eqFile.existsSync(), isFalse);
        expect(eqCtrl.value.profiles, isEmpty);

        expect(displayCtrl.readFailed, isFalse);
        expect(displayCtrl.setAsidePath, isNotNull);
        expect(File(displayCtrl.setAsidePath!).existsSync(), isTrue);
        expect(displayFile.existsSync(), isFalse);
        expect(displayCtrl.value, const DisplaySettings());

        // New saves go to user.sqlite cleanly.
        await siteCtrl.put(_taipei());
        await eqCtrl.put(_binos());
        await displayCtrl.toggleRedLight();
        await displayCtrl.flush();

        siteCtrl.dispose();
        eqCtrl.dispose();
        displayCtrl.dispose();
        await db.close();

        // Reopen and confirm new data persisted with no error.
        final UserDatabase db2 = UserDatabase.openDirectory(dir);
        addTearDown(db2.close);
        final SiteController siteCtrl2 = SiteController(
          DatabaseSiteStore(db2, legacyDirectory: dir),
        );
        addTearDown(siteCtrl2.dispose);
        await siteCtrl2.load();
        expect(siteCtrl2.setAsidePath, isNull);
        expect(siteCtrl2.value.sites, <ObservingSite>[_taipei()]);
      },
    );

    test('imports legacy sites.json with unknown time zone and preserves notice across restarts', () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'star_note_legacy_tz_',
      );
      addTearDown(() => dir.delete(recursive: true));

      await FileSiteStore(dir).file.writeAsString('''
{
  "formatVersion": 1,
  "selected": "s1",
  "sites": [
    {
      "id": "s1",
      "name": "Mystery Zone",
      "lat": 25.0,
      "lon": 121.5,
      "elevationM": 10,
      "timeZone": "Mars/Jezero",
      "timeZoneManual": true
    }
  ]
}
''');

      final UserDatabase db = UserDatabase.openDirectory(dir);
      final List<String> firstReplaced = <String>[];
      final SiteBook firstBook =
          await DatabaseSiteStore(db, legacyDirectory: dir).load(
            onZoneReplaced: (ObservingSite _, String unknown) =>
                firstReplaced.add(unknown),
          );
      expect(firstReplaced, <String>['Mars/Jezero']);
      expect(firstBook.sites.single.unknownTimeZoneId, 'Mars/Jezero');
      await db.close();

      // Reopen: still reports unknown zone until user saves the site.
      final UserDatabase db2 = UserDatabase.openDirectory(dir);
      addTearDown(db2.close);
      final SiteController ctrl = SiteController(
        DatabaseSiteStore(db2, legacyDirectory: dir),
      );
      addTearDown(ctrl.dispose);
      await ctrl.load();
      expect(ctrl.replacedZones, <String, String>{'s1': 'Mars/Jezero'});

      // Saving confirms the zone and clears the notice.
      await ctrl.put(ctrl.value.sites.single);
      expect(ctrl.replacedZones, isEmpty);
      final List<String> afterSaveReplaced = <String>[];
      await DatabaseSiteStore(db2, legacyDirectory: dir).load(
        onZoneReplaced: (ObservingSite _, String unknown) =>
            afterSaveReplaced.add(unknown),
      );
      expect(afterSaveReplaced, isEmpty);
    });

    test(
      'fresh install without legacy JSON records none and leaves no JSON files',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_fresh_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final UserDatabase db = UserDatabase.openDirectory(dir);
        addTearDown(db.close);

        expect(
          (await DatabaseSiteStore(db, legacyDirectory: dir).load()).sites,
          isEmpty,
        );
        expect(
          (await DatabaseEquipmentStore(
            db,
            legacyDirectory: dir,
          ).load()).profiles,
          isEmpty,
        );
        expect(
          await DatabaseDisplayStore(db, legacyDirectory: dir).load(),
          const DisplaySettings(),
        );

        expect(
          await db.getPreference(PreferenceKeys.legacyImportSites),
          'none',
        );
        expect(
          await db.getPreference(PreferenceKeys.legacyImportEquipment),
          'none',
        );
        expect(
          await db.getPreference(PreferenceKeys.legacyImportDisplay),
          'none',
        );
        expect(FileSiteStore(dir).file.existsSync(), isFalse);
        expect(FileEquipmentStore(dir).file.existsSync(), isFalse);
        expect(FileDisplayStore(dir).file.existsSync(), isFalse);
      },
    );

    test('save before load skips legacy JSON import and does not clobber SQLite data', () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'star_note_save_first_',
      );
      addTearDown(() => dir.delete(recursive: true));

      await FileSiteStore(dir)
          .save(SiteBook(sites: <ObservingSite>[_taipei()]));

      final UserDatabase db = UserDatabase.openDirectory(dir);
      addTearDown(db.close);
      final DatabaseSiteStore store = DatabaseSiteStore(
        db,
        legacyDirectory: dir,
      );

      await store.save(SiteBook(sites: <ObservingSite>[_hehuan()]));
      final SiteBook loaded = await store.load();
      expect(loaded.sites, <ObservingSite>[_hehuan()]);
    });

    test(
      'post-import DB format error does not rename preserved legacy JSON',
      () async {
        final Directory dir = await Directory.systemTemp.createTemp(
          'star_note_post_import_corrupt_',
        );
        addTearDown(() => dir.delete(recursive: true));

        final FileSiteStore legacy = FileSiteStore(dir);
        await legacy.save(SiteBook(sites: <ObservingSite>[_taipei()]));

        final UserDatabase db = UserDatabase.openDirectory(dir);
        addTearDown(db.close);
        final DatabaseSiteStore store = DatabaseSiteStore(
          db,
          legacyDirectory: dir,
        );
        await store.load();

        // Corrupt a row directly inside user_sites (invalid latitude 999).
        await db.customStatement(
          "UPDATE user_sites SET latitude_deg = 999.0 WHERE id = 'site-1'",
        );

        // The bad row is skipped instead of failing the whole book.
        final SiteBook reloaded = await store.load();
        expect(reloaded.sites, isEmpty);
        expect(store.unreadableRowIds, <String>{'site-1'});
        expect(await store.setAsideUnreadable(), isNull);
        expect(legacy.file.existsSync(), isTrue);
      },
    );
  });

  group('Unreadable rows are skipped and never tombstoned', () {
    test(
      'site: bad row is skipped on load and survives the next save',
      () async {
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 18, 1));
        final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
        addTearDown(db.close);
        final DatabaseSiteStore store = DatabaseSiteStore(db);
        await store.save(
          SiteBook(sites: <ObservingSite>[_taipei(), _hehuan()]),
        );
        await db.customStatement(
          "UPDATE user_sites SET latitude_deg = 999.0 WHERE id = 'site-1'",
        );
        final UserSiteRow badBefore = (await db.allSitesIncludingDeleted())
            .singleWhere((UserSiteRow r) => r.id == 'site-1');

        final SiteBook loaded = await store.load();
        expect(loaded.sites, <ObservingSite>[_hehuan()]);

        clock.advance(const Duration(minutes: 5));
        await store.save(
          SiteBook(
            sites: <ObservingSite>[
              _hehuan(),
              _taipei(id: 'site-3'),
            ],
          ),
        );
        final UserSiteRow badAfter = (await db.allSitesIncludingDeleted())
            .singleWhere((UserSiteRow r) => r.id == 'site-1');
        expect(badAfter.deletedAt, isNull);
        expect(badAfter.updatedAt, badBefore.updatedAt);
        expect(badAfter.latitudeDeg, 999.0);
      },
    );

    test('equipment: future filter row is skipped and kept', () async {
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 18, 1));
      final UserDatabase db = UserDatabase.inMemory(clock: clock.call);
      addTearDown(db.close);
      final DatabaseEquipmentStore store = DatabaseEquipmentStore(db);
      await store.save(
        EquipmentBook(
          profiles: <EquipmentProfile>[_refractor(), _binos()],
          setupCompleted: true,
        ),
      );
      await db.customStatement(
        "UPDATE user_equipment SET filters_json = '[\"futureFilter\"]' "
        "WHERE id = 'eq-1'",
      );
      final UserEquipmentRow badBefore =
          (await db.allEquipmentIncludingDeleted()).singleWhere(
            (UserEquipmentRow r) => r.id == 'eq-1',
          );

      final EquipmentBook loaded = await store.load();
      expect(loaded.profiles, <EquipmentProfile>[_binos()]);
      expect(loaded.setupCompleted, isTrue);
      expect(store.unreadableRowIds, <String>{'eq-1'});

      clock.advance(const Duration(minutes: 5));
      await store.save(loaded);
      final UserEquipmentRow badAfter =
          (await db.allEquipmentIncludingDeleted()).singleWhere(
            (UserEquipmentRow r) => r.id == 'eq-1',
          );
      expect(badAfter.deletedAt, isNull);
      expect(badAfter.updatedAt, badBefore.updatedAt);
    });

    test(
      'equipment: unknown experience level falls back to beginner',
      () async {
        final UserDatabase db = UserDatabase.inMemory();
        addTearDown(db.close);
        final DatabaseEquipmentStore store = DatabaseEquipmentStore(db);
        await store.save(EquipmentBook(profiles: <EquipmentProfile>[_binos()]));
        await db.setPreference(PreferenceKeys.experienceLevel, 'grandmaster');

        final EquipmentBook loaded = await store.load();
        expect(loaded.experienceLevel, ExperienceLevel.beginner);
        expect(loaded.profiles, <EquipmentProfile>[_binos()]);
      },
    );

    test('controller: adding a site keeps the unreadable row', () async {
      final UserDatabase db = UserDatabase.inMemory();
      addTearDown(db.close);
      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_taipei(), _hehuan()]));
      await db.customStatement(
        "UPDATE user_sites SET latitude_deg = 999.0 WHERE id = 'site-1'",
      );

      final SiteController ctrl = SiteController(DatabaseSiteStore(db));
      await ctrl.load();
      expect(ctrl.value.sites, <ObservingSite>[_hehuan()]);
      await ctrl.put(_taipei(id: 'site-3', name: 'New'));

      final Map<String, UserSiteRow> rows = <String, UserSiteRow>{
        for (final UserSiteRow r in await db.allSitesIncludingDeleted())
          r.id: r,
      };
      expect(rows['site-1']!.deletedAt, isNull);
      expect(rows['site-2']!.deletedAt, isNull);
      expect(rows['site-3']!.deletedAt, isNull);
    });
  });
}
