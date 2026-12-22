import 'package:material_ui/material_ui.dart';

import '../../core/content/target_notes.dart';
import '../../core/content/tutorial.dart' show ContentLang;
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/content/target_notes_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';

/// The story of a target, when it has one.
class TargetExtras extends StatelessWidget {
  const TargetExtras({required this.candidate, this.note, super.key});

  final CatalogCandidate candidate;
  final TargetNote? note;

  @override
  Widget build(BuildContext context) {
    final ContentLang lang = contentLangForLocale(
      Localizations.localeOf(context),
    );
    final String? story = note?.story?[lang];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[if (story != null) _Story(story)],
    );
  }
}

class _Story extends StatelessWidget {
  const _Story(this.story);

  final String story;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      key: const ValueKey<String>('target-detail-story'),
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            AppLocalizations.of(context).targetStoryHeading,
            style: text.titleSmall?.copyWith(color: p.text),
          ),
          const SizedBox(height: 4),
          Text(story, style: text.bodyMedium?.copyWith(color: p.text)),
        ],
      ),
    );
  }
}
