import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/account/account.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'account_controller.dart';

enum _AuthFormMode { signIn, signUp }

/// Optional Star Note account screen: email sign-in / registration / password
/// reset, Google system-browser sign-in, signed-in profile & sign-out, and a
/// calm offline notice when Firebase is not configured.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  static const double _maxColumnWidth = 680;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();

  _AuthFormMode _mode = _AuthFormMode.signIn;
  bool _obscurePassword = true;
  AccountController? _refreshCheckedController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AccountController controller = AccountScope.of(context);
    if (!identical(_refreshCheckedController, controller)) {
      _refreshCheckedController = controller;
      if (controller.isSessionRefreshPending) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          if (controller.isSessionRefreshPending) {
            unawaited(controller.ensureFreshSession());
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail(AccountController controller) async {
    final String email = _emailController.text;
    final String password = _passwordController.text;
    final bool ok;
    if (_mode == _AuthFormMode.signIn) {
      ok = await controller.signInWithEmail(email: email, password: password);
    } else {
      ok = await controller.signUpWithEmail(
        email: email,
        password: password,
        displayName: _displayNameController.text,
      );
    }
    if (ok && mounted) {
      _passwordController.clear();
      setState(() {
        _obscurePassword = true;
      });
    }
  }

  Future<void> _signInWithGoogle(AccountController controller) async {
    final bool ok = await controller.signInWithGoogle();
    if (ok && mounted) {
      _passwordController.clear();
      setState(() {
        _obscurePassword = true;
      });
    }
  }

  Future<void> _openPasswordResetDialog(AccountController controller) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextEditingController resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    try {
      final String? submittedEmail = await showDialog<String>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(l10n.accountResetDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.accountResetDialogBody),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey<String>('account-reset-email-input'),
                controller: resetEmailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.accountEmailLabel,
                  hintText: l10n.accountEmailHint,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.dialogCancel),
            ),
            TextButton(
              key: const ValueKey<String>('account-reset-confirm'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(resetEmailController.text),
              child: Text(l10n.accountResetSendButton),
            ),
          ],
        ),
      );
      if (submittedEmail != null && mounted) {
        await controller.sendPasswordResetEmail(submittedEmail);
      }
    } finally {
      resetEmailController.dispose();
    }
  }

  Future<void> _confirmAndSignOut(AccountController controller) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.accountSignOutDialogTitle),
        content: Text(l10n.accountSignOutDialogBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            key: const ValueKey<String>('account-signout-confirm'),
            style: TextButton.styleFrom(foregroundColor: p.signal),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.accountSignOutConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await controller.signOut();
    }
  }

  String _feedbackText(AppLocalizations l10n, AccountFeedback fb) {
    return switch (fb.kind) {
      AccountFeedbackKind.signedIn => l10n.accountFeedbackSignedIn,
      AccountFeedbackKind.signedUp => l10n.accountFeedbackSignedUp,
      AccountFeedbackKind.signedOut => l10n.accountFeedbackSignedOut,
      AccountFeedbackKind.passwordResetSent => l10n.accountFeedbackResetSent(
        fb.email ?? '',
      ),
      AccountFeedbackKind.error => _errorText(
        l10n,
        fb.error?.code ?? AccountErrorCode.serviceError,
      ),
    };
  }

  String _errorText(AppLocalizations l10n, AccountErrorCode code) {
    return switch (code) {
      AccountErrorCode.notConfigured => l10n.accountErrorNotConfigured,
      AccountErrorCode.invalidEmail => l10n.accountErrorInvalidEmail,
      AccountErrorCode.weakPassword => l10n.accountErrorWeakPassword,
      AccountErrorCode.emailAlreadyInUse => l10n.accountErrorEmailInUse,
      AccountErrorCode.invalidCredentials =>
        l10n.accountErrorInvalidCredentials,
      AccountErrorCode.userDisabled => l10n.accountErrorUserDisabled,
      AccountErrorCode.tooManyRequests => l10n.accountErrorTooManyRequests,
      AccountErrorCode.sessionExpired => l10n.accountErrorSessionExpired,
      AccountErrorCode.networkError => l10n.accountErrorNetwork,
      AccountErrorCode.cancelled => l10n.accountErrorCancelled,
      AccountErrorCode.oauthNotConfigured =>
        l10n.accountErrorOAuthNotConfigured,
      AccountErrorCode.oauthFailed => l10n.accountErrorOAuthFailed,
      AccountErrorCode.storageError => l10n.accountErrorStorage,
      AccountErrorCode.serviceError => l10n.accountErrorService,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AccountController controller = AccountScope.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final bool configured = controller.isConfigured;
        final bool invalidConfig = controller.hasInvalidConfig;
        final AccountUser? user = controller.user;
        final bool busy = controller.isBusy;
        final AccountFeedback? feedback = controller.feedback;

        return Scaffold(
          appBar: AppBar(title: Text(l10n.accountTitle)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AccountPage._maxColumnWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (controller.sessionOnly) ...<Widget>[
                      _NoticePanel(
                        key: const ValueKey<String>(
                          'account-session-only-banner',
                        ),
                        borderColor: p.rule,
                        child: Text(
                          l10n.accountSessionOnlyNotice,
                          style: tt.bodySmall?.copyWith(color: p.text),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (feedback != null) ...<Widget>[
                      _NoticePanel(
                        key: const ValueKey<String>('account-feedback-banner'),
                        borderColor: feedback.isError ? p.signal : p.good,
                        child: Text(
                          _feedbackText(l10n, feedback),
                          style: tt.bodySmall?.copyWith(
                            color: feedback.isError ? p.signal : p.good,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _SectionHeading(label: l10n.accountStatusHeading),
                    const SizedBox(height: 8),
                    if (!configured)
                      _OfflineStatusPanel(
                        key: const ValueKey<String>('account-offline-panel'),
                        invalidConfig: invalidConfig,
                      )
                    else if (user != null) ...<Widget>[
                      _NoticePanel(
                        key: const ValueKey<String>('account-signed-in-status'),
                        borderColor: p.good,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.accountStatusSignedIn,
                              style: tt.bodyMedium?.copyWith(color: p.good),
                            ),
                            if (controller.isSessionRefreshPending) ...<Widget>[
                              const SizedBox(height: 4),
                              Text(
                                l10n.accountOfflineRefreshPending,
                                key: const ValueKey<String>(
                                  'account-offline-refresh-pending',
                                ),
                                style: tt.bodySmall?.copyWith(color: p.muted),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _SectionHeading(label: l10n.accountProfileHeading),
                      const SizedBox(height: 8),
                      _ProfilePanel(user: user),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: <Widget>[
                          OutlinedButton(
                            key: const ValueKey<String>(
                              'account-signout-button',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.signal,
                              side: BorderSide(color: p.signal),
                            ),
                            onPressed: busy
                                ? null
                                : () => _confirmAndSignOut(controller),
                            child: Text(l10n.accountSignOutButton),
                          ),
                        ],
                      ),
                    ] else ...<Widget>[
                      _NoticePanel(
                        key: const ValueKey<String>(
                          'account-signed-out-status',
                        ),
                        borderColor: p.rule,
                        child: Text(
                          l10n.accountStatusSignedOut,
                          style: tt.bodyMedium?.copyWith(color: p.text),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildAuthForm(context, controller, busy: busy),
                    ],
                    const SizedBox(height: 24),
                    _SectionHeading(label: l10n.accountSecurityNoteHeading),
                    const SizedBox(height: 8),
                    _NoticePanel(
                      borderColor: p.rule,
                      child: Text(
                        l10n.accountSecurityNoteBody,
                        style: tt.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuthForm(
    BuildContext context,
    AccountController controller, {
    required bool busy,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool isSignUp = _mode == _AuthFormMode.signUp;

    return Container(
      key: const ValueKey<String>('account-auth-form'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _ModeToggleButton(
                key: const ValueKey<String>('account-mode-signin'),
                label: l10n.accountModeSignIn,
                selected: !isSignUp,
                onTap: busy
                    ? null
                    : () {
                        setState(() {
                          _mode = _AuthFormMode.signIn;
                        });
                        controller.clearFeedback();
                      },
              ),
              _ModeToggleButton(
                key: const ValueKey<String>('account-mode-signup'),
                label: l10n.accountModeSignUp,
                selected: isSignUp,
                onTap: busy
                    ? null
                    : () {
                        setState(() {
                          _mode = _AuthFormMode.signUp;
                        });
                        controller.clearFeedback();
                      },
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey<String>('account-email-input'),
            controller: _emailController,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.accountEmailLabel,
              hintText: l10n.accountEmailHint,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('account-password-input'),
            controller: _passwordController,
            enabled: !busy,
            obscureText: _obscurePassword,
            autocorrect: false,
            textInputAction: isSignUp
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: isSignUp
                ? null
                : (_) {
                    if (!busy) {
                      unawaited(_submitEmail(controller));
                    }
                  },
            decoration: InputDecoration(
              labelText: l10n.accountPasswordLabel,
              hintText: l10n.accountPasswordHint,
              suffixIcon: IconButton(
                key: const ValueKey<String>('account-toggle-password'),
                tooltip: _obscurePassword
                    ? l10n.accountShowPasswordTooltip
                    : l10n.accountHidePasswordTooltip,
                onPressed: busy
                    ? null
                    : () => setState(() {
                        _obscurePassword = !_obscurePassword;
                      }),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: p.muted,
                ),
              ),
            ),
          ),
          if (isSignUp) ...<Widget>[
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('account-display-name-input'),
              controller: _displayNameController,
              enabled: !busy,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!busy) {
                  unawaited(_submitEmail(controller));
                }
              },
              decoration: InputDecoration(
                labelText: l10n.accountDisplayNameLabel,
                hintText: l10n.accountDisplayNameHint,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              FilledButton(
                key: const ValueKey<String>('account-submit-button'),
                onPressed: busy ? null : () => _submitEmail(controller),
                child: Text(
                  isSignUp
                      ? l10n.accountSignUpButton
                      : l10n.accountSignInButton,
                ),
              ),
              if (!isSignUp)
                TextButton(
                  key: const ValueKey<String>('account-forgot-password-button'),
                  onPressed: busy
                      ? null
                      : () => _openPasswordResetDialog(controller),
                  child: Text(l10n.accountForgotPasswordButton),
                ),
            ],
          ),
          if (controller.supportsGoogleSignIn) ...<Widget>[
            const SizedBox(height: 16),
            Divider(height: 1, thickness: 1, color: p.rule),
            const SizedBox(height: 16),
            if (controller.isGoogleSignInPending)
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    l10n.accountGoogleWaiting,
                    key: const ValueKey<String>('account-google-waiting-text'),
                    style: tt.bodySmall?.copyWith(color: p.muted),
                  ),
                  TextButton(
                    key: const ValueKey<String>('account-google-cancel-button'),
                    onPressed: controller.cancelGoogleSignIn,
                    child: Text(l10n.accountGoogleCancelButton),
                  ),
                ],
              )
            else ...<Widget>[
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton(
                    key: const ValueKey<String>('account-google-button'),
                    onPressed: busy
                        ? null
                        : () => _signInWithGoogle(controller),
                    child: Text(l10n.accountGoogleSignInButton),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(l10n.accountGoogleHint, style: tt.bodySmall),
            ],
          ],
        ],
      ),
    );
  }
}

class _OfflineStatusPanel extends StatelessWidget {
  const _OfflineStatusPanel({super.key, required this.invalidConfig});

  final bool invalidConfig;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return _NoticePanel(
      borderColor: invalidConfig ? p.signal : p.rule,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            invalidConfig
                ? l10n.accountStatusInvalidConfigTitle
                : l10n.accountStatusOfflineTitle,
            style: tt.titleSmall?.copyWith(
              color: invalidConfig ? p.signal : p.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            invalidConfig
                ? l10n.accountStatusInvalidConfigBody
                : l10n.accountStatusOfflineBody,
            style: tt.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ProfilePanel extends StatelessWidget {
  const _ProfilePanel({required this.user});

  final AccountUser user;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final String providerLabel = switch (user.provider) {
      AuthProviderKind.google => l10n.accountProviderGoogle,
      AuthProviderKind.password => l10n.accountProviderPassword,
    };

    final List<({String label, String value, String key})> rows =
        <({String label, String value, String key})>[
          (
            label: l10n.accountProfileEmailLabel,
            value: user.email,
            key: 'account-profile-email',
          ),
          if (user.displayName != null && user.displayName!.isNotEmpty)
            (
              label: l10n.accountProfileNameLabel,
              value: user.displayName!,
              key: 'account-profile-name',
            ),
          (
            label: l10n.accountProfileProviderLabel,
            value: providerLabel,
            key: 'account-profile-provider',
          ),
        ];

    return Container(
      key: const ValueKey<String>('account-profile-panel'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.rule),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: _ProfileRow(
                label: rows[i].label,
                value: rows[i].value,
                valueKey: ValueKey<String>(rows[i].key),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: tt.labelMedium?.copyWith(color: p.muted)),
        const SizedBox(height: 2),
        Text(value, key: valueKey, style: tt.bodyMedium),
      ],
    );
  }
}

class _ModeToggleButton extends StatelessWidget {
  const _ModeToggleButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Semantics(
      selected: selected,
      button: true,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: selected ? p.accent : p.rule),
          foregroundColor: selected ? p.accent : p.text,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 36),
        ),
        child: Text(label),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    final Palette p = StarNoteTheme.of(context).palette;
    return Text(
      label,
      style: tt.labelLarge?.copyWith(color: p.muted, letterSpacing: 0.4),
    );
  }
}

class _NoticePanel extends StatelessWidget {
  const _NoticePanel({
    super.key,
    required this.borderColor,
    required this.child,
  });

  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: borderColor),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: child,
    );
  }
}
