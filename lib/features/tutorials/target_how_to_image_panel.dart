import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/content/tutorial.dart';
import '../../core/content/tutorial_library.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/update/external_link.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'tutorial_detail_page.dart';
import 'tutorial_matcher.dart';
import 'tutorials_controller.dart';
import 'tutorials_page.dart';

/// Compact observatory-ledger panel embedded in [TargetDetailPage] that
/// answers "怎麼拍這個" / "How to photograph this" by linking directly to the
/// matching offline imaging workflow, supporting guides, and tutorial centre.
class TargetHowToImagePanel extends StatefulWidget {
  const TargetHowToImagePanel({
    required this.candidate,
    this.contentReader,
    this.linkOpener,
    super.key,
  });

  final CatalogCandidate candidate;
  final ContentReader? contentReader;
  final ExternalLinkOpener? linkOpener;

  @override
  State<TargetHowToImagePanel> createState() => _TargetHowToImagePanelState();
}

class _TargetHowToImagePanelState extends State<TargetHowToImagePanel> {
  late final TutorialsController _controller = TutorialsController(
    contentReader: widget.contentReader,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openTutorial(String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => TutorialDetailPage(
          tutorialId: id,
          controller: _controller,
          linkOpener: widget.linkOpener,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final ContentLang lang = ContentLang.forLanguageCode(
      Localizations.localeOf(context).languageCode,
    );

    final TargetTutorialSuggestion suggestion = TargetTutorialMatcher.match(
      widget.candidate,
    );
    final String summary = switch (suggestion.kind) {
      TargetImagingKind.m42Workflow => l10n.targetDetailHowToImageM42,
      TargetImagingKind.deepSky => l10n.targetDetailHowToImageDeepSky,
      TargetImagingKind.planetary => l10n.targetDetailHowToImagePlanetary,
      TargetImagingKind.solar => l10n.targetDetailHowToImageSolar,
      TargetImagingKind.starSpectroscopy => l10n.targetDetailHowToImageStar,
    };

    return ValueListenableBuilder<TutorialsState>(
      valueListenable: _controller,
      builder: (BuildContext context, TutorialsState state, Widget? _) {
        final TutorialLibrary? library = state.library;
        final TutorialEntry? primaryEntry = library?.index.byId(
          suggestion.primaryTutorialId,
        );
        final String primaryLabel = primaryEntry != null
            ? l10n.targetDetailOpenTutorialNamed(primaryEntry.title.of(lang))
            : l10n.targetDetailOpenWorkflow;

        final List<TutorialEntry> supportingEntries = <TutorialEntry>[
          if (library != null)
            for (final String id in suggestion.supportingTutorialIds)
              if (library.index.byId(id) case final TutorialEntry entry) entry,
        ];

        return Container(
          key: const ValueKey<String>('target-detail-how-to-image'),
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
                l10n.targetDetailHowToImageHeading,
                style: text.titleSmall?.copyWith(color: p.text),
              ),
              const SizedBox(height: 6),
              Text(
                summary,
                style: text.bodyMedium?.copyWith(color: p.muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton(
                    key: const ValueKey<String>('target-detail-open-workflow'),
                    onPressed: () =>
                        _openTutorial(suggestion.primaryTutorialId),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.accent),
                      foregroundColor: p.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                    ),
                    child: Text(primaryLabel),
                  ),
                  TextButton(
                    key: const ValueKey<String>('target-detail-open-tutorials'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => TutorialsPage(
                          contentReader: widget.contentReader,
                          linkOpener: widget.linkOpener,
                        ),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: p.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                    ),
                    child: Text(l10n.targetDetailOpenTutorials),
                  ),
                ],
              ),
              if (supportingEntries.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Divider(height: AppTheme.hairline, color: p.rule),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final TutorialEntry entry in supportingEntries)
                      TextButton(
                        key: ValueKey<String>(
                          'target-detail-supporting-${entry.id}',
                        ),
                        onPressed: () => _openTutorial(entry.id),
                        style: TextButton.styleFrom(
                          foregroundColor: p.text,
                          side: BorderSide(color: p.rule),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radius,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 34),
                        ),
                        child: Text(entry.title.of(lang)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
