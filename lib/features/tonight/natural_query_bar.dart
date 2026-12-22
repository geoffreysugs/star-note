import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/ai/prompt_builder.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/nlp/nlp.dart';
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../ai/ai_controller.dart';
import '../location/site_controller.dart';
import '../shell/app_shell.dart';
import '../solar/solar_controller.dart';
import '../solar/solar_page.dart';
import '../spectrum/spectrum_controller.dart';
import '../spectrum/spectrum_page.dart';
import 'named_target.dart';
import 'target_detail_page.dart';
import 'tonight_controller.dart';
import 'tonight_format.dart';

/// Compact natural-language observing query bar on the home screen.
///
/// Parses date, place, module (night sky / solar / spectrum), and target
/// category offline via [ObservingQueryRuleParser], falls back to the user's
/// configured Claude API key when needed, and resolves unknown places via
/// [NominatimPlaceSearch] (displaying © OpenStreetMap attribution).
class NaturalQueryBar extends StatefulWidget {
  const NaturalQueryBar({
    super.key,
    required this.tonightController,
    this.now,
    this.service = const ObservingQueryService(),
  });

  final TonightController tonightController;
  final DateTime? now;
  final ObservingQueryService service;

  @override
  State<NaturalQueryBar> createState() => _NaturalQueryBarState();
}

