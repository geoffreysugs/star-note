import '../geo/observing_site.dart';
import '../geo/place_search.dart';
import '../plan/tonight_plan.dart';

/// Which observing module a natural-language query is aimed at.
enum ObservingModuleIntent {
  /// Night sky deep-sky / planetary / lunar observing list.
  nightSky,

  /// Daytime solar observing (always routed through SolarSafetyGate).
  solar,

  /// Stellar / nebular spectroscopy.
  spectrum,
}

/// Time-of-day cue extracted from a natural-language query.
enum TimeOfDayIntent { unspecified, night, daytime }

/// Which parser produced a [ParsedObservingQuery].
enum ParseSource { rules, ai }

/// How cleanly the parser understood the input.
enum ParseConfidence { high, partial, none }

/// Structured observing intent extracted from a free-text query.
class ParsedObservingQuery {
  const ParsedObservingQuery({
    required this.rawQuery,
    this.date,
    this.timeOfDay = TimeOfDayIntent.unspecified,
    this.module,
    this.placeName,
    this.category,
    this.targetHint,
    this.source = ParseSource.rules,
    this.confidence = ParseConfidence.none,
    this.needsAiFallback = false,
  });

  /// Original user input (trimmed).
  final String rawQuery;

  /// Target local calendar date in the active site's IANA time zone.
  final LocalDate? date;

  /// Whether the user asked for night or daytime.
  final TimeOfDayIntent timeOfDay;

  /// Target observing module (night sky, solar, or spectrum).
  final ObservingModuleIntent? module;

  /// Extracted place name to look up in saved sites or Nominatim.
  final String? placeName;

  /// Broad night-sky target category filter.
  final TargetCategory? category;

  /// Optional specific target designation (e.g. `M42`, `NGC 7000`).
  final String? targetHint;

  /// Whether this result came from the offline rule parser or Claude AI.
  final ParseSource source;

  /// Overall parse confidence.
  final ParseConfidence confidence;

  /// True when the rule parser could not parse the query or left substantial
  /// unrecognized text that an AI fallback (if configured) could interpret.
  final bool needsAiFallback;

  /// True when no actionable field was extracted.
  bool get isEmpty =>
      date == null &&
      timeOfDay == TimeOfDayIntent.unspecified &&
      module == null &&
      placeName == null &&
      category == null &&
      targetHint == null;

  static const Object _keep = Object();

  ParsedObservingQuery copyWith({
    String? rawQuery,
    Object? date = _keep,
    TimeOfDayIntent? timeOfDay,
    Object? module = _keep,
    Object? placeName = _keep,
    Object? category = _keep,
    Object? targetHint = _keep,
    ParseSource? source,
    ParseConfidence? confidence,
    bool? needsAiFallback,
  }) => ParsedObservingQuery(
    rawQuery: rawQuery ?? this.rawQuery,
    date: identical(date, _keep) ? this.date : date as LocalDate?,
    timeOfDay: timeOfDay ?? this.timeOfDay,
    module: identical(module, _keep)
        ? this.module
        : module as ObservingModuleIntent?,
    placeName: identical(placeName, _keep)
        ? this.placeName
        : placeName as String?,
    category: identical(category, _keep)
        ? this.category
        : category as TargetCategory?,
    targetHint: identical(targetHint, _keep)
        ? this.targetHint
        : targetHint as String?,
    source: source ?? this.source,
    confidence: confidence ?? this.confidence,
    needsAiFallback: needsAiFallback ?? this.needsAiFallback,
  );
}

/// Where a resolved [ObservingSite] came from.
enum PlaceResolutionSource {
  /// Matched an existing site in the user's saved [SiteBook].
  savedSite,

  /// Looked up online via OpenStreetMap Nominatim (requires © OpenStreetMap).
  nominatim,
}

/// Outcome of running the full natural-language query pipeline.
enum QueryResolutionStatus {
  /// At least one actionable field was resolved (and any place name succeeded).
  resolved,

  /// Could not understand the query (rules failed and AI was unavailable or
  /// also returned no actionable fields).
  unrecognized,

  /// Place name was extracted, but neither saved sites nor Nominatim had a
  /// matching location. Other parsed fields may still be applied.
  placeNotFound,

  /// Place lookup failed due to network error or rate limiting.
  placeSearchFailed,

  /// Rule parser needed AI fallback, AI key was present, but the AI request
  /// failed (offline, rate limited, invalid key, etc.).
  aiFailed,
}

/// Full result of parsing a natural-language observing query and resolving
/// any referenced place name.
class ResolvedObservingQuery {
  const ResolvedObservingQuery({
    required this.parsed,
    required this.status,
    this.resolvedSite,
    this.placeSource,
    this.nominatimPlace,
    this.unresolvedPlaceName,
    this.aiErrorDetail,
  });

  final ParsedObservingQuery parsed;
  final QueryResolutionStatus status;

  /// Resolved site to select or save, when a place name was matched.
  final ObservingSite? resolvedSite;

  /// Whether [resolvedSite] came from saved sites or Nominatim.
  final PlaceResolutionSource? placeSource;

  /// Raw Nominatim result when [placeSource] is [PlaceResolutionSource.nominatim].
  final PlaceResult? nominatimPlace;

  /// Place name that could not be found or failed lookup.
  final String? unresolvedPlaceName;

  /// Non-sensitive reason code if AI fallback failed.
  final String? aiErrorDetail;

  /// Whether there is at least one actionable change to apply to the UI.
  bool get hasAction =>
      resolvedSite != null ||
      parsed.date != null ||
      parsed.module != null ||
      parsed.category != null;
}
