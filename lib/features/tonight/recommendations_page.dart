import 'package:material_ui/material_ui.dart';

import '../../core/ai/ai.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/journal/journal_entry.dart';
import '../../core/plan/recommendations.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../ai/ai_controller.dart';
import '../equipment/equipment_controller.dart';
import '../journal/journal_controller.dart';
import 'target_detail_page.dart';
import 'tonight_format.dart';

/// Rule-based personalised target recommendations grounded in the observing
/// journal, with optional AI-written rationales when an API key is set.
class RecommendationsPage extends StatefulWidget {
  const RecommendationsPage({
    required this.plan,
    this.aiService = const RecommendationAiService(),
    this.journalEntriesOverride,
    super.key,
  });

  final TonightPlan plan;
  final RecommendationAiService aiService;

  /// Optional override for deterministic widget tests.
  final List<JournalEntry>? journalEntriesOverride;

  @override
  State<RecommendationsPage> createState() => _RecommendationsPageState();
}

class _RecommendationsPageState extends State<RecommendationsPage> {
  bool _excludeObserved = false;
  final Set<TargetCategory> _preferredCategories = <TargetCategory>{};
  Map<String, String> _aiRationales = const <String, String>{};
  bool _generatingAi = false;
  bool _aiError = false;
  int _aiGenerationToken = 0;

  List<JournalEntry> _readJournalEntries(BuildContext context) {
    final List<JournalEntry>? override = widget.journalEntriesOverride;
    if (override != null) {
      return override;
    }
    return JournalScope.maybeOf(context)?.entries ?? const <JournalEntry>[];
  }

  List<TargetRecommendation> _compute(List<JournalEntry> entries) {
    final List<TargetRecommendation> base = TargetRecommender.recommend(
      plan: widget.plan,
      journalEntries: entries,
      preferences: RecommendationPreferences(
        preferredCategories: _preferredCategories,
        excludeObserved: _excludeObserved,
        maxCount: 8,
      ),
    );
    if (_aiRationales.isEmpty) {
      return base;
    }
    return <TargetRecommendation>[
      for (final TargetRecommendation r in base)
        r.copyWithAiRationale(_aiRationales[r.target.candidate.id]),
    ];
  }

  void _toggleCategory(TargetCategory category) {
    setState(() {
      if (!_preferredCategories.remove(category)) {
        _preferredCategories.add(category);
      }
      _aiError = false;
    });
  }

