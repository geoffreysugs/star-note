import '../../core/plan/tonight_plan.dart';

/// Broad imaging approach recommended for a given observing target.
enum TargetImagingKind { m42Workflow, deepSky, planetary, starSpectroscopy }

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
          primaryTutorialId: 'm42-tonight',
          supportingTutorialIds: <String>[
            'nina-basics',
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
          primaryTutorialId: 'bass-spectroscopy',
          supportingTutorialIds: <String>[
            'sharpcap-basics',
            'troubleshooting-index',
          ],
        );
    }
  }
}
