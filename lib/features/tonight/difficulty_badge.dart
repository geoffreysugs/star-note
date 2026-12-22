import 'package:material_ui/material_ui.dart';

import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'tonight_format.dart';

/// Plain-language difficulty, told apart by icon shape and words so it does
/// not depend on colour.
class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge({required this.target, super.key});

  final PlannedTarget target;

  /// Follows the thresholds of [TonightFormat.difficultyLabel].
  static IconData iconFor(double score) {
    if (score >= 75) return Icons.check_circle_outline;
    if (score >= 55) return Icons.adjust;
    if (score >= TonightPlanner.visibleThreshold) {
      return Icons.warning_amber_outlined;
    }
    return Icons.do_not_disturb_on_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final Color color = target.isVisible ? p.text : p.signal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(
          color: target.isVisible ? p.rule : p.signal.withValues(alpha: 0.6),
        ),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            iconFor(target.bestScore),
            size: MediaQuery.textScalerOf(context).scale(12),
            color: color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              TonightFormat.difficultyLabel(
                target.bestScore,
                AppLocalizations.of(context),
              ),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
