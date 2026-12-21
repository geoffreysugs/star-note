import 'dart:async' show Completer, Timer;
import 'dart:convert' show ascii;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/privacy/privacy.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/store/store.dart';
import 'package:star_note/core/sync/sync.dart';
import 'package:star_note/features/account/account_controller.dart';
import 'package:star_note/features/account/account_page.dart';
import 'package:star_note/features/account/sync_controller.dart';
import 'package:star_note/features/journal/journal_media.dart';
import 'package:star_note/features/privacy/privacy_controller.dart';
import 'package:star_note/features/privacy/privacy_page.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/palette.dart';

ObservingSite _sampleSite({
  String id = 'site-1',
  String name = 'Hehuan North Peak',
  double lat = 24.181234,
  double lon = 121.281567,
  double elev = 3422,
}) => ObservingSite(
  id: id,
  name: name,
  latitudeDeg: lat,
  longitudeDeg: lon,
  elevationM: elev,
  timeZoneId: 'Asia/Taipei',
);

JournalEntry _sampleJournalEntry({
  required String id,
  required List<JournalAttachment> attachments,
}) => JournalEntry(
  id: id,
  observedAtUtc: DateTime.utc(2026, 12, 21, 14, 30),
  target: JournalTarget(
    id: 'M42',
    designation: 'M42',
    englishName: 'Orion Nebula',
    category: TargetCategory.nebula,
    messierNumber: 42,
  ),
  site: JournalSiteSnapshot(
    siteId: 'site-1',
    name: 'Hehuan North Peak',
    latitudeDeg: 24.181234,
    longitudeDeg: 121.281567,
    elevationM: 3422,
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
  attachments: attachments,
  notes: 'Crisp Trapezium.',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Widget buildApp({
    required Widget home,
    required AccountController accountController,
    required PrivacyController privacyController,
    required SyncController syncController,
    DisplayController? displayController,
    Locale locale = const Locale('en'),
    Key? appKey,
  }) {
    return StarNoteApp(
      key: appKey ?? ValueKey<int>(identityHashCode(syncController)),
      localeController: LocaleController(locale),
      displayController: displayController ?? DisplayController(),
      accountController: accountController,
      privacyController: privacyController,
      syncController: syncController,
      home: home,
    );
  }

  group('SyncController unit tests', () {
    test('unconfigured Firebase keeps sync unavailable and offline', () async {
      final AccountController account = AccountController(
        service: MemoryAccountService(isConfigured: false),
      );
      final PrivacyController privacy = PrivacyController();
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
      );
      await account.load();
      await privacy.load();
      await sync.load();

      expect(sync.isLoaded, isTrue);
      expect(sync.isAvailable, isFalse);
      expect(sync.uiStatus, SyncUiStatus.unconfigured);
      expect(await sync.syncNow(), isNull);

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('syncNow pushes with PrivacySyncTransform fuzzing and preserves exact local coordinates', () async {
      DateTime now = DateTime.utc(2026, 12, 21, 12);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      final DatabaseSiteStore siteStore = DatabaseSiteStore(db);
      final ObservingSite exactSite = _sampleSite();
      await siteStore.save(
        SiteBook(sites: <ObservingSite>[exactSite], selectedId: exactSite.id),
      );

      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
        onSyncPrecisionTightened: () async {
          await LocalSyncAdapter(db)
              .touchLocationRecords(now.millisecondsSinceEpoch);
        },
      );
      final MemorySyncRemote remote = MemorySyncRemote();
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );
      await account.load();
      await privacy.load();
      await account.signUpWithEmail(
        email: 'observer@example.com',
        password: 'password123',
      );
      await sync.load();

      expect(sync.isAvailable, isTrue);
      expect(sync.pendingCount, greaterThanOrEqualTo(1));
      expect(sync.uiStatus, SyncUiStatus.pending);
      expect(sync.effectiveSyncPrecision, CoordinatePrecision.approx10km);

      now = now.add(const Duration(minutes: 1));
      final SyncResult? result = await sync.syncNow();
      expect(result, isNotNull);
      expect(result!.isSuccess, isTrue);
      expect(result.pushedCount, greaterThanOrEqualTo(1));
      expect(sync.pendingCount, 0);
      expect(sync.lastSyncedAtUtc, now);
      expect(sync.uiStatus, SyncUiStatus.synced);

      // Remote received fuzzed ~10 km coordinates, not exact coordinates.
      final SyncPullPage remotePage = await remote.pull(limit: 50);
      final SyncRecord remoteSite = remotePage.records.firstWhere(
        (SyncRecord r) =>
            r.collection == SyncCollection.sites && r.id == exactSite.id,
      );
      expect(
        remoteSite.payload!['latitudeDeg'],
        closeTo(
          CoordinateFuzzer.fuzzLatitude(
            exactSite.latitudeDeg,
            CoordinatePrecision.approx10km,
          ),
          1e-9,
        ),
      );
      expect(
        (remoteSite.payload!['latitudeDeg']! as num).toDouble(),
        isNot(closeTo(exactSite.latitudeDeg, 1e-4)),
      );

      // Local DB retains exact coordinates.
      final SiteBook localAfter = await siteStore.load();
      expect(
        localAfter.sites.first.latitudeDeg,
        closeTo(exactSite.latitudeDeg, 1e-9),
      );
      expect(
        localAfter.sites.first.longitudeDeg,
        closeTo(exactSite.longitudeDeg, 1e-9),
      );

      // Tightening precision to ~50 km re-queues the location record.
      now = now.add(const Duration(minutes: 2));
      await privacy.setSyncCoordinatePrecision(CoordinatePrecision.approx50km);
      await sync.refreshState();
      expect(sync.effectiveSyncPrecision, CoordinatePrecision.approx50km);
      expect(sync.pendingCount, greaterThanOrEqualTo(1));

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test(
      'pulling remote records invokes onRemoteDataApplied callback',
      () async {
        final DateTime now = DateTime.utc(2026, 12, 21, 13);
        final UserDatabase db = UserDatabase.inMemory(clock: () => now);
        addTearDown(db.close);

        final MemorySyncRemote remote = MemorySyncRemote();
        await remote.push(<SyncRecord>[
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'remote-site',
            updatedAtMs: now.millisecondsSinceEpoch,
            payload: <String, Object?>{
              'name': 'Mauna Kea',
              'latitudeDeg': 19.8,
              'longitudeDeg': -155.5,
              'elevationM': 4200.0,
              'timeZoneId': 'Pacific/Honolulu',
              'timeZoneManual': false,
              'unknownTimeZoneId': null,
              'horizonJson': null,
              'sortOrder': 0,
            },
          ),
        ]);

        final AccountController account = AccountController(
          service: MemoryAccountService(nowUtc: () => now),
          nowUtc: () => now,
        );
        final PrivacyController privacy = PrivacyController(
          preferences: DatabasePreferenceStore(db),
        );
        int reloadCount = 0;
        final SyncController sync = SyncController(
          accountController: account,
          privacyController: privacy,
          userDatabase: db,
          remote: remote,
          nowUtc: () => now,
          onRemoteDataApplied: () async {
            reloadCount++;
          },
        );
        await account.signUpWithEmail(
          email: 'pull@example.com',
          password: 'password123',
        );
        await sync.load();

        final SyncResult? result = await sync.syncNow();
        expect(result?.isSuccess, isTrue);
        expect(result?.pulledCount, 1);
        expect(reloadCount, 1);

        final SiteBook loaded = await DatabaseSiteStore(db).load();
        expect(loaded.sites.map((ObservingSite s) => s.id), <String>[
          'remote-site',
        ]);

        sync.dispose();
        privacy.dispose();
        account.dispose();
      },
    );

    test('offline, rate-limited, and unauthorized errors surface typed UI statuses', () async {
      DateTime now = DateTime.utc(2026, 12, 21, 14);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

      final MemorySyncRemote remote = MemorySyncRemote();
      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );
      await account.signUpWithEmail(
        email: 'errors@example.com',
        password: 'password123',
      );
      await sync.load();

      // 1. Offline error queues changes locally.
      remote.pullError = const SyncRemoteException(
        SyncErrorKind.offline,
        'no network',
      );
      remote.failCallsRemaining = 1;
      final SyncResult? offlineRes = await sync.syncNow();
      expect(offlineRes?.status, SyncStatus.offline);
      expect(sync.uiStatus, SyncUiStatus.offlineQueued);
      expect(sync.pendingCount, greaterThanOrEqualTo(1));

      // 2. Rate limited sets backoff status and nextRetryAtUtc.
      remote.pullError = const SyncRemoteException(
        SyncErrorKind.rateLimited,
        'quota exceeded',
        retryAfter: Duration(minutes: 2),
      );
      remote.failCallsRemaining = 1;
      final SyncResult? rateRes = await sync.syncNow();
      expect(rateRes?.status, SyncStatus.rateLimited);
      expect(sync.uiStatus, SyncUiStatus.backoff);
      expect(sync.nextRetryAtUtc, now.add(const Duration(minutes: 2)));

      // 3. Unauthorized error.
      remote.pullError = const SyncRemoteException(
        SyncErrorKind.unauthorized,
        'expired token',
      );
      remote.failCallsRemaining = 1;
      final SyncResult? authRes = await sync.syncNow();
      expect(authRes?.status, SyncStatus.unauthorized);
      expect(sync.uiStatus, SyncUiStatus.unauthorized);

      // 4. Recovery succeeds when manual syncNow is triggered.
      remote.pullError = null;
      remote.failCallsRemaining = null;
      now = now.add(const Duration(minutes: 1));
      final SyncResult? okRes = await sync.syncNow();
      expect(okRes?.isSuccess, isTrue);
      expect(sync.uiStatus, SyncUiStatus.synced);
      expect(sync.pendingCount, 0);

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('sign-out stops sync, clears sync metadata, and keeps local user data intact', () async {
      final DateTime now = DateTime.utc(2026, 12, 21, 15);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      final DatabaseSiteStore siteStore = DatabaseSiteStore(db);
      await siteStore.save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

      final MemorySyncRemote remote = MemorySyncRemote();
      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );
      await account.signUpWithEmail(
        email: 'signout@example.com',
        password: 'password123',
      );
      await sync.load();
      await sync.syncNow();

      expect(sync.uiStatus, SyncUiStatus.synced);
      expect(sync.lastSyncedAtUtc, isNotNull);

      await account.signOut();
      // Allow async metadata cleanup triggered by listener to complete.
      await Future<void>.delayed(Duration.zero);

      expect(sync.isSignedIn, isFalse);
      expect(sync.uiStatus, SyncUiStatus.signedOut);
      expect(sync.lastResult, isNull);
      expect(sync.lastSyncedAtUtc, isNull);
      expect(await sync.syncNow(), isNull);

      // Sync metadata cleared from DB, but local site data is untouched.
      final SyncEngine inspectEngine = SyncEngine(db: db, remote: remote);
      final SyncStateSnapshot afterReset = await inspectEngine.inspectState();
      expect(afterReset.lastSyncedAtUtc, isNull);
      expect(afterReset.pullCursor, isNull);

      final SiteBook localSites = await siteStore.load();
      expect(localSites.sites, hasLength(1));
      expect(localSites.sites.first.name, 'Hehuan North Peak');

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('sign-out mid-sync discards stale result and resets metadata after completion', () async {
      final DateTime now = DateTime.utc(2026, 12, 21, 15, 30);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

      final Completer<void> pullGate = Completer<void>();
      final _GatedSyncRemote remote = _GatedSyncRemote(pullGate.future);
      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );
      await account.signUpWithEmail(
        email: 'race@example.com',
        password: 'password123',
      );
      await sync.load();

      final Future<SyncResult?> inFlight = sync.syncNow();
      await Future<void>.delayed(Duration.zero);
      expect(sync.isSyncing, isTrue);

      // User signs out while sync is still waiting on the remote.
      await account.signOut();
      pullGate.complete();
      await inFlight;

      expect(sync.isSyncing, isFalse);
      expect(sync.uiStatus, SyncUiStatus.signedOut);
      expect(sync.lastResult, isNull);
      expect(sync.lastSyncedAtUtc, isNull);

      // Local site still intact.
      final SiteBook localSites = await DatabaseSiteStore(db).load();
      expect(localSites.sites, hasLength(1));

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    testWidgets(
      'optional thumbnail toggle persists locally, re-encodes >64 KiB photos to PNG, and strips EXIF GPS metadata',
      (WidgetTester tester) async {
        await tester.runAsync(() async {
          final Directory tempDir = await Directory.systemTemp.createTemp(
            'star_note_thumb_sync_',
          );
          addTearDown(() async {
            if (tempDir.existsSync()) {
              await tempDir.delete(recursive: true);
            }
          });

          final DateTime now = DateTime.utc(2026, 12, 21, 16);
          final UserDatabase db = UserDatabase.inMemory(clock: () => now);
          addTearDown(db.close);

          final JournalMediaStore mediaStore = JournalMediaStore(tempDir);
          await mediaStore.mediaDirectory.create(recursive: true);

          // 1. A real > 64 KiB noisy PNG (400x300) that must be downscaled to <= 64 KiB PNG.
          final Uint8List largePngBytes = await _generateNoisyPng(400, 300);
          expect(largePngBytes.length, greaterThan(64 * 1024));
          final File largeImg = File(
            '${mediaStore.mediaDirectory.path}${Platform.pathSeparator}large.png',
          );
          await largeImg.writeAsBytes(largePngBytes);

          // 2. A small valid JPEG containing an EXIF APP1 segment with GPS marker bytes.
          final Uint8List exifJpegBytes = _minimalJpegWithExif();
          expect(_containsAscii(exifJpegBytes, 'Exif'), isTrue);
          expect(_containsAscii(exifJpegBytes, 'GPS24.1812'), isTrue);
          final File exifImg = File(
            '${mediaStore.mediaDirectory.path}${Platform.pathSeparator}exif.jpg',
          );
          await exifImg.writeAsBytes(exifJpegBytes);

          // 3. Corrupt image bytes that cannot be decoded must return null (never upload raw).
          final File corruptImg = File(
            '${mediaStore.mediaDirectory.path}${Platform.pathSeparator}corrupt.jpg',
          );
          await corruptImg.writeAsBytes(
            Uint8List.fromList(<int>[0xFF, 0xD8, 1, 2, 3, 4]),
          );

          final DatabaseJournalStore journalStore = DatabaseJournalStore(db);
          await journalStore.save(
            _sampleJournalEntry(
              id: 'j-1',
              attachments: <JournalAttachment>[
                JournalAttachment(
                  id: 'att-large',
                  kind: JournalAttachmentKind.photo,
                  localPath: 'journal_media/large.png',
                ),
                JournalAttachment(
                  id: 'att-exif',
                  kind: JournalAttachmentKind.photo,
                  localPath: 'journal_media/exif.jpg',
                ),
                JournalAttachment(
                  id: 'att-corrupt',
                  kind: JournalAttachmentKind.photo,
                  localPath: 'journal_media/corrupt.jpg',
                ),
              ],
            ),
          );

          final MemorySyncRemote remote = MemorySyncRemote();
          final AccountController account = AccountController(
            service: MemoryAccountService(nowUtc: () => now),
            nowUtc: () => now,
          );
          final PrivacyController privacy = PrivacyController(
            preferences: DatabasePreferenceStore(db),
          );
          final FileSyncThumbnailStore thumbStore = FileSyncThumbnailStore(
            mediaStore,
            nowUtc: () => now,
          );
          final SyncController sync = SyncController(
            accountController: account,
            privacyController: privacy,
            userDatabase: db,
            remote: remote,
            thumbnailStore: thumbStore,
            nowUtc: () => now,
          );
          await account.signUpWithEmail(
            email: 'thumb@example.com',
            password: 'password123',
          );
          await sync.load();

          // Default OFF -> no thumbnails uploaded.
          expect(sync.syncPhotoThumbnails, isFalse);
          final SyncResult? resOff = await sync.syncNow();
          expect(resOff?.thumbnailsUploaded, 0);
          expect(
            await remote.downloadThumbnail(
              entryId: 'j-1',
              attachmentId: 'att-large',
            ),
            isNull,
          );

          // Enable thumbnails -> persists locally, re-encodes large & EXIF photos, skips corrupt.
          await sync.setSyncPhotoThumbnails(true);
          expect(sync.syncPhotoThumbnails, isTrue);
          final SyncResult? resOn = await sync.syncNow();
          expect(resOn?.thumbnailsUploaded, 2);

          final SyncThumbnail? uploadedLarge = await remote.downloadThumbnail(
            entryId: 'j-1',
            attachmentId: 'att-large',
          );
          expect(uploadedLarge, isNotNull);
          expect(uploadedLarge!.mimeType, 'image/png');
          expect(uploadedLarge.byteLength, lessThanOrEqualTo(65536));
          expect(uploadedLarge.bytes, isNot(equals(largePngBytes)));

          final SyncThumbnail? uploadedExif = await remote.downloadThumbnail(
            entryId: 'j-1',
            attachmentId: 'att-exif',
          );
          expect(uploadedExif, isNotNull);
          expect(uploadedExif!.mimeType, 'image/png');
          expect(uploadedExif.byteLength, lessThanOrEqualTo(65536));
          expect(_containsAscii(uploadedExif.bytes, 'Exif'), isFalse);
          expect(_containsAscii(uploadedExif.bytes, 'GPS24.1812'), isFalse);

          expect(
            await remote.downloadThumbnail(
              entryId: 'j-1',
              attachmentId: 'att-corrupt',
            ),
            isNull,
          );

          // Reloading a fresh SyncController restores the local preference.
          final SyncController reloaded = SyncController(
            accountController: account,
            privacyController: privacy,
            userDatabase: db,
            remote: remote,
            thumbnailStore: thumbStore,
            nowUtc: () => now,
          );
          await reloaded.load();
          expect(reloaded.syncPhotoThumbnails, isTrue);

          // Write downloaded PNG thumbnail back safely.
          final String? writtenPath = await thumbStore.writeRemoteThumbnail(
            uploadedExif,
          );
          expect(writtenPath, 'journal_media/thumb_j-1_att-exif.png');
          expect(
            await thumbStore.hasLocalThumbnail(
              entryId: 'j-1',
              attachmentId: 'att-exif',
            ),
            isTrue,
          );

          reloaded.dispose();
          sync.dispose();
          privacy.dispose();
          account.dispose();
        });
      },
    );

    test('switching accounts requires merge confirmation before uploading previous account data', () async {
      final DateTime now = DateTime.utc(2026, 12, 21, 16, 30);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

      final MemoryAccountService accountService = MemoryAccountService(
        nowUtc: () => now,
      );
      final AccountController account = AccountController(
        service: accountService,
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final _PerUserMemorySyncRemote remote = _PerUserMemorySyncRemote(
        () => account.user!.uid,
      );
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );

      // Account A signs up and syncs.
      await account.signUpWithEmail(
        email: 'alice@example.com',
        password: 'password123',
      );
      final String aliceUid = account.user!.uid;
      await sync.load();
      final SyncResult? aliceRes = await sync.syncNow();
      expect(aliceRes?.isSuccess, isTrue);
      expect(sync.lastSyncedOwnerUid, aliceUid);
      expect(remote.recordCountFor(aliceUid), greaterThanOrEqualTo(1));

      // Same account A signs out and signs back in -> no confirmation needed.
      await account.signOut();
      await Future<void>.delayed(Duration.zero);
      await account.signInWithEmail(
        email: 'alice@example.com',
        password: 'password123',
      );
      await Future<void>.delayed(Duration.zero);
      expect(sync.hasAccountMismatch, isFalse);
      expect(sync.uiStatus, isNot(SyncUiStatus.needsMergeConfirmation));
      final SyncResult? aliceAgain = await sync.syncNow();
      expect(aliceAgain?.isSuccess, isTrue);

      // Account A signs out, Account B signs up -> merge confirmation required.
      await account.signOut();
      await Future<void>.delayed(Duration.zero);
      await account.signUpWithEmail(
        email: 'bob@example.com',
        password: 'password123',
      );
      final String bobUid = account.user!.uid;
      expect(bobUid, isNot(aliceUid));
      await Future<void>.delayed(Duration.zero);

      expect(sync.hasAccountMismatch, isTrue);
      expect(sync.uiStatus, SyncUiStatus.needsMergeConfirmation);

      // syncNow() without confirmation refuses to sync and pushes nothing to B.
      expect(await sync.syncNow(), isNull);
      expect(remote.recordCountFor(bobUid), 0);

      // Dismissing hides the prompt, but a plain syncNow() re-triggers it.
      sync.dismissAccountMergePrompt();
      expect(sync.uiStatus, isNot(SyncUiStatus.needsMergeConfirmation));
      expect(await sync.syncNow(), isNull);
      expect(sync.uiStatus, SyncUiStatus.needsMergeConfirmation);
      expect(remote.recordCountFor(bobUid), 0);

      // Explicit confirmAccountMerge: true pushes to B and updates owner UID.
      final SyncResult? bobRes = await sync.syncNow(confirmAccountMerge: true);
      expect(bobRes?.isSuccess, isTrue);
      expect(remote.recordCountFor(bobUid), greaterThanOrEqualTo(1));
      expect(sync.lastSyncedOwnerUid, bobUid);
      expect(sync.hasAccountMismatch, isFalse);
      expect(sync.uiStatus, SyncUiStatus.synced);

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('partial first sync failure still records owner UID and blocks next account without confirmation', () async {
      final DateTime now = DateTime.utc(2026, 12, 21, 16, 45);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

      final MemoryAccountService accountService = MemoryAccountService(
        nowUtc: () => now,
      );
      final AccountController account = AccountController(
        service: accountService,
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final _PerUserMemorySyncRemote remote = _PerUserMemorySyncRemote(
        () => account.user!.uid,
      );
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );

      // Account A signs up, has an existing cloud site, and fails on push
      // right after pull writes A's cloud site into the local database.
      await account.signUpWithEmail(
        email: 'alice-partial@example.com',
        password: 'password123',
      );
      final String aliceUid = account.user!.uid;
      remote.bucketFor(aliceUid)
        ..seedRecord(
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'alice-cloud-site',
            updatedAtMs: now.millisecondsSinceEpoch,
            payload: <String, Object?>{
              'name': 'Alice Private Observatory',
              'latitudeDeg': 24.2,
              'longitudeDeg': 121.3,
              'elevationM': 2800.0,
              'timeZoneId': 'Asia/Taipei',
              'timeZoneManual': false,
              'unknownTimeZoneId': null,
              'horizonJson': null,
              'sortOrder': 1,
            },
          ),
        )
        ..pushError = const SyncRemoteException(
          SyncErrorKind.offline,
          'dropped mid-sync',
        )
        ..failCallsRemaining = 1;

      await sync.load();
      final SyncResult? partialRes = await sync.syncNow();
      expect(partialRes, isNotNull);
      expect(partialRes!.isSuccess, isFalse);
      expect(partialRes.status, SyncStatus.offline);
      expect(sync.lastSyncedOwnerUid, aliceUid);

      // Confirm Alice's cloud site was already written locally before push failed.
      final SiteBook localAfterPartial = await DatabaseSiteStore(db).load();
      expect(
        localAfterPartial.sites.map((ObservingSite s) => s.id),
        contains('alice-cloud-site'),
      );

      // Alice signs out, Bob signs in -> must require merge confirmation and
      // must NOT push Alice's data into Bob's cloud.
      await account.signOut();
      await Future<void>.delayed(Duration.zero);
      await account.signUpWithEmail(
        email: 'bob-partial@example.com',
        password: 'password123',
      );
      final String bobUid = account.user!.uid;
      expect(bobUid, isNot(aliceUid));
      await Future<void>.delayed(Duration.zero);

      expect(sync.hasAccountMismatch, isTrue);
      expect(sync.uiStatus, SyncUiStatus.needsMergeConfirmation);
      expect(await sync.syncNow(), isNull);
      expect(sync.uiStatus, SyncUiStatus.needsMergeConfirmation);
      expect(remote.recordCountFor(bobUid), 0);

      // Even after recreating SyncController (simulating app restart), owner
      // UID persisted to local.sync.owner_uid_v1 still blocks Bob.
      final SyncController restarted = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );
      await restarted.load();
      expect(restarted.lastSyncedOwnerUid, aliceUid);
      expect(restarted.uiStatus, SyncUiStatus.needsMergeConfirmation);
      expect(await restarted.syncNow(), isNull);
      expect(remote.recordCountFor(bobUid), 0);

      // Bob explicitly confirms merge, but push fails midway: owner UID still
      // updates to Bob so Bob is not prompted again on the subsequent retry.
      remote.bucketFor(bobUid)
        ..pushError = const SyncRemoteException(
          SyncErrorKind.offline,
          'transient failure after merge confirmation',
        )
        ..failCallsRemaining = 1;
      final SyncResult? bobPartial = await restarted.syncNow(
        confirmAccountMerge: true,
      );
      expect(bobPartial?.status, SyncStatus.offline);
      expect(restarted.lastSyncedOwnerUid, bobUid);
      expect(restarted.hasAccountMismatch, isFalse);

      // Retry without confirmAccountMerge succeeds immediately once online.
      remote.bucketFor(bobUid).pushError = null;
      final SyncResult? bobRetry = await restarted.syncNow();
      expect(bobRetry?.isSuccess, isTrue);
      expect(remote.recordCountFor(bobUid), greaterThanOrEqualTo(1));

      restarted.dispose();
      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('AccountControllerTokenProvider maps cancelled/busy auth error to offline instead of unauthorized', () async {
      final DateTime now = DateTime.utc(2026, 12, 21, 17, 15);
      final Completer<void> signOutGate = Completer<void>();
      final _GatedSignOutAccountService service = _GatedSignOutAccountService(
        signOutGate.future,
        nowUtc: () => now,
      );
      final AccountController account = AccountController(
        service: service,
        nowUtc: () => now,
      );
      final AccountControllerTokenProvider provider =
          AccountControllerTokenProvider(accountController: account);

      await account.signUpWithEmail(
        email: 'busy@example.com',
        password: 'password123',
      );

      // Start sign-out so AccountController enters _busy and ensureFreshSession
      // returns AccountErrorCode.cancelled (AUTH_BUSY).
      final Future<void> signOutFuture = account.signOut();
      await Future<void>.delayed(Duration.zero);

      await expectLater(
        provider.getCredentials(forceRefresh: true),
        throwsA(
          isA<SyncRemoteException>().having(
            (SyncRemoteException e) => e.kind,
            'kind',
            SyncErrorKind.offline,
          ),
        ),
      );

      signOutGate.complete();
      await signOutFuture;
      account.dispose();
    });

    test(
      'AccountControllerTokenProvider refreshes expired and forced tokens',
      () async {
        DateTime now = DateTime.utc(2026, 12, 21, 17);
        final MemoryAccountService service = MemoryAccountService(
          nowUtc: () => now,
        );
        final AccountController account = AccountController(
          service: service,
          nowUtc: () => now,
        );
        final AccountControllerTokenProvider provider =
            AccountControllerTokenProvider(accountController: account);

        // Signed out -> null credentials.
        expect(await provider.getCredentials(), isNull);

        await account.signUpWithEmail(
          email: 'tok@example.com',
          password: 'password123',
        );
        final SyncAuthCredentials? first = await provider.getCredentials();
        expect(first, isNotNull);
        expect(first!.uid, account.user!.uid);

        // Forced refresh (e.g. HTTP 401) obtains a fresh ID token even before expiry.
        final SyncAuthCredentials? forced = await provider.getCredentials(
          forceRefresh: true,
        );
        expect(forced, isNotNull);
        expect(forced!.idToken, isNot(first.idToken));

        // Expired token refreshes automatically.
        now = now.add(const Duration(hours: 2));
        final SyncAuthCredentials? afterExpiry = await provider
            .getCredentials();
        expect(afterExpiry, isNotNull);
        expect(afterExpiry!.idToken, isNot(forced.idToken));

        account.dispose();
      },
    );
  });

  group('AccountPage cloud sync widget tests', () {
    testWidgets(
      'displays sync status, manual sync, privacy link, thumbnail switch, quota note, and sign-out stops sync',
      (WidgetTester tester) async {
        DateTime now = DateTime.utc(2026, 12, 21, 18);
        final UserDatabase db = UserDatabase.inMemory(clock: () => now);
        addTearDown(db.close);

        await DatabaseSiteStore(db)
            .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

        final MemorySyncRemote remote = MemorySyncRemote();
        final AccountController account = AccountController(
          service: MemoryAccountService(nowUtc: () => now),
          nowUtc: () => now,
        );
        final PrivacyController privacy = PrivacyController(
          preferences: DatabasePreferenceStore(db),
        );
        final SyncController sync = SyncController(
          accountController: account,
          privacyController: privacy,
          userDatabase: db,
          remote: remote,
          nowUtc: () => now,
        );
        await account.load();
        await privacy.load();
        await account.signUpWithEmail(
          email: 'ui@example.com',
          password: 'password123',
        );
        await sync.load();

        await tester.pumpWidget(
          buildApp(
            home: const AccountPage(),
            accountController: account,
            privacyController: privacy,
            syncController: sync,
          ),
        );
        await tester.pumpAndSettle();

        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(find.byType(AccountPage)),
        );

        expect(
          find.byKey(const ValueKey<String>('account-sync-panel')),
          findsOneWidget,
        );
        expect(find.text(l10n.accountSyncStatusPending), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('account-sync-auto-hint')),
          findsOneWidget,
        );
        expect(find.text(l10n.accountSyncAutoHint), findsOneWidget);
        expect(find.text(l10n.accountSyncLastSyncedNever), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('account-sync-quota-note')),
          findsOneWidget,
        );
        expect(find.text(l10n.accountSyncQuotaHeading), findsOneWidget);

        // Tap "Sync now" -> pushes local site and updates status to Up to date.
        now = now.add(const Duration(minutes: 5));
        final Finder syncButton = find.byKey(
          const ValueKey<String>('account-sync-now-button'),
        );
        await tester.ensureVisible(syncButton);
        await tester.tap(syncButton);
        await tester.pumpAndSettle();

        expect(find.text(l10n.accountSyncStatusSynced), findsOneWidget);
        expect(find.text(l10n.accountSyncPendingNone), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('account-sync-last-summary')),
          findsOneWidget,
        );

        // Toggle optional thumbnail switch.
        final Finder thumbSwitch = find.byKey(
          const ValueKey<String>('account-sync-thumbnails-switch'),
        );
        await tester.ensureVisible(thumbSwitch);
        expect(sync.syncPhotoThumbnails, isFalse);
        await tester.tap(thumbSwitch);
        await tester.pumpAndSettle();
        expect(sync.syncPhotoThumbnails, isTrue);

        // Simulate offline error on manual sync.
        remote.pullError = const SyncRemoteException(
          SyncErrorKind.offline,
          'offline',
        );
        remote.failCallsRemaining = 1;
        await tester.ensureVisible(syncButton);
        await tester.tap(syncButton);
        await tester.pumpAndSettle();
        expect(find.text(l10n.accountSyncStatusOfflineQueued), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('account-sync-offline-queue-hint')),
          findsOneWidget,
        );

        // Tap Privacy settings button -> opens PrivacyPage.
        final Finder privacyButton = find.byKey(
          const ValueKey<String>('account-sync-privacy-button'),
        );
        await tester.ensureVisible(privacyButton);
        await tester.tap(privacyButton);
        await tester.pumpAndSettle();
        expect(find.byType(PrivacyPage), findsOneWidget);

        // Navigate back and sign out -> sync panel hides, signed-out note appears.
        await tester.pageBack();
        await tester.pumpAndSettle();

        final Finder signOutBtn = find.byKey(
          const ValueKey<String>('account-signout-button'),
        );
        await tester.ensureVisible(signOutBtn);
        await tester.tap(signOutBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('account-signout-confirm')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('account-sync-panel')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('account-sync-auto-hint')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('account-sync-signed-out-note')),
          findsOneWidget,
        );

        // Local DB site remains preserved after sign-out.
        final SiteBook localSites = await DatabaseSiteStore(db).load();
        expect(localSites.sites, hasLength(1));

        sync.dispose();
        privacy.dispose();
        account.dispose();
      },
    );

    testWidgets(
      'displays cross-account merge confirmation warning and buttons on AccountPage',
      (WidgetTester tester) async {
        final DateTime now = DateTime.utc(2026, 12, 21, 18, 30);
        final UserDatabase db = UserDatabase.inMemory(clock: () => now);
        addTearDown(db.close);

        await DatabaseSiteStore(db)
            .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

        final MemoryAccountService accountService = MemoryAccountService(
          nowUtc: () => now,
        );
        final AccountController account = AccountController(
          service: accountService,
          nowUtc: () => now,
        );
        final PrivacyController privacy = PrivacyController(
          preferences: DatabasePreferenceStore(db),
        );
        final _PerUserMemorySyncRemote remote = _PerUserMemorySyncRemote(
          () => account.user!.uid,
        );
        final SyncController sync = SyncController(
          accountController: account,
          privacyController: privacy,
          userDatabase: db,
          remote: remote,
          nowUtc: () => now,
        );

        late String secondUid;
        await tester.runAsync(() async {
          await account.signUpWithEmail(
            email: 'first@example.com',
            password: 'password123',
          );
          await sync.load();
          await sync.syncNow();
          await account.signOut();
          await Future<void>.delayed(Duration.zero);

          await account.signUpWithEmail(
            email: 'second@example.com',
            password: 'password123',
          );
          secondUid = account.user!.uid;
          await Future<void>.delayed(Duration.zero);
        });

        await tester.pumpWidget(
          buildApp(
            home: const AccountPage(),
            accountController: account,
            privacyController: privacy,
            syncController: sync,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('account-sync-merge-warning')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('account-sync-merge-confirm-button'),
          ),
          findsOneWidget,
        );

        // Tap "Not now" -> hides warning and shows normal Sync now button.
        final Finder cancelBtn = find.byKey(
          const ValueKey<String>('account-sync-merge-cancel-button'),
        );
        await tester.ensureVisible(cancelBtn);
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('account-sync-merge-warning')),
          findsNothing,
        );
        expect(remote.recordCountFor(secondUid), 0);

        // Tapping "Sync now" re-shows merge warning instead of uploading.
        final Finder syncBtn = find.byKey(
          const ValueKey<String>('account-sync-now-button'),
        );
        await tester.ensureVisible(syncBtn);
        await tester.tap(syncBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('account-sync-merge-warning')),
          findsOneWidget,
        );
        expect(remote.recordCountFor(secondUid), 0);

        // Tap "Merge and sync" -> completes sync to second account.
        final Finder confirmBtn = find.byKey(
          const ValueKey<String>('account-sync-merge-confirm-button'),
        );
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('account-sync-merge-warning')),
          findsNothing,
        );
        expect(remote.recordCountFor(secondUid), greaterThanOrEqualTo(1));
        expect(sync.uiStatus, SyncUiStatus.synced);

        sync.dispose();
        privacy.dispose();
        account.dispose();
      },
    );

    testWidgets(
      'zero overflow at 360dp 145% text scale (en and zh_TW) and 1440px desktop',
      (WidgetTester tester) async {
        final DateTime now = DateTime.utc(2026, 12, 21, 19);
        final UserDatabase db = UserDatabase.inMemory(clock: () => now);
        addTearDown(db.close);

        await DatabaseSiteStore(db)
            .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

        final List<(Size, Locale, TextSizeMode)>
        configs = <(Size, Locale, TextSizeMode)>[
          (const Size(360, 800), const Locale('en'), TextSizeMode.extraLarge),
          (
            const Size(360, 800),
            const Locale('zh', 'TW'),
            TextSizeMode.extraLarge,
          ),
          (const Size(1440, 900), const Locale('en'), TextSizeMode.standard),
          (
            const Size(1440, 900),
            const Locale('zh', 'TW'),
            TextSizeMode.standard,
          ),
        ];

        for (final (Size size, Locale locale, TextSizeMode textSize)
            in configs) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final DisplayController display = DisplayController(
            null,
            DisplaySettings(textSize: textSize),
          );
          final MemorySyncRemote remote = MemorySyncRemote();
          final AccountController account = AccountController(
            service: MemoryAccountService(nowUtc: () => now),
            nowUtc: () => now,
          );
          final PrivacyController privacy = PrivacyController(
            preferences: DatabasePreferenceStore(db),
          );
          final SyncController sync = SyncController(
            accountController: account,
            privacyController: privacy,
            userDatabase: db,
            remote: remote,
            nowUtc: () => now,
          );
          await account.signUpWithEmail(
            email: 'observer.long.email@example.com',
            password: 'password123',
            displayName: 'Observatory Member',
          );
          await privacy.load();
          await sync.load();

          // Offline queued state (shows error detail + offline queue hint).
          remote.pullError = const SyncRemoteException(
            SyncErrorKind.offline,
            'offline',
          );
          remote.failCallsRemaining = 1;
          await sync.syncNow();
          remote.pullError = null;
          remote.failCallsRemaining = null;

          await tester.pumpWidget(
            buildApp(
              home: const AccountPage(),
              accountController: account,
              privacyController: privacy,
              syncController: sync,
              displayController: display,
              locale: locale,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Synced state (shows timestamp + summary).
          await sync.syncNow();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          sync.dispose();
          privacy.dispose();
          account.dispose();
          display.dispose();
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'red-light mode emits zero green/blue pixels on AccountPage with cloud sync panel',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final DateTime now = DateTime.utc(2026, 12, 21, 20);
        final UserDatabase db = UserDatabase.inMemory(clock: () => now);
        addTearDown(db.close);

        await DatabaseSiteStore(db)
            .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

        final DisplayController display = DisplayController(
          null,
          const DisplaySettings(appearance: Appearance.red, redBrightness: 0.8),
        );
        final MemorySyncRemote remote = MemorySyncRemote();
        final AccountController account = AccountController(
          service: MemoryAccountService(nowUtc: () => now),
          nowUtc: () => now,
        );
        final PrivacyController privacy = PrivacyController(
          preferences: DatabasePreferenceStore(db),
        );
        final SyncController sync = SyncController(
          accountController: account,
          privacyController: privacy,
          userDatabase: db,
          remote: remote,
          nowUtc: () => now,
        );
        await account.signUpWithEmail(
          email: 'redlight@example.com',
          password: 'password123',
        );
        await privacy.load();
        await sync.load();
        await sync.syncNow();

        final GlobalKey boundaryKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: buildApp(
              home: const AccountPage(),
              accountController: account,
              privacyController: privacy,
              syncController: sync,
              displayController: display,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
          final RenderRepaintBoundary boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final ui.Image image = await boundary.toImage();
          final ByteData? data = await image.toByteData();
          image.dispose();
          return data;
        });
        expect(bytes, isNotNull);
        final Uint8List rgba = bytes!.buffer.asUint8List();
        int nonRedPixels = 0;
        for (int i = 0; i < rgba.length; i += 4) {
          final int g = rgba[i + 1];
          final int b = rgba[i + 2];
          if (g != 0 || b != 0) {
            nonRedPixels++;
          }
        }
        expect(
          nonRedPixels,
          0,
          reason: 'Red-light mode must emit zero green or blue pixel values on AccountPage with cloud sync.',
        );

        sync.dispose();
        privacy.dispose();
        account.dispose();
        display.dispose();
      },
    );
  });

  group('SyncController auto-sync and lifecycle tests (T3.8c)', () {
    test('syncOnStartup runs once, respects backoff, and arms retry timer until nextRetryAt', () async {
      DateTime now = DateTime.utc(2026, 12, 21, 10);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

      final _CountingSyncRemote remote = _CountingSyncRemote()
        ..inner.pullError = const SyncRemoteException(
          SyncErrorKind.offline,
          'offline',
        )
        ..inner.failCallsRemaining = 1;

      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      await account.load();
      await privacy.load();
      await account.signUpWithEmail(
        email: 'startup@example.com',
        password: 'password123',
      );

      // First session: sync fails offline and persists nextRetryAt.
      final List<_FakeTimer> firstTimers = <_FakeTimer>[];
      final SyncController firstSession = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
        timerFactory: (Duration d, void Function() cb) {
          final _FakeTimer t = _FakeTimer(d, cb);
          firstTimers.add(t);
          return t;
        },
      );
      await firstSession.load();
      final SyncResult? failed = await firstSession.syncOnStartup();
      expect(failed?.status, SyncStatus.offline);
      expect(firstSession.hasScheduledRetry, isTrue);
      expect(firstTimers, hasLength(1));
      final DateTime retryAt = firstSession.nextRetryAtUtc!;
      expect(firstTimers.single.duration, retryAt.difference(now));
      // Second call in the same session is a no-op.
      expect(await firstSession.syncOnStartup(), isNull);
      expect(remote.pullCalls, 1);
      firstSession.dispose();
      expect(firstTimers.single.isActive, isFalse);

      // Restarted session while still inside the backoff window:
      // syncOnStartup must NOT hit remote and must arm a retry timer for
      // the remaining window.
      now = now.add(const Duration(seconds: 1));
      expect(now.isBefore(retryAt), isTrue);
      final List<_FakeTimer> secondTimers = <_FakeTimer>[];
      final SyncController secondSession = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
        timerFactory: (Duration d, void Function() cb) {
          final _FakeTimer t = _FakeTimer(d, cb);
          secondTimers.add(t);
          return t;
        },
      );
      await secondSession.load();
      final SyncResult? backedOff = await secondSession.syncOnStartup();
      expect(backedOff?.status, SyncStatus.backoff);
      expect(remote.pullCalls, 1);
      expect(secondSession.hasScheduledRetry, isTrue);
      expect(secondTimers, hasLength(1));
      expect(secondTimers.single.duration, retryAt.difference(now));

      // Advance clock to nextRetryAt and fire the retry timer -> recovers!
      now = retryAt;
      secondTimers.single.fire();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(remote.pullCalls, 2);
      expect(secondSession.uiStatus, SyncUiStatus.synced);
      expect(secondSession.pendingCount, 0);
      expect(secondSession.hasScheduledRetry, isFalse);

      secondSession.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('local data changes debounce 30s, reset on rapid edits, skip clean notifies, and ignore remote-apply reloads', () async {
      DateTime now = DateTime.utc(2026, 12, 21, 11);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      final _CountingSyncRemote remote = _CountingSyncRemote();
      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final _ManualChangeSource localSource = _ManualChangeSource();
      final List<_FakeTimer> timers = <_FakeTimer>[];

      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
        localChangeSources: <Listenable>[localSource],
        onRemoteDataApplied: () async {
          // Simulate feature controllers notifying listeners during reload.
          localSource.ping();
        },
        timerFactory: (Duration d, void Function() cb) {
          final _FakeTimer t = _FakeTimer(d, cb);
          timers.add(t);
          return t;
        },
      );
      await account.load();
      await privacy.load();
      await account.signUpWithEmail(
        email: 'debounce@example.com',
        password: 'password123',
      );
      await sync.load();

      // Seed remote record and pull -> onRemoteDataApplied pings localSource,
      // which MUST NOT schedule an echo debounce timer.
      await remote.inner.push(<SyncRecord>[
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'remote-1',
          updatedAtMs: now.millisecondsSinceEpoch,
          payload: <String, Object?>{
            'name': 'Remote Peak',
            'latitudeDeg': 24.0,
            'longitudeDeg': 121.0,
            'elevationM': 3000.0,
            'timeZoneId': 'Asia/Taipei',
            'timeZoneManual': false,
            'unknownTimeZoneId': null,
            'horizonJson': null,
            'sortOrder': 0,
          },
        ),
      ]);
      await sync.syncNow();
      expect(sync.hasPendingLocalChangeSync, isFalse);
      expect(timers, isEmpty);
      final int pullsAfterInitial = remote.pullCalls;

      // Non-synced notification (DB has zero pending changes): timer fires
      // after 30s but skips network call.
      localSource.ping();
      expect(timers, hasLength(1));
      expect(timers.last.duration, const Duration(seconds: 30));
      timers.last.fire();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(remote.pullCalls, pullsAfterInitial);

      // Two rapid local edits: first timer is cancelled and replaced by a
      // fresh 30s timer; only one sync runs when it fires.
      now = now.add(const Duration(seconds: 5));
      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_sampleSite(id: 'local-1')]));
      localSource.ping();
      final _FakeTimer firstDebounce = timers.last;
      expect(firstDebounce.isActive, isTrue);

      now = now.add(const Duration(seconds: 10));
      await DatabaseSiteStore(db).save(
        SiteBook(
          sites: <ObservingSite>[
            _sampleSite(id: 'local-1', name: 'Updated Peak'),
          ],
        ),
      );
      localSource.ping();
      final _FakeTimer secondDebounce = timers.last;
      expect(firstDebounce.isActive, isFalse);
      expect(secondDebounce.isActive, isTrue);
      expect(secondDebounce.duration, const Duration(seconds: 30));

      now = now.add(const Duration(seconds: 30));
      secondDebounce.fire();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(remote.pullCalls, pullsAfterInitial + 1);
      expect(sync.pendingCount, 0);
      expect(sync.uiStatus, SyncUiStatus.synced);

      // Local change during an active backoff window: debounce fires
      // syncAuto (force: false), respects backoff without calling remote,
      // and preserves the retry timer until nextRetryAt.
      remote.inner
        ..pullError = const SyncRemoteException(
          SyncErrorKind.rateLimited,
          'slow down',
          retryAfter: Duration(minutes: 2),
        )
        ..failCallsRemaining = 1;
      await sync.syncNow();
      expect(sync.uiStatus, SyncUiStatus.backoff);
      expect(sync.hasScheduledRetry, isTrue);
      final int pullsBeforeBackoffEdit = remote.pullCalls;
      final DateTime backoffUntil = sync.nextRetryAtUtc!;

      now = now.add(const Duration(seconds: 15));
      await DatabaseSiteStore(db).save(
        SiteBook(
          sites: <ObservingSite>[
            _sampleSite(id: 'local-1', name: 'Edited During Backoff'),
          ],
        ),
      );
      localSource.ping();
      final _FakeTimer backoffDebounce = timers.last;
      now = now.add(const Duration(seconds: 30));
      expect(now.isBefore(backoffUntil), isTrue);
      backoffDebounce.fire();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(remote.pullCalls, pullsBeforeBackoffEdit);
      expect(sync.hasScheduledRetry, isTrue);

      // Advance to backoffUntil and fire the re-armed retry timer -> pushes
      // the edit made during backoff.
      now = backoffUntil;
      timers.last.fire();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(remote.pullCalls, pullsBeforeBackoffEdit + 1);
      expect(sync.pendingCount, 0);
      expect(sync.uiStatus, SyncUiStatus.synced);

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('auto-sync respects cross-account merge guard, stops on unauthorized, and cancels timers on sign-out', () async {
      final DateTime now = DateTime.utc(2026, 12, 21, 12);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      await DatabaseSiteStore(db)
          .save(SiteBook(sites: <ObservingSite>[_sampleSite()]));

      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final _PerUserMemorySyncRemote remote = _PerUserMemorySyncRemote(
        () => account.user!.uid,
      );
      final _ManualChangeSource localSource = _ManualChangeSource();
      final List<_FakeTimer> timers = <_FakeTimer>[];

      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
        localChangeSources: <Listenable>[localSource],
        timerFactory: (Duration d, void Function() cb) {
          final _FakeTimer t = _FakeTimer(d, cb);
          timers.add(t);
          return t;
        },
      );
      await account.load();
      await privacy.load();
      await account.signUpWithEmail(
        email: 'a@example.com',
        password: 'password123',
      );
      final String uidA = account.user!.uid;
      await sync.load();
      await sync.syncNow();
      expect(remote.recordCountFor(uidA), greaterThanOrEqualTo(1));

      // Arm a debounce timer for A, then sign out -> timer must be cancelled.
      localSource.ping();
      expect(sync.hasPendingLocalChangeSync, isTrue);
      final _FakeTimer timerBeforeSignOut = timers.last;
      await account.signOut();
      expect(timerBeforeSignOut.isActive, isFalse);
      expect(sync.hasPendingLocalChangeSync, isFalse);

      // Sign in as Account B: auto-sync triggers MUST NOT upload A's data or
      // schedule timers, and dismissing the merge prompt stays dismissed
      // across automatic triggers.
      await account.signUpWithEmail(
        email: 'b@example.com',
        password: 'password123',
      );
      final String uidB = account.user!.uid;
      expect(sync.uiStatus, SyncUiStatus.needsMergeConfirmation);
      sync.dismissAccountMergePrompt();
      expect(sync.uiStatus, isNot(SyncUiStatus.needsMergeConfirmation));

      expect(await sync.syncAuto(), isNull);
      expect(await sync.onAppResumed(), isNull);
      localSource.ping();
      expect(sync.hasPendingLocalChangeSync, isFalse);
      expect(remote.recordCountFor(uidB), 0);
      // Prompt remains dismissed after background triggers.
      expect(sync.uiStatus, isNot(SyncUiStatus.needsMergeConfirmation));

      // Explicit manual sync still re-surfaces merge confirmation.
      expect(await sync.syncNow(), isNull);
      expect(sync.uiStatus, SyncUiStatus.needsMergeConfirmation);
      expect(remote.recordCountFor(uidB), 0);

      // Sign back into A and hit an unauthorized error: auto-sync must stop
      // retrying until re-authenticated or manual sync.
      await account.signOut();
      await account.signInWithEmail(
        email: 'a@example.com',
        password: 'password123',
      );
      remote.bucketFor(uidA)
        ..pullError = const SyncRemoteException(
          SyncErrorKind.unauthorized,
          'expired',
        )
        ..failCallsRemaining = 1;
      final SyncResult? unauth = await sync.syncNow();
      expect(unauth?.status, SyncStatus.unauthorized);
      expect(sync.hasScheduledRetry, isFalse);
      expect(await sync.syncAuto(), isNull);
      expect(await sync.onAppResumed(), isNull);
      localSource.ping();
      expect(sync.hasPendingLocalChangeSync, isFalse);

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    test('onAppResumed throttles repeated foreground resumes within resumeSyncMinInterval while syncNow stays immediate', () async {
      DateTime now = DateTime.utc(2026, 12, 21, 18);
      final UserDatabase db = UserDatabase.inMemory(clock: () => now);
      addTearDown(db.close);

      final _CountingSyncRemote remote = _CountingSyncRemote();
      final AccountController account = AccountController(
        service: MemoryAccountService(nowUtc: () => now),
        nowUtc: () => now,
      );
      final PrivacyController privacy = PrivacyController(
        preferences: DatabasePreferenceStore(db),
      );
      final SyncController sync = SyncController(
        accountController: account,
        privacyController: privacy,
        userDatabase: db,
        remote: remote,
        nowUtc: () => now,
      );

      await account.signUpWithEmail(
        email: 'resume-throttle@example.com',
        password: 'password123',
      );
      await sync.load();

      // Initial startup sync runs and records _lastSyncStartedAtUtc.
      final SyncResult? first = await sync.syncOnStartup();
      expect(first?.isSuccess, isTrue);
      expect(remote.pullCalls, 1);

      // Immediate foreground resume is throttled.
      expect(await sync.onAppResumed(), isNull);
      expect(remote.pullCalls, 1);

      // Just before the 2-minute window expires -> still throttled.
      now = now.add(
        SyncController.resumeSyncMinInterval - const Duration(seconds: 1),
      );
      expect(await sync.onAppResumed(), isNull);
      expect(remote.pullCalls, 1);

      // Manual syncNow() is not throttled by resumeSyncMinInterval.
      final SyncResult? manual = await sync.syncNow();
      expect(manual?.isSuccess, isTrue);
      expect(remote.pullCalls, 2);

      // Resume right after manual syncNow() is also throttled.
      expect(await sync.onAppResumed(), isNull);
      expect(remote.pullCalls, 2);

      // Once resumeSyncMinInterval elapses -> onAppResumed runs sync.
      now = now.add(SyncController.resumeSyncMinInterval);
      final SyncResult? resumed = await sync.onAppResumed();
      expect(resumed?.isSuccess, isTrue);
      expect(remote.pullCalls, 3);

      sync.dispose();
      privacy.dispose();
      account.dispose();
    });

    testWidgets(
      'StarNoteApp triggers onAppResumed on AppLifecycleState.resumed and debounces local changes with real timers',
      (WidgetTester tester) async {
        DateTime now = DateTime.utc(2026, 12, 21, 16);
        final UserDatabase db = UserDatabase.inMemory(clock: () => now);
        addTearDown(db.close);

        final _CountingSyncRemote remote = _CountingSyncRemote();
        await remote.inner.push(<SyncRecord>[
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'cloud-site',
            updatedAtMs: now.millisecondsSinceEpoch,
            payload: <String, Object?>{
              'name': 'Cloud Observatory',
              'latitudeDeg': 23.5,
              'longitudeDeg': 120.8,
              'elevationM': 2600.0,
              'timeZoneId': 'Asia/Taipei',
              'timeZoneManual': false,
              'unknownTimeZoneId': null,
              'horizonJson': null,
              'sortOrder': 0,
            },
          ),
        ]);

        final AccountController account = AccountController(
          service: MemoryAccountService(nowUtc: () => now),
          nowUtc: () => now,
        );
        final PrivacyController privacy = PrivacyController(
          preferences: DatabasePreferenceStore(db),
        );
        final _ManualChangeSource localSource = _ManualChangeSource();
        int reloadCount = 0;

        final SyncController sync = SyncController(
          accountController: account,
          privacyController: privacy,
          userDatabase: db,
          remote: remote,
          nowUtc: () => now,
          localChangeSources: <Listenable>[localSource],
          onRemoteDataApplied: () async {
            reloadCount++;
            localSource.ping();
          },
        );
        await account.load();
        await privacy.load();
        await account.signUpWithEmail(
          email: 'lifecycle@example.com',
          password: 'password123',
        );
        await sync.load();

        await tester.pumpWidget(
          buildApp(
            home: const AccountPage(),
            accountController: account,
            privacyController: privacy,
            syncController: sync,
          ),
        );
        await tester.pumpAndSettle();

        expect(remote.pullCalls, 0);

        // Simulate backgrounding and returning to foreground.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(remote.pullCalls, 0);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(remote.pullCalls, 1);
        expect(reloadCount, 1);
        expect(sync.uiStatus, SyncUiStatus.synced);
        expect(sync.hasPendingLocalChangeSync, isFalse);

        // Make a local change and verify real 30s debounce timer.
        now = now.add(const Duration(minutes: 1));
        await DatabaseSiteStore(
          db,
        ).save(SiteBook(sites: <ObservingSite>[_sampleSite(id: 'new-local')]));
        localSource.ping();
        expect(sync.hasPendingLocalChangeSync, isTrue);

        await tester.pump(const Duration(seconds: 29));
        expect(remote.pullCalls, 1);

        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(remote.pullCalls, 2);
        expect(sync.pendingCount, 0);

        sync.dispose();
        privacy.dispose();
        account.dispose();
      },
    );
  });
}

