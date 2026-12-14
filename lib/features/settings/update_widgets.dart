import 'dart:async' show unawaited;

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../core/update/update_checker.dart';
import '../../core/update/update_manifest.dart';
import '../../core/update/update_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'update_controller.dart';

/// Non-intrusive top banner shown on [TonightPage] only when a newer release
/// is available and has not been skipped by the user.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final UpdateController? controller = UpdateScope.maybeOf(context);
    if (controller == null) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        if (!controller.shouldShowBanner) {
          return const SizedBox.shrink();
        }
        final UpdateManifest? latest = controller.result.latest;
        if (latest == null) {
          return const SizedBox.shrink();
        }
        final AppLocalizations l10n = AppLocalizations.of(context);
        final StarNoteTheme sn = StarNoteTheme.of(context);
        final Palette p = sn.palette;
        final TextTheme tt = Theme.of(context).textTheme;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                key: const ValueKey<String>('update-available-banner'),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border.all(color: p.accent),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppTheme.radius),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.updateBannerTitle(
                        controller.currentVersion.displayString,
                        latest.version.displayString,
                      ),
                      style: tt.titleSmall?.copyWith(color: p.accent),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        FilledButton(
                          key: const ValueKey<String>('update-banner-details'),
                          onPressed: () => unawaited(
                            showUpdateDetailsDialog(
                              context,
                              controller: controller,
                              manifest: latest,
                            ),
                          ),
                          child: Text(l10n.updateViewDetails),
                        ),
                        TextButton(
                          key: const ValueKey<String>('update-banner-dismiss'),
                          onPressed: () =>
                              unawaited(controller.dismissCurrentUpdate()),
                          child: Text(l10n.updateBannerDismiss),
                        ),
                      ],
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

/// Opens a modal dialog displaying release notes, the validated external HTTPS
/// download link, and safe actions (open browser or copy link).
Future<void> showUpdateDetailsDialog(
  BuildContext context, {
  required UpdateController controller,
  required UpdateManifest manifest,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _UpdateDetailsDialog(controller: controller, manifest: manifest),
  );
}

class _UpdateDetailsDialog extends StatefulWidget {
  const _UpdateDetailsDialog({
    required this.controller,
    required this.manifest,
  });

  final UpdateController controller;
  final UpdateManifest manifest;

  @override
  State<_UpdateDetailsDialog> createState() => _UpdateDetailsDialogState();
}

class _UpdateDetailsDialogState extends State<_UpdateDetailsDialog> {
  String? _feedback;
  bool _feedbackIsError = false;

  Future<void> _openLink() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await widget.controller.openDownloadLink(
      widget.manifest.downloadUrl,
    );
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() {
        _feedback = l10n.updateOpenLinkFailed;
        _feedbackIsError = true;
      });
    }
  }

  Future<void> _copyLink() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    await Clipboard.setData(
      ClipboardData(text: widget.manifest.downloadUrl.toString()),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _feedback = l10n.updateLinkCopied;
      _feedbackIsError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final Locale locale = Localizations.localeOf(context);
    final String? notes = widget.manifest.notesForLocale(locale);

    return AlertDialog(
      key: const ValueKey<String>('update-details-dialog'),
      title: Text(
        l10n.updateDialogTitle(widget.manifest.version.displayString),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.updateDialogVersionCompare(
                  widget.controller.currentVersion.displayString,
                  widget.manifest.version.displayString,
                ),
                style: sn.figures(size: 12, muted: true),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.updateDialogNotesHeading,
                style: tt.labelLarge?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: p.background,
                  border: Border.all(color: p.rule),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppTheme.radius),
                  ),
                ),
                padding: const EdgeInsets.all(10),
                child: Text(
                  notes ?? l10n.updateDialogNoNotes,
                  style: tt.bodySmall?.copyWith(color: p.text),
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                widget.manifest.downloadUrl.toString(),
                key: const ValueKey<String>('update-dialog-url'),
                style: sn.figures(size: 12, muted: true),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.updateDialogSafetyNote,
                style: tt.bodySmall?.copyWith(color: p.muted),
              ),
              if (_feedback != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  _feedback!,
                  key: const ValueKey<String>('update-dialog-feedback'),
                  style: tt.bodySmall?.copyWith(
                    color: _feedbackIsError ? p.signal : p.accent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('update-dialog-copy'),
          onPressed: () => unawaited(_copyLink()),
          child: Text(l10n.updateCopyLink),
        ),
        FilledButton(
          key: const ValueKey<String>('update-dialog-open'),
          onPressed: () => unawaited(_openLink()),
          child: Text(l10n.updateOpenDownload),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
      ],
    );
  }
}

/// About & version-check ledger section embedded in [DisplayPage].
class AboutUpdateSection extends StatelessWidget {
  const AboutUpdateSection({super.key});

