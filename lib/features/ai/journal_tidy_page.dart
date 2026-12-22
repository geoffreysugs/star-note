import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/ai/ai.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'ai_controller.dart';

/// Shown before the first tidy-up: what leaves the device, including the
/// exact message. Pops `true` to send.
class JournalTidyDisclosure extends StatelessWidget {
  const JournalTidyDisclosure({required this.input, super.key});

  final JournalTidyInput input;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.journalTidyDisclosureTitle),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l10n.journalTidyDisclosureBody),
          const SizedBox(height: 12),
          _TextBox(
            key: const ValueKey<String>('journal-tidy-payload'),
            text: input.message,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.journalCancel),
        ),
        TextButton(
          key: const ValueKey<String>('journal-tidy-send'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.journalTidySend),
        ),
      ],
    );
  }
}

/// Requests a tidied note and shows it next to the original. Pops the new
/// text only when the user accepts it.
class JournalTidyPage extends StatefulWidget {
  const JournalTidyPage({
    required this.ai,
    required this.input,
    this.solar = false,
    super.key,
  });

  final AiController ai;
  final JournalTidyInput input;

  /// Solar entries carry the solar safety reminder, outside the note itself.
  final bool solar;

  @override
  State<JournalTidyPage> createState() => _JournalTidyPageState();
}

class _JournalTidyPageState extends State<JournalTidyPage> {
  String? _result;
  ClaudeException? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_request());
  }

  Future<void> _request() async {
    try {
      final String text = await widget.ai.tidyNote(widget.input);
      if (mounted) {
        setState(() => _result = text);
      }
    } on ClaudeException catch (e) {
      if (mounted) {
        setState(() => _error = e);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _error = const ClaudeException(
            ClaudeErrorKind.serverError,
            'Request failed.',
          ),
        );
      }
    }
  }

  String _errorText(AppLocalizations l10n, ClaudeException e) =>
      switch (e.kind) {
        ClaudeErrorKind.missingApiKey => l10n.aiSettingsFeedbackMissingKey,
        ClaudeErrorKind.invalidApiKey => l10n.aiSettingsFeedbackInvalidKey,
        ClaudeErrorKind.quotaExceeded => l10n.aiSettingsFeedbackQuotaExceeded,
        ClaudeErrorKind.rateLimited => l10n.aiSettingsFeedbackRateLimited,
        ClaudeErrorKind.overloaded => l10n.aiSettingsFeedbackOverloaded,
        ClaudeErrorKind.offline => l10n.aiSettingsFeedbackOffline,
        ClaudeErrorKind.timeout => l10n.aiSettingsFeedbackTimeout,
        ClaudeErrorKind.modelUnavailable =>
          l10n.aiSettingsFeedbackModelUnavailable,
        ClaudeErrorKind.invalidRequest ||
        ClaudeErrorKind.serverError ||
        ClaudeErrorKind.cancelled ||
        ClaudeErrorKind.protocolError => l10n.aiSettingsFeedbackServerError,
      };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    final String? result = _result;
    final ClaudeException? error = _error;

    final List<Widget> children;
    if (error != null) {
      children = <Widget>[
        Text(
          _errorText(l10n, error),
          key: const ValueKey<String>('journal-tidy-error'),
          style: text.bodyMedium?.copyWith(color: p.signal),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            key: const ValueKey<String>('journal-tidy-retry'),
            onPressed: () {
              setState(() => _error = null);
              unawaited(_request());
            },
            child: Text(l10n.journalTidyRetry),
          ),
        ),
      ];
    } else if (result == null) {
      children = <Widget>[
        Text(
          l10n.journalTidyWorking,
          style: text.bodyMedium?.copyWith(color: p.muted),
        ),
      ];
    } else {
      final List<String> added = JournalTidy.addedNumbers(
        widget.input.note,
        result,
      );
      Widget column(String heading, String body, String key) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(heading, style: text.labelLarge),
          const SizedBox(height: 6),
          _TextBox(key: ValueKey<String>(key), text: body),
        ],
      );
      final Widget before = column(
        l10n.journalTidyOriginal,
        widget.input.note,
        'journal-tidy-original',
      );
      final Widget after = column(
        l10n.journalTidyResult,
        result,
        'journal-tidy-result',
      );
      children = <Widget>[
        Text(
          l10n.journalTidyReview,
          style: text.bodySmall?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (BuildContext _, BoxConstraints box) => box.maxWidth >= 600
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: before),
                    const SizedBox(width: 16),
                    Expanded(child: after),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[before, const SizedBox(height: 16), after],
                ),
        ),
        if (added.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            l10n.journalTidyNewNumbers(added.join(', ')),
            key: const ValueKey<String>('journal-tidy-numbers'),
            style: text.bodySmall?.copyWith(color: p.signal),
          ),
        ],
        if (widget.solar) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            Localizations.localeOf(context).languageCode == 'zh'
                ? SolarPromptGuard.reminderZhTw
                : SolarPromptGuard.reminderEn,
            style: text.bodySmall?.copyWith(color: p.signal),
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            TextButton(
              key: const ValueKey<String>('journal-tidy-keep'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.journalTidyKeep),
            ),
            FilledButton(
              key: const ValueKey<String>('journal-tidy-accept'),
              onPressed: () => Navigator.of(context).pop(result),
              child: Text(l10n.journalTidyAccept),
            ),
          ],
        ),
      ];
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.journalTidyTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: children,
          ),
        ),
      ),
    );
  }
}

class _TextBox extends StatelessWidget {
  const _TextBox({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: p.text),
      ),
    );
  }
}
