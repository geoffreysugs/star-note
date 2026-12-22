import 'dart:async' show unawaited;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/account/account.dart';
import '../../core/secure/secure_storage.dart';
import '../../core/update/external_link.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'account_controller.dart';

enum _FirebaseFeedback {
  saved,
  deleted,
  invalidProjectId,
  invalidWebApiKey,
  invalidGoogleClient,
  storageError,
  rulesCopied,
  linkFailed;

  bool get isError => switch (this) {
    saved || deleted || rulesCopied => false,
    _ => true,
  };
}

/// Lets users enter their own Firebase project so account sign-in and sync run
/// on their own free quota. Changes take effect the next time the app starts.
class FirebaseSettingsPage extends StatefulWidget {
  const FirebaseSettingsPage({
    required this.store,
    this.linkOpener = const ExternalLinkOpener(),
    super.key,
  });

  /// Bundled copy of the Firestore rules users must publish in their project.
  static const String rulesAsset = 'firebase/firestore.rules';

  static final Uri consoleUrl = Uri.parse(
    'https://console.firebase.google.com/',
  );

  static const double _maxColumnWidth = 680;

  final UserFirebaseConfigStore store;
  final ExternalLinkOpener linkOpener;

  @override
  State<FirebaseSettingsPage> createState() => _FirebaseSettingsPageState();
}

class _FirebaseSettingsPageState extends State<FirebaseSettingsPage> {
  final TextEditingController _projectId = TextEditingController();
  final TextEditingController _webApiKey = TextEditingController();
  final TextEditingController _clientId = TextEditingController();
  final TextEditingController _clientSecret = TextEditingController();

  bool _busy = true;
  bool _obscure = true;
  String? _savedProjectId;