class _NaturalQueryBarState extends State<NaturalQueryBar> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _resolving = false;
  int _generation = 0;
  ResolvedObservingQuery? _lastResult;
  bool _pendingSiteConfirmed = false;

  /// Why the named target could not be opened.
  String? _targetProblem;

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String raw = _textController.text.trim();
    if (raw.isEmpty || _resolving) {
      return;
    }

    final LocationScope location = LocationScope.of(context);
    final SiteController sites = location.sites;
    final AiController? ai = AiScope.maybeOf(context);
    final SolarController? solar = SolarScope.maybeOf(context)?.controller;
    final SpectrumController? spectrum = SpectrumScope.maybeOf(context);
    final AppShellScope? shell = AppShellScope.maybeOf(context);
    final NavigatorState navigator = Navigator.of(context);
    final Locale locale = Localizations.localeOf(context);

    final ObservingSite? activeSite = sites.value.selected;
    final String zoneId =
        activeSite != null && TimeZoneRules.isKnown(activeSite.timeZoneId)
        ? activeSite.timeZoneId
        : 'Etc/UTC';
    final DateTime nowUtc = (widget.now ?? widget.tonightController.nowUtc)
        .toUtc();
    final LocalDate referenceDate = LocalDate.forObservingInstant(
      nowUtc,
      zoneId,
    );
    final LocalDate referenceCalendarDate = LocalDate.forCalendarInstant(
      nowUtc,
      zoneId,
    );

    final String languageTag = locale.languageCode == 'zh' ? 'zh-TW' : 'en';
    final AiPromptLanguage aiLanguage = locale.languageCode == 'zh'
        ? AiPromptLanguage.zhTw
        : AiPromptLanguage.en;

    final int gen = ++_generation;
    setState(() {
      _resolving = true;
      _lastResult = null;
      _pendingSiteConfirmed = false;
      _targetProblem = null;
    });

    final ResolvedObservingQuery result = await widget.service.resolve(
      rawQuery: raw,
      referenceDate: referenceDate,
      referenceCalendarDate: referenceCalendarDate,
      siteBook: sites.value,
      languageTag: languageTag,
      aiLanguage: aiLanguage,
      newSiteId: sites.newId,
      placeSearch: location.places,
      loadTimeZoneGrid: () => location.timeZones.grid,
      aiClient: ai?.client,
      hasAiKey: ai?.hasApiKey ?? false,
    );

    if (!mounted || gen != _generation) {
      return;
    }

    // Apply saved site immediately; Nominatim results require explicit user
    // confirmation before being written to SiteBook.
    final ObservingSite? resolvedSite = result.resolvedSite;
    final bool hasPendingNominatimSite =
        resolvedSite != null &&
        result.placeSource == PlaceResolutionSource.nominatim;
    if (resolvedSite != null &&
        result.placeSource == PlaceResolutionSource.savedSite) {
      await sites.select(resolvedSite.id);
    }

    if (!mounted || gen != _generation) {
      return;
    }

    final ParsedObservingQuery parsed = result.parsed;
    if (result.hasAction) {
      switch (parsed.module) {
        case ObservingModuleIntent.solar:
          if (parsed.date != null) {
            solar?.setDate(
              DateTime.utc(
                parsed.date!.year,
                parsed.date!.month,
                parsed.date!.day,
              ),
            );
          }
          if (!hasPendingNominatimSite) {
            _navigateToSection(AppSection.solar, shell, navigator);
          }
        case ObservingModuleIntent.spectrum:
          if (parsed.date != null && spectrum != null) {
            unawaited(spectrum.setDate(parsed.date!));
          }
          if (!hasPendingNominatimSite) {
            _navigateToSection(AppSection.spectrum, shell, navigator);
          }
        case ObservingModuleIntent.nightSky || null:
          if (parsed.date != null) {
            await widget.tonightController.setDate(parsed.date!);
          }
          if (parsed.category != null) {
            widget.tonightController.setCategory(parsed.category);
          }
      }
    }

    if (!mounted || gen != _generation) {
      return;
    }

    setState(() {
      _resolving = false;
      _lastResult = result;
      _pendingSiteConfirmed = false;
    });

    // With a place still waiting for confirmation, open the target after it.
    if (!hasPendingNominatimSite) {
      await _openNamedTarget(parsed, navigator);
    }
  }

  /// Opens the detail page of a target named in the query, or says why not.
  Future<void> _openNamedTarget(
    ParsedObservingQuery parsed,
    NavigatorState navigator,
  ) async {
    final String? name = parsed.targetHint?.trim();
    if (name == null ||
        name.isEmpty ||
        parsed.module == ObservingModuleIntent.solar ||
        parsed.module == ObservingModuleIntent.spectrum) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ObservingSite? site = LocationScope.of(context).sites.value.selected;
    final int gen = _generation;
    final TonightController controller = widget.tonightController;
    if (site == null) {
      setState(() => _targetProblem = l10n.nlpTargetNoSite(name));
      return;
    }
    final TonightPlan? plan = await controller.whenSettled();
    if (!navigator.mounted || gen != _generation || plan == null) {
      return;
    }
    final PlannedTarget? target = findNamedTarget(plan.targets, name);
    if (target != null) {
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (BuildContext _) =>
                TargetDetailPage(target: target, plan: plan, now: widget.now),
          ),
        ),
      );
      return;
    }
    final bool catalogued = await controller.isCatalogued(name);
    if (!mounted || gen != _generation) {
      return;
    }
    setState(
      () => _targetProblem = plan.rangeStatus == RangeStatus.daylight
          ? l10n.rangeStatusDaylight
          : catalogued
          ? l10n.nlpTargetBelowHorizon(name)
          : l10n.nlpTargetNotListed(name),
    );
  }

  void _navigateToSection(
    AppSection section,
    AppShellScope? shell,
    NavigatorState navigator,
  ) {
    if (shell != null) {
      shell.onSelectSection(section);
      return;
    }
    final Widget page = switch (section) {
      AppSection.solar => const SolarPage(),
      AppSection.spectrum => const SpectrumPage(),
      _ => const SolarPage(),
    };
    unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => page)));
  }

  Future<void> _confirmNominatimSite() async {
    final ResolvedObservingQuery? result = _lastResult;
    final ObservingSite? site = result?.resolvedSite;
    if (result == null ||
        site == null ||
        result.placeSource != PlaceResolutionSource.nominatim ||
        _pendingSiteConfirmed) {
      return;
    }
    final LocationScope location = LocationScope.of(context);
    final AppShellScope? shell = AppShellScope.maybeOf(context);
    final NavigatorState navigator = Navigator.of(context);
    final int gen = _generation;

    await location.sites.put(site);
    if (!mounted || gen != _generation) {
      return;
    }

    setState(() {
      _pendingSiteConfirmed = true;
    });
    await _openNamedTarget(result.parsed, navigator);
    if (!mounted || gen != _generation) {
      return;
    }

    final ObservingModuleIntent? module = result.parsed.module;
    if (module == ObservingModuleIntent.solar) {
      _navigateToSection(AppSection.solar, shell, navigator);
    } else if (module == ObservingModuleIntent.spectrum) {
      _navigateToSection(AppSection.spectrum, shell, navigator);
    }
  }

  void _clear() {
    _generation++;
    _textController.clear();
    setState(() {
      _targetProblem = null;
      _resolving = false;
      _lastResult = null;
      _pendingSiteConfirmed = false;
    });
  }

  String _formatSummary(ResolvedObservingQuery result, AppLocalizations l10n) {
    final ParsedObservingQuery p = result.parsed;
    final List<String> parts = <String>[];
    if (p.date != null) {
      parts.add(p.date!.iso);
    }
    if (result.resolvedSite != null) {
      final String name = result.resolvedSite!.name;
      if (result.placeSource == PlaceResolutionSource.savedSite) {
        parts.add(name);
      } else if (_pendingSiteConfirmed) {
        parts.add('$name (${l10n.nlpQueryOsmAttribution})');
      }
    }
    switch (p.module) {
      case ObservingModuleIntent.solar:
        parts.add(l10n.solarNavLabel);
      case ObservingModuleIntent.spectrum:
        parts.add(l10n.spectrumNavLabel);
      case ObservingModuleIntent.nightSky:
        if (p.category == null && p.targetHint == null) {
          parts.add(l10n.tonightNavLabel);
        }
      case null:
        break;
    }
    if (p.category != null) {
      parts.add(TonightFormat.categoryLabel(p.category, l10n));
    }
    if (p.targetHint != null && p.targetHint!.isNotEmpty) {
      parts.add(p.targetHint!);
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final ObservingSite? pendingSite =
        _lastResult != null &&
            _lastResult!.placeSource == PlaceResolutionSource.nominatim &&
            !_pendingSiteConfirmed
        ? _lastResult!.resolvedSite
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.surface,
            border: Border.all(color: p.rule),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    label: l10n.nlpQueryLabel,
                    child: TextField(
                      key: const ValueKey<String>('nlp-query-input'),
                      controller: _textController,
                      focusNode: _focusNode,
                      enabled: !_resolving,
                      textInputAction: TextInputAction.search,
                      style: text.bodyMedium?.copyWith(color: p.text),
                      decoration: InputDecoration(
                        hintText: l10n.nlpQueryHint,
                        hintStyle: text.bodyMedium?.copyWith(color: p.muted),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => unawaited(_submit()),
                    ),
                  ),
                ),
                if (_textController.text.isNotEmpty && !_resolving)
                  IconButton(
                    key: const ValueKey<String>('nlp-query-clear'),
                    tooltip: l10n.nlpQueryClear,
                    onPressed: _clear,
                    iconSize: 18,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    color: p.muted,
                    icon: const Icon(Icons.close),
                  ),
                const SizedBox(width: 4),
                TextButton(
                  key: const ValueKey<String>('nlp-query-submit'),
                  onPressed: _resolving || _textController.text.trim().isEmpty
                      ? null
                      : () => unawaited(_submit()),
                  style: TextButton.styleFrom(
                    foregroundColor: p.accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.nlpQuerySubmit),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            l10n.nlpQueryPrivacyNote,
            key: const ValueKey<String>('nlp-query-privacy-note'),
            style: text.labelSmall?.copyWith(color: p.muted),
          ),
        ),
        if (_resolving)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              l10n.nlpQueryResolving,
              key: const ValueKey<String>('nlp-query-loading'),
              style: text.labelMedium?.copyWith(color: p.muted),
            ),
          )
        else if (_lastResult != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _QueryFeedbackBanner(
              result: _lastResult!,
              summary: _formatSummary(_lastResult!, l10n),
              pendingSite: pendingSite,
              onConfirmSite: pendingSite == null
                  ? null
                  : () => unawaited(_confirmNominatimSite()),
              onDismiss: () => setState(() {
                _targetProblem = null;
                _lastResult = null;
                _pendingSiteConfirmed = false;
              }),
            ),
          ),
        if (_targetProblem != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _targetProblem!,
              key: const ValueKey<String>('nlp-query-target-problem'),
              style: text.labelMedium?.copyWith(color: p.signal),
            ),
          ),
      ],
    );
  }
}

