import 'dart:async' show Completer, unawaited;
import 'dart:io' show SocketException;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/account/account_controller.dart';
import 'package:star_note/features/account/account_page.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  Widget buildApp({
    required Widget home,
    required AccountController accountController,
    bool accountsEnabled = true,
    DisplayController? displayController,
    Locale locale = const Locale('en'),
    Key? appKey,
  }) {
    return StarNoteApp(
      key: appKey ?? ValueKey<int>(identityHashCode(accountController)),
      accountsEnabled: accountsEnabled,
      localeController: LocaleController(locale),
      displayController: displayController ?? DisplayController(),
      accountController: accountController,
      home: home,
    );
  }

  group('AccountController', () {
    test('default unconfigured controller loads cleanly offline', () async {
      final AccountController controller = AccountController();
      await controller.load();

      expect(controller.isLoaded, isTrue);
      expect(controller.isConfigured, isFalse);
      expect(controller.isSignedIn, isFalse);
      expect(controller.user, isNull);
      expect(controller.feedback, isNull);
      controller.dispose();
    });

    test('sign-up persists session and restores on fresh controller', () async {
      final AccountSessionStore store = AccountSessionStore(
        secureStorage: MemorySecureStorage(),
        preferences: MemoryPreferenceStore(),
      );
      final MemoryAccountService service = MemoryAccountService(
        sessionStore: store,
      );
      final AccountController first = AccountController(service: service);
      await first.load();

      final bool ok = await first.signUpWithEmail(
        email: 'observer@example.com',
        password: 'password123',
        displayName: 'Galileo',
      );
      expect(ok, isTrue);
      expect(first.isSignedIn, isTrue);
      expect(first.user?.email, 'observer@example.com');
      expect(first.user?.displayName, 'Galileo');
      expect(first.feedback?.kind, AccountFeedbackKind.signedUp);

      final AccountController second = AccountController(service: service);
      await second.load();
      expect(second.isSignedIn, isTrue);
      expect(second.user?.email, 'observer@example.com');

      final bool signedOut = await second.signOut();
      expect(signedOut, isTrue);
      expect(second.isSignedIn, isFalse);
      expect(second.feedback?.kind, AccountFeedbackKind.signedOut);

      first.dispose();
      second.dispose();
    });

    test(
      'ensureFreshSession refreshes expired token and handles revocation',
      () async {
        DateTime now = DateTime.utc(2026, 12, 21, 12);
        final MemoryAccountService service = MemoryAccountService(
          nowUtc: () => now,
        );
        final AccountController controller = AccountController(
          service: service,
          nowUtc: () => now,
        );
        await controller.signUpWithEmail(
          email: 'sync@example.com',
          password: 'password123',
        );
        final String firstToken = controller.session!.idToken;

        // Still fresh.
        final AccountResult<AuthSession> fresh = await controller
            .ensureFreshSession();
        expect(fresh.valueOrNull?.idToken, firstToken);

        // Advance past expiry -> refreshes automatically.
        now = now.add(const Duration(hours: 2));
        final AccountResult<AuthSession> refreshed = await controller
            .ensureFreshSession();
        expect(refreshed.isSuccess, isTrue);
        expect(refreshed.valueOrNull?.idToken, isNot(firstToken));

        // Revoke refresh token and expire again -> clears session.
        service.revokeRefreshToken(controller.session!.refreshToken);
        now = now.add(const Duration(hours: 2));
        final AccountResult<AuthSession> expired = await controller
            .ensureFreshSession();
        expect(expired.errorOrNull?.code, AccountErrorCode.sessionExpired);
        expect(controller.isSignedIn, isFalse);
        expect(
          controller.feedback?.error?.code,
          AccountErrorCode.sessionExpired,
        );

        controller.dispose();
      },
    );
  });

  group('AccountPage', () {
    testWidgets('unconfigured Firebase shows calm offline notice', (
      WidgetTester tester,
    ) async {
      final AccountController controller = AccountController(
        service: MemoryAccountService(isConfigured: false),
        configLoadResult: const FirebaseConfigLoadResult.notConfigured(),
      );
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AccountPage(), accountController: controller),
      );
      await tester.pumpAndSettle();

      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(AccountPage)),
      );
      expect(
        find.byKey(const ValueKey<String>('account-offline-panel')),
        findsOneWidget,
      );
      expect(find.text(l10n.accountStatusOfflineTitle), findsOneWidget);
      expect(find.text(l10n.accountStatusOfflineBody), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('account-auth-form')),
        findsNothing,
      );

      controller.dispose();
    });

    testWidgets('invalid firebase.json shows invalid config notice', (
      WidgetTester tester,
    ) async {
      final AccountController controller = AccountController(
        service: MemoryAccountService(isConfigured: false),
        configLoadResult: const FirebaseConfigLoadResult.invalid(
          'Invalid projectId',
        ),
      );
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AccountPage(), accountController: controller),
      );
      await tester.pumpAndSettle();

      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(AccountPage)),
      );
      expect(find.text(l10n.accountStatusInvalidConfigTitle), findsOneWidget);
      expect(find.text(l10n.accountStatusInvalidConfigBody), findsOneWidget);

      controller.dispose();
    });

    testWidgets('email sign-up, profile display, and sign-out confirmation', (
      WidgetTester tester,
    ) async {
      final MemoryAccountService service = MemoryAccountService(
        supportsGoogleSignIn: false,
      );
      final AccountController controller = AccountController(service: service);
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AccountPage(), accountController: controller),
      );
      await tester.pumpAndSettle();

      // Google button hidden when OAuth client is not configured.
      expect(
        find.byKey(const ValueKey<String>('account-google-button')),
        findsNothing,
      );

      // Switch to sign-up mode.
      await tester.tap(
        find.byKey(const ValueKey<String>('account-mode-signup')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('account-email-input')),
        'messier@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('account-password-input')),
        'secret123',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('account-display-name-input')),
        'Charles Messier',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('account-submit-button')),
      );
      await tester.pumpAndSettle();

      expect(controller.isSignedIn, isTrue);
      expect(
        find.byKey(const ValueKey<String>('account-profile-panel')),
        findsOneWidget,
      );
      expect(find.text('messier@example.com'), findsOneWidget);
      expect(find.text('Charles Messier'), findsOneWidget);

      // Tap sign-out -> cancel keeps signed-in.
      await tester.tap(
        find.byKey(const ValueKey<String>('account-signout-button')),
      );
      await tester.pumpAndSettle();
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(AccountPage)),
      );
      await tester.tap(find.text(l10n.dialogCancel));
      await tester.pumpAndSettle();
      expect(controller.isSignedIn, isTrue);

      // Tap sign-out -> confirm clears session.
      await tester.tap(
        find.byKey(const ValueKey<String>('account-signout-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('account-signout-confirm')),
      );
      await tester.pumpAndSettle();
      expect(controller.isSignedIn, isFalse);
      expect(find.text(l10n.accountFeedbackSignedOut), findsOneWidget);

      controller.dispose();
    });

    testWidgets('email sign-in errors, password reset, and Google sign-in', (
      WidgetTester tester,
    ) async {
      final MemoryAccountService service = MemoryAccountService(
        googleSignInEmail: 'google.observer@example.com',
        googleSignInDisplayName: 'Google Observer',
      );
      service.seedUser(
        email: 'halley@example.com',
        password: 'comet1758',
        displayName: 'Edmond Halley',
      );
      final AccountController controller = AccountController(service: service);
      await controller.load();

      await tester.pumpWidget(
        buildApp(home: const AccountPage(), accountController: controller),
      );
      await tester.pumpAndSettle();

      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(AccountPage)),
      );

      // Wrong password -> error feedback.
      await tester.enterText(
        find.byKey(const ValueKey<String>('account-email-input')),
        'halley@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('account-password-input')),
        'wrongpass',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('account-submit-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.accountErrorInvalidCredentials), findsOneWidget);
      expect(controller.isSignedIn, isFalse);

      // Password reset dialog pre-fills email and sends reset.
      await tester.tap(
        find.byKey(const ValueKey<String>('account-forgot-password-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('account-reset-confirm')),
      );
      await tester.pumpAndSettle();
      expect(service.passwordResetEmailsSent, <String>['halley@example.com']);
      expect(
        find.text(l10n.accountFeedbackResetSent('halley@example.com')),
        findsOneWidget,
      );

      // Google sign-in succeeds and shows Google provider.
      await tester.tap(
        find.byKey(const ValueKey<String>('account-google-button')),
      );
      await tester.pumpAndSettle();
      expect(controller.isSignedIn, isTrue);
      expect(find.text('google.observer@example.com'), findsOneWidget);
      expect(find.text(l10n.accountProviderGoogle), findsOneWidget);

      controller.dispose();
    });

    testWidgets(
      'offline startup keeps signed-in state when token refresh fails with SocketException',
      (WidgetTester tester) async {
        final DateTime nowUtc = DateTime.utc(2026, 12, 21, 15);
        final AccountSessionStore sessionStore = AccountSessionStore(
          secureStorage: MemorySecureStorage(),
          preferences: MemoryPreferenceStore(),
        );
        await sessionStore.save(
          AuthSession(
            user: const AccountUser(
              uid: 'uid-offline',
              email: 'field.observer@example.com',
              displayName: 'Field Observer',
            ),
            idToken: 'expired-id-token',
            refreshToken: 'valid-refresh-token',
            expiresAtUtc: nowUtc.subtract(const Duration(minutes: 30)),
          ),
        );

        final FirebaseAuthClient service = FirebaseAuthClient(
          config: const FirebaseConfig(
            projectId: 'star-note-test',
            webApiKey: 'AIzaSyOfflineTestKey1234',
          ),
          sessionStore: sessionStore,
          transport: const _OfflineAccountTransport(),
          nowUtc: () => nowUtc,
        );
        final AccountController controller = AccountController(
          service: service,
          nowUtc: () => nowUtc,
        );
        await controller.load();

        expect(controller.isSignedIn, isTrue);
        expect(controller.isSessionRefreshPending, isTrue);
        expect(controller.session!.idToken, 'expired-id-token');

        await tester.pumpWidget(
          buildApp(home: const AccountPage(), accountController: controller),
        );
        await tester.pumpAndSettle();

        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(find.byType(AccountPage)),
        );
        expect(
          find.byKey(const ValueKey<String>('account-signed-in-status')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('account-offline-refresh-pending')),
          findsOneWidget,
        );
        expect(find.text(l10n.accountOfflineRefreshPending), findsOneWidget);
        expect(find.text('field.observer@example.com'), findsOneWidget);

        controller.dispose();
      },
    );

    testWidgets(
      'opening AccountPage refreshes expired session in background and clears offline notice',
      (WidgetTester tester) async {
        final DateTime nowUtc = DateTime.utc(2026, 12, 21, 16);
        final AccountSessionStore sessionStore = AccountSessionStore(
          secureStorage: MemorySecureStorage(),
          preferences: MemoryPreferenceStore(),
        );
        await sessionStore.save(
          AuthSession(
            user: const AccountUser(
              uid: 'uid-recover',
              email: 'recover.observer@example.com',
              displayName: 'Recover Observer',
            ),
            idToken: 'expired-id-token',
            refreshToken: 'valid-refresh-token',
            expiresAtUtc: nowUtc.subtract(const Duration(minutes: 30)),
          ),
        );

        final Completer<AccountHttpResponse> secondCall =
            Completer<AccountHttpResponse>();
        final _RecoveringRefreshTransport transport =
            _RecoveringRefreshTransport(secondCall.future);
        final FirebaseAuthClient service = FirebaseAuthClient(
          config: const FirebaseConfig(
            projectId: 'star-note-test',
            webApiKey: 'AIzaSyRecoverTestKey1234',
          ),
          sessionStore: sessionStore,
          transport: transport,
          nowUtc: () => nowUtc,
        );
        final AccountController controller = AccountController(
          service: service,
          nowUtc: () => nowUtc,
        );

        // First refresh during load() fails with SocketException (offline).
        await controller.load();
        expect(transport.callCount, 1);
        expect(controller.isSignedIn, isTrue);
        expect(controller.isSessionRefreshPending, isTrue);
        expect(controller.feedback, isNull);

        // Mount AccountPage: notice is shown while background refresh runs.
        await tester.pumpWidget(
          buildApp(home: const AccountPage(), accountController: controller),
        );
        await tester.pump();

        expect(transport.callCount, 2);
        expect(
          find.byKey(const ValueKey<String>('account-offline-refresh-pending')),
          findsOneWidget,
        );

        // Network returns and refresh succeeds -> notice disappears silently.
        secondCall.complete(
          const AccountHttpResponse(
            statusCode: 200,
            body: '{"id_token":"fresh-id-token","refresh_token":"fresh-refresh-token","expires_in":"3600","user_id":"uid-recover"}',
            headers: <String, String>{},
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.isSignedIn, isTrue);
        expect(controller.isSessionRefreshPending, isFalse);
        expect(controller.session!.idToken, 'fresh-id-token');
        expect(controller.feedback, isNull);
        expect(
          find.byKey(const ValueKey<String>('account-signed-in-status')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('account-offline-refresh-pending')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('account-feedback-banner')),
          findsNothing,
        );

        controller.dispose();
      },
    );

    testWidgets(
      'signing out while background refresh is in flight clears persisted tokens',
      (WidgetTester tester) async {
        final DateTime nowUtc = DateTime.utc(2026, 12, 21, 16, 30);
        final AccountSessionStore sessionStore = AccountSessionStore(
          secureStorage: MemorySecureStorage(),
          preferences: MemoryPreferenceStore(),
        );
        await sessionStore.save(
          AuthSession(
            user: const AccountUser(
              uid: 'uid-signout-race',
              email: 'shared.pc@example.com',
              displayName: 'Shared PC Observer',
            ),
            idToken: 'expired-id-token',
            refreshToken: 'valid-refresh-token',
            expiresAtUtc: nowUtc.subtract(const Duration(minutes: 30)),
          ),
        );

        final Completer<AccountHttpResponse> secondCall =
            Completer<AccountHttpResponse>();
        final _RecoveringRefreshTransport transport =
            _RecoveringRefreshTransport(secondCall.future);
        const FirebaseConfig config = FirebaseConfig(
          projectId: 'star-note-test',
          webApiKey: 'AIzaSyRaceTestKey123456',
        );
        final FirebaseAuthClient service = FirebaseAuthClient(
          config: config,
          sessionStore: sessionStore,
          transport: transport,
          nowUtc: () => nowUtc,
        );
        final AccountController controller = AccountController(
          service: service,
          nowUtc: () => nowUtc,
        );

        // First refresh during load() fails offline.
        await controller.load();
        expect(transport.callCount, 1);
        expect(controller.isSignedIn, isTrue);
        expect(controller.isSessionRefreshPending, isTrue);

        // Mount AccountPage -> triggers background refresh blocked on Completer.
        await tester.pumpWidget(
          buildApp(home: const AccountPage(), accountController: controller),
        );
        await tester.pump();
        expect(transport.callCount, 2);

        // User signs out while background refresh is still in flight.
        final Future<bool> signOutFuture = controller.signOut();
        await tester.pump();
        expect(controller.isBusy, isTrue);

        // Background refresh now responds 200 OK with fresh tokens.
        secondCall.complete(
          const AccountHttpResponse(
            statusCode: 200,
            body: '{"id_token":"fresh-id-token","refresh_token":"fresh-refresh-token","expires_in":"3600","user_id":"uid-signout-race"}',
            headers: <String, String>{},
          ),
        );
        final bool signedOut = await signOutFuture;
        await tester.pumpAndSettle();

        expect(signedOut, isTrue);
        expect(controller.isSignedIn, isFalse);
        expect(controller.isBusy, isFalse);

        // Persisted tokens on disk must be cleared, not overwritten by refresh.
        final AccountResult<AuthSession?> stored = await sessionStore.read();
        expect(stored, isA<AccountSuccess<AuthSession?>>());
        expect((stored as AccountSuccess<AuthSession?>).value, isNull);
        final FirebaseAuthClient restarted = FirebaseAuthClient(
          config: config,
          sessionStore: sessionStore,
          transport: const _OfflineAccountTransport(),
          nowUtc: () => nowUtc,
        );
        final AccountResult<AuthSession?> restored = await restarted
            .restoreSession();
        expect(restored, isA<AccountSuccess<AuthSession?>>());
        expect((restored as AccountSuccess<AuthSession?>).value, isNull);

        controller.dispose();
      },
    );

    test('signing in as another account while refresh is in flight persists the new account', () async {
      final DateTime nowUtc = DateTime.utc(2026, 12, 21, 16, 45);
      final AccountSessionStore sessionStore = AccountSessionStore(
        secureStorage: MemorySecureStorage(),
        preferences: MemoryPreferenceStore(),
      );
      await sessionStore.save(
        AuthSession(
          user: const AccountUser(
            uid: 'uid-account-a',
            email: 'observer.a@example.com',
            displayName: 'Observer A',
          ),
          idToken: 'expired-token-a',
          refreshToken: 'refresh-token-a',
          expiresAtUtc: nowUtc.subtract(const Duration(minutes: 30)),
        ),
      );

      final Completer<AccountHttpResponse> refreshCompleter =
          Completer<AccountHttpResponse>();
      final _ScriptedAccountTransport transport = _ScriptedAccountTransport(
        <Future<AccountHttpResponse> Function(Uri uri)>[
          (_) => Future<AccountHttpResponse>.error(
            const SocketException('offline'),
          ),
          (_) => refreshCompleter.future,
          (_) => Future<AccountHttpResponse>.value(
            const AccountHttpResponse(
              statusCode: 200,
              body: '{"localId":"uid-account-b","email":"observer.b@example.com","displayName":"Observer B","idToken":"token-b","refreshToken":"refresh-b","expiresIn":"3600"}',
              headers: <String, String>{},
            ),
          ),
        ],
      );
      final FirebaseAuthClient service = FirebaseAuthClient(
        config: const FirebaseConfig(
          projectId: 'star-note-test',
          webApiKey: 'AIzaSySwitchTestKey1234',
        ),
        sessionStore: sessionStore,
        transport: transport,
        nowUtc: () => nowUtc,
      );
      final AccountController controller = AccountController(
        service: service,
        nowUtc: () => nowUtc,
      );

      await controller.load();
      expect(controller.user?.uid, 'uid-account-a');

      // Start background refresh for Account A.
      final Future<AccountResult<AuthSession>> refreshFuture = controller
          .ensureFreshSession();

      // While A's refresh is in flight, sign in as Account B.
      final Future<bool> signInFuture = controller.signInWithEmail(
        email: 'observer.b@example.com',
        password: 'password-b-123',
      );

      // Complete Account A's refresh.
      refreshCompleter.complete(
        const AccountHttpResponse(
          statusCode: 200,
          body: '{"id_token":"fresh-token-a","refresh_token":"fresh-refresh-a","expires_in":"3600","user_id":"uid-account-a"}',
          headers: <String, String>{},
        ),
      );

      await refreshFuture;
      final bool signedInB = await signInFuture;
      expect(signedInB, isTrue);
      expect(controller.user?.uid, 'uid-account-b');
      expect(controller.session?.idToken, 'token-b');

      // Disk must also hold Account B, not Account A's late refresh.
      final AccountResult<AuthSession?> stored = await sessionStore.read();
      expect(stored, isA<AccountSuccess<AuthSession?>>());
      final AuthSession? persisted =
          (stored as AccountSuccess<AuthSession?>).value;
      expect(persisted, isNotNull);
      expect(persisted!.user.uid, 'uid-account-b');
      expect(persisted.idToken, 'token-b');

      controller.dispose();
    });

    test(
      'revoked background refresh clears persisted tokens on disk',
      () async {
        final DateTime nowUtc = DateTime.utc(2026, 12, 21, 16, 50);
        final AccountSessionStore sessionStore = AccountSessionStore(
          secureStorage: MemorySecureStorage(),
          preferences: MemoryPreferenceStore(),
        );
        await sessionStore.save(
          AuthSession(
            user: const AccountUser(
              uid: 'uid-revoked',
              email: 'revoked@example.com',
            ),
            idToken: 'expired-id-token',
            refreshToken: 'revoked-refresh-token',
            expiresAtUtc: nowUtc.subtract(const Duration(minutes: 30)),
          ),
        );

        final _ScriptedAccountTransport transport = _ScriptedAccountTransport(
          <Future<AccountHttpResponse> Function(Uri uri)>[
            (_) => Future<AccountHttpResponse>.error(
              const SocketException('offline'),
            ),
            (_) => Future<AccountHttpResponse>.value(
              const AccountHttpResponse(
                statusCode: 400,
                body: '{"error":{"message":"TOKEN_EXPIRED"}}',
                headers: <String, String>{},
              ),
            ),
          ],
        );
        final FirebaseAuthClient service = FirebaseAuthClient(
          config: const FirebaseConfig(
            projectId: 'star-note-test',
            webApiKey: 'AIzaSyRevokeTestKey1234',
          ),
          sessionStore: sessionStore,
          transport: transport,
          nowUtc: () => nowUtc,
        );
        final AccountController controller = AccountController(
          service: service,
          nowUtc: () => nowUtc,
        );

        await controller.load();
        expect(controller.isSignedIn, isTrue);

        final AccountResult<AuthSession> refreshed = await controller
            .ensureFreshSession();
        expect(refreshed, isA<AccountFailure<AuthSession>>());
        expect(controller.isSignedIn, isFalse);
        expect(
          controller.feedback?.error?.code,
          AccountErrorCode.sessionExpired,
        );
        final AccountResult<AuthSession?> stored = await sessionStore.read();
        expect(stored, isA<AccountSuccess<AuthSession?>>());
        expect((stored as AccountSuccess<AuthSession?>).value, isNull);

        controller.dispose();
      },
    );

    testWidgets(
      'Google sign-in shows waiting state and can be cancelled by user',
      (WidgetTester tester) async {
        final FirebaseAuthClient service = FirebaseAuthClient(
          config: const FirebaseConfig(
            projectId: 'star-note-test',
            webApiKey: 'AIzaSyCancelTestKey1234',
            googleOAuthClientId: 'google-client-id.apps.googleusercontent.com',
          ),
          sessionStore: AccountSessionStore(
            secureStorage: MemorySecureStorage(),
            preferences: MemoryPreferenceStore(),
          ),
          googleOAuthFlow: _HangingGoogleOAuthFlow(),
        );
        final AccountController controller = AccountController(
          service: service,
        );
        await controller.load();

        await tester.pumpWidget(
          buildApp(home: const AccountPage(), accountController: controller),
        );
        await tester.pumpAndSettle();

        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(find.byType(AccountPage)),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('account-google-button')),
        );
        await tester.pump();

        expect(controller.isBusy, isTrue);
        expect(controller.isGoogleSignInPending, isTrue);
        expect(
          find.byKey(const ValueKey<String>('account-google-waiting-text')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('account-google-cancel-button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('account-google-button')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('account-google-cancel-button')),
        );
        await tester.pumpAndSettle();

        expect(controller.isBusy, isFalse);
        expect(controller.isGoogleSignInPending, isFalse);
        expect(controller.isSignedIn, isFalse);
        expect(find.text(l10n.accountErrorCancelled), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('account-google-button')),
          findsOneWidget,
        );

        controller.dispose();
      },
    );

    testWidgets('hidden accounts leave no entry in the shell or settings', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final AccountController controller = AccountController();
      addTearDown(controller.dispose);

      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpWidget(
        buildApp(
          home: const DisplayPage(),
          accountController: controller,
          accountsEnabled: kAccountsEnabled,
        ),
      );
      await tester.pumpAndSettle();
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(DisplayPage)),
      );
      expect(
        find.byKey(const ValueKey<String>('display-account-entry')),
        findsNothing,
      );
      expect(find.text(l10n.privacySettingsEntryDescLocal), findsOneWidget);

      await tester.pumpWidget(
        buildApp(
          appKey: const ValueKey<String>('hidden-shell'),
          home: const AppShell(liveNow: false),
          accountController: controller,
          accountsEnabled: kAccountsEnabled,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('shell-rail-account')),
        findsNothing,
      );
      expect(find.text(l10n.accountTitle), findsNothing);
    });

    testWidgets('DisplayPage and AppShell integrate AccountPage navigation', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final MemoryAccountService service = MemoryAccountService();
      service.seedUser(email: 'tycho@example.com', password: 'brahe1572');
      final AccountController controller = AccountController(service: service);
      await controller.signInWithEmail(
        email: 'tycho@example.com',
        password: 'brahe1572',
      );

      await tester.pumpWidget(
        buildApp(home: const DisplayPage(), accountController: controller),
      );
      await tester.pumpAndSettle();

      final Finder entry = find.byKey(
        const ValueKey<String>('display-account-entry'),
      );
      await tester.ensureVisible(entry);
      expect(entry, findsOneWidget);
      expect(find.text('Signed in as tycho@example.com'), findsOneWidget);

      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(AccountPage), findsOneWidget);

      // AppShell wide rail also exposes shell-rail-account.
      await tester.pumpWidget(
        buildApp(
          appKey: const ValueKey<String>('shell-test-app'),
          home: const AppShell(liveNow: false),
          accountController: controller,
        ),
      );
      await tester.pumpAndSettle();
      final Finder railAccount = find.byKey(
        const ValueKey<String>('shell-rail-account'),
      );
      expect(railAccount, findsOneWidget);

      controller.dispose();
    });

    testWidgets('no overflow at 360dp 145% and 1440px in EN and zh-TW', (
      WidgetTester tester,
    ) async {
      final List<({Size size, TextSizeMode textSize, Locale locale})> cases =
          <({Size size, TextSizeMode textSize, Locale locale})>[
            (
              size: const Size(360, 740),
              textSize: TextSizeMode.extraLarge,
              locale: const Locale('en'),
            ),
            (
              size: const Size(360, 740),
              textSize: TextSizeMode.extraLarge,
              locale: const Locale('zh', 'TW'),
            ),
            (
              size: const Size(1440, 900),
              textSize: TextSizeMode.standard,
              locale: const Locale('en'),
            ),
            (
              size: const Size(1440, 900),
              textSize: TextSizeMode.standard,
              locale: const Locale('zh', 'TW'),
            ),
          ];

      for (final ({Size size, TextSizeMode textSize, Locale locale}) c
          in cases) {
        tester.view.physicalSize = c.size;
        tester.view.devicePixelRatio = 1.0;

        final DisplayController display = DisplayController(
          null,
          DisplaySettings(textSize: c.textSize),
        );

        // 1. Offline state
        final AccountController offline = AccountController(
          service: MemoryAccountService(isConfigured: false),
        );
        await offline.load();
        await tester.pumpWidget(
          buildApp(
            home: const AccountPage(),
            accountController: offline,
            displayController: display,
            locale: c.locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 2. Signed-out form (sign-up mode with Google enabled)
        final AccountController signedOut = AccountController(
          service: MemoryAccountService(),
        );
        await signedOut.load();
        await tester.pumpWidget(
          buildApp(
            home: const AccountPage(),
            accountController: signedOut,
            displayController: display,
            locale: c.locale,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('account-mode-signup')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 3. Signed-in profile
        await signedOut.signUpWithEmail(
          email: 'observer.long.address@example.com',
          password: 'password123',
          displayName: 'Observatory Member',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        offline.dispose();
        signedOut.dispose();
        display.dispose();
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('red-light mode emits zero green/blue pixels on AccountPage', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(400, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final DisplayController display = DisplayController(
        null,
        const DisplaySettings(appearance: Appearance.red, redBrightness: 0.8),
      );
      final AccountController controller = AccountController(
        service: MemoryAccountService(),
      );
      await controller.load();

      final GlobalKey boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: buildApp(
            home: const AccountPage(),
            accountController: controller,
            displayController: display,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> verifyZeroGreenBlue() async {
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
          reason: 'Red-light mode must have zero green or blue pixel values.',
        );
      }

      // Check signed-out form.
      await verifyZeroGreenBlue();

      // Check signed-in profile view.
      await controller.signInWithGoogle();
      await tester.pumpAndSettle();
      await verifyZeroGreenBlue();

      controller.dispose();
      display.dispose();
    });
  });
}

class _OfflineAccountTransport implements AccountHttpTransport {
  const _OfflineAccountTransport();

  @override
  Future<AccountHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) {
    return Future<AccountHttpResponse>.error(const SocketException('offline'));
  }
}

class _RecoveringRefreshTransport implements AccountHttpTransport {
  _RecoveringRefreshTransport(this._secondResponse);

  final Future<AccountHttpResponse> _secondResponse;
  int callCount = 0;

  @override
  Future<AccountHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) {
    callCount++;
    if (callCount == 1) {
      return Future<AccountHttpResponse>.error(
        const SocketException('offline'),
      );
    }
    return _secondResponse;
  }
}

class _ScriptedAccountTransport implements AccountHttpTransport {
  _ScriptedAccountTransport(this._handlers);

  final List<Future<AccountHttpResponse> Function(Uri uri)> _handlers;
  int _index = 0;

  @override
  Future<AccountHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) {
    if (_index >= _handlers.length) {
      throw StateError('Unexpected HTTP call #${_index + 1} to $uri');
    }
    return _handlers[_index++](uri);
  }
}

class _HangingGoogleOAuthFlow implements GoogleOAuthFlow {
  @override
  Future<AccountResult<GoogleOAuthTokens>> authenticate({
    required String clientId,
    String? clientSecret,
    Future<void>? cancelSignal,
  }) {
    final Completer<AccountResult<GoogleOAuthTokens>> completer =
        Completer<AccountResult<GoogleOAuthTokens>>();
    if (cancelSignal != null) {
      unawaited(
        cancelSignal.then((_) {
          if (!completer.isCompleted) {
            completer.complete(
              const AccountFailure<GoogleOAuthTokens>(
                AccountError(
                  AccountErrorCode.cancelled,
                  debugCode: 'USER_CANCELLED',
                ),
              ),
            );
          }
        }),
      );
    }
    return completer.future;
  }
}