  /// Something is saved but cannot be read back as a valid project.
  bool _savedDamaged = false;
  _FirebaseFeedback? _feedback;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _projectId.dispose();
    _webApiKey.dispose();
    _clientId.dispose();
    _clientSecret.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final FirebaseConfigLoadResult result = await widget.store.load();
    if (!mounted) {
      return;
    }
    setState(() {
      // Only the project ID is shown again; keys stay in secure storage.
      _savedProjectId = result.config?.projectId;
      _projectId.text = _savedProjectId ?? '';
      _savedDamaged = result.status == FirebaseConfigLoadStatus.invalid;
      _busy = false;
    });
  }

  Future<void> _save(AccountController account) async {
    final FirebaseConfig config;
    try {
      config = FirebaseConfig.fromJson(<String, Object?>{
        'projectId': _projectId.text,
        'webApiKey': _webApiKey.text,
        'googleOAuthClientId': _clientId.text,
        'googleOAuthClientSecret': _clientSecret.text,
      });
    } on FormatException {
      setState(() => _feedback = _validationError());
      return;
    }
    await _change(account, _FirebaseFeedback.saved, () async {
      await widget.store.save(config);
      _savedProjectId = config.projectId;
      _savedDamaged = false;
      _projectId.text = config.projectId;
      _clearSecrets();
    });
  }

  /// Names the first field that keeps the entered values from being valid.
  _FirebaseFeedback _validationError() {
    if (!FirebaseConfig.isValidProjectId(_projectId.text)) {
      return _FirebaseFeedback.invalidProjectId;
    }
    if (!FirebaseConfig.isValidWebApiKey(_webApiKey.text)) {
      return _FirebaseFeedback.invalidWebApiKey;
    }
    return _FirebaseFeedback.invalidGoogleClient;
  }

  Future<void> _confirmAndDelete(AccountController account) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.firebaseSettingsDeleteDialogTitle),
        content: Text(l10n.firebaseSettingsDeleteDialogBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            key: const ValueKey<String>('firebase-settings-delete-confirm'),
            style: TextButton.styleFrom(foregroundColor: p.signal),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.firebaseSettingsDeleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await _change(account, _FirebaseFeedback.deleted, () async {
      await widget.store.delete();
      _savedProjectId = null;
      _savedDamaged = false;
      _projectId.clear();
      _clearSecrets();
    });
  }

  /// Runs [write] after signing out: a session from the old project is
  /// meaningless in the new one, and signing out also resets sync cursors so
  /// the new project receives every local record. If signing out fails,
  /// nothing is written and the error is shown.
  Future<void> _change(
    AccountController account,
    _FirebaseFeedback success,
    Future<void> Function() write,
  ) async {
    setState(() {
      _busy = true;
      _feedback = null;
    });
    _FirebaseFeedback outcome = success;
    try {
      if (account.isSignedIn && !await account.signOut()) {
        outcome = _FirebaseFeedback.storageError;
      } else {
        await write();
      }
    } on SecureStorageException {
      outcome = _FirebaseFeedback.storageError;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _feedback = outcome;
      });
    }
  }

  void _clearSecrets() {
    _webApiKey.clear();
    _clientId.clear();
    _clientSecret.clear();
    _obscure = true;
  }

  Future<void> _copyRules() async {
    final String rules = await DefaultAssetBundle.of(context)
        .loadString(FirebaseSettingsPage.rulesAsset);
    await Clipboard.setData(ClipboardData(text: rules));
    if (mounted) {
      setState(() => _feedback = _FirebaseFeedback.rulesCopied);
    }
  }

  Future<void> _openConsole() async {
    final bool opened = await widget.linkOpener.openHttpsUrl(
      FirebaseSettingsPage.consoleUrl,
    );
    if (!opened && mounted) {
      setState(() => _feedback = _FirebaseFeedback.linkFailed);
    }
  }

  String _feedbackText(AppLocalizations l10n, _FirebaseFeedback feedback) {
    return switch (feedback) {
      _FirebaseFeedback.saved => l10n.firebaseSettingsFeedbackSaved,
      _FirebaseFeedback.deleted => l10n.firebaseSettingsFeedbackDeleted,
      _FirebaseFeedback.invalidProjectId =>
        l10n.firebaseSettingsFeedbackInvalidProjectId,
      _FirebaseFeedback.invalidWebApiKey =>
        l10n.firebaseSettingsFeedbackInvalidWebApiKey,
      _FirebaseFeedback.invalidGoogleClient =>
        l10n.firebaseSettingsFeedbackInvalidGoogleClient,
      _FirebaseFeedback.storageError =>
        l10n.firebaseSettingsFeedbackStorageError,
      _FirebaseFeedback.rulesCopied => l10n.firebaseSettingsFeedbackRulesCopied,
      _FirebaseFeedback.linkFailed => l10n.firebaseSettingsFeedbackLinkFailed(
        '${FirebaseSettingsPage.consoleUrl}',
      ),
    };
  }

  Widget _field({
    required String key,
    required TextEditingController controller,
    required String label,
    String? hint,
    bool secret = false,
  }) {
    return TextField(
      key: ValueKey<String>(key),
      controller: controller,
      enabled: !_busy,
      obscureText: secret && _obscure,
      autocorrect: false,
      enableSuggestions: false,
      style: StarNoteTheme.of(context).figures(size: 14),
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AccountController account = AccountScope.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final String? saved = _savedProjectId;
    final _FirebaseFeedback? feedback = _feedback;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.firebaseSettingsTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: FirebaseSettingsPage._maxColumnWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.firebaseSettingsIntro, style: tt.bodyMedium),
                const SizedBox(height: 16),
                Text(
                  _savedDamaged
                      ? l10n.accountStatusInvalidConfigTitle
                      : saved == null
                      ? l10n.firebaseSettingsStatusNotSet
                      : l10n.firebaseSettingsStatusSaved(saved),
                  key: const ValueKey<String>('firebase-settings-status'),
                  style: tt.bodyMedium?.copyWith(
                    color: _savedDamaged
                        ? p.signal
                        : saved == null
                        ? p.muted
                        : p.good,
                  ),
                ),
                const SizedBox(height: 16),
                _Panel(
                  borderColor: p.rule,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _field(
                        key: 'firebase-settings-project-id',
                        controller: _projectId,
                        label: l10n.firebaseSettingsProjectIdLabel,
                        hint: 'star-note-12345',
                      ),
                      const SizedBox(height: 12),
                      _field(
                        key: 'firebase-settings-web-api-key',
                        controller: _webApiKey,
                        label: l10n.firebaseSettingsWebApiKeyLabel,
                        secret: true,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l10n.firebaseSettingsGoogleOptional,
                        style: tt.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      _field(
                        key: 'firebase-settings-client-id',
                        controller: _clientId,
                        label: l10n.firebaseSettingsClientIdLabel,
                      ),
                      const SizedBox(height: 12),
                      _field(
                        key: 'firebase-settings-client-secret',
                        controller: _clientSecret,
                        label: l10n.firebaseSettingsClientSecretLabel,
                        secret: true,
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          FilledButton(
                            key: const ValueKey<String>(
                              'firebase-settings-save',
                            ),
                            onPressed: _busy
                                ? null
                                : () => unawaited(_save(account)),
                            child: Text(l10n.firebaseSettingsSaveAction),
                          ),
                          OutlinedButton(
                            key: const ValueKey<String>(
                              'firebase-settings-toggle-visibility',
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            child: Text(
                              _obscure
                                  ? l10n.aiSettingsKeyShow
                                  : l10n.aiSettingsKeyHide,
                            ),
                          ),
                          if (saved != null || _savedDamaged)
                            TextButton(
                              key: const ValueKey<String>(
                                'firebase-settings-delete',
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: p.signal,
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => unawaited(_confirmAndDelete(account)),
                              child: Text(l10n.firebaseSettingsDeleteAction),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (feedback != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _Panel(
                    key: const ValueKey<String>('firebase-settings-feedback'),
                    borderColor: feedback.isError ? p.signal : p.good,
                    child: Text(
                      _feedbackText(l10n, feedback),
                      style: tt.bodySmall?.copyWith(color: p.text),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  l10n.firebaseSettingsStepsHeading,
                  style: tt.labelLarge?.copyWith(
                    color: p.muted,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(l10n.firebaseSettingsStepsBody, style: tt.bodySmall),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    OutlinedButton(
                      key: const ValueKey<String>('firebase-settings-console'),
                      onPressed: () => unawaited(_openConsole()),
                      child: Text(l10n.firebaseSettingsOpenConsoleAction),
                    ),
                    OutlinedButton(
                      key: const ValueKey<String>(
                        'firebase-settings-copy-rules',
                      ),
                      onPressed: () => unawaited(_copyRules()),
                      child: Text(l10n.firebaseSettingsCopyRulesAction),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(l10n.firebaseSettingsStorageNote, style: tt.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.borderColor, required this.child, super.key});

  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: StarNoteTheme.of(context).palette.surface,
        border: Border.all(color: borderColor),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }
}
