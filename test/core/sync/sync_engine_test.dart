import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/store/store.dart';
import 'package:star_note/core/sync/sync.dart';
import 'package:star_note/ui/theme/palette.dart';

class _FakeClock {
  _FakeClock(this.current);

  DateTime current;

  DateTime call() => current;

  void advance(Duration delta) {
    current = current.add(delta);
  }
}

class _MemoryThumbnailStore implements SyncThumbnailStore {
  final Map<String, Uint8List> localFiles = <String, Uint8List>{};
  final Map<String, SyncThumbnail> downloaded = <String, SyncThumbnail>{};

  @override
  Future<bool> hasLocalThumbnail({
    required String entryId,
    required String attachmentId,
  }) async => downloaded.containsKey('$entryId/$attachmentId');

  @override
  Future<SyncThumbnail?> readLocalThumbnail({
    required String entryId,
    required String attachmentId,
    required String localPath,
    required int maxBytes,
  }) async {
    final Uint8List? bytes = localFiles[localPath];
    if (bytes == null) {
      return null;
    }
    return SyncThumbnail(
      entryId: entryId,
      attachmentId: attachmentId,
      bytes: bytes,
      mimeType: 'image/jpeg',
      updatedAtMs: 1,
    );
  }

  @override
  Future<String?> writeRemoteThumbnail(SyncThumbnail thumbnail) async {
    final String key = '${thumbnail.entryId}/${thumbnail.attachmentId}';
    downloaded[key] = thumbnail;
    return 'thumb_cache/$key.jpg';
  }
}

class _SlowSyncRemote extends MemorySyncRemote {
  final Completer<void> pullGate = Completer<void>();

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) async {
    await pullGate.future;
    return super.pull(limit: limit, cursor: cursor);
  }
}

class _ThrowingPullRemote extends MemorySyncRemote {
  Object? errorToThrow;

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return super.pull(limit: limit, cursor: cursor);
  }
}

class _ScriptedPushRemote implements SyncRemote {
  _ScriptedPushRemote(this._inner, {required this.onPush});

  final MemorySyncRemote _inner;
  final void Function() onPush;

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) =>
      _inner.pull(limit: limit, cursor: cursor);

  @override
  Future<SyncPushOutcome> push(List<SyncRecord> records) {
    onPush();
    return _inner.push(records);
  }

  @override
  Future<void> uploadThumbnail(SyncThumbnail thumbnail) =>
      _inner.uploadThumbnail(thumbnail);

  @override
  Future<SyncThumbnail?> downloadThumbnail({
    required String entryId,
    required String attachmentId,
  }) => _inner.downloadThumbnail(entryId: entryId, attachmentId: attachmentId);
}

class _FuzzCoordinateTransform implements SyncPayloadTransform {
  const _FuzzCoordinateTransform();

  @override
  SyncRecord beforePush(SyncRecord record) {
    if (record.collection != SyncCollection.sites ||
        record.isDeleted ||
        record.payload == null) {
      return record;
    }
    final Map<String, Object?> copy = Map<String, Object?>.of(record.payload!);
    copy['latitudeDeg'] =
        ((copy['latitudeDeg']! as num).toDouble() * 10).round() / 10.0;
    copy['longitudeDeg'] =
        ((copy['longitudeDeg']! as num).toDouble() * 10).round() / 10.0;
    return record.copyWith(payload: copy);
  }

  @override
  SyncRecord afterPull(SyncRecord record) => record;

  @override
  SyncRecord reconcileIncoming({
    required SyncRecord? local,
    required SyncRecord remote,
  }) => remote;
}

class _DeviceHarness {
  _DeviceHarness({
    required this.deviceId,
    required this.clock,
    required SyncRemote remote,
    SyncOptions options = const SyncOptions(),
    SyncThumbnailStore? thumbnailStore,
    SyncPayloadTransform transform = const PassThroughSyncTransform(),
  }) : db = UserDatabase.inMemory(clock: clock.call) {
    sites = DatabaseSiteStore(db);
    equipment = DatabaseEquipmentStore(db);
    display = DatabaseDisplayStore(db);
    prefs = DatabasePreferenceStore(db);
    journal = DatabaseJournalStore(db);
    engine = SyncEngine(
      db: db,
      remote: remote,
      options: options,
      thumbnailStore: thumbnailStore,
      transform: transform,
      deviceId: deviceId,
      clock: clock.call,
    );
  }

  final String deviceId;
  final _FakeClock clock;
  final UserDatabase db;
  late final DatabaseSiteStore sites;
  late final DatabaseEquipmentStore equipment;
  late final DatabaseDisplayStore display;
  late final DatabasePreferenceStore prefs;
  late final DatabaseJournalStore journal;
  late final SyncEngine engine;

  Future<void> close() => db.close();
}

ObservingSite _site(
  String id,
  String name, {
  double lat = 25.033,
  double lon = 121.565,
  double elev = 12,
}) => ObservingSite(
  id: id,
  name: name,
  latitudeDeg: lat,
  longitudeDeg: lon,
  elevationM: elev,
  timeZoneId: 'Asia/Taipei',
);