class _QueryFeedbackBanner extends StatelessWidget {
  const _QueryFeedbackBanner({
    required this.result,
    required this.summary,
    required this.pendingSite,
    required this.onConfirmSite,
    required this.onDismiss,
  });

  final ResolvedObservingQuery result;
  final String summary;
  final ObservingSite? pendingSite;
  final VoidCallback? onConfirmSite;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final bool isError =
        result.status == QueryResolutionStatus.unrecognized ||
        result.status == QueryResolutionStatus.placeSearchFailed ||
        result.status == QueryResolutionStatus.aiFailed;

    final String message = switch (result.status) {
      QueryResolutionStatus.resolved =>
        summary.isEmpty && pendingSite != null
            ? l10n.nlpQuerySiteFound(pendingSite!.name)
            : l10n.nlpQueryApplied(summary),
      QueryResolutionStatus.unrecognized => l10n.nlpQueryUnrecognized,
      QueryResolutionStatus.placeNotFound =>
        summary.isEmpty
            ? l10n.nlpQueryPlaceNotFound(result.unresolvedPlaceName ?? '')
            : '${l10n.nlpQueryPlaceNotFound(result.unresolvedPlaceName ?? '')} '
                  '${l10n.nlpQueryApplied(summary)}',
      QueryResolutionStatus.placeSearchFailed => l10n.nlpQueryPlaceSearchFailed(
        result.unresolvedPlaceName ?? '',
      ),
      QueryResolutionStatus.aiFailed => l10n.nlpQueryAiFailed,
    };

    return DecoratedBox(
      key: const ValueKey<String>('nlp-query-feedback'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: isError ? p.signal : p.rule),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        message,
                        style: text.labelMedium?.copyWith(
                          color: isError ? p.signal : p.text,
                        ),
                      ),
                      if (result.parsed.source == ParseSource.ai &&
                          result.status == QueryResolutionStatus.resolved)
                        Text(
                          l10n.nlpQueryAiTag,
                          key: const ValueKey<String>('nlp-query-ai-tag'),
                          style: sn.figures(size: 11).copyWith(color: p.accent),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('nlp-query-dismiss'),
                  tooltip: l10n.nlpQueryDismiss,
                  onPressed: onDismiss,
                  iconSize: 16,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  padding: EdgeInsets.zero,
                  color: p.muted,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (pendingSite != null && onConfirmSite != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 6, bottom: 2),
                child: OutlinedButton(
                  key: const ValueKey<String>('nlp-query-confirm-site'),
                  onPressed: onConfirmSite,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.accent,
                    side: BorderSide(color: p.accent),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.nlpQueryConfirmSite(pendingSite!.name)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
