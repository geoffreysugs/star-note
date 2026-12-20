import 'dart:async' show unawaited;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ai/ai.dart';
import '../../core/content/tutorial.dart';
import '../../core/content/tutorial_library.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/solar/solar_safety.dart';
import '../../core/update/external_link.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../equipment/equipment_controller.dart';
import '../solar/solar_controller.dart';
import '../tutorials/tutorial_detail_page.dart';
import '../tutorials/tutorials_controller.dart';
import 'ai_controller.dart';
import 'ai_guide_session.dart';
import 'ai_settings_page.dart';

/// Grounded AI observing guide and Q&A screen backed by [TonightPlan] and
/// optional focused [PlannedTarget].
///
/// - When no Claude API key is configured, shows an explanation of how to
///   enable the feature with a direct link to [AiSettingsPage].
/// - Grounds all requests in engine-computed data via [TonightAiContextBuilder].
/// - Cross-checks numeric claims in replies via [AiResponseVerifier] and
///   highlights any discrepancies against engine data.
/// - Renders validated `[Title](tutorial:<id>)` citations as clickable links
///   that open [TutorialDetailPage] directly.
class AiGuidePage extends StatefulWidget {
  const AiGuidePage({
    required this.plan,
    super.key,
    this.focusedTarget,
    this.contentReader,
    this.linkOpener,
    this.session,
  });

  final TonightPlan plan;

  /// Optional target when opened from `TargetDetailPage`.
  final PlannedTarget? focusedTarget;

  /// Optional tutorial content reader override for tests.
  final ContentReader? contentReader;

  /// Optional external link opener passed to [TutorialDetailPage].
  final ExternalLinkOpener? linkOpener;

  /// Optional injected session for tests.
  final AiGuideSession? session;

  static const double _maxColumnWidth = 720;

  @override
  State<AiGuidePage> createState() => _AiGuidePageState();
}