  @override
  Widget build(BuildContext context) {
    final UpdateController? controller = UpdateScope.maybeOf(context);
    if (controller == null) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final AppLocalizations l10n = AppLocalizations.of(context);
        final StarNoteTheme sn = StarNoteTheme.of(context);
        final Palette p = sn.palette;
        final TextTheme tt = Theme.of(context).textTheme;
        final UpdateSettings settings = controller.settings;
        final UpdateCheckResult result = controller.result;
        final UpdateManifest? latest = result.latest;

        final ({String text, Color color}) statusLine = _statusSummary(
          l10n: l10n,
          palette: p,
          isChecking: controller.isChecking,
          result: result,
        );

        return Column(
          key: const ValueKey<String>('about-update-section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.updateSectionHeading,
              style: tt.labelLarge?.copyWith(
                color: p.muted,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 8),
            if (controller.readFailed) ...<Widget>[
              _SmallNotice(
                message: l10n.updateSettingsReadFailed,
                borderColor: p.signal,
              ),
              const SizedBox(height: 8),
            ] else if (controller.saveFailed) ...<Widget>[
              _SmallNotice(
                message: l10n.updateSettingsSaveFailed,
                borderColor: p.signal,
              ),
              const SizedBox(height: 8),
            ],
            Container(
              decoration: BoxDecoration(
                color: p.surface,
                border: Border.all(color: p.rule),
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppTheme.radius),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Version & manual check row
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                l10n.updateCurrentVersionLabel,
                                style: tt.titleSmall,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              controller.currentVersion.fullString,
                              key: const ValueKey<String>(
                                'update-current-version',
                              ),
                              style: sn
                                  .figures(size: 14)
                                  .copyWith(color: p.accent),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          statusLine.text,
                          key: const ValueKey<String>('update-status-text'),
                          style: tt.bodySmall?.copyWith(
                            color: statusLine.color,
                          ),
                        ),
                        if (settings.lastCheckedAt != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            l10n.updateLastChecked(
                              _formatTimestamp(settings.lastCheckedAt!),
                            ),
                            style: sn.figures(size: 12, muted: true),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            OutlinedButton(
                              key: const ValueKey<String>('update-check-now'),
                              onPressed: controller.isChecking
                                  ? null
                                  : () => unawaited(controller.checkNow()),
                              child: Text(l10n.updateCheckNow),
                            ),
                            if (result.hasUpdate && latest != null)
                              FilledButton(
                                key: const ValueKey<String>(
                                  'update-open-details',
                                ),
                                onPressed: () => unawaited(
                                  showUpdateDetailsDialog(
                                    context,
                                    controller: controller,
                                    manifest: latest,
                                  ),
                                ),
                                child: Text(l10n.updateViewDetails),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: p.rule),
                  // Auto-check toggle row
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.updateAutoCheckTitle,
                                style: tt.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.updateAutoCheckDesc,
                                style: tt.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Switch(
                          key: const ValueKey<String>(
                            'update-auto-check-switch',
                          ),
                          value: settings.autoCheckEnabled,
                          onChanged: (bool value) =>
                              unawaited(controller.setAutoCheckEnabled(value)),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: p.rule),
                  // Check URL row
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                l10n.updateUrlLabel,
                                style: tt.titleSmall,
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              key: const ValueKey<String>('update-url-edit'),
                              onPressed: () => unawaited(
                                _showUrlConfigDialog(context, controller),
                              ),
                              child: Text(l10n.updateUrlEdit),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          settings.effectiveCheckUrl ?? l10n.updateUrlNotSet,
                          key: const ValueKey<String>('update-url-value'),
                          style: sn.figures(size: 12, muted: true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static ({String text, Color color}) _statusSummary({
    required AppLocalizations l10n,
    required Palette palette,
    required bool isChecking,
    required UpdateCheckResult result,
  }) {
    if (isChecking) {
      return (text: l10n.updateStatusChecking, color: palette.muted);
    }
    return switch (result.status) {
      UpdateCheckStatus.unconfigured => (
        text: l10n.updateStatusUnconfigured,
        color: palette.muted,
      ),
      UpdateCheckStatus.idle || UpdateCheckStatus.throttled => (
        text: l10n.updateStatusIdle,
        color: palette.muted,
      ),
      UpdateCheckStatus.upToDate => (
        text: l10n.updateStatusUpToDate,
        color: palette.good,
      ),
      UpdateCheckStatus.updateAvailable => (
        text: l10n.updateStatusAvailable(
          result.latest?.version.displayString ?? '',
        ),
        color: palette.accent,
      ),
      UpdateCheckStatus.offlineOrError => (
        text: l10n.updateStatusOffline,
        color: palette.signal,
      ),
    };
  }

  static String _formatTimestamp(DateTime utc) {
    final DateTime local = utc.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}

Future<void> _showUrlConfigDialog(
  BuildContext context,
  UpdateController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _UpdateUrlDialog(controller: controller),
  );
}

class _UpdateUrlDialog extends StatefulWidget {
  const _UpdateUrlDialog({required this.controller});

  final UpdateController controller;

  @override
  State<_UpdateUrlDialog> createState() => _UpdateUrlDialogState();
}

class _UpdateUrlDialogState extends State<_UpdateUrlDialog> {
  late final TextEditingController _textController = TextEditingController(
    text: widget.controller.settings.checkUrl ?? '',
  );
  String? _errorText;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await widget.controller.setCheckUrl(_textController.text);
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() {
        _errorText = l10n.updateUrlInvalid;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _clear() async {
    await widget.controller.setCheckUrl(null);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return AlertDialog(
      key: const ValueKey<String>('update-url-dialog'),
      title: Text(l10n.updateUrlDialogTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                key: const ValueKey<String>('update-url-input'),
                controller: _textController,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: l10n.updateUrlDialogHint,
                  errorText: _errorText,
                  errorMaxLines: 3,
                ),
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() {
                      _errorText = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              Text(
                l10n.updateUrlDialogHelper,
                style: tt.bodySmall?.copyWith(color: p.muted),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('update-url-clear'),
          onPressed: () => unawaited(_clear()),
          child: Text(l10n.updateUrlClear),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('update-url-save'),
          onPressed: () => unawaited(_save()),
          child: Text(l10n.siteSave),
        ),
      ],
    );
  }
}

class _SmallNotice extends StatelessWidget {
  const _SmallNotice({required this.message, required this.borderColor});

  final String message;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: borderColor),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.all(12),
      child: Text(message, style: tt.bodySmall?.copyWith(color: p.text)),
    );
  }
}
