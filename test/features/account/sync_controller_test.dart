import 'dart:async' show Completer;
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

    test(
      'optional thumbnail toggle persists locally and respects 64 KiB cap',
      () async {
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
        final File smallImg = File(
          '${mediaStore.mediaDirectory.path}${Platform.pathSeparator}small.jpg',
        );
        await smallImg.writeAsBytes(
          Uint8List.fromList(<int>[0xFF, 0xD8, 1, 2]),
        );
        final File largeImg = File(
          '${mediaStore.mediaDirectory.path}${Platform.pathSeparator}large.jpg',
        );
        await largeImg.writeAsBytes(Uint8List(70 * 1024));

        final DatabaseJournalStore journalStore = DatabaseJournalStore(db);
        await journalStore.save(
          _sampleJournalEntry(
            id: 'j-1',
            attachments: <JournalAttachment>[
              JournalAttachment(
                id: 'att-small',
                kind: JournalAttachmentKind.photo,
                localPath: 'journal_media/small.jpg',
              ),
              JournalAttachment(
                id: 'att-large',
                kind: JournalAttachmentKind.photo,
                localPath: 'journal_media/large.jpg',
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
            attachmentId: 'att-small',
          ),
          isNull,
        );

        // Enable thumbnails -> persists locally, uploads small.jpg, skips large.jpg.
        await sync.setSyncPhotoThumbnails(true);
        expect(sync.syncPhotoThumbnails, isTrue);
        final SyncResult? resOn = await sync.syncNow();
        expect(resOn?.thumbnailsUploaded, 1);
        final SyncThumbnail? uploadedSmall = await remote.downloadThumbnail(
          entryId: 'j-1',
          attachmentId: 'att-small',
        );
        expect(uploadedSmall, isNotNull);
        expect(uploadedSmall!.byteLength, 4);
        expect(
          await remote.downloadThumbnail(
            entryId: 'j-1',
            attachmentId: 'att-large',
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

        // Write downloaded thumbnail back safely.
        final String? writtenPath = await thumbStore.writeRemoteThumbnail(
          uploadedSmall,
        );
        expect(writtenPath, 'journal_media/thumb_j-1_att-small.jpg');
        expect(
          await thumbStore.hasLocalThumbnail(
            entryId: 'j-1',
            attachmentId: 'att-small',
          ),
          isTrue,
        );

        reloaded.dispose();
        sync.dispose();
        privacy.dispose();
        account.dispose();
      },
    );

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
