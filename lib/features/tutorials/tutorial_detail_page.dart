import 'dart:async' show unawaited;

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../core/content/glossary.dart';
import '../../core/content/tutorial.dart';
import '../../core/content/tutorial_library.dart';
import '../../core/update/external_link.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'glossary_views.dart';
import 'tutorial_markdown.dart';
import 'tutorial_markdown_view.dart';
import 'tutorials_controller.dart';
import 'tutorials_format.dart';

/// Offline reader for a bundled tutorial entry.
///
/// Renders:
/// - Metadata header (category, level, reading time, checked date, software
///   versions, solar-safety warning banner when applicable, prerequisites).
/// - Specialized structured view for [TutorialCategory.workflow] (numbered
///   steps + interactive checklist) and [TutorialCategory.troubleshooting]
///   (live symptom search + stage filter + Symptom/Cause/Fix ledger), with a
///   toggle to view the full Markdown article.
/// - Official external links footer opened safely via [ExternalLinkOpener].
class TutorialDetailPage extends StatefulWidget {
  const TutorialDetailPage({
    required this.tutorialId,
    this.controller,
    this.contentReader,
    this.linkOpener,
    this.imageBuilder,
    super.key,
  });

  final String tutorialId;

  /// Shared controller; created internally when opened directly from another
  /// module (e.g. `TargetDetailPage`).
  final TutorialsController? controller;

  /// Optional custom asset reader used when [controller] is omitted.
  final ContentReader? contentReader;

  /// External browser opener for validated `https://` official links.
  final ExternalLinkOpener? linkOpener;

  /// Optional test hook overriding how asset images are rendered.
  final Widget Function(BuildContext context, String assetPath, String alt)?
  imageBuilder;

  @override
  State<TutorialDetailPage> createState() => _TutorialDetailPageState();
}

class _TutorialDetailPageState extends State<TutorialDetailPage> {
  late final TutorialsController _controller =
      widget.controller ??
      TutorialsController(contentReader: widget.contentReader);
  late final bool _ownsController = widget.controller == null;
  late final ExternalLinkOpener _linkOpener =
      widget.linkOpener ?? const ExternalLinkOpener();

  Future<_LoadedTutorial>? _docFuture;
  ContentLang? _loadedLang;

  /// Whether workflow / troubleshooting entries show their structured view
  /// (`true`) or the raw Markdown article (`false`).
  bool _structuredView = true;

  /// Interactive session checklist state for workflow tutorials.
  final Set<int> _checkedChecklist = <int>{};

