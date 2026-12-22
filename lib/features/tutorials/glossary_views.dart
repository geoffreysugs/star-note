import 'package:material_ui/material_ui.dart';

import '../../core/content/glossary.dart';
import '../../core/content/tutorial.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';

/// Makes `term:<id>` links below it tappable, explaining words from
/// [glossary] in a dialog.
class GlossaryScope extends InheritedWidget {
  const GlossaryScope({
    required this.glossary,
    required super.child,
    super.key,
  });

  final Glossary? glossary;

  static Glossary? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlossaryScope>()?.glossary;

  @override
  bool updateShouldNotify(GlossaryScope oldWidget) =>
      glossary != oldWidget.glossary;
}

/// Shows the explanation of [id]; related terms swap the dialog content.
Future<void> showGlossaryTerm(
  BuildContext context,
  Glossary glossary,
  String id,
) async {
  final GlossaryTerm? term = glossary.byId(id);
  if (term == null) return;
  await showDialog<void>(
    context: context,
    builder: (BuildContext _) =>
        _GlossaryDialog(glossary: glossary, initial: term),
  );
}

class _GlossaryDialog extends StatefulWidget {
  const _GlossaryDialog({required this.glossary, required this.initial});

  final Glossary glossary;
  final GlossaryTerm initial;

  @override
  State<_GlossaryDialog> createState() => _GlossaryDialogState();
}

class _GlossaryDialogState extends State<_GlossaryDialog> {
  late GlossaryTerm _term = widget.initial;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      key: ValueKey<String>('glossary-dialog-${_term.id}'),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: GlossaryEntryText(
          term: _term,
          glossary: widget.glossary,
          onRelated: (GlossaryTerm t) => setState(() => _term = t),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.glossaryClose),
        ),
      ],
    );
  }
}

/// Name (in the reading language, then the other), definition and related
/// terms of one entry.
class GlossaryEntryText extends StatelessWidget {
  const GlossaryEntryText({
    required this.term,
    required this.glossary,
    required this.onRelated,
    super.key,
  });

  final GlossaryTerm term;
  final Glossary glossary;
  final ValueChanged<GlossaryTerm> onRelated;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    final ContentLang lang = ContentLang.forLanguageCode(
      Localizations.localeOf(context).languageCode,
    );
    final ContentLang other = lang == ContentLang.en
        ? ContentLang.zhTW
        : ContentLang.en;
    final List<GlossaryTerm> related = <GlossaryTerm>[
      for (final String id in term.related)
        if (glossary.byId(id) case final GlossaryTerm t) t,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          term.term.of(lang),
          style: text.titleMedium?.copyWith(color: p.text),
        ),
        Text(
          term.term.of(other),
          style: text.labelSmall?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 8),
        Text(
          term.definition.of(lang),
          style: text.bodyMedium?.copyWith(color: p.text, height: 1.55),
        ),
        if (related.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                l10n.glossaryRelated,
                style: text.labelSmall?.copyWith(color: p.muted),
              ),
              for (final GlossaryTerm r in related)
                TextButton(
                  key: ValueKey<String>('glossary-related-${term.id}-${r.id}'),
                  onPressed: () => onRelated(r),
                  style: TextButton.styleFrom(
                    foregroundColor: p.accent,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 36),
                  ),
                  child: Text(r.term.of(lang)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
