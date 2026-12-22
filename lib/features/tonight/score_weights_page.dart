import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/plan/tonight_plan.dart';
import '../../core/sky/score_weights.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'observing_prefs_controller.dart';
import 'tonight_format.dart';

/// Advanced-mode sliders for how much each part of the score counts.
class ScoreWeightsPage extends StatefulWidget {
  const ScoreWeightsPage({super.key});

  @override
  State<ScoreWeightsPage> createState() => _ScoreWeightsPageState();
}

class _ScoreWeightsPageState extends State<ScoreWeightsPage> {
  /// Value being dragged; saved (and the night recomputed) on release.
  ScoreWeights? _draft;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final ObservingPrefsController prefs = ObservingPrefsScope.maybeOf(
      context,
    )!;
    final ScoreWeights weights = _draft ?? prefs.weights;

    Widget row(
      String id,
      String name,
      String help,
      double value,
      ScoreWeights Function(double) change,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(name, style: text.titleSmall)),
              const SizedBox(width: 12),
              Text(value.toStringAsFixed(2), style: sn.figures(size: 14)),
            ],
          ),
        ),
        Text(help, style: text.bodySmall?.copyWith(color: p.muted)),
        Slider(
          key: ValueKey<String>('score-weight-$id'),
          value: value,
          max: ScoreWeights.max,
          divisions: 8,
          semanticFormatterCallback: (double v) =>
              '$name ${v.toStringAsFixed(2)}',
          onChanged: (double v) => setState(() => _draft = change(v)),
          onChangeEnd: (double v) {
            unawaited(prefs.setWeights(change(v)));
            setState(() => _draft = null);
          },
        ),
        Divider(height: AppTheme.hairline, color: p.rule),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scoreWeightsTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Text(
                l10n.scoreWeightsIntro,
                style: text.bodyMedium?.copyWith(color: p.muted),
              ),
              if (!weights.isDefault) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  l10n.scoreWeightsCustomNotice,
                  key: const ValueKey<String>('score-weights-custom'),
                  style: text.bodyMedium?.copyWith(color: p.accent),
                ),
              ],
              row(
                'altitude',
                l10n.scoreWeightAltitude,
                l10n.scoreWeightAltitudeHelp,
                weights.altitude,
                (double v) => weights.copyWith(altitude: v),
              ),
              row(
                'sky',
                l10n.scoreWeightSky,
                l10n.scoreWeightSkyHelp,
                weights.skyBrightness,
                (double v) => weights.copyWith(skyBrightness: v),
              ),
              row(
                'equipment',
                l10n.scoreWeightEquipment,
                l10n.scoreWeightEquipmentHelp,
                weights.equipment,
                (double v) => weights.copyWith(equipment: v),
              ),
              row(
                'weather',
                l10n.scoreWeightWeather,
                l10n.scoreWeightWeatherHelp,
                weights.weather,
                (double v) => weights.copyWith(weather: v),
              ),
              row(
                'difficulty',
                l10n.scoreWeightDifficulty,
                l10n.scoreWeightDifficultyHelp,
                weights.difficulty,
                (double v) => weights.copyWith(difficulty: v),
              ),
              row(
                'preference',
                l10n.scoreWeightPreference,
                l10n.scoreWeightPreferenceHelp,
                weights.preference,
                (double v) => weights.copyWith(preference: v),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final TargetCategory c in TargetCategory.values)
                    FilterChip(
                      key: ValueKey<String>('score-type-${c.name}'),
                      label: Text(TonightFormat.categoryLabel(c, l10n)),
                      selected: weights.preferredTypes.contains(c.name),
                      showCheckmark: true,
                      checkmarkColor: p.accent,
                      side: BorderSide(
                        color: weights.preferredTypes.contains(c.name)
                            ? p.accent
                            : p.rule,
                      ),
                      onSelected: (bool on) => unawaited(
                        prefs.setWeights(
                          weights.copyWith(
                            preferredTypes: <String>{
                              ...weights.preferredTypes.where(
                                (String n) => n != c.name,
                              ),
                              if (on) c.name,
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  key: const ValueKey<String>('score-weights-reset'),
                  onPressed: weights == ScoreWeights.standard
                      ? null
                      : () {
                          setState(() => _draft = null);
                          unawaited(prefs.setWeights(ScoreWeights.standard));
                        },
                  child: Text(l10n.scoreWeightsReset),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
