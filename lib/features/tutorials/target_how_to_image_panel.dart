import 'package:material_ui/material_ui.dart';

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
/// matching offline imaging workflow and tutorial centre.
class TargetHowToImagePanel extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final TargetTutorialSuggestion suggestion = TargetTutorialMatcher.match(
      candidate,
    );
    final String summary = switch (suggestion.kind) {
      TargetImagingKind.m42Workflow => l10n.targetDetailHowToImageM42,
      TargetImagingKind.deepSky => l10n.targetDetailHowToImageDeepSky,
      TargetImagingKind.planetary => l10n.targetDetailHowToImagePlanetary,
      TargetImagingKind.starSpectroscopy => l10n.targetDetailHowToImageStar,
    };

    void openTutorial(String id) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => TutorialDetailPage(
            tutorialId: id,
            controller: contentReader == null
                ? null
                : TutorialsController(contentReader: contentReader),
            linkOpener: linkOpener,
          ),
        ),
      );
    }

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
                onPressed: () => openTutorial(suggestion.primaryTutorialId),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: p.accent),
                  foregroundColor: p.accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 34),
                ),
                child: Text(l10n.targetDetailOpenWorkflow),
              ),
              TextButton(
                key: const ValueKey<String>('target-detail-open-tutorials'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) => TutorialsPage(
                      contentReader: contentReader,
                      linkOpener: linkOpener,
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
        ],
      ),
    );
  }
}
