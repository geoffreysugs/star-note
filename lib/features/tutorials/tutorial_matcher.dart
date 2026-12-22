import '../../core/astro/types.dart';
import '../../core/plan/tonight_plan.dart';

/// Broad imaging approach recommended for a given observing target.
enum TargetImagingKind {
  m42Workflow,
  deepSky,
  planetary,
  solar,
  starSpectroscopy,
}

/// Mapping from an observing target on [TargetDetailPage] to the matching
/// offline tutorial workflow and supporting guides.
class TargetTutorialSuggestion {
  const TargetTutorialSuggestion({
    required this.kind,
    required this.primaryTutorialId,
    required this.supportingTutorialIds,
  });

  final TargetImagingKind kind;

  /// Primary workflow or capture guide opened by the main CTA.
  final String primaryTutorialId;

  /// Additional relevant tutorials (e.g. stacking, troubleshooting).
  final List<String> supportingTutorialIds;
}

/// Maps a [CatalogCandidate] to the most relevant bundled tutorials in
/// `assets/content/tutorials/`.
class TargetTutorialMatcher {
  const TargetTutorialMatcher._();

  static TargetTutorialSuggestion match(CatalogCandidate candidate) {
    // Before the category switch: the Sun is listed as a planet, and must
    // never be sent to a night-time guide without its filter warnings.
    if (candidate.solarSystemBody == Body.sun) {
      return const TargetTutorialSuggestion(
        kind: TargetImagingKind.solar,
        primaryTutorialId: 'sun-today',
        supportingTutorialIds: <String>[
          'solar-safety',
          'sharpcap-basics',
          'imppg-solar',
        ],
      );
    }

    if (candidate.messierNumber == 42 ||
        candidate.designation.toUpperCase() == 'M42') {
      return const TargetTutorialSuggestion(
        kind: TargetImagingKind.m42Workflow,
        primaryTutorialId: 'm42-tonight',
        supportingTutorialIds: <String>[
          'nina-basics',
          'siril-deep-sky',
          'troubleshooting-index',
        ],
      );
    }

    switch (candidate.category) {
      // The planet workflow is about planets; the Moon and close double
      // stars share the capture method but not that walkthrough.
      case TargetCategory.planet when candidate.solarSystemBody != Body.moon:
        return const TargetTutorialSuggestion(
          kind: TargetImagingKind.planetary,
          primaryTutorialId: 'planet-tonight',
          supportingTutorialIds: <String>[
            'sharpcap-basics',
            'lucky-imaging-stacking',
            'troubleshooting-index',
          ],
        );
      case TargetCategory.planet:
      case TargetCategory.doubleStar when !candidate.isBrightStar:
        return const TargetTutorialSuggestion(
          kind: TargetImagingKind.planetary,
          primaryTutorialId: 'sharpcap-basics',
          supportingTutorialIds: <String>[
            'lucky-imaging-stacking',
            'troubleshooting-index',
          ],
        );
      case TargetCategory.minorBody:
      case TargetCategory.galaxy:
      case TargetCategory.nebula:
      case TargetCategory.cluster:
        return const TargetTutorialSuggestion(
          kind: TargetImagingKind.deepSky,
          primaryTutorialId: 'nina-basics',
          supportingTutorialIds: <String>[
            'phd2-basics',
            'siril-deep-sky',
            'troubleshooting-index',
          ],
        );
      // A bright star such as Vega stays a spectroscopy target even when
      // tonight's setup also shows its companion.
      case TargetCategory.star:
      case TargetCategory.doubleStar:
      case TargetCategory.variableStar:
        return const TargetTutorialSuggestion(
          kind: TargetImagingKind.starSpectroscopy,
          primaryTutorialId: 'star-spectrum-tonight',
          supportingTutorialIds: <String>[
            'bass-spectroscopy',
            'sharpcap-basics',
            'troubleshooting-index',
          ],
        );
    }
  }
}
