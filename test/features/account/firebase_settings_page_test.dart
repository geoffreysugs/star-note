import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/core/update/external_link.dart';
import 'package:star_note/features/account/account_controller.dart';
import 'package:star_note/features/account/account_page.dart';
import 'package:star_note/features/account/firebase_settings_page.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';

class _FailingWriteStorage extends MemorySecureStorage {
  @override
  Future<void> write(String key, String value) async {
    throw const SecureStorageException(SecureStorageError.unsupported, 'no');
  }
}

class _FailingSignOutService extends MemoryAccountService {
  @override
  Future<AccountResult<void>> signOut() async =>
      const AccountFailure<void>(AccountError(AccountErrorCode.storageError));
}

Finder _key(String name) => find.byKey(ValueKey<String>(name));

void main() {
  const FirebaseConfig config = FirebaseConfig(
    projectId: 'star-note-12345',
    webApiKey: 'test-web-key',
    googleOAuthClientId: 'client.apps.example',
  );

  group('UserFirebaseConfigStore', () {
    test('round-trips, reports its source, and deletes', () async {
      final UserFirebaseConfigStore store = UserFirebaseConfigStore(
        MemorySecureStorage(),
      );
      expect(
        (await store.load()).status,
        FirebaseConfigLoadStatus.notConfigured,
      );

      await store.save(config);
      final FirebaseConfigLoadResult loaded = await store.load();
      expect(loaded.config, config);
      expect(loaded.sourcePath, UserFirebaseConfigStore.sourceName);

      await store.delete();
      expect((await store.load()).isConfigured, isFalse);
    });

    test('damaged value is invalid instead of throwing', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.firebaseUserConfig, '{broken');
      expect(
        (await UserFirebaseConfigStore(storage).load()).status,
        FirebaseConfigLoadStatus.invalid,
      );
    });
  });

  group('FirebaseSettingsPage', () {
    Future<(AccountController, AppLocalizations)> open(
      WidgetTester tester,
      UserFirebaseConfigStore store, {
      AccountService? service,
      Locale locale = const Locale('en'),
      DisplayController? display,
      ExternalLinkOpener linkOpener = const ExternalLinkOpener(),
    }) async {
      final AccountController account = AccountController(
        service: service ?? MemoryAccountService(isConfigured: false),
        userConfigStore: store,
      );
      await account.load();
      addTearDown(account.dispose);
      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(locale),
          displayController: display ?? DisplayController(),
          accountController: account,
          home: FirebaseSettingsPage(store: store, linkOpener: linkOpener),
        ),
      );
      await tester.pumpAndSettle();
      return (
        account,
        AppLocalizations.of(tester.element(find.byType(FirebaseSettingsPage))),
      );
    }

    Future<void> tapKey(WidgetTester tester, String name) async {
      await tester.ensureVisible(_key(name));
      await tester.pumpAndSettle();
      await tester.tap(_key(name));
      await tester.pumpAndSettle();
    }

    testWidgets('account page links here only when a store exists', (
      WidgetTester tester,
    ) async {
      final AccountController account = AccountController(
        userConfigStore: UserFirebaseConfigStore(MemorySecureStorage()),
      );
      addTearDown(account.dispose);
      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          displayController: DisplayController(),
          accountController: account,
          home: const AccountPage(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(_key('account-firebase-settings-button'));
      await tester.pumpAndSettle();
      expect(find.byType(FirebaseSettingsPage), findsOneWidget);
    });

    testWidgets('saves trimmed values and clears the keys from the form', (
      WidgetTester tester,
    ) async {
      final UserFirebaseConfigStore store = UserFirebaseConfigStore(
        MemorySecureStorage(),
      );
      final (_, AppLocalizations l10n) = await open(tester, store);
      await tester.enterText(
        _key('firebase-settings-project-id'),
        ' star-note-12345 ',
      );
      await tester.enterText(
        _key('firebase-settings-web-api-key'),
        'test-web-key',
      );
      await tapKey(tester, 'firebase-settings-save');

      expect((await store.load()).config?.projectId, 'star-note-12345');
      expect(find.text(l10n.firebaseSettingsFeedbackSaved), findsOneWidget);
      expect(find.text('test-web-key'), findsNothing);
    });

    testWidgets('names the invalid field and saves nothing', (
      WidgetTester tester,
    ) async {
      final UserFirebaseConfigStore store = UserFirebaseConfigStore(
        MemorySecureStorage(),
      );
      final (_, AppLocalizations l10n) = await open(tester, store);
      await tester.enterText(_key('firebase-settings-project-id'), 'Bad ID');
      await tapKey(tester, 'firebase-settings-save');
      expect(
        find.text(l10n.firebaseSettingsFeedbackInvalidProjectId),
        findsOneWidget,
      );

      await tester.enterText(
        _key('firebase-settings-project-id'),
        'star-note-12345',
      );
      await tapKey(tester, 'firebase-settings-save');
      expect(
        find.text(l10n.firebaseSettingsFeedbackInvalidWebApiKey),
        findsOneWidget,
      );

      await tester.enterText(_key('firebase-settings-web-api-key'), 'k');
      await tester.enterText(_key('firebase-settings-client-id'), 'a b');
      await tapKey(tester, 'firebase-settings-save');
      expect(
        find.text(l10n.firebaseSettingsFeedbackInvalidGoogleClient),
        findsOneWidget,
      );
      expect((await store.load()).isConfigured, isFalse);
    });

    testWidgets('reports a secure storage failure', (
      WidgetTester tester,
    ) async {
      final (_, AppLocalizations l10n) = await open(
        tester,
        UserFirebaseConfigStore(_FailingWriteStorage()),
      );
      await tester.enterText(
        _key('firebase-settings-project-id'),
        'star-note-12345',
      );
      await tester.enterText(_key('firebase-settings-web-api-key'), 'k');
      await tapKey(tester, 'firebase-settings-save');
      expect(
        find.text(l10n.firebaseSettingsFeedbackStorageError),
        findsOneWidget,
      );
    });

    testWidgets('delete asks first, then signs out and removes the project', (
      WidgetTester tester,
    ) async {
      final MemorySecureStorage storage = MemorySecureStorage();
      final UserFirebaseConfigStore store = UserFirebaseConfigStore(storage);
      await store.save(config);
      final (AccountController account, AppLocalizations l10n) = await open(
        tester,
        store,
        service: MemoryAccountService(
          sessionStore: AccountSessionStore(
            secureStorage: storage,
            preferences: MemoryPreferenceStore(),
          ),
        ),
      );
      await account.signUpWithEmail(
        email: 'observer@example.org',
        password: 'test-password',
      );
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.firebaseSettingsStatusSaved('star-note-12345')),
        findsOneWidget,
      );

      await tapKey(tester, 'firebase-settings-delete');
      expect((await store.load()).isConfigured, isTrue);
      await tapKey(tester, 'firebase-settings-delete-confirm');

      expect((await store.load()).isConfigured, isFalse);
      expect(account.isSignedIn, isFalse);
      expect(find.text(l10n.firebaseSettingsFeedbackDeleted), findsOneWidget);
    });

    testWidgets('keeps the old project when signing out fails', (
      WidgetTester tester,
    ) async {
      final UserFirebaseConfigStore store = UserFirebaseConfigStore(
        MemorySecureStorage(),
      );
      await store.save(config);
      final (AccountController account, AppLocalizations l10n) = await open(
        tester,
        store,
        service: _FailingSignOutService(),
      );
      await account.signUpWithEmail(
        email: 'observer@example.org',
        password: 'test-password',
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        _key('firebase-settings-project-id'),
        'other-project',
      );
      await tester.enterText(_key('firebase-settings-web-api-key'), 'k');
      await tapKey(tester, 'firebase-settings-save');

      expect((await store.load()).config, config);
      expect(
        find.text(l10n.firebaseSettingsFeedbackStorageError),
        findsOneWidget,
      );
    });

    testWidgets('a damaged saved value is reported and can be deleted', (
      WidgetTester tester,
    ) async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.firebaseUserConfig, '{broken');
      final (_, AppLocalizations l10n) = await open(
        tester,
        UserFirebaseConfigStore(storage),
      );
      expect(find.text(l10n.accountStatusInvalidConfigTitle), findsOneWidget);

      await tapKey(tester, 'firebase-settings-delete');
      await tapKey(tester, 'firebase-settings-delete-confirm');
      expect(await storage.read(SecureStorageKeys.firebaseUserConfig), isNull);
      expect(find.text(l10n.firebaseSettingsStatusNotSet), findsOneWidget);
    });

    testWidgets('copies the bundled rules and opens the console', (
      WidgetTester tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      Uri? opened;
      await open(
        tester,
        UserFirebaseConfigStore(MemorySecureStorage()),
        linkOpener: ExternalLinkOpener(
          customLauncher: (Uri uri) async {
            opened = uri;
            return true;
          },
        ),
      );
      await tapKey(tester, 'firebase-settings-copy-rules');
      expect(copied, contains('request.auth.uid == uid'));
      await tapKey(tester, 'firebase-settings-console');
      expect(opened, FirebaseSettingsPage.consoleUrl);
    });

    for (final Locale locale in const <Locale>[
      Locale('en'),
      Locale('zh', 'TW'),
    ]) {
      testWidgets('fits 360dp at 145% text ($locale)', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(360, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final UserFirebaseConfigStore store = UserFirebaseConfigStore(
          MemorySecureStorage(),
        );
        await store.save(config);
        final DisplayController display = DisplayController();
        await display.setTextSize(TextSizeMode.extraLarge);
        await open(tester, store, locale: locale, display: display);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