class _AiGuidePageState extends State<AiGuidePage> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  AiGuideSession? _session;
  bool _ownsSession = false;
  TutorialsController? _tutorialsController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session == null) {
      if (widget.session != null) {
        _session = widget.session;
        _ownsSession = false;
      } else {
        final AiController ai = AiScope.of(context);
        _session = AiGuideSession(client: ai.client);
        _ownsSession = true;
      }
      _session!.addListener(_onSessionChanged);
    }
    if (_tutorialsController == null) {
      final ContentReader? reader =
          widget.contentReader ??
          SolarScope.maybeOf(context)?.effectiveContentReader;
      _tutorialsController = TutorialsController(contentReader: reader);
      unawaited(_tutorialsController!.load());
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    if (_ownsSession) {
      _session?.dispose();
    }
    _tutorialsController?.dispose();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (!mounted) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  AiPromptLanguage _promptLanguage(Locale locale) =>
      locale.languageCode.toLowerCase().startsWith('zh')
      ? AiPromptLanguage.zhTw
      : AiPromptLanguage.en;

  SolarSafetyAssessment _solarSafety(EquipmentBook eqBook) {
    final SolarScope? solarScope = SolarScope.maybeOf(context);
    final bool acknowledged =
        solarScope?.controller.value.safetyAcknowledged ?? false;
    return SolarSafetyGate.evaluate(
      safetyAcknowledged: acknowledged,
      profile: eqBook.selected,
    );
  }

  EquipmentBook _equipmentBook() {
    final EquipmentScope? scope = context
        .dependOnInheritedWidgetOfExactType<EquipmentScope>();
    return scope?.equipment.value ?? EquipmentBook();
  }

  Future<void> _sendPrompt(String promptText) async {
    final AiGuideSession? session = _session;
    if (session == null || promptText.trim().isEmpty) {
      return;
    }
    final EquipmentBook eqBook = _equipmentBook();
    final Locale locale = Localizations.localeOf(context);
    final AiPromptLanguage lang = _promptLanguage(locale);
    await session.send(
      promptText: promptText,
      plan: widget.plan,
      language: lang,
      isBeginnerMode: eqBook.experienceLevel == ExperienceLevel.beginner,
      focusedTarget: widget.focusedTarget,
      equipmentProfile: eqBook.selected,
      solarSafety: _solarSafety(eqBook),
      tutorials: _tutorialsController?.value.library,
    );
  }

  Future<void> _submitInput() async {
    final String text = _inputController.text.trim();
    if (text.isEmpty) {
      return;
    }
    _inputController.clear();
    await _sendPrompt(text);
  }

  Future<void> _retryLast() async {
    final AiGuideSession? session = _session;
    if (session == null) {
      return;
    }
    final EquipmentBook eqBook = _equipmentBook();
    final Locale locale = Localizations.localeOf(context);
    await session.retryLast(
      plan: widget.plan,
      language: _promptLanguage(locale),
      isBeginnerMode: eqBook.experienceLevel == ExperienceLevel.beginner,
      focusedTarget: widget.focusedTarget,
      equipmentProfile: eqBook.selected,
      solarSafety: _solarSafety(eqBook),
      tutorials: _tutorialsController?.value.library,
    );
  }

  void _openTutorial(String tutorialId) {
    final TutorialsController? tutorials = _tutorialsController;
    if (tutorials == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => TutorialDetailPage(
          tutorialId: tutorialId,
          controller: tutorials,
          linkOpener: widget.linkOpener,
        ),
      ),
    );
  }

  void _openAiSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => const AiSettingsPage(),
      ),
    );
  }

  String _targetLabel(CatalogCandidate c, Locale locale) {
    final bool isZh = locale.languageCode.toLowerCase().startsWith('zh');
    final String? name = isZh
        ? (c.chineseName ?? c.englishName)
        : (c.englishName ?? c.chineseName);
    if (name == null || name.isEmpty || name == c.designation) {
      return c.designation;
    }
    return '${c.designation} $name';
  }

  String _errorMessage(AppLocalizations l10n, AiGuideError err) =>
      switch (err.kind) {
        ClaudeErrorKind.missingApiKey => l10n.aiSettingsFeedbackMissingKey,
        ClaudeErrorKind.invalidApiKey => l10n.aiSettingsFeedbackInvalidKey,
        ClaudeErrorKind.quotaExceeded => l10n.aiSettingsFeedbackQuotaExceeded,
        ClaudeErrorKind.rateLimited =>
          err.retryAfter != null && err.retryAfter!.inSeconds > 0
              ? l10n.aiSettingsFeedbackRateLimitedRetry(
                  '${err.retryAfter!.inSeconds}',
                )
              : l10n.aiSettingsFeedbackRateLimited,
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
    final Locale locale = Localizations.localeOf(context);
    final AiController ai = AiScope.of(context);
    final EquipmentController? equipment = context
        .dependOnInheritedWidgetOfExactType<EquipmentScope>()
        ?.equipment;
    final AiGuideSession session = _session!;
    final TutorialsController tutorials = _tutorialsController!;

    final Listenable merged = Listenable.merge(<Listenable>[
      ai,
      session,
      tutorials,
      ?equipment,
    ]);

    return ListenableBuilder(
      listenable: merged,
      builder: (BuildContext context, Widget? _) {
        final StarNoteTheme sn = StarNoteTheme.of(context);
        final Palette p = sn.palette;
        final TextTheme tt = Theme.of(context).textTheme;
        final EquipmentBook eqBook = equipment?.value ?? EquipmentBook();
        final String equipmentName =
            eqBook.selected?.name ?? l10n.opticsNakedEye;
        final String title = widget.focusedTarget != null
            ? l10n.aiGuideTargetTitle
            : l10n.aiGuideTitle;

        return Scaffold(
          appBar: AppBar(
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: <Widget>[
              if (ai.hasApiKey && session.turns.isNotEmpty)
                TextButton(
                  key: const ValueKey<String>('ai-guide-clear-button'),
                  onPressed: session.isSending
                      ? null
                      : () => unawaited(session.clear()),
                  child: Text(l10n.aiGuideClearAction),
                ),
            ],
          ),
          body: !ai.hasApiKey
              ? _DisabledKeyNotice(
                  maxColumnWidth: AiGuidePage._maxColumnWidth,
                  onOpenSettings: _openAiSettings,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Grounded context header strip.
                    Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border(bottom: BorderSide(color: p.rule)),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AiGuidePage._maxColumnWidth,
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                widget.plan.site.name,
                                style: tt.labelLarge?.copyWith(color: p.text),
                              ),
                              Text(
                                widget.plan.eveningDate.iso,
                                style: sn.figures(size: 12, muted: true),
                              ),
                              Text(
                                equipmentName,
                                style: tt.bodySmall?.copyWith(color: p.muted),
                              ),
                              if (widget.focusedTarget != null)
                                Text(
                                  _targetLabel(
                                    widget.focusedTarget!.candidate,
                                    locale,
                                  ),
                                  style: tt.labelMedium?.copyWith(
                                    color: p.accent,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Conversation or empty-state starter.
                    Expanded(
                      child: session.turns.isEmpty
                          ? _StarterView(
                              maxColumnWidth: AiGuidePage._maxColumnWidth,
                              focusedTarget: widget.focusedTarget,
                              focusedLabel: widget.focusedTarget == null
                                  ? null
                                  : _targetLabel(
                                      widget.focusedTarget!.candidate,
                                      locale,
                                    ),
                              onGenerateGuide: () {
                                final AiPromptLanguage lang = _promptLanguage(
                                  locale,
                                );
                                final String prompt =
                                    widget.focusedTarget != null
                                    ? TonightAiContextBuilder.targetGuidePrompt(
                                        widget.focusedTarget!,
                                        lang,
                                      )
                                    : TonightAiContextBuilder.tonightGuidePrompt(
                                        lang,
                                      );
                                unawaited(_sendPrompt(prompt));
                              },
                              onAskSuggestion: (String q) =>
                                  unawaited(_sendPrompt(q)),
                            )
                          : ListView.separated(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              itemCount: session.turns.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (BuildContext context, int index) {
                                final AiGuideTurn turn = session.turns[index];
                                return Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: AiGuidePage._maxColumnWidth,
                                    ),
                                    child: _TurnCard(
                                      turn: turn,
                                      tutorialLibrary: tutorials.value.library,
                                      onOpenTutorial: _openTutorial,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),

                    // Error banner when a call fails.
                    if (session.error != null)
                      Container(
                        key: const ValueKey<String>('ai-guide-error-banner'),
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border(
                            top: BorderSide(color: p.signal, width: 1),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AiGuidePage._maxColumnWidth,
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: <Widget>[
                                Text(
                                  _errorMessage(l10n, session.error!),
                                  style: tt.bodySmall?.copyWith(
                                    color: p.signal,
                                  ),
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: <Widget>[
                                    if (session.canRetry)
                                      OutlinedButton(
                                        key: const ValueKey<String>(
                                          'ai-guide-retry-button',
                                        ),
                                        onPressed: () =>
                                            unawaited(_retryLast()),
                                        child: Text(l10n.tonightRetry),
                                      ),
                                    if (session.error!.kind ==
                                            ClaudeErrorKind.invalidApiKey ||
                                        session.error!.kind ==
                                            ClaudeErrorKind.missingApiKey)
                                      TextButton(
                                        onPressed: _openAiSettings,
                                        child: Text(l10n.aiGuideOpenSettings),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Bottom Q&A composer.
                    Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border(top: BorderSide(color: p.rule)),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      child: SafeArea(
                        top: false,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AiGuidePage._maxColumnWidth,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                Expanded(
                                  child: TextField(
                                    key: const ValueKey<String>(
                                      'ai-guide-input',
                                    ),
                                    controller: _inputController,
                                    enabled: !session.isSending,
                                    minLines: 1,
                                    maxLines: 3,
                                    textInputAction: TextInputAction.send,
                                    decoration: InputDecoration(
                                      hintText: l10n.aiGuideInputHint,
                                      isDense: true,
                                    ),
                                    onSubmitted: (_) {
                                      if (!session.isSending) {
                                        unawaited(_submitInput());
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (session.isSending)
                                  OutlinedButton(
                                    key: const ValueKey<String>(
                                      'ai-guide-stop-button',
                                    ),
                                    onPressed: () => unawaited(session.stop()),
                                    child: Text(l10n.aiGuideStopAction),
                                  )
                                else
                                  FilledButton(
                                    key: const ValueKey<String>(
                                      'ai-guide-send-button',
                                    ),
                                    onPressed: () => unawaited(_submitInput()),
                                    child: Text(l10n.aiGuideSendAction),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _DisabledKeyNotice extends StatelessWidget {
  const _DisabledKeyNotice({
    required this.maxColumnWidth,
    required this.onOpenSettings,
  });

  final double maxColumnWidth;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxColumnWidth),
          child: Container(
            key: const ValueKey<String>('ai-guide-disabled-panel'),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border.all(color: p.rule),
              borderRadius: const BorderRadius.all(
                Radius.circular(AppTheme.radius),
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.aiGuideDisabledTitle, style: tt.titleMedium),
                const SizedBox(height: 8),
                Text(
                  l10n.aiGuideDisabledBody,
                  style: tt.bodyMedium?.copyWith(color: p.muted, height: 1.5),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey<String>('ai-guide-open-settings-button'),
                  onPressed: onOpenSettings,
                  child: Text(l10n.aiGuideOpenSettings),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StarterView extends StatelessWidget {
  const _StarterView({
    required this.maxColumnWidth,
    required this.focusedTarget,
    required this.focusedLabel,
    required this.onGenerateGuide,
    required this.onAskSuggestion,
  });

  final double maxColumnWidth;
  final PlannedTarget? focusedTarget;
  final String? focusedLabel;
  final VoidCallback onGenerateGuide;
  final ValueChanged<String> onAskSuggestion;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;

    final List<String> suggestions = focusedTarget != null
        ? <String>[
            l10n.aiGuideSuggestTargetTiming(focusedLabel ?? ''),
            l10n.aiGuideSuggestTargetImaging(focusedLabel ?? ''),
            l10n.aiGuideSuggestConditions,
          ]
        : <String>[
            l10n.aiGuideSuggestOrder,
            l10n.aiGuideSuggestConditions,
            l10n.aiGuideSuggestBeginnerStart,
          ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxColumnWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border.all(color: p.rule),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppTheme.radius),
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      focusedTarget != null
                          ? l10n.aiGuideTargetHeading(focusedLabel ?? '')
                          : l10n.aiGuideIntroHeading,
                      style: tt.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.aiGuideIntroBody,
                      style: tt.bodyMedium?.copyWith(
                        color: p.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      key: const ValueKey<String>('ai-guide-generate-button'),
                      onPressed: onGenerateGuide,
                      child: Text(
                        focusedTarget != null
                            ? l10n.aiGuideGenerateTargetAction
                            : l10n.aiGuideGenerateAction,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.aiGuideSuggestionsHeading,
                style: tt.labelLarge?.copyWith(
                  color: p.muted,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (int i = 0; i < suggestions.length; i++)
                    OutlinedButton(
                      key: ValueKey<String>('ai-guide-suggestion-$i'),
                      onPressed: () => onAskSuggestion(suggestions[i]),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.rule),
                        foregroundColor: p.text,
                      ),
                      child: Text(suggestions[i]),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TurnCard extends StatelessWidget {
  const _TurnCard({
    required this.turn,
    required this.tutorialLibrary,
    required this.onOpenTutorial,
  });

  final AiGuideTurn turn;
  final TutorialLibrary? tutorialLibrary;
  final ValueChanged<String> onOpenTutorial;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool isUser = turn.role == ClaudeRole.user;
    final ContentLang lang = ContentLang.forLanguageCode(
      Localizations.localeOf(context).languageCode,
    );

    final List<TutorialEntry> citedEntries = <TutorialEntry>[
      if (tutorialLibrary != null)
        for (final String id in turn.citedTutorialIds)
          if (tutorialLibrary!.index.byId(id) case final TutorialEntry entry)
            entry,
    ];

    return Container(
      key: ValueKey<String>(
        isUser ? 'ai-guide-user-turn' : 'ai-guide-assistant-turn',
      ),
      decoration: BoxDecoration(
        color: isUser ? p.background : p.surface,
        border: Border.all(color: isUser ? p.rule : p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                isUser ? l10n.aiGuideRoleUser : l10n.aiGuideRoleAssistant,
                style: tt.labelMedium?.copyWith(
                  color: isUser ? p.muted : p.accent,
                  letterSpacing: 0.4,
                ),
              ),
              if (turn.isStreaming) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  l10n.aiGuideStreaming,
                  style: tt.labelSmall?.copyWith(color: p.muted),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          if (isUser)
            Text(turn.text, style: tt.bodyMedium?.copyWith(height: 1.5))
          else if (turn.text.isEmpty && turn.isStreaming)
            Text(
              l10n.aiGuideThinking,
              style: tt.bodySmall?.copyWith(color: p.muted),
            )
          else
            _RichReplyText(
              text: turn.text,
              tutorialIndex: tutorialLibrary?.index,
              onOpenTutorial: onOpenTutorial,
            ),

          if (!isUser && !turn.isStreaming && turn.isIncomplete) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              l10n.aiGuideIncompleteNote,
              key: const ValueKey<String>('ai-guide-incomplete-note'),
              style: tt.bodySmall?.copyWith(color: p.muted),
            ),
          ],

          // Referenced tutorials bar.
          if (!isUser &&
              !turn.isStreaming &&
              citedEntries.isNotEmpty) ...<Widget>[
            Divider(height: 20, thickness: AppTheme.hairline, color: p.rule),
            Text(
              l10n.aiGuideCitedTutorialsHeading,
              style: tt.labelSmall?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (final TutorialEntry entry in citedEntries)
                  OutlinedButton(
                    key: ValueKey<String>('ai-guide-tutorial-${entry.id}'),
                    onPressed: () => onOpenTutorial(entry.id),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.accent),
                      foregroundColor: p.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(entry.title.of(lang)),
                  ),
              ],
            ),
          ],

          // Numeric engine verification notice.
          if (!isUser &&
              !turn.isStreaming &&
              turn.verification.hasDiscrepancies) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              key: const ValueKey<String>('ai-guide-discrepancy-banner'),
              decoration: BoxDecoration(
                color: p.background,
                border: Border.all(color: p.signal),
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppTheme.radius),
                ),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.aiGuideDiscrepancyTitle,
                    style: tt.labelMedium?.copyWith(color: p.signal),
                  ),
                  const SizedBox(height: 4),
                  for (final AiNumericDiscrepancy d
                      in turn.verification.discrepancies)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        d.nearestEngineText != null
                            ? l10n.aiGuideDiscrepancyItem(
                                d.claimedText,
                                d.nearestEngineText!,
                              )
                            : l10n.aiGuideDiscrepancyItemNoNearest(
                                d.claimedText,
                              ),
                        style: sn.figures(size: 12).copyWith(color: p.text),
                      ),
                    ),
                ],
              ),
            ),
          ] else if (!isUser &&
              !turn.isStreaming &&
              turn.verification.checkedCount > 0) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              l10n.aiGuideVerifiedFigures(turn.verification.checkedCount),
              key: const ValueKey<String>('ai-guide-verified-note'),
              style: sn.figures(size: 12, muted: true),
            ),
          ],
        ],
      ),
    );
  }
}

/// Renders assistant reply prose with inline clickable tutorial links and
/// properly disposes [TapGestureRecognizer] instances.
class _RichReplyText extends StatefulWidget {
  const _RichReplyText({
    required this.text,
    required this.tutorialIndex,
    required this.onOpenTutorial,
  });

  final String text;
  final TutorialIndex? tutorialIndex;
  final ValueChanged<String> onOpenTutorial;

  @override
  State<_RichReplyText> createState() => _RichReplyTextState();
}

class _RichReplyTextState extends State<_RichReplyText> {
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  void _clearRecognizers() {
    for (final TapGestureRecognizer r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final List<AiReplySegment> segments = AiTutorialCitationParser.parse(
      widget.text,
      tutorialIndex: widget.tutorialIndex,
    );
    final TextStyle baseStyle =
        tt.bodyMedium?.copyWith(color: p.text, height: 1.55) ??
        TextStyle(color: p.text, height: 1.55);

    final List<InlineSpan> spans = <InlineSpan>[];
    for (final AiReplySegment seg in segments) {
      switch (seg) {
        case AiTextSegment(:final String text):
          spans.add(TextSpan(text: text));
        case AiTutorialLinkSegment(
          :final String label,
          :final String tutorialId,
        ):
          final TapGestureRecognizer tap = TapGestureRecognizer()
            ..onTap = () => widget.onOpenTutorial(tutorialId);
          _recognizers.add(tap);
          spans.add(
            TextSpan(
              text: label,
              style: baseStyle.copyWith(
                color: p.accent,
                decoration: TextDecoration.underline,
                decorationColor: p.accent,
              ),
              recognizer: tap,
            ),
          );
      }
    }

    return SelectableText.rich(TextSpan(style: baseStyle, children: spans));
  }
}