class _GatedSyncRemote implements SyncRemote {
  _GatedSyncRemote(this._gate);

  final Future<void> _gate;
  final MemorySyncRemote _inner = MemorySyncRemote();

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) async {
    await _gate;
    return _inner.pull(limit: limit, cursor: cursor);
  }

  @override
  Future<SyncPushOutcome> push(List<SyncRecord> records) =>
      _inner.push(records);

  @override
  Future<void> uploadThumbnail(SyncThumbnail thumbnail) =>
      _inner.uploadThumbnail(thumbnail);

  @override
  Future<SyncThumbnail?> downloadThumbnail({
    required String entryId,
    required String attachmentId,
  }) => _inner.downloadThumbnail(entryId: entryId, attachmentId: attachmentId);
}

Future<Uint8List> _generateNoisyPng(int width, int height) async {
  final Uint8List pixels = Uint8List(width * height * 4);
  int state = 0x12345678;
  for (int i = 0; i < pixels.length; i += 4) {
    state = (state * 1664525 + 1013904223) & 0xFFFFFFFF;
    pixels[i] = (state >> 24) & 0xFF;
    pixels[i + 1] = (state >> 16) & 0xFF;
    pixels[i + 2] = (state >> 8) & 0xFF;
    pixels[i + 3] = 255;
  }
  final Completer<ui.Image> completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  final ui.Image image = await completer.future;
  try {
    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    return Uint8List.fromList(
      data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } finally {
    image.dispose();
  }
}

/// Minimal valid 1x1 baseline JPEG with an injected EXIF APP1 segment carrying
/// ASCII `Exif\0\0` and a synthetic GPS coordinate string.
Uint8List _minimalJpegWithExif() {
  // Valid 1x1 grayscale/YCbCr baseline JPEG (standard minimal JFIF without APP0).
  const List<int> baseJpeg = <int>[
    0xFF, 0xD8, // SOI
    0xFF, 0xDB, 0x00, 0x43, 0x00, // DQT
    0x03, 0x02, 0x02, 0x03, 0x02, 0x02, 0x03, 0x03,
    0x03, 0x03, 0x04, 0x03, 0x03, 0x04, 0x05, 0x08,
    0x05, 0x05, 0x04, 0x04, 0x05, 0x0A, 0x07, 0x07,
    0x06, 0x08, 0x0C, 0x0A, 0x0C, 0x0C, 0x0B, 0x0A,
    0x0B, 0x0B, 0x0D, 0x0E, 0x12, 0x10, 0x0D, 0x0E,
    0x11, 0x0E, 0x0B, 0x0B, 0x10, 0x16, 0x10, 0x11,
    0x13, 0x14, 0x15, 0x15, 0x15, 0x0C, 0x0F, 0x17,
    0x18, 0x16, 0x14, 0x18, 0x12, 0x14, 0x15, 0x14,
    0xFF,
    0xC0,
    0x00,
    0x0B,
    0x08,
    0x00,
    0x01,
    0x00,
    0x01,
    0x01,
    0x01,
    0x11,
    0x00, // SOF0 1x1
    0xFF, 0xC4, 0x00, 0x14, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x08, // DHT DC
    0xFF, 0xC4, 0x00, 0x14, 0x10, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // DHT AC
    0xFF, 0xDA, 0x00, 0x08, 0x01, 0x01, 0x00, 0x00, 0x3F, 0x00, // SOS
    0x7F, 0x00, // Scan data
    0xFF, 0xD9, // EOI
  ];
  final List<int> exifPayload = <int>[
    ...ascii.encode('Exif'),
    0x00,
    0x00,
    ...ascii.encode('GPS24.181234,121.281567'),
  ];
  final int segLen = exifPayload.length + 2;
  return Uint8List.fromList(<int>[
    0xFF,
    0xD8,
    0xFF,
    0xE1,
    (segLen >> 8) & 0xFF,
    segLen & 0xFF,
    ...exifPayload,
    ...baseJpeg.sublist(2),
  ]);
}

bool _containsAscii(Uint8List bytes, String needle) {
  final List<int> target = ascii.encode(needle);
  if (target.isEmpty || bytes.length < target.length) {
    return false;
  }
  for (int i = 0; i <= bytes.length - target.length; i++) {
    bool match = true;
    for (int j = 0; j < target.length; j++) {
      if (bytes[i + j] != target[j]) {
        match = false;
        break;
      }
    }
    if (match) {
      return true;
    }
  }
  return false;
}

class _PerUserMemorySyncRemote implements SyncRemote {
  _PerUserMemorySyncRemote(this._currentUid);

  final String Function() _currentUid;
  final Map<String, MemorySyncRemote> _byUid = <String, MemorySyncRemote>{};

  MemorySyncRemote _bucket() => bucketFor(_currentUid());

  MemorySyncRemote bucketFor(String uid) =>
      _byUid.putIfAbsent(uid, MemorySyncRemote.new);

  int recordCountFor(String uid) => _byUid[uid]?.storedRecords.length ?? 0;

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) =>
      _bucket().pull(limit: limit, cursor: cursor);

  @override
  Future<SyncPushOutcome> push(List<SyncRecord> records) =>
      _bucket().push(records);

  @override
  Future<void> uploadThumbnail(SyncThumbnail thumbnail) =>
      _bucket().uploadThumbnail(thumbnail);

  @override
  Future<SyncThumbnail?> downloadThumbnail({
    required String entryId,
    required String attachmentId,
  }) =>
      _bucket().downloadThumbnail(entryId: entryId, attachmentId: attachmentId);
}

