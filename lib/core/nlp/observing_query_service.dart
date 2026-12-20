import '../ai/claude_client.dart';
import '../ai/claude_models.dart';
import '../ai/prompt_builder.dart';
import '../geo/observing_site.dart';
import '../geo/place_search.dart';
import '../geo/time_zone_grid.dart';
import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart';
import 'ai_query_parser.dart';
import 'nlp_models.dart';
import 'rule_parser.dart';

/// Orchestrates natural-language observing query parsing:
/// 1. Offline deterministic rule parser ([ObservingQueryRuleParser]).
/// 2. Optional Claude AI fallback ([AiObservingQueryParser]) when rules cannot
///    cleanly parse the query and an API key is configured.
/// 3. Place resolution against saved [SiteBook] first, then online
///    [NominatimPlaceSearch] + offline [TimeZoneGrid] lookup.
class ObservingQueryService {
  const ObservingQueryService({this.aiParser = const AiObservingQueryParser()});

  final AiObservingQueryParser aiParser;

  /// Resolves [rawQuery] into actionable date, module, category, and site.
  ///
  /// Never throws raw exceptions; network/AI/place failures are returned via
  /// [ResolvedObservingQuery.status].
  Future<ResolvedObservingQuery> resolve({
    required String rawQuery,
    required LocalDate referenceDate,
    required SiteBook siteBook,
    required String languageTag,
    required AiPromptLanguage aiLanguage,
    required String Function() newSiteId,
    LocalDate? referenceCalendarDate,
    NominatimPlaceSearch? placeSearch,
    Future<TimeZoneGrid> Function()? loadTimeZoneGrid,
    ClaudeClient? aiClient,
    bool hasAiKey = false,
  }) async {
    final List<String> savedNames = <String>[
      for (final ObservingSite s in siteBook.sites) s.name,
    ];

    ParsedObservingQuery parsed = ObservingQueryRuleParser.parse(
      rawQuery,
      referenceDate: referenceDate,
      referenceCalendarDate: referenceCalendarDate,
      savedSiteNames: savedNames,
    );

    String? aiErrorDetail;
    bool aiFailed = false;

    if (parsed.needsAiFallback && hasAiKey && aiClient != null) {
      final LocalDate aiRefDate =
          (parsed.timeOfDay == TimeOfDayIntent.daytime ||
                  parsed.module == ObservingModuleIntent.solar) &&
              referenceCalendarDate != null
          ? referenceCalendarDate
          : referenceDate;
      try {
        final ParsedObservingQuery? aiParsed = await aiParser.parse(
          client: aiClient,
          rawQuery: rawQuery,
          referenceDate: aiRefDate,
          language: aiLanguage,
          ruleBaseline: parsed.isEmpty ? null : parsed,
        );
        if (aiParsed != null) {
          parsed = aiParsed;
        }
      } on ClaudeException catch (e) {
        aiFailed = true;
        aiErrorDetail = e.kind.name;
      } on Object {
        aiFailed = true;
        aiErrorDetail = 'error';
      }
    }

    if (parsed.isEmpty) {
      return ResolvedObservingQuery(
        parsed: parsed,
        status: aiFailed
            ? QueryResolutionStatus.aiFailed
            : QueryResolutionStatus.unrecognized,
        aiErrorDetail: aiErrorDetail,
      );
    }

    // Place resolution (saved sites first, then Nominatim).
    final String? placeName = parsed.placeName;
    if (placeName == null) {
      return ResolvedObservingQuery(
        parsed: parsed,
        status: QueryResolutionStatus.resolved,
      );
    }

    final ObservingSite? savedMatch = _findSavedSite(siteBook, placeName);
    if (savedMatch != null) {
      return ResolvedObservingQuery(
        parsed: parsed,
        status: QueryResolutionStatus.resolved,
        resolvedSite: savedMatch,
        placeSource: PlaceResolutionSource.savedSite,
      );
    }

    if (placeSearch == null) {
      return ResolvedObservingQuery(
        parsed: parsed,
        status: QueryResolutionStatus.placeNotFound,
        unresolvedPlaceName: placeName,
      );
    }

    try {
      final List<PlaceResult> results = await placeSearch.search(
        placeName,
        language: languageTag,
      );
      if (results.isEmpty) {
        return ResolvedObservingQuery(
          parsed: parsed,
          status: QueryResolutionStatus.placeNotFound,
          unresolvedPlaceName: placeName,
        );
      }
      final PlaceResult best = results.first;
      final String tz = await _resolveTimeZone(
        latitudeDeg: best.latitudeDeg,
        longitudeDeg: best.longitudeDeg,
        loadTimeZoneGrid: loadTimeZoneGrid,
      );
      final ObservingSite site = ObservingSite(
        id: newSiteId(),
        name: best.shortName.isEmpty ? placeName : best.shortName,
        latitudeDeg: best.latitudeDeg,
        longitudeDeg: best.longitudeDeg,
        elevationM: 0,
        timeZoneId: tz,
      );
      return ResolvedObservingQuery(
        parsed: parsed,
        status: QueryResolutionStatus.resolved,
        resolvedSite: site,
        placeSource: PlaceResolutionSource.nominatim,
        nominatimPlace: best,
      );
    } on PlaceSearchException {
      return ResolvedObservingQuery(
        parsed: parsed,
        status: QueryResolutionStatus.placeSearchFailed,
        unresolvedPlaceName: placeName,
      );
    } on Object {
      return ResolvedObservingQuery(
        parsed: parsed,
        status: QueryResolutionStatus.placeSearchFailed,
        unresolvedPlaceName: placeName,
      );
    }
  }

  static ObservingSite? _findSavedSite(SiteBook book, String placeName) {
    final String needle = placeName.trim().toLowerCase();
    if (needle.isEmpty) {
      return null;
    }
    // Exact match first.
    for (final ObservingSite s in book.sites) {
      if (s.name.trim().toLowerCase() == needle) {
        return s;
      }
    }
    // Substring match (e.g. "合歡山" matches "合歡山武嶺").
    for (final ObservingSite s in book.sites) {
      final String candidate = s.name.trim().toLowerCase();
      if (candidate.contains(needle) || needle.contains(candidate)) {
        return s;
      }
    }
    return null;
  }

  static Future<String> _resolveTimeZone({
    required double latitudeDeg,
    required double longitudeDeg,
    Future<TimeZoneGrid> Function()? loadTimeZoneGrid,
  }) async {
    if (loadTimeZoneGrid != null) {
      try {
        final TimeZoneGrid grid = await loadTimeZoneGrid();
        final String zone = grid.zoneAt(
          latitudeDeg: latitudeDeg,
          longitudeDeg: longitudeDeg,
        );
        if (TimeZoneRules.isKnown(zone)) {
          return zone;
        }
      } on Object {
        // Fall through to longitude-based zone.
      }
    }
    return TimeZoneGrid.nauticalZone(longitudeDeg);
  }
}
