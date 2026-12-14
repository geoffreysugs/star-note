import '../../core/content/tutorial.dart';
import '../../l10n/generated/app_localizations.dart';

/// Localization and tabular formatting helpers for the tutorial centre.
class TutorialsFormat {
  const TutorialsFormat._();

  static String categoryLabel(
    TutorialCategory category,
    AppLocalizations l10n,
  ) => switch (category) {
    TutorialCategory.safety => l10n.tutorialsCategorySafety,
    TutorialCategory.capture => l10n.tutorialsCategoryCapture,
    TutorialCategory.guiding => l10n.tutorialsCategoryGuiding,
    TutorialCategory.automation => l10n.tutorialsCategoryAutomation,
    TutorialCategory.plateSolving => l10n.tutorialsCategoryPlateSolving,
    TutorialCategory.planetaryProcessing =>
      l10n.tutorialsCategoryPlanetaryProcessing,
    TutorialCategory.deepSkyProcessing =>
      l10n.tutorialsCategoryDeepSkyProcessing,
    TutorialCategory.spectroscopy => l10n.tutorialsCategorySpectroscopy,
    TutorialCategory.workflow => l10n.tutorialsCategoryWorkflow,
    TutorialCategory.troubleshooting => l10n.tutorialsCategoryTroubleshooting,
  };

  static String levelLabel(TutorialLevel level, AppLocalizations l10n) =>
      switch (level) {
        TutorialLevel.beginner => l10n.tutorialsLevelBeginner,
        TutorialLevel.advanced => l10n.tutorialsLevelAdvanced,
      };

  static String softwareBadge(SoftwareRef ref) => '${ref.name} ${ref.version}';

  static String isoDate(DateTime utcDate) =>
      '${utcDate.year.toString().padLeft(4, '0')}-'
      '${utcDate.month.toString().padLeft(2, '0')}-'
      '${utcDate.day.toString().padLeft(2, '0')}';
}