class _GatedSignOutAccountService extends MemoryAccountService {
  _GatedSignOutAccountService(this._gate, {super.nowUtc});

  final Future<void> _gate;

  @override
  Future<AccountResult<void>> signOut() async {
    await _gate;
    return super.signOut();
  }
}

class _FakeTimer implements Timer {
  _FakeTimer(this.duration, this._callback);

  final Duration duration;
  final void Function() _callback;
  bool _active = true;

  @override
  bool get isActive => _active;

  @override
  int get tick => _active ? 0 : 1;

  @override
  void cancel() {
    _active = false;
  }

  void fire() {
    if (!_active) {
      return;
    }
    _active = false;
    _callback();
  }
}

class _ManualChangeSource extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _CountingSyncRemote implements SyncRemote {
  final MemorySyncRemote inner = MemorySyncRemote();
  int pullCalls = 0;
  int pushCalls = 0;

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) {
    pullCalls++;
    return inner.pull(limit: limit, cursor: cursor);
  }

  @override
  Future<SyncPushOutcome> push(List<SyncRecord> records) {
    pushCalls++;
    return inner.push(records);
  }

  @override
  Future<void> uploadThumbnail(SyncThumbnail thumbnail) =>
      inner.uploadThumbnail(thumbnail);

  @override
  Future<SyncThumbnail?> downloadThumbnail({
    required String entryId,
    required String attachmentId,
  }) => inner.downloadThumbnail(entryId: entryId, attachmentId: attachmentId);
}
