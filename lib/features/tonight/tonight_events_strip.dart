import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart';
import '../../core/events/events.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../events/events_format.dart';
import '../events/events_page.dart';
import '../solar/solar_safety_gate_view.dart' show SolarSafetyGuidePage;

/// Compact hairline strip on the Tonight page summarizing special celestial
/// events occurring on the currently selected observing night.
class TonightEventsStrip extends StatefulWidget {
  const TonightEventsStrip({
    required this.plan,
    super.key,
    this.bundleOverride,
    this.now,
    this.maxPreview = 3,
  });

  final TonightPlan plan;

  /// Optional precomputed bundle for deterministic widget tests.
  final CelestialEventsBundle? bundleOverride;
  final DateTime? now;
  final int maxPreview;

  @override
  State<TonightEventsStrip> createState() => _TonightEventsStripState();
}

class _TonightEventsStripState extends State<TonightEventsStrip> {
  String? _cacheKey;
  CelestialEventsBundle? _cachedBundle;

  CelestialEventsBundle? _resolveBundle() {
    if (widget.bundleOverride != null) {
      return widget.bundleOverride;
    }
    final String key =
        '${widget.plan.site.id}:${widget.plan.night.start.toUtc().toIso8601String()}:'
        '${widget.plan.darkSky.mpsas}';
    if (_cacheKey == key) {
      return _cachedBundle;
    }
    _cacheKey = key;
    try {
      _cachedBundle = CelestialEventsService.forNight(
        Observer(
          latitudeDeg: widget.plan.site.latitudeDeg,
          longitudeDeg: widget.plan.site.longitudeDeg,
          elevationM: widget.plan.site.elevationM,
        ),
        widget.plan.night,
        darkSky: widget.plan.darkSky,
      );
    } on Object {
      _cachedBundle = null;
    }
    return _cachedBundle;
  }

  static int _priority(CelestialEventItem item) => switch (item.kind) {
    CelestialEventKind.lunarEclipse => 0,
    CelestialEventKind.lunarOccultation => 1,
    CelestialEventKind.opposition => 2,
    CelestialEventKind.planetaryConjunction => 3,
    CelestialEventKind.lunarConjunction => 4,
    CelestialEventKind.maxElongation => 5,
    CelestialEventKind.meteorShower => 6,
  };

  @override
  Widget build(BuildContext context) {
    final CelestialEventsBundle? bundle = _resolveBundle();
    if (bundle == null) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final List<CelestialEventItem> sorted =
        List<CelestialEventItem>.from(bundle.allChronological)
          ..sort((CelestialEventItem a, CelestialEventItem b) {
            final int pri = _priority(a).compareTo(_priority(b));
            return pri != 0 ? pri : a.peakUtc.compareTo(b.peakUtc);
          });
    final List<CelestialEventItem> preview = sorted
        .take(widget.maxPreview)
        .toList();
    final int remaining = sorted.length - preview.length;
    final bool anySunWarning = sorted.any(EventsFormat.needsSunSafetyWarning);

    return Container(
      key: const ValueKey<String>('tonight-events-strip'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: anySunWarning ? p.signal : p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              Text(l10n.eventsTonightHeading, style: text.labelLarge),
              TextButton(
                key: const ValueKey<String>('tonight-events-view-all'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) => EventsPage(now: widget.now),
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 32),
                ),
                child: Text(l10n.eventsTonightViewAll),
              ),
            ],
          ),
          if (preview.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: Text(
                l10n.eventsTonightEmpty,
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            )
          else ...<Widget>[
            for (final CelestialEventItem item in preview) ...<Widget>[
              Divider(height: AppTheme.hairline, color: p.rule),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: 20,
                      child: Text(
                        EventsFormat.glyphFor(item),
                        style: text.bodyMedium?.copyWith(
                          color: EventsFormat.needsSunSafetyWarning(item)
                              ? p.signal
                              : p.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            EventsFormat.title(item, l10n, locale),
                            style: text.bodyMedium,
                          ),
                          Text(
                            EventsFormat.summary(item, l10n),
                            style: sn
                                .figures(size: 12)
                                .copyWith(color: p.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (remaining > 0) ...<Widget>[
              Divider(height: AppTheme.hairline, color: p.rule),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.eventsTonightMore(remaining),
                  style: text.labelMedium?.copyWith(color: p.muted),
                ),
              ),
            ],
            if (anySunWarning) ...<Widget>[
              Divider(height: AppTheme.hairline, color: p.rule),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      l10n.eventsSunSafetyWarning,
                      style: text.bodySmall?.copyWith(color: p.signal),
                    ),
                    TextButton(
                      key: const ValueKey<String>(
                        'tonight-events-solar-safety',
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext _) => SolarSafetyGuidePage(
                            contentReader: rootBundle.loadString,
                          ),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: p.signal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        minimumSize: const Size(0, 28),
                      ),
                      child: Text(l10n.eventsOpenSolarSafety),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