EquipmentProfile _equip(String id, String name) => EquipmentProfile(
  id: id,
  name: name,
  opticsKind: OpticsKind.telescope,
  apertureMm: 80,
  focalLengthMm: 480,
  lightLossMag: 0.3,
  eyepieceFocalLengthsMm: const <double>[24, 10],
  filters: const <ObservingFilter>{ObservingFilter.solarWhiteLight},
  spectrograph: SpectrographKind.transmissionGrating,
);

JournalEntry _entry(
  String id, {
  String notes = 'Crisp trapezium',
  List<JournalAttachment> attachments = const <JournalAttachment>[],
}) => JournalEntry(
  id: id,
  observedAtUtc: DateTime.utc(2026, 12, 20, 14, 30),
  target: JournalTarget(
    id: 'M42',
    designation: 'M42',
    englishName: 'Orion Nebula',
    chineseName: '獵戶座大星雲',
    category: TargetCategory.nebula,
    messierNumber: 42,
  ),
  site: JournalSiteSnapshot(
    siteId: 'site-1',
    name: 'Hehuanshan',
    latitudeDeg: 24.142,
    longitudeDeg: 121.275,
    elevationM: 3275,
    timeZoneId: 'Asia/Taipei',
  ),
  equipment: JournalEquipmentSnapshot(
    equipmentId: 'eq-1',
    name: '80mm APO',
    opticsKind: OpticsKind.telescope,
    apertureMm: 80,
  ),
  moon: JournalMoonSnapshot(
    phaseAngleDeg: 40,
    illuminatedFraction: 0.12,
    isWaxing: true,
    isUp: false,
  ),
  seeingRating: 4,
  transparencyRating: 5,
  skyMpsas: 21.4,
  notes: notes,
  attachments: attachments,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('LWW conflict resolution', () {
    test('higher updatedAtMs wins regardless of side', () {
      final SyncRecord older = SyncRecord(
        collection: SyncCollection.sites,
        id: 's1',
        updatedAtMs: 1000,
        payload: const <String, Object?>{'name': 'Old'},
        sourceDeviceId: 'dev-a',
      );
      final SyncRecord newer = SyncRecord(
        collection: SyncCollection.sites,
        id: 's1',
        updatedAtMs: 2000,
        payload: const <String, Object?>{'name': 'New'},
        sourceDeviceId: 'dev-b',
      );

      final SyncConflictResolution r1 = resolveLwwConflict(
        local: older,
        remote: newer,
      );
      expect(r1.winner, SyncConflictWinner.remote);
      expect(r1.hadConflict, isTrue);
      expect(r1.winningRecord.payload?['name'], 'New');

      final SyncConflictResolution r2 = resolveLwwConflict(
        local: newer,
        remote: older,
      );
      expect(r2.winner, SyncConflictWinner.local);
      expect(r2.hadConflict, isTrue);
      expect(r2.winningRecord.payload?['name'], 'New');
    });

    test('exact millisecond tie prefers deletion tombstone over active', () {
      final SyncRecord active = SyncRecord(
        collection: SyncCollection.sites,
        id: 's1',
        updatedAtMs: 5000,
        payload: const <String, Object?>{'name': 'Alive'},
        sourceDeviceId: 'dev-z',
      );
      final SyncRecord deleted = SyncRecord(
        collection: SyncCollection.sites,
        id: 's1',
        updatedAtMs: 5000,
        deletedAtMs: 5000,
        sourceDeviceId: 'dev-a',
      );

      expect(
        resolveLwwConflict(local: active, remote: deleted).winner,
        SyncConflictWinner.remote,
      );
      expect(
        resolveLwwConflict(local: deleted, remote: active).winner,
        SyncConflictWinner.local,
      );
    });

    test('exact millisecond active tie is deterministic and antisymmetric', () {
      final SyncRecord a = SyncRecord(
        collection: SyncCollection.sites,
        id: 's1',
        updatedAtMs: 5000,
        payload: const <String, Object?>{'name': 'Alpha'},
        sourceDeviceId: 'dev-a',
      );
      final SyncRecord b = SyncRecord(
        collection: SyncCollection.sites,
        id: 's1',
        updatedAtMs: 5000,
        payload: const <String, Object?>{'name': 'Beta'},
        sourceDeviceId: 'dev-b',
      );

      final int ab = compareLwwPreference(a, b);
      final int ba = compareLwwPreference(b, a);
      expect(ab, isNot(0));
      expect(ab.sign, -ba.sign);

      // Identical content + timestamp produces no conflict.
      final SyncRecord aCopy = a.copyWith(remoteRevision: 7);
      final SyncConflictResolution same = resolveLwwConflict(
        local: a,
        remote: aCopy,
      );
      expect(same.hadConflict, isFalse);
    });
  });

  group('Full multi-collection sync and local.* isolation', () {
    test(
      'replicates all five collections while excluding local.* preferences',
      () async {
        final MemorySyncRemote remote = MemorySyncRemote();
        final _FakeClock clockA = _FakeClock(DateTime.utc(2026, 12, 20, 10));
        final _FakeClock clockB = _FakeClock(DateTime.utc(2026, 12, 20, 10));

        final _DeviceHarness devA = _DeviceHarness(
          deviceId: 'dev-a',
          clock: clockA,
          remote: remote,
        );
        final _DeviceHarness devB = _DeviceHarness(
          deviceId: 'dev-b',
          clock: clockB,
          remote: remote,
        );
        addTearDown(() async {
          await devA.close();
          await devB.close();
        });

        await devA.sites.save(
          SiteBook(
            sites: <ObservingSite>[_site('s1', 'Taipei')],
            selectedId: 's1',
          ),
        );
        await devA.equipment.save(
          EquipmentBook(
            profiles: <EquipmentProfile>[_equip('eq1', '80mm APO')],
            selectedId: 'eq1',
            experienceLevel: ExperienceLevel.advanced,
            setupCompleted: true,
          ),
        );
        await devA.display.save(
          const DisplaySettings(
            appearance: Appearance.red,
            redBrightness: 0.65,
            textSize: TextSizeMode.large,
            weatherForecastEnabled: false,
          ),
        );
        await devA.prefs.setString('custom_pref', 'hello');
        await devA.prefs.setString(
          PreferenceKeys.legacyImportSites,
          'imported',
        );
        await devA.journal.save(_entry('j1', notes: 'Great view'));

        final SyncResult pushRes = await devA.engine.sync();
        expect(pushRes.isSuccess, isTrue);
        expect(pushRes.pushedCount, greaterThan(0));
        expect(pushRes.pendingCount, 0);

        // Verify no `local.*` preference ever reached the remote.
        for (final SyncRecordKey key in remote.storedRecords.keys) {
          if (key.collection == SyncCollection.preferences) {
            expect(PreferenceKeys.isLocalOnly(key.id), isFalse);
          }
        }

        // Device B pulls everything cleanly.
        final SyncResult pullRes = await devB.engine.sync();
        expect(pullRes.isSuccess, isTrue);
        expect(pullRes.pulledCount, pushRes.pushedCount);
        expect(pullRes.pushedCount, 0);
        expect(pullRes.conflicts, isEmpty);

        final SiteBook bSites = await devB.sites.load();
        expect(bSites.sites.single.id, 's1');
        expect(bSites.sites.single.name, 'Taipei');
        expect(bSites.selectedId, 's1');

        final EquipmentBook bEquip = await devB.equipment.load();
        expect(bEquip.profiles.single.id, 'eq1');
        expect(bEquip.experienceLevel, ExperienceLevel.advanced);
        expect(bEquip.setupCompleted, isTrue);

        final DisplaySettings bDisplay = await devB.display.load();
        expect(bDisplay.appearance, Appearance.red);
        expect(bDisplay.redBrightness, 0.65);
        expect(bDisplay.textSize, TextSizeMode.large);
        expect(bDisplay.weatherForecastEnabled, isFalse);

        expect(await devB.prefs.getString('custom_pref'), 'hello');
        expect(
          await devB.prefs.getString(PreferenceKeys.legacyImportSites),
          isNull,
        );

        final JournalEntry? bEntry = await devB.journal.findById('j1');
        expect(bEntry, isNotNull);
        expect(bEntry!.notes, 'Great view');

        // Re-syncing both devices is a no-op (no ping-pong).
        final SyncResult againA = await devA.engine.sync();
        final SyncResult againB = await devB.engine.sync();
        expect(againA.pulledCount, 0);
        expect(againA.pushedCount, 0);
        expect(againB.pulledCount, 0);
        expect(againB.pushedCount, 0);
      },
    );
  });

  group('Two-device interleaved offline edits converge identically', () {
    Future<void> runInterleavedScenario({required bool deviceAFirst}) async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 12));

      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
      );
      final _DeviceHarness devB = _DeviceHarness(
        deviceId: 'dev-b',
        clock: clock,
        remote: remote,
      );
      addTearDown(() async {
        await devA.close();
        await devB.close();
      });

      // Baseline synced state on both devices: 3 sites + 2 journal entries.
      await devA.sites.save(
        SiteBook(
          sites: <ObservingSite>[
            _site('s-conflict', 'Initial Conflict'),
            _site('s-delete-wins', 'To Be Deleted'),
            _site('s-edit-wins', 'To Be Resurrected'),
          ],
          selectedId: 's-conflict',
        ),
      );
      await devA.journal.save(_entry('j-shared', notes: 'Initial note'));
      await devA.journal.save(_entry('j-del', notes: 'Delete me'));

      expect((await devA.engine.sync()).isSuccess, isTrue);
      expect((await devB.engine.sync()).isSuccess, isTrue);

      // Both devices go offline and make interleaved edits at distinct times.
      // t+1m: Device A edits s-conflict & deletes s-edit-wins & adds s-only-a.
      clock.advance(const Duration(minutes: 1));
      await devA.sites.save(
        SiteBook(
          sites: <ObservingSite>[
            _site('s-conflict', 'A Older Edit'),
            _site('s-delete-wins', 'A Older Edit Before Delete'),
            _site('s-only-a', 'Added By A'),
          ],
          selectedId: 's-only-a',
        ),
      );
      await devA.journal.save(_entry('j-shared', notes: 'A older journal'));
      await devA.journal.delete('j-del');

      // t+2m: Device B edits s-conflict (newer!), deletes s-delete-wins
      // (newer!), edits s-edit-wins (newer than A's delete!), adds s-only-b.
      clock.advance(const Duration(minutes: 1));
      await devB.sites.save(
        SiteBook(
          sites: <ObservingSite>[
            _site('s-conflict', 'B Newer Edit'),
            _site('s-edit-wins', 'B Newer Resurrection'),
            _site('s-only-b', 'Added By B'),
          ],
          selectedId: 's-only-b',
        ),
      );
      await devB.journal.save(_entry('j-shared', notes: 'B newer journal'));

      // Interleaved sync order: A->B->A or B->A->B.
      if (deviceAFirst) {
        expect((await devA.engine.sync()).isSuccess, isTrue);
        expect((await devB.engine.sync()).isSuccess, isTrue);
        expect((await devA.engine.sync()).isSuccess, isTrue);
      } else {
        expect((await devB.engine.sync()).isSuccess, isTrue);
        expect((await devA.engine.sync()).isSuccess, isTrue);
        expect((await devB.engine.sync()).isSuccess, isTrue);
      }

      // Both devices must converge to the exact same state.
      final SiteBook aSites = await devA.sites.load();
      final SiteBook bSites = await devB.sites.load();

      Map<String, String> byId(SiteBook book) => <String, String>{
        for (final ObservingSite s in book.sites) s.id: s.name,
      };

      const Map<String, String> expectedSites = <String, String>{
        's-conflict': 'B Newer Edit',
        's-edit-wins': 'B Newer Resurrection',
        's-only-a': 'Added By A',
        's-only-b': 'Added By B',
      };
      expect(byId(aSites), expectedSites);
      expect(byId(bSites), expectedSites);
      expect(aSites.selectedId, 's-only-b');
      expect(bSites.selectedId, 's-only-b');

      expect(
        (await devA.journal.findById('j-shared'))?.notes,
        'B newer journal',
      );
      expect(
        (await devB.journal.findById('j-shared'))?.notes,
        'B newer journal',
      );
      expect(await devA.journal.findById('j-del'), isNull);
      expect(await devB.journal.findById('j-del'), isNull);
    }

    test('converges when Device A syncs first (A -> B -> A)', () async {
      await runInterleavedScenario(deviceAFirst: true);
    });

    test(
      'converges identically when Device B syncs first (B -> A -> B)',
      () async {
        await runInterleavedScenario(deviceAFirst: false);
      },
    );

    test('handles push-time race rejection by merging remote winner', () async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 15));
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
      );
      addTearDown(devA.close);

      // Device A creates s1 at t=0.
      await devA.sites.save(
        SiteBook(sites: <ObservingSite>[_site('s1', 'Local Old')]),
      );

      // Pre-seed remote with a newer version of s1 AND advance A's cursor past
      // it to simulate another device pushing between A's pull and push.
      final SyncRecord newerRemote = remote.seedRecord(
        SyncRecord(
          collection: SyncCollection.sites,
          id: 's1',
          updatedAtMs: clock.current
              .add(const Duration(minutes: 5))
              .millisecondsSinceEpoch,
          sourceDeviceId: 'dev-other',
          payload: const <String, Object?>{
            'name': 'Remote Winner',
            'latitudeDeg': 24.0,
            'longitudeDeg': 121.0,
            'elevationM': 100.0,
            'timeZoneId': 'Asia/Taipei',
            'timeZoneManual': false,
            'sortOrder': 0,
          },
        ),
      );
      await devA.db.setPreference(
        SyncMetaKeys.pullCursor,
        newerRemote.remoteRevision.toString(),
      );

      final SyncResult res = await devA.engine.sync();
      expect(res.isSuccess, isTrue);
      expect(res.conflictCount, 1);
      expect(res.conflicts.single.winner, SyncConflictWinner.remote);

      final SiteBook loaded = await devA.sites.load();
      expect(loaded.sites.single.name, 'Remote Winner');
      expect(res.pendingCount, 0);
    });

    test(
      'remote tombstone for unknown record does not error or re-push',
      () async {
        final MemorySyncRemote remote = MemorySyncRemote();
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 16));
        final _DeviceHarness devB = _DeviceHarness(
          deviceId: 'dev-b',
          clock: clock,
          remote: remote,
        );
        addTearDown(devB.close);

        remote.seedRecord(
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'ghost-site',
            updatedAtMs: 123456,
            deletedAtMs: 123456,
            sourceDeviceId: 'dev-a',
          ),
        );

        final SyncResult res = await devB.engine.sync();
        expect(res.isSuccess, isTrue);
        expect(res.pushedCount, 0);
        expect(res.pendingCount, 0);
        expect((await devB.sites.load()).sites, isEmpty);
      },
    );
  });

  group('Pagination, batching, offline queue, and retry backoff', () {
    test('paginates pulls and batches pushes cleanly', () async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 17));
      const SyncOptions smallPages = SyncOptions(
        pullPageSize: 2,
        pushBatchSize: 2,
      );
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
        options: smallPages,
      );
      final _DeviceHarness devB = _DeviceHarness(
        deviceId: 'dev-b',
        clock: clock,
        remote: remote,
        options: smallPages,
      );
      addTearDown(() async {
        await devA.close();
        await devB.close();
      });

      await devA.sites.save(
        SiteBook(
          sites: <ObservingSite>[
            for (int i = 1; i <= 5; i++) _site('s$i', 'Site $i'),
          ],
        ),
      );

      final SyncResult pushRes = await devA.engine.sync();
      expect(pushRes.isSuccess, isTrue);
      // 5 site rows + 1 `selected_site_id` preference row.
      expect(pushRes.pushedCount, 6);
      expect(remote.pushCalls, 3); // 2 + 2 + 2

      final SyncResult pullRes = await devB.engine.sync();
      expect(pullRes.isSuccess, isTrue);
      expect(pullRes.pulledCount, 6);
      expect(remote.pullCalls, greaterThanOrEqualTo(3));
      expect((await devB.sites.load()).sites.length, 5);
    });

    test(
      'preserves partial batch progress when push fails mid-batch',
      () async {
        final MemorySyncRemote remote = MemorySyncRemote();
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 17, 30));
        final _DeviceHarness devA = _DeviceHarness(
          deviceId: 'dev-a',
          clock: clock,
          remote: remote,
          options: const SyncOptions(pushBatchSize: 2),
        );
        addTearDown(devA.close);

        await devA.sites.save(
          SiteBook(
            sites: <ObservingSite>[
              for (int i = 1; i <= 4; i++) _site('s$i', 'Site $i'),
            ],
          ),
        );

        // Fail on the 2nd push call (first batch of 2 succeeds, next fails).
        int pushes = 0;
        final _ScriptedPushRemote scripted = _ScriptedPushRemote(
          remote,
          onPush: () {
            pushes++;
            if (pushes == 2) {
              throw const SyncRemoteException(
                SyncErrorKind.offline,
                'dropped mid-sync',
              );
            }
          },
        );
        final SyncEngine engine = SyncEngine(
          db: devA.db,
          remote: scripted,
          options: const SyncOptions(pushBatchSize: 2),
          deviceId: 'dev-a',
          clock: clock.call,
        );

        final SyncResult partial = await engine.sync();
        expect(partial.status, SyncStatus.offline);
        expect(partial.pushedCount, 2);
        // 4 sites + 1 selected_site_id = 5 total; 2 succeeded, 3 remain queued.
        expect(partial.pendingCount, 3);

        // Retry pushes only the remaining 3 records.
        final SyncResult resumed = await engine.sync(force: true);
        expect(resumed.isSuccess, isTrue);
        expect(resumed.pushedCount, 3);
        expect(resumed.pendingCount, 0);
        expect(remote.storedRecords.length, 5);
      },
    );

    test('queues offline edits, coalesces multiple updates, backs off, and retries', () async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 18));
      const SyncOptions opts = SyncOptions(
        retryPolicy: SyncRetryPolicy(
          initialDelay: Duration(seconds: 5),
          maxDelay: Duration(seconds: 20),
          maxAttempts: 4,
        ),
      );
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
        options: opts,
      );
      addTearDown(devA.close);

      await devA.sites.save(
        SiteBook(sites: <ObservingSite>[_site('s1', 'Draft 1')]),
      );

      remote.setOffline(true);
      final SyncResult fail1 = await devA.engine.sync();
      expect(fail1.status, SyncStatus.offline);
      // 1 site + 1 selected_site_id preference.
      expect(fail1.pendingCount, 2);
      expect(fail1.nextRetryAtUtc, DateTime.utc(2026, 12, 20, 18, 0, 5));

      // Multiple offline edits coalesce into the same pending keys.
      clock.advance(const Duration(seconds: 1));
      await devA.sites.save(
        SiteBook(sites: <ObservingSite>[_site('s1', 'Draft 2')]),
      );
      clock.advance(const Duration(seconds: 1));
      await devA.sites.save(
        SiteBook(sites: <ObservingSite>[_site('s1', 'Final Draft')]),
      );

      // Still within the 5s backoff window -> returns backoff without network.
      final int callsBefore = remote.pullCalls + remote.pushCalls;
      final SyncResult backoffRes = await devA.engine.sync();
      expect(backoffRes.status, SyncStatus.backoff);
      expect(backoffRes.pendingCount, 2);
      expect(remote.pullCalls + remote.pushCalls, callsBefore);

      // Advance past first backoff -> fails again, backoff doubles to 10s.
      clock.advance(const Duration(seconds: 4));
      final SyncResult fail2 = await devA.engine.sync();
      expect(fail2.status, SyncStatus.offline);
      expect(
        fail2.nextRetryAtUtc,
        clock.current.add(const Duration(seconds: 10)),
      );

      // Come back online and force immediate retry bypassing backoff.
      remote.setOffline(false);
      final SyncResult ok = await devA.engine.sync(force: true);
      expect(ok.isSuccess, isTrue);
      expect(ok.pushedCount, 2);
      expect(ok.pendingCount, 0);

      // Remote received only the latest coalesced payload.
      final SyncRecord? stored =
          remote.storedRecords[const SyncRecordKey(SyncCollection.sites, 's1')];
      expect(stored?.payload?['name'], 'Final Draft');

      // Retry state was cleared.
      final SyncStateSnapshot snap = await devA.engine.inspectState();
      expect(snap.attemptCount, 0);
      expect(snap.nextRetryAtUtc, isNull);
      expect(snap.lastSyncedAtUtc, isNotNull);
    });

    test(
      'honors Retry-After header and classifies unauthorized without backoff',
      () async {
        final MemorySyncRemote remote = MemorySyncRemote();
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 19));
        final _DeviceHarness devA = _DeviceHarness(
          deviceId: 'dev-a',
          clock: clock,
          remote: remote,
        );
        addTearDown(devA.close);

        remote.pullError = const SyncRemoteException(
          SyncErrorKind.rateLimited,
          'too many requests',
          retryAfter: Duration(seconds: 45),
        );
        final SyncResult limited = await devA.engine.sync();
        expect(limited.status, SyncStatus.rateLimited);
        expect(
          limited.nextRetryAtUtc,
          clock.current.add(const Duration(seconds: 45)),
        );

        remote.pullError = const SyncRemoteException(
          SyncErrorKind.unauthorized,
          'token expired',
        );
        final SyncResult unauth = await devA.engine.sync(force: true);
        expect(unauth.status, SyncStatus.unauthorized);
        expect(unauth.nextRetryAtUtc, isNull);
      },
    );

    test('prevents concurrent overlapping sync runs', () async {
      final _SlowSyncRemote remote = _SlowSyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 20));
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
      );
      addTearDown(devA.close);

      final Future<SyncResult> first = devA.engine.sync();
      // Give the first call a microtask to enter pull.
      await Future<void>.delayed(Duration.zero);

      final SyncResult second = await devA.engine.sync();
      expect(second.status, SyncStatus.alreadyRunning);

      remote.pullGate.complete();
      final SyncResult firstResult = await first;
      expect(firstResult.isSuccess, isTrue);
      expect(remote.pullCalls, 1);
    });

    test(
      'prevents back-to-back synchronous sync() calls from overlapping',
      () async {
        final MemorySyncRemote remote = MemorySyncRemote();
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 20, 5));
        final _DeviceHarness devA = _DeviceHarness(
          deviceId: 'dev-a',
          clock: clock,
          remote: remote,
        );
        addTearDown(devA.close);

        await devA.sites.save(
          SiteBook(sites: <ObservingSite>[_site('s1', 'Sync Site')]),
        );

        final Future<SyncResult> a = devA.engine.sync();
        final Future<SyncResult> b = devA.engine.sync();
        final List<SyncResult> results = await Future.wait<SyncResult>(
          <Future<SyncResult>>[a, b],
        );

        expect(
          results.where(
            (SyncResult r) => r.status == SyncStatus.alreadyRunning,
          ),
          hasLength(1),
        );
        expect(
          results.where((SyncResult r) => r.status == SyncStatus.success),
          hasLength(1),
        );
        expect(remote.pullCalls, 1);
      },
    );

    test('catches unexpected remote exceptions as SyncStatus.unknown without leaking details', () async {
      final _ThrowingPullRemote remote = _ThrowingPullRemote()
        ..errorToThrow = StateError('Bearer secret-token-12345');
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 20, 10));
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
      );
      addTearDown(devA.close);

      await devA.sites.save(
        SiteBook(sites: <ObservingSite>[_site('s1', 'Pending Site')]),
      );

      final SyncResult res = await devA.engine.sync();
      expect(res.status, SyncStatus.unknown);
      expect(res.errorMessage, 'StateError');
      expect(res.errorMessage, isNot(contains('secret-token')));
      expect(res.pendingCount, 2);
      expect(res.nextRetryAtUtc, isNull);

      final SyncStateSnapshot snap = await devA.engine.inspectState();
      expect(snap.attemptCount, 1);
      expect(snap.lastErrorKind, SyncErrorKind.unknown);
      expect(snap.lastErrorMessage, 'StateError');

      // Engine is not stuck in _running and recovers once remote succeeds.
      remote.errorToThrow = null;
      final SyncResult recovered = await devA.engine.sync();
      expect(recovered.isSuccess, isTrue);
      expect(recovered.pushedCount, 2);
    });
  });

  group('Journal photo privacy & optional thumbnail sync', () {
    test('default mode never uploads photos or local paths and preserves local attachments across remote text edits', () async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 21));
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
      );
      final _DeviceHarness devB = _DeviceHarness(
        deviceId: 'dev-b',
        clock: clock,
        remote: remote,
      );
      addTearDown(() async {
        await devA.close();
        await devB.close();
      });

      final JournalAttachment photo = JournalAttachment(
        id: 'att-1',
        kind: JournalAttachmentKind.photo,
        localPath: 'journal_media/secret_local_m42.jpg',
        caption: '30s stack',
      );
      await devA.journal.save(
        _entry(
          'j1',
          notes: 'Original notes',
          attachments: <JournalAttachment>[photo],
        ),
      );

      final SyncResult pushA = await devA.engine.sync();
      expect(pushA.isSuccess, isTrue);
      expect(pushA.thumbnailsUploaded, 0);
      expect(remote.thumbnailUploadCalls, 0);

      // Remote payload must not contain localPath or attachment list.
      final SyncRecord remoteRec =
          remote.storedRecords[const SyncRecordKey(
            SyncCollection.journalEntries,
            'j1',
          )]!;
      expect(remoteRec.payload.toString(), isNot(contains('secret_local_m42')));
      expect(remoteRec.payload!.containsKey('attachments'), isFalse);

      // Device B receives the entry without photos.
      expect((await devB.engine.sync()).isSuccess, isTrue);
      final JournalEntry bEntry = (await devB.journal.findById('j1'))!;
      expect(bEntry.attachments, isEmpty);

      // Device B edits the notes and pushes back.
      clock.advance(const Duration(minutes: 5));
      await devB.journal.save(bEntry.copyWith(notes: 'Updated from phone'));
      expect((await devB.engine.sync()).isSuccess, isTrue);

      // Device A pulls B's text edit -> notes update, local photo preserved!
      expect((await devA.engine.sync()).isSuccess, isTrue);
      final JournalEntry aEntry = (await devA.journal.findById('j1'))!;
      expect(aEntry.notes, 'Updated from phone');
      expect(aEntry.attachments.length, 1);
      expect(
        aEntry.attachments.single.localPath,
        'journal_media/secret_local_m42.jpg',
      );
    });

    test('opt-in thumbnail sync transfers bounded thumbnails, skips oversized ones, and never leaks localPath', () async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 22));
      final _MemoryThumbnailStore thumbsA = _MemoryThumbnailStore();
      final _MemoryThumbnailStore thumbsB = _MemoryThumbnailStore();
      const SyncOptions opts = SyncOptions(
        syncPhotoThumbnails: true,
        maxThumbnailBytes: 1024,
      );

      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
        options: opts,
        thumbnailStore: thumbsA,
      );
      final _DeviceHarness devB = _DeviceHarness(
        deviceId: 'dev-b',
        clock: clock,
        remote: remote,
        options: opts,
        thumbnailStore: thumbsB,
      );
      addTearDown(() async {
        await devA.close();
        await devB.close();
      });

      thumbsA.localFiles['journal_media/small.jpg'] = Uint8List.fromList(
        List<int>.filled(256, 42),
      );
      thumbsA.localFiles['journal_media/huge.jpg'] = Uint8List.fromList(
        List<int>.filled(4096, 99),
      );

      await devA.journal.save(
        _entry(
          'j-thumb',
          attachments: <JournalAttachment>[
            JournalAttachment(
              id: 'att-small',
              kind: JournalAttachmentKind.photo,
              localPath: 'journal_media/small.jpg',
              caption: 'Small thumb',
            ),
            JournalAttachment(
              id: 'att-huge',
              kind: JournalAttachmentKind.photo,
              localPath: 'journal_media/huge.jpg',
              caption: 'Too large',
            ),
          ],
        ),
      );

      final SyncResult pushA = await devA.engine.sync();
      expect(pushA.isSuccess, isTrue);
      expect(pushA.thumbnailsUploaded, 1);
      expect(remote.storedThumbnails.containsKey('j-thumb/att-small'), isTrue);
      expect(remote.storedThumbnails.containsKey('j-thumb/att-huge'), isFalse);

      // Ensure remote record never contains device A's localPath.
      final SyncRecord remoteRec =
          remote.storedRecords[const SyncRecordKey(
            SyncCollection.journalEntries,
            'j-thumb',
          )]!;
      expect(remoteRec.payload.toString(), isNot(contains('journal_media/')));

      // Device B downloads only the bounded thumbnail.
      final SyncResult pullB = await devB.engine.sync();
      expect(pullB.isSuccess, isTrue);
      expect(pullB.thumbnailsDownloaded, 1);

      final JournalEntry bEntry = (await devB.journal.findById('j-thumb'))!;
      expect(bEntry.attachments.length, 1);
      expect(bEntry.attachments.single.id, 'att-small');
      expect(
        bEntry.attachments.single.localPath,
        'thumb_cache/j-thumb/att-small.jpg',
      );
      expect(bEntry.attachments.single.caption, 'Small thumb');
    });
  });

  group('Transform hook, resilience, and reset', () {
    test(
      'payload transform modifies outbound data without causing re-push loops',
      () async {
        final MemorySyncRemote remote = MemorySyncRemote();
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 23));
        final _DeviceHarness devA = _DeviceHarness(
          deviceId: 'dev-a',
          clock: clock,
          remote: remote,
          transform: const _FuzzCoordinateTransform(),
        );
        addTearDown(devA.close);

        await devA.sites.save(
          SiteBook(
            sites: <ObservingSite>[
              _site('s1', 'Private Spot', lat: 25.03389, lon: 121.56451),
            ],
          ),
        );

        final SyncResult first = await devA.engine.sync();
        expect(first.isSuccess, isTrue);
        expect(first.pushedCount, 2);

        final SyncRecord remoteRec = remote
            .storedRecords[const SyncRecordKey(SyncCollection.sites, 's1')]!;
        expect(remoteRec.payload?['latitudeDeg'], 25.0);
        expect(remoteRec.payload?['longitudeDeg'], 121.6);

        // Local database still keeps full precision.
        final ObservingSite localSite = (await devA.sites.load()).sites.single;
        expect(localSite.latitudeDeg, closeTo(25.03389, 1e-6));

        // Second sync does not treat the local precise record as dirty again.
        final SyncResult second = await devA.engine.sync();
        expect(second.isSuccess, isTrue);
        expect(second.pushedCount, 0);
      },
    );

    test(
      'skips malformed remote record without aborting valid records',
      () async {
        final MemorySyncRemote remote = MemorySyncRemote();
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 23, 30));
        final _DeviceHarness devA = _DeviceHarness(
          deviceId: 'dev-a',
          clock: clock,
          remote: remote,
        );
        addTearDown(devA.close);

        remote.seedRecord(
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'bad-site',
            updatedAtMs: 1000,
            payload: const <String, Object?>{'name': 12345},
          ),
        );
        remote.seedRecord(
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'good-site',
            updatedAtMs: 1001,
            payload: const <String, Object?>{
              'name': 'Valid Site',
              'latitudeDeg': 25.0,
              'longitudeDeg': 121.5,
              'elevationM': 10.0,
              'timeZoneId': 'Asia/Taipei',
            },
          ),
        );

        final SyncResult res = await devA.engine.sync();
        expect(res.isSuccess, isTrue);
        expect(res.skippedCount, 1);
        expect(res.pulledCount, 1);
        expect((await devA.sites.load()).sites.single.id, 'good-site');
      },
    );

    test('unreadable remote horizonJson keeps site readable, preserves local horizon, and does not push back', () async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 21, 1));
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
      );
      addTearDown(devA.close);

      const String futureHorizon =
          '{"version":2,"stepDeg":1,"altitudesDeg":[10,20]}';

      // 1. New site with unsupported future-version horizonJson remains
      // readable with horizon == null and is not pushed back to overwrite remote.
      remote.seedRecord(
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'future-site',
          updatedAtMs: clock().millisecondsSinceEpoch,
          payload: const <String, Object?>{
            'name': 'Future Site',
            'latitudeDeg': 25.033,
            'longitudeDeg': 121.565,
            'elevationM': 30.0,
            'timeZoneId': 'Asia/Taipei',
            'horizonJson': futureHorizon,
          },
        ),
      );

      final SyncResult firstPull = await devA.engine.sync();
      expect(firstPull.isSuccess, isTrue);
      expect(firstPull.pulledCount, 1);
      expect(firstPull.skippedCount, 0);
      expect(firstPull.pushedCount, 0);

      final SiteBook loaded1 = await devA.sites.load();
      expect(loaded1.sites.length, 1);
      expect(loaded1.sites.single.id, 'future-site');
      expect(loaded1.sites.single.name, 'Future Site');
      expect(loaded1.sites.single.horizon, isNull);

      // Next sync must not push null back over the remote's v2 horizonJson.
      final SyncResult noopSync = await devA.engine.sync();
      expect(noopSync.isSuccess, isTrue);
      expect(noopSync.pushedCount, 0);
      expect(
        remote
            .storedRecords[const SyncRecordKey(
              SyncCollection.sites,
              'future-site',
            )]
            ?.payload?['horizonJson'],
        futureHorizon,
      );

      // 2. Existing local site with valid horizon preserves its local horizon
      // when remote sends a newer update with unreadable horizonJson.
      final HorizonProfile localHorizon = HorizonProfile.uniform(25);
      clock.advance(const Duration(minutes: 1));
      await devA.sites.save(
        SiteBook(
          sites: <ObservingSite>[
            loaded1.sites.single.copyWith(horizon: localHorizon),
          ],
        ),
      );
      expect((await devA.engine.sync()).isSuccess, isTrue);

      clock.advance(const Duration(minutes: 1));
      remote.seedRecord(
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'future-site',
          updatedAtMs: clock().millisecondsSinceEpoch,
          payload: const <String, Object?>{
            'name': 'Future Site Renamed',
            'latitudeDeg': 25.033,
            'longitudeDeg': 121.565,
            'elevationM': 30.0,
            'timeZoneId': 'Asia/Taipei',
            'horizonJson': futureHorizon,
          },
        ),
      );

      final SyncResult secondPull = await devA.engine.sync();
      expect(secondPull.isSuccess, isTrue);
      expect(secondPull.pulledCount, 1);
      expect(secondPull.pushedCount, 0);

      final ObservingSite updated = (await devA.sites.load()).sites.single;
      expect(updated.name, 'Future Site Renamed');
      expect(updated.horizon, localHorizon);

      final SyncResult secondNoop = await devA.engine.sync();
      expect(secondNoop.isSuccess, isTrue);
      expect(secondNoop.pushedCount, 0);
      expect(
        remote
            .storedRecords[const SyncRecordKey(
              SyncCollection.sites,
              'future-site',
            )]
            ?.payload?['horizonJson'],
        futureHorizon,
      );
    });

    test('resetSyncState clears cursors and queue without deleting user data', () async {
      final MemorySyncRemote remote = MemorySyncRemote();
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 20, 23, 45));
      final _DeviceHarness devA = _DeviceHarness(
        deviceId: 'dev-a',
        clock: clock,
        remote: remote,
      );
      addTearDown(devA.close);

      await devA.sites.save(
        SiteBook(sites: <ObservingSite>[_site('s1', 'Keep Me')]),
      );
      expect((await devA.engine.sync()).isSuccess, isTrue);
      expect((await devA.engine.inspectState()).lastSyncedAtUtc, isNotNull);

      await devA.engine.resetSyncState();
      final SyncStateSnapshot snap = await devA.engine.inspectState();
      expect(snap.pullCursor, isNull);
      expect(snap.lastSyncedAtUtc, isNull);
      // 1 site + 1 selected_site_id preference remain locally and are unsynced.
      expect(snap.pendingCount, 2);
      expect((await devA.sites.load()).sites.single.name, 'Keep Me');
    });
  });
}
