import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/content/glossary.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'glossary_views.dart';
import 'tutorials_controller.dart';

/// Searchable list of every glossary term (天文名詞小辭典).
class GlossaryPage extends StatefulWidget {
  const GlossaryPage({required this.controller, super.key});

  final TutorialsController controller;

  @override
  State<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends State<GlossaryPage> {
  late final Future<Glossary> _glossary = widget.controller.loadGlossary();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.glossaryTitle)),
      body: FutureBuilder<Glossary>(
        future: _glossary,
        builder: (BuildContext context, AsyncSnapshot<Glossary> snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                l10n.glossaryLoadFailed,
                style: text.bodyMedium?.copyWith(color: p.signal),
              ),
            );
          }
          final Glossary? glossary = snapshot.data;
          if (glossary == null) return const SizedBox.shrink();
          final List<GlossaryTerm> shown = <GlossaryTerm>[
            for (final GlossaryTerm t in glossary.terms)
              if (t.matches(_query)) t,
          ];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      key: const ValueKey<String>('glossary-search-field'),
                      onChanged: (String v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: l10n.glossarySearchHint,
                        prefixIcon: Icon(
                          Icons.search,
                          size: 18,
                          color: p.muted,
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(
                    child: shown.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              l10n.glossaryEmpty,
                              style: text.bodyMedium?.copyWith(color: p.muted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
                            itemCount: shown.length,
                            separatorBuilder: (BuildContext _, int _) =>
                                Divider(
                                  height: AppTheme.hairline,
                                  color: p.rule,
                                ),
                            itemBuilder: (BuildContext context, int i) =>
                                Padding(
                                  key: ValueKey<String>(
                                    'glossary-row-${shown[i].id}',
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: GlossaryEntryText(
                                    term: shown[i],
                                    glossary: glossary,
                                    onRelated: (GlossaryTerm r) => unawaited(
                                      showGlossaryTerm(context, glossary, r.id),
                                    ),
                                  ),
                                ),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
