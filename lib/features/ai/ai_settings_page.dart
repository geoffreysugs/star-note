import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'ai_controller.dart';

/// Settings screen for managing the user's bring-your-own Claude API key:
/// enter/replace, verify connection, and delete from OS secure storage.
class AiSettingsPage extends StatefulWidget {
  const AiSettingsPage({super.key});

  static const double _maxColumnWidth = 680;

  @override
  State<AiSettingsPage> createState() => _AiSettingsPageState();
}

class _AiSettingsPageState extends State<AiSettingsPage> {
  final TextEditingController _keyController = TextEditingController();
  bool _obscureKey = true;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _save(AiController controller) async {
    final bool saved = await controller.saveApiKey(_keyController.text);
    if (saved && mounted) {
      // Clear the plaintext key from the input box once stored securely.
      _keyController.clear();
      setState(() {
        _obscureKey = true;
      });
    }
  }

  Future<void> _test(AiController controller) async {
    await controller.testConnection(draftApiKey: _keyController.text);
  }

  Future<void> _confirmAndDelete(AiController controller) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.aiSettingsDeleteDialogTitle),
        content: Text(l10n.aiSettingsDeleteDialogBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            key: const ValueKey<String>('ai-settings-delete-confirm'),
            style: TextButton.styleFrom(foregroundColor: p.signal),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.aiSettingsDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await controller.deleteApiKey();
    }
  }

  String _feedbackText(AppLocalizations l10n, AiSettingsFeedback fb) {
    return switch (fb.kind) {
      AiFeedbackKind.saved => l10n.aiSettingsFeedbackSaved,
      AiFeedbackKind.deleted => l10n.aiSettingsFeedbackDeleted,
      AiFeedbackKind.testOk => l10n.aiSettingsFeedbackTestOk(fb.model ?? ''),
      AiFeedbackKind.missingKey => l10n.aiSettingsFeedbackMissingKey,
      AiFeedbackKind.invalidKey => l10n.aiSettingsFeedbackInvalidKey,
      AiFeedbackKind.quotaExceeded => l10n.aiSettingsFeedbackQuotaExceeded,
      AiFeedbackKind.rateLimited =>
        fb.retryAfter != null && fb.retryAfter!.inSeconds > 0
            ? l10n.aiSettingsFeedbackRateLimitedRetry(
                '${fb.retryAfter!.inSeconds}',
              )
            : l10n.aiSettingsFeedbackRateLimited,
      AiFeedbackKind.overloaded => l10n.aiSettingsFeedbackOverloaded,
      AiFeedbackKind.offline => l10n.aiSettingsFeedbackOffline,
      AiFeedbackKind.timeout => l10n.aiSettingsFeedbackTimeout,
      AiFeedbackKind.modelUnavailable =>
        l10n.aiSettingsFeedbackModelUnavailable,
      AiFeedbackKind.serverError => l10n.aiSettingsFeedbackServerError,
      AiFeedbackKind.storageUnavailable => l10n.aiSettingsStatusUnsupported,
      AiFeedbackKind.storageError => l10n.aiSettingsFeedbackStorageError,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AiController controller = AiScope.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final bool supported = controller.isSecureStorageSupported;
        final bool hasKey = controller.hasApiKey;
        final bool busy = controller.isBusy;
        final AiSettingsFeedback? feedback = controller.feedback;

        return Scaffold(
          appBar: AppBar(title: Text(l10n.aiSettingsTitle)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AiSettingsPage._maxColumnWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _SectionHeading(label: l10n.aiSettingsStatusHeading),
                    const SizedBox(height: 8),
                    Container(
                      key: const ValueKey<String>('ai-settings-status-card'),
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border.all(
                          color: !supported
                              ? p.signal
                              : (hasKey ? p.good : p.rule),
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Text(
                        !supported
                            ? l10n.aiSettingsStatusUnsupported
                            : (hasKey
                                  ? l10n.aiSettingsStatusSaved
                                  : l10n.aiSettingsStatusNotSet),
                        key: const ValueKey<String>('ai-settings-status-text'),
                        style: tt.bodyMedium?.copyWith(
                          color: !supported
                              ? p.signal
                              : (hasKey ? p.good : p.text),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionHeading(label: l10n.aiSettingsKeyHeading),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border.all(color: p.rule),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          TextField(
                            key: const ValueKey<String>(
                              'ai-settings-key-input',
                            ),
                            controller: _keyController,
                            enabled: !busy,
                            obscureText: _obscureKey,
                            autocorrect: false,
                            enableSuggestions: false,
                            style: sn.figures(size: 14),
                            decoration: InputDecoration(
                              labelText: l10n.aiSettingsKeyLabel,
                              hintText: l10n.aiSettingsKeyHint,
                              helperText: hasKey
                                  ? l10n.aiSettingsKeyReplaceHint
                                  : null,
                              helperMaxLines: 2,
                              suffixIcon: TextButton(
                                key: const ValueKey<String>(
                                  'ai-settings-toggle-visibility',
                                ),
                                onPressed: () => setState(() {
                                  _obscureKey = !_obscureKey;
                                }),
                                child: Text(
                                  _obscureKey
                                      ? l10n.aiSettingsKeyShow
                                      : l10n.aiSettingsKeyHide,
                                ),
                              ),
                            ),
                            onSubmitted: (_) {
                              if (supported && !busy) {
                                unawaited(_save(controller));
                              }
                            },
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              FilledButton(
                                key: const ValueKey<String>(
                                  'ai-settings-save-button',
                                ),
                                onPressed: supported && !busy
                                    ? () => unawaited(_save(controller))
                                    : null,
                                child: Text(l10n.aiSettingsSaveAction),
                              ),
                              OutlinedButton(
                                key: const ValueKey<String>(
                                  'ai-settings-test-button',
                                ),
                                onPressed: !busy
                                    ? () => unawaited(_test(controller))
                                    : null,
                                child: Text(
                                  controller.isTesting
                                      ? l10n.aiSettingsTestingAction
                                      : l10n.aiSettingsTestAction,
                                ),
                              ),
                              if (hasKey)
                                TextButton(
                                  key: const ValueKey<String>(
                                    'ai-settings-delete-button',
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: p.signal,
                                  ),
                                  onPressed: !busy
                                      ? () => unawaited(
                                          _confirmAndDelete(controller),
                                        )
                                      : null,
                                  child: Text(l10n.aiSettingsDeleteAction),
                                ),
                            ],
                          ),
                          if (feedback != null) ...<Widget>[
                            const SizedBox(height: 12),
                            Container(
                              key: const ValueKey<String>(
                                'ai-settings-feedback-banner',
                              ),
                              decoration: BoxDecoration(
                                color: p.background,
                                border: Border.all(
                                  color: feedback.isError ? p.signal : p.good,
                                ),
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(AppTheme.radius),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Text(
                                _feedbackText(l10n, feedback),
                                style: tt.bodySmall?.copyWith(color: p.text),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionHeading(label: l10n.aiSettingsNotesHeading),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border.all(color: p.rule),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(l10n.aiSettingsNoteStorage, style: tt.bodySmall),
                          Divider(height: 20, thickness: 1, color: p.rule),
                          Text(l10n.aiSettingsNoteBilling, style: tt.bodySmall),
                          Divider(height: 20, thickness: 1, color: p.rule),
                          Text(
                            l10n.aiSettingsNoteGrounding,
                            style: tt.bodySmall,
                          ),
                        ],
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
