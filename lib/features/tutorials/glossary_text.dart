import 'dart:async' show unawaited;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/content/glossary.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'glossary_views.dart';

/// The glossary entry that explains the on-screen [label], or `null`.
String? glossaryIdFor(String label, AppLocalizations l10n) => <String, String>{
  l10n.tonightAdvAirmass: 'airmass',
  l10n.spectrumDetailAirmass: 'airmass',
  l10n.spectrumDetailAirmassDiff: 'airmass',
  l10n.targetDetailSurfaceBrightness: 'surface-brightness',
  l10n.targetDetailSpectralType: 'spectral-type',
  l10n.targetDetailColourIndex: 'color-index',
  l10n.targetDetailPositionAngle: 'position-angle',
  l10n.targetDetailSeparation: 'angular-separation',
  l10n.targetDetailMoonSeparation: 'angular-separation',
  l10n.spectrumDetailSeparation: 'angular-separation',
  l10n.targetDetailApparentDiameter: 'apparent-diameter',
  l10n.targetDetailAngularSize: 'apparent-diameter',
  l10n.targetDetailMagnitude: 'magnitude',
  l10n.targetDetailSiteSky: 'bortle',
  l10n.tonightSkyLabel: 'bortle',
  l10n.weatherSeeingLabel: 'seeing',
  l10n.weatherTransparencyLabel: 'transparency',
  l10n.spectrumDetailLimit: 'limiting-magnitude',
  l10n.spectrumMetricContinuumLimit: 'limiting-magnitude',
  l10n.spectrumMetricEmissionLimit: 'limiting-magnitude',
  l10n.solarMetricSunspotNumber: 'sunspot',
  l10n.solarMetricTotalSpots: 'sunspot',
  l10n.solarMetricLatestFlare: 'solar-flare',
  l10n.solarActiveFiltersLabel: 'solar-filter',
}[label];

/// A technical label that opens its glossary entry when tapped, marked by a
/// dotted underline. A label without an entry is plain text.
class GlossaryText extends StatelessWidget {
  const GlossaryText(
    this.label, {
    this.style,
    this.matchTermHeight = false,
    super.key,
  });

  final String label;
  final TextStyle? style;

  /// Gives a label without an entry the height of a tappable one, so that
  /// figures side by side line up.
  final bool matchTermHeight;

  static const double _minTapHeight = 40;

  static Glossary? _bundled;

  Future<void> _open(BuildContext context, String id) async {
    Glossary? glossary = GlossaryScope.maybeOf(context) ?? _bundled;
    if (glossary == null) {
      try {
        glossary = _bundled = await Glossary.load(rootBundle.loadString);
      } on Object catch (error) {
        debugPrint('glossary failed to load: $error');
        return;
      }
    }
    if (!context.mounted) return;
    await showGlossaryTerm(context, glossary, id);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? id = glossaryIdFor(label, l10n);
    if (id == null) {
      final Widget plain = Text(label, style: style);
      if (!matchTermHeight) return plain;
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minTapHeight),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: plain,
        ),
      );
    }
    final Palette p = StarNoteTheme.of(context).palette;
    return Semantics(
      container: true,
      button: true,
      label: label,
      hint: l10n.glossaryExplainHint,
      onTap: () => unawaited(_open(context, id)),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey<String>('glossary-term-$id'),
        onTap: () => unawaited(_open(context, id)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 40,
            minHeight: _minTapHeight,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: (style ?? const TextStyle()).copyWith(
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dotted,
                decorationColor: p.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