  /// Live filter state for troubleshooting tutorials.
  final TextEditingController _troubleQueryController = TextEditingController();
  String _troubleQuery = '';
  String? _selectedStage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Locale locale = Localizations.localeOf(context);
    final ContentLang lang = ContentLang.forLanguageCode(locale.languageCode);
    if (_loadedLang != lang || _docFuture == null) {
      _loadedLang = lang;
      _docFuture = _load(lang);
    }
  }

  @override
  void dispose() {
    _troubleQueryController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  Future<_LoadedTutorial> _load(ContentLang lang) async {
    await _controller.load();
    final TutorialLibrary? lib = _controller.value.library;
    if (lib == null) {
      throw StateError('Tutorial library failed to load');
    }
    final TutorialEntry? entry = lib.index.byId(widget.tutorialId);
    if (entry == null) {
      throw ArgumentError.value(
        widget.tutorialId,
        'tutorialId',
        'not found in tutorial catalogue',
      );
    }
    final String markdown = await _controller.loadDocument(entry.id, lang);
    // Without a glossary the words stay plain text; the article still reads.
    Glossary? glossary;
    try {
      glossary = await _controller.loadGlossary();
    } on Object catch (e) {
      debugPrint('glossary unavailable: $e');
    }
    return _LoadedTutorial(
      glossary: glossary,
      library: lib,
      entry: entry,
      lang: lang,
      markdown: markdown,
    );
  }

  void _openTutorial(String targetId) {
    if (targetId == widget.tutorialId) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => TutorialDetailPage(
          tutorialId: targetId,
          controller: _controller,
          linkOpener: _linkOpener,
          imageBuilder: widget.imageBuilder,
        ),
      ),
    );
  }

  Future<void> _openExternalUrl(Uri url) async {
    final bool opened = await _linkOpener.openHttpsUrl(url);
    if (!opened && mounted) {
      final AppLocalizations l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tutorialsOpenLinkFailed),
          persist: false,
          action: SnackBarAction(
            label: l10n.tutorialsCopyLink,
            onPressed: () => unawaited(_copyUrl(url)),
          ),
        ),
      );
    }
  }

  Future<void> _copyUrl(Uri url) async {
    await Clipboard.setData(ClipboardData(text: url.toString()));
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.tutorialsLinkCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return FutureBuilder<_LoadedTutorial>(
      future: _docFuture,
      builder: (BuildContext context, AsyncSnapshot<_LoadedTutorial> snapshot) {
        final _LoadedTutorial? data = snapshot.data;
        final String appBarTitle = data != null
            ? data.entry.title.of(data.lang)
            : l10n.tutorialsPageTitle;
        final bool hasStructuredMode =
            data != null &&
            (data.entry.category == TutorialCategory.workflow ||
                data.entry.category == TutorialCategory.troubleshooting);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              appBarTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: <Widget>[
              if (hasStructuredMode)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: OutlinedButton(
                    key: const ValueKey<String>('tutorial-view-mode-toggle'),
                    onPressed: () =>
                        setState(() => _structuredView = !_structuredView),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.rule),
                      foregroundColor: p.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      _structuredView
                          ? l10n.tutorialsViewFullText
                          : l10n.tutorialsViewStructured,
                    ),
                  ),
                ),
            ],
          ),
          body: _buildBody(context, snapshot, text, p, l10n),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<_LoadedTutorial> snapshot,
    TextTheme text,
    Palette p,
    AppLocalizations l10n,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2, color: p.accent),
        ),
      );
    }
    if (snapshot.hasError || !snapshot.hasData) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.tutorialsDocLoadFailed,
            style: text.bodyMedium?.copyWith(color: p.signal),
          ),
        ),
      );
    }

    final _LoadedTutorial loaded = snapshot.data!;
    final TutorialEntry entry = loaded.entry;
    final List<TutorialEntry> prereqs = loaded.library.prerequisitesOf(
      entry.id,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _TutorialHeaderLedger(
                entry: entry,
                lang: loaded.lang,
                prerequisites: prereqs,
                onOpenTutorial: _openTutorial,
              ),
              if (entry.solar && entry.id != solarSafetyId) ...<Widget>[
                const SizedBox(height: 14),
                _SolarSafetyCallout(
                  onOpenSafety: () => _openTutorial(solarSafetyId),
                ),
              ],
              const SizedBox(height: 18),
              GlossaryScope(
                glossary: loaded.glossary,
                child: _buildDocumentContent(loaded),
              ),
              if (entry.links.isNotEmpty) ...<Widget>[
                const SizedBox(height: 24),
                _OfficialLinksPanel(
                  links: entry.links,
                  lang: loaded.lang,
                  onOpenUrl: (Uri url) => unawaited(_openExternalUrl(url)),
                  onCopyUrl: (Uri url) => unawaited(_copyUrl(url)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentContent(_LoadedTutorial loaded) {
    final TutorialEntry entry = loaded.entry;
    if (_structuredView && entry.category == TutorialCategory.workflow) {
      final ParsedWorkflow workflow = parseWorkflowDocument(
        loaded.markdown,
        tutorialId: entry.id,
      );
      if (workflow.steps.isNotEmpty) {
        return _WorkflowStructuredView(
          workflow: workflow,
          library: loaded.library,
          lang: loaded.lang,
          checkedItems: _checkedChecklist,
          onToggleChecklist: (int index) => setState(() {
            if (!_checkedChecklist.add(index)) {
              _checkedChecklist.remove(index);
            }
          }),
          onOpenTutorial: _openTutorial,
          onOpenExternalUrl: (Uri u) => unawaited(_openExternalUrl(u)),
          imageBuilder: widget.imageBuilder,
        );
      }
    }

    if (_structuredView && entry.category == TutorialCategory.troubleshooting) {
      final ParsedTroubleshooting troubleshooting =
          parseTroubleshootingDocument(loaded.markdown, tutorialId: entry.id);
      if (troubleshooting.stages.isNotEmpty) {
        return _TroubleshootingStructuredView(
          data: troubleshooting,
          library: loaded.library,
          lang: loaded.lang,
          queryController: _troubleQueryController,
          query: _troubleQuery,
          selectedStage: _selectedStage,
          onQueryChanged: (String v) => setState(() => _troubleQuery = v),
          onStageChanged: (String? stage) =>
              setState(() => _selectedStage = stage),
          onOpenTutorial: _openTutorial,
          onOpenExternalUrl: (Uri u) => unawaited(_openExternalUrl(u)),
        );
      }
    }

    final List<TutorialBlock> blocks = parseTutorialMarkdown(
      loaded.markdown,
      tutorialId: entry.id,
    );
    return TutorialMarkdownView(
      blocks: blocks,
      isSolarTutorial: entry.solar,
      skipH1: true,
      onTutorialLinkTap: _openTutorial,
      onExternalUrlTap: (Uri u) => unawaited(_openExternalUrl(u)),
      imageBuilder: widget.imageBuilder,
    );
  }
}

class _LoadedTutorial {
  const _LoadedTutorial({
    required this.library,
    required this.entry,
    required this.lang,
    required this.markdown,
    this.glossary,
  });

  final TutorialLibrary library;
  final TutorialEntry entry;
  final ContentLang lang;
  final String markdown;
  final Glossary? glossary;
}

class _TutorialHeaderLedger extends StatelessWidget {
  const _TutorialHeaderLedger({
    required this.entry,
    required this.lang,
    required this.prerequisites,
    required this.onOpenTutorial,
  });

  final TutorialEntry entry;
  final ContentLang lang;
  final List<TutorialEntry> prerequisites;
  final TutorialLinkTapCallback onOpenTutorial;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                TutorialsFormat.categoryLabel(entry.category, l10n),
                style: text.labelMedium?.copyWith(color: p.accent),
              ),
              Text(
                TutorialsFormat.levelLabel(entry.level, l10n),
                style: text.labelSmall?.copyWith(color: p.muted),
              ),
              Text(
                l10n.tutorialsEstimatedMinutes(entry.estimatedMinutes),
                style: sn.figures(size: 12, muted: true),
              ),
              Text(
                l10n.tutorialsUpdatedDate(
                  TutorialsFormat.isoDate(entry.updated),
                ),
                style: sn.figures(size: 12, muted: true),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.title.of(lang),
            style: text.headlineSmall?.copyWith(color: p.text),
          ),
          const SizedBox(height: 6),
          Text(
            entry.summary.of(lang),
            style: text.bodyMedium?.copyWith(color: p.muted, height: 1.5),
          ),
          if (entry.software.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Divider(height: AppTheme.hairline, color: p.rule),
            const SizedBox(height: 10),
            Text(
              l10n.tutorialsSoftwareHeading,
              style: text.labelSmall?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (final SoftwareRef ref in entry.software)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: p.rule),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Text(
                      TutorialsFormat.softwareBadge(ref),
                      style: sn.figures(size: 12),
                    ),
                  ),
              ],
            ),
          ],
          if (prerequisites.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Divider(height: AppTheme.hairline, color: p.rule),
            const SizedBox(height: 10),
            Text(
              l10n.tutorialsPrerequisitesHeading,
              style: text.labelSmall?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (final TutorialEntry dep in prerequisites)
                  OutlinedButton(
                    key: ValueKey<String>('tutorial-prereq-${dep.id}'),
                    onPressed: () => onOpenTutorial(dep.id),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: dep.id == solarSafetyId ? p.signal : p.rule,
                      ),
                      foregroundColor: dep.id == solarSafetyId
                          ? p.signal
                          : p.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(dep.title.of(lang)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SolarSafetyCallout extends StatelessWidget {
  const _SolarSafetyCallout({required this.onOpenSafety});

  final VoidCallback onOpenSafety;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey<String>('tutorial-solar-warning-banner'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          left: BorderSide(color: p.signal, width: 3),
          top: BorderSide(color: p.rule),
          right: BorderSide(color: p.rule),
          bottom: BorderSide(color: p.rule),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '☉  ${l10n.tutorialsSolarWarningTitle}',
            style: text.titleSmall?.copyWith(color: p.signal),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.tutorialsSolarWarningBody,
            style: text.bodySmall?.copyWith(color: p.text, height: 1.45),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            key: const ValueKey<String>('tutorial-open-solar-safety'),
            onPressed: onOpenSafety,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: p.signal),
              foregroundColor: p.signal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            child: Text(l10n.tutorialsOpenSolarSafety),
          ),
        ],
      ),
    );
  }
}