  Future<void> _generateAiRationales(
    List<TargetRecommendation> recs,
    AiController ai,
    AppLocalizations l10n,
  ) async {
    if (_generatingAi || recs.isEmpty) {
      return;
    }
    final int token = ++_aiGenerationToken;
    final bool isChinese = Localizations.localeOf(context).languageCode == 'zh';
    final EquipmentScope? eqScope = context
        .dependOnInheritedWidgetOfExactType<EquipmentScope>();
    final bool isBeginner =
        (eqScope?.equipment.value.experienceLevel ??
            ExperienceLevel.beginner) ==
        ExperienceLevel.beginner;

    setState(() {
      _generatingAi = true;
      _aiError = false;
    });

    try {
      final Map<String, String> generated = await widget.aiService
          .generateRationales(
            client: ai.client,
            plan: widget.plan,
            recommendations: recs,
            language: isChinese ? AiPromptLanguage.zhTw : AiPromptLanguage.en,
            isBeginnerMode: isBeginner,
          );
      if (!mounted || token != _aiGenerationToken) {
        return;
      }
      setState(() {
        _aiRationales = <String, String>{..._aiRationales, ...generated};
        _aiError = generated.isEmpty;
      });
    } on Object {
      if (!mounted || token != _aiGenerationToken) {
        return;
      }
      setState(() {
        _aiError = true;
      });
    } finally {
      if (mounted && token == _aiGenerationToken) {
        setState(() {
          _generatingAi = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = Theme.of(context).extension<StarNoteTheme>()!;
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final List<JournalEntry> entries = _readJournalEntries(context);
    final List<TargetRecommendation> recs = _compute(entries);
    final AiController? ai = AiScope.maybeOf(context);
    final bool hasAiKey = ai != null && ai.hasApiKey;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(l10n.recommendationsTitle),
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: p.rule),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: <Widget>[
              Text(
                entries.isEmpty
                    ? l10n.recommendationsSubtitleNoJournal
                    : l10n.recommendationsSubtitle,
                style: text.bodyMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 16),

              // Controls: Exclude observed toggle + category preferences.
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border.all(color: p.rule),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.recommendationsExcludeObserved,
                            style: text.bodyMedium?.copyWith(color: p.text),
                          ),
                        ),
                        Switch(
                          key: const ValueKey<String>(
                            'recommendations-exclude-observed-switch',
                          ),
                          value: _excludeObserved,
                          onChanged: (bool value) => setState(() {
                            _excludeObserved = value;
                            _aiError = false;
                          }),
                        ),
                      ],
                    ),
                    Divider(height: 16, thickness: 1, color: p.rule),
                    Text(
                      l10n.recommendationsPreferredCategories,
                      style: text.labelSmall?.copyWith(color: p.muted),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final TargetCategory cat in TargetCategory.values)
                          FilterChip(
                            key: ValueKey<String>(
                              'recommendations-cat-${cat.name}',
                            ),
                            label: Text(TonightFormat.categoryLabel(cat, l10n)),
                            selected: _preferredCategories.contains(cat),
                            onSelected: (_) => _toggleCategory(cat),
                          ),
                      ],
                    ),
                    if (hasAiKey) ...<Widget>[
                      Divider(height: 16, thickness: 1, color: p.rule),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          OutlinedButton(
                            key: const ValueKey<String>(
                              'recommendations-ai-button',
                            ),
                            onPressed: (_generatingAi || recs.isEmpty)
                                ? null
                                : () => _generateAiRationales(recs, ai, l10n),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: p.accent),
                              foregroundColor: p.accent,
                            ),
                            child: Text(
                              _generatingAi
                                  ? l10n.recommendationsGeneratingAi
                                  : l10n.recommendationsWriteReasonsAi,
                            ),
                          ),
                          if (_aiError)
                            Text(
                              l10n.recommendationsAiFailed,
                              style: text.bodySmall?.copyWith(color: p.signal),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (recs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.rule),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    widget.plan.targets.every((PlannedTarget t) => !t.isVisible)
                        ? l10n.recommendationsNoneVisible
                        : l10n.recommendationsEmpty,
                    style: text.bodyMedium?.copyWith(color: p.muted),
                  ),
                )
              else
                for (int i = 0; i < recs.length; i++) ...<Widget>[
                  _RecommendationRow(
                    recommendation: recs[i],
                    plan: widget.plan,
                    rank: i + 1,
                    p: p,
                    sn: sn,
                    text: text,
                    l10n: l10n,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => TargetDetailPage(
                          plan: widget.plan,
                          target: recs[i].target,
                        ),
                      ),
                    ),
                  ),
                  if (i < recs.length - 1)
                    Divider(height: 1, thickness: 1, color: p.rule),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendationRow extends StatelessWidget {
  const _RecommendationRow({
    required this.recommendation,
    required this.plan,
    required this.rank,
    required this.p,
    required this.sn,
    required this.text,
    required this.l10n,
    required this.onTap,
  });

  final TargetRecommendation recommendation;
  final TonightPlan plan;
  final int rank;
  final Palette p;
  final StarNoteTheme sn;
  final TextTheme text;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PlannedTarget target = recommendation.target;
    final CatalogCandidate c = target.candidate;
    final String title = TonightFormat.displayName(
      c,
      l10n,
      Localizations.localeOf(context),
    );
    final String bestLocal = TonightFormat.localClock(
      target.bestTime,
      plan.site.timeZoneId,
    );

    return InkWell(
      key: ValueKey<String>('recommendation-row-${c.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  '${rank.toString().padLeft(2, '0')}  ',
                  style: sn.figures(size: 12, muted: true),
                ),
                Expanded(
                  child: Text(
                    title,
                    style: text.titleMedium?.copyWith(color: p.text),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${target.bestScore.round()}',
                  style: sn.figures(size: 17).copyWith(color: p.accent),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(c.designation, style: sn.figures(size: 12, muted: true)),
                Text(
                  TonightFormat.categoryLabel(c.category, l10n),
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
                Text(
                  c.variable == null
                      ? 'mag ${target.magnitude.toStringAsFixed(1)}'
                      : TonightFormat.variableRange(c.variable!, l10n),
                  style: sn.figures(size: 12, muted: true),
                ),
                Text(
                  '${target.peakAltitudeDeg.round()}°',
                  style: sn.figures(size: 12, muted: true),
                ),
                Text(bestLocal, style: sn.figures(size: 12, muted: true)),
                if (recommendation.isObserved)
                  Text(
                    l10n.recommendationsObservedCount(
                      recommendation.observationCount,
                    ),
                    style: text.labelSmall?.copyWith(color: p.muted),
                  ),
              ],
            ),
            if (recommendation.reasons.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  for (final RecommendationReasonKind reason
                      in recommendation.reasons)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: p.rule),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: Text(
                        _reasonLabel(reason, l10n),
                        style: text.labelSmall?.copyWith(color: p.text),
                      ),
                    ),
                ],
              ),
            ],
            if (recommendation.aiRationale != null &&
                recommendation.aiRationale!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(left: BorderSide(color: p.accent, width: 2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.recommendationsAiLabel,
                      style: text.labelSmall?.copyWith(color: p.accent),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      recommendation.aiRationale!,
                      style: text.bodySmall?.copyWith(color: p.text),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _reasonLabel(
    RecommendationReasonKind reason,
    AppLocalizations l10n,
  ) => switch (reason) {
    RecommendationReasonKind.unobserved => l10n.recommendationsReasonUnobserved,
    RecommendationReasonKind.messierChallenge =>
      l10n.recommendationsReasonMessier,
    RecommendationReasonKind.caldwellChallenge =>
      l10n.recommendationsReasonCaldwell,
    RecommendationReasonKind.favoriteCategory =>
      l10n.recommendationsReasonFavoriteCategory,
    RecommendationReasonKind.highScore => l10n.recommendationsReasonHighScore,
    RecommendationReasonKind.optimalAltitude =>
      l10n.recommendationsReasonOptimalAltitude,
    RecommendationReasonKind.worthRevisiting =>
      l10n.recommendationsReasonRevisit,
  };
}