class _WorkflowStructuredView extends StatelessWidget {
  const _WorkflowStructuredView({
    required this.workflow,
    required this.library,
    required this.lang,
    required this.checkedItems,
    required this.onToggleChecklist,
    required this.onOpenTutorial,
    required this.onOpenExternalUrl,
    this.imageBuilder,
  });

  final ParsedWorkflow workflow;
  final TutorialLibrary library;
  final ContentLang lang;
  final Set<int> checkedItems;
  final ValueChanged<int> onToggleChecklist;
  final TutorialLinkTapCallback onOpenTutorial;
  final ExternalUrlTapCallback onOpenExternalUrl;
  final Widget Function(BuildContext context, String assetPath, String alt)?
  imageBuilder;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      key: const ValueKey<String>('tutorial-workflow-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (workflow.introBlocks.isNotEmpty) ...<Widget>[
          TutorialMarkdownView(
            blocks: workflow.introBlocks,
            onTutorialLinkTap: onOpenTutorial,
            onExternalUrlTap: onOpenExternalUrl,
            imageBuilder: imageBuilder,
          ),
          const SizedBox(height: 12),
        ],
        Text(
          l10n.tutorialsWorkflowStepsHeading,
          style: text.titleMedium?.copyWith(color: p.text),
        ),
        const SizedBox(height: 10),
        for (final WorkflowStep step in workflow.steps) ...<Widget>[
          _WorkflowStepLedger(
            step: step,
            library: library,
            lang: lang,
            onOpenTutorial: onOpenTutorial,
            onOpenExternalUrl: onOpenExternalUrl,
            imageBuilder: imageBuilder,
          ),
          const SizedBox(height: 12),
        ],
        if (workflow.checklistItems.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            key: const ValueKey<String>('tutorial-workflow-checklist'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border.all(color: p.rule),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        workflow.checklistTitle ??
                            l10n.tutorialsWorkflowChecklistHeading,
                        style: text.titleMedium?.copyWith(color: p.text),
                      ),
                    ),
                    Text(
                      l10n.tutorialsWorkflowChecklistProgress(
                        checkedItems.length,
                        workflow.checklistItems.length,
                      ),
                      style: sn.figures(size: 12, muted: true),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Divider(height: AppTheme.hairline, color: p.rule),
                if (workflow.checklistIntroBlocks.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  TutorialMarkdownView(
                    blocks: workflow.checklistIntroBlocks,
                    onTutorialLinkTap: onOpenTutorial,
                    onExternalUrlTap: onOpenExternalUrl,
                    imageBuilder: imageBuilder,
                  ),
                ],
                for (
                  int i = 0;
                  i < workflow.checklistItems.length;
                  i++
                ) ...<Widget>[
                  InkWell(
                    key: ValueKey<String>('workflow-check-$i'),
                    onTap: () => onToggleChecklist(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Checkbox(
                              value: checkedItems.contains(i),
                              onChanged: (bool? _) => onToggleChecklist(i),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              workflow.checklistItems[i],
                              style: text.bodyMedium?.copyWith(
                                color: checkedItems.contains(i)
                                    ? p.muted
                                    : p.text,
                                decoration: checkedItems.contains(i)
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (i < workflow.checklistItems.length - 1)
                    Divider(height: AppTheme.hairline, color: p.rule),
                ],
                if (workflow.checklistOutroBlocks.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  TutorialMarkdownView(
                    blocks: workflow.checklistOutroBlocks,
                    onTutorialLinkTap: onOpenTutorial,
                    onExternalUrlTap: onOpenExternalUrl,
                    imageBuilder: imageBuilder,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _WorkflowStepLedger extends StatelessWidget {
  const _WorkflowStepLedger({
    required this.step,
    required this.library,
    required this.lang,
    required this.onOpenTutorial,
    required this.onOpenExternalUrl,
    this.imageBuilder,
  });

  final WorkflowStep step;
  final TutorialLibrary library;
  final ContentLang lang;
  final TutorialLinkTapCallback onOpenTutorial;
  final ExternalUrlTapCallback onOpenExternalUrl;
  final Widget Function(BuildContext context, String assetPath, String alt)?
  imageBuilder;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      key: ValueKey<String>('workflow-step-${step.index}'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: p.accent, width: 3),
                bottom: BorderSide(color: p.rule),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  step.index.toString().padLeft(2, '0'),
                  style: sn.figures(size: 15).copyWith(color: p.accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    step.title,
                    style: text.titleMedium?.copyWith(color: p.text),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TutorialMarkdownView(
                  blocks: step.blocks,
                  onTutorialLinkTap: onOpenTutorial,
                  onExternalUrlTap: onOpenExternalUrl,
                  imageBuilder: imageBuilder,
                ),
                if (step.linkedTutorialIds.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Divider(height: AppTheme.hairline, color: p.rule),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        l10n.tutorialsWorkflowRelatedGuides,
                        style: text.labelSmall?.copyWith(color: p.muted),
                      ),
                      for (final String id in step.linkedTutorialIds)
                        if (library.index.byId(id) != null)
                          OutlinedButton(
                            onPressed: () => onOpenTutorial(id),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: p.rule),
                              foregroundColor: p.accent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 30),
                            ),
                            child: Text(library.index.byId(id)!.title.of(lang)),
                          ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TroubleshootingStructuredView extends StatelessWidget {
  const _TroubleshootingStructuredView({
    required this.data,
    required this.library,
    required this.lang,
    required this.queryController,
    required this.query,
    required this.selectedStage,
    required this.onQueryChanged,
    required this.onStageChanged,
    required this.onOpenTutorial,
    required this.onOpenExternalUrl,
  });

  final ParsedTroubleshooting data;
  final TutorialLibrary library;
  final ContentLang lang;
  final TextEditingController queryController;
  final String query;
  final String? selectedStage;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onStageChanged;
  final TutorialLinkTapCallback onOpenTutorial;
  final ExternalUrlTapCallback onOpenExternalUrl;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final String normalizedQuery = query.trim().toLowerCase();
    final List<TroubleshootingStage> visibleStages = <TroubleshootingStage>[];
    for (final TroubleshootingStage stage in data.stages) {
      if (selectedStage != null && stage.title != selectedStage) {
        continue;
      }
      final List<TroubleshootingItem> matching = <TroubleshootingItem>[
        for (final TroubleshootingItem item in stage.items)
          if (item.matchesQuery(normalizedQuery)) item,
      ];
      if (matching.isNotEmpty) {
        visibleStages.add(
          TroubleshootingStage(title: stage.title, items: matching),
        );
      }
    }

    return Column(
      key: const ValueKey<String>('tutorial-troubleshooting-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (data.introBlocks.isNotEmpty) ...<Widget>[
          TutorialMarkdownView(
            blocks: data.introBlocks,
            onTutorialLinkTap: onOpenTutorial,
            onExternalUrlTap: onOpenExternalUrl,
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          key: const ValueKey<String>('troubleshoot-search-field'),
          controller: queryController,
          onChanged: onQueryChanged,
          decoration: InputDecoration(
            hintText: l10n.tutorialsTroubleshootSearchHint,
            prefixIcon: Icon(Icons.search, size: 18, color: p.muted),
            suffixIcon: query.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      queryController.clear();
                      onQueryChanged('');
                    },
                    icon: Icon(Icons.close, size: 18, color: p.muted),
                  )
                : null,
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            _FilterPill(
              label: l10n.tutorialsTroubleshootAllStages,
              selected: selectedStage == null,
              onTap: () => onStageChanged(null),
            ),
            for (final TroubleshootingStage stage in data.stages)
              _FilterPill(
                label: stage.title,
                selected: selectedStage == stage.title,
                onTap: () => onStageChanged(
                  selectedStage == stage.title ? null : stage.title,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (visibleStages.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border.all(color: p.rule),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Text(
              l10n.tutorialsTroubleshootNoMatch,
              style: text.bodyMedium?.copyWith(color: p.muted),
            ),
          )
        else
          for (final TroubleshootingStage stage in visibleStages) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    stage.title,
                    style: text.titleMedium?.copyWith(color: p.text),
                  ),
                  const SizedBox(height: 4),
                  Divider(height: AppTheme.hairline, color: p.rule),
                ],
              ),
            ),
            for (final TroubleshootingItem item in stage.items) ...<Widget>[
              _TroubleshootingCard(
                item: item,
                library: library,
                lang: lang,
                onOpenTutorial: onOpenTutorial,
              ),
              const SizedBox(height: 10),
            ],
          ],
      ],
    );
  }
}

class _TroubleshootingCard extends StatelessWidget {
  const _TroubleshootingCard({
    required this.item,
    required this.library,
    required this.lang,
    required this.onOpenTutorial,
  });

  final TroubleshootingItem item;
  final TutorialLibrary library;
  final ContentLang lang;
  final TutorialLinkTapCallback onOpenTutorial;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(item.symptom, style: text.titleSmall?.copyWith(color: p.text)),
          if (item.cause.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            _LabeledLine(
              label: l10n.tutorialsTroubleshootCause,
              value: item.cause,
            ),
          ],
          if (item.fix.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            _LabeledLine(label: l10n.tutorialsTroubleshootFix, value: item.fix),
          ],
          if (item.linkedTutorialIds.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  l10n.tutorialsTroubleshootSeeAlso,
                  style: text.labelSmall?.copyWith(color: p.muted),
                ),
                for (final String id in item.linkedTutorialIds)
                  if (library.index.byId(id) != null)
                    OutlinedButton(
                      onPressed: () => onOpenTutorial(id),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.rule),
                        foregroundColor: p.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 30),
                      ),
                      child: Text(library.index.byId(id)!.title.of(lang)),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LabeledLine extends StatelessWidget {
  const _LabeledLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: text.labelSmall?.copyWith(color: p.muted, height: 1.55),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: text.bodyMedium?.copyWith(color: p.text, height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _OfficialLinksPanel extends StatelessWidget {
  const _OfficialLinksPanel({
    required this.links,
    required this.lang,
    required this.onOpenUrl,
    required this.onCopyUrl,
  });

  final List<TutorialLink> links;
  final ContentLang lang;
  final ExternalUrlTapCallback onOpenUrl;
  final ExternalUrlTapCallback onCopyUrl;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey<String>('tutorial-official-links'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.tutorialsOfficialLinksHeading,
            style: text.titleSmall?.copyWith(color: p.text),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.tutorialsOfficialLinksNote,
            style: text.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 10),
          Divider(height: AppTheme.hairline, color: p.rule),
          for (int i = 0; i < links.length; i++) ...<Widget>[
            if (i > 0) Divider(height: AppTheme.hairline, color: p.rule),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: InkWell(
                      onTap: () => onOpenUrl(links[i].url),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              links[i].title.of(lang),
                              style: text.bodyMedium?.copyWith(
                                color: p.accent,
                                decoration: TextDecoration.underline,
                                decorationColor: p.accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              links[i].url.toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: sn.figures(size: 11, muted: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.tutorialsCopyLink,
                    onPressed: () => onCopyUrl(links[i].url),
                    icon: Icon(Icons.copy, size: 18, color: p.muted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.accent : p.surface,
          border: Border.all(color: selected ? p.accent : p.rule),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Text(
          label,
          style: text.labelMedium?.copyWith(
            color: selected ? p.background : p.text,
          ),
        ),
      ),
    );
  }
}
