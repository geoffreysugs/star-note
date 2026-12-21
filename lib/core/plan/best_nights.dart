// Evaluates the next 7–14 observing nights for a site by combining real lunar
// darkness (phase illumination and time the Moon spends above the horizon during
// the darkest window) with Open-Meteo weather forecasts when available.

import '../astro/night.dart';
import '../astro/types.dart';
import '../geo/observing_site.dart';
import '../geo/time_zone_rules.dart';
import '../weather/weather.dart';
import 'tonight_plan.dart' show LocalDate;

/// Overall quality band for one night in the Best Nights Calendar.
enum BestNightRating { excellent, good, fair, poor, polarDay }

/// Scored summary of a single evening in the Best Nights Calendar.
class BestNightEntry {
  const BestNightEntry({
    required this.eveningDate,
    required this.night,
    required this.moonAtMidnight,
    required this.moonUpFraction,
    required this.moonScore,
    required this.weather,
    required this.totalScore,
    required this.rating,
  });

  final LocalDate eveningDate;
  final NightWindow night;

  /// Moon state at solar midnight (darkest moment of the night).
  final MoonState moonAtMidnight;

  /// Fraction (0..1) of the darkest period during which the Moon is above the
  /// horizon. Zero during polar day when no dark window exists.
  final double moonUpFraction;

  /// 0..100 moon-darkness score (100 = new moon or moon down all dark window).
  final int moonScore;

  /// Aggregated weather across the night's darkest period, or `null` when no
  /// forecast covers this night (or during polar day).
  final NightWeatherSummary? weather;

  /// Combined 0..100 observing score (weather + moon when weather is available,
  /// otherwise moon-only). Always 0 during polar day.
  final int totalScore;

  final BestNightRating rating;

  bool get hasWeather => weather != null;
}

/// Computes multi-night observing quality rankings for the next 7–14 nights.
abstract final class BestNightsCalendar {
  /// Weight applied to weather score when a forecast covers the night.
  static const double weatherWeight = 0.65;

  /// Weight applied to moon-darkness score when a forecast covers the night.
  static const double moonWeight = 0.35;

  /// Number of sample points across the darkest window used to estimate how
  /// long the Moon stays above the horizon.
  static const int _moonSamples = 5;

  /// Scores [nights] consecutive evenings starting at [startDate] (clamped to
  /// `1..14`).
  static List<BestNightEntry> compute({
    required ObservingSite site,
    required LocalDate startDate,
    int nights = 14,
    WeatherForecast? forecast,
  }) {
    final int count = nights.clamp(1, 14);
    final List<BestNightEntry> entries = <BestNightEntry>[];
    for (int i = 0; i < count; i++) {
      final LocalDate date = startDate.addDays(i);
      entries.add(evaluateNight(site: site, date: date, forecast: forecast));
    }
    return List<BestNightEntry>.unmodifiable(entries);
  }

  /// Evaluates a single evening [date] at [site] with optional [forecast].
  static BestNightEntry evaluateNight({
    required ObservingSite site,
    required LocalDate date,
    WeatherForecast? forecast,
  }) {
    final Observer observer = Observer(
      latitudeDeg: site.latitudeDeg,
      longitudeDeg: site.longitudeDeg,
      elevationM: site.elevationM,
    );
    final DateTime localNoonUtc = TimeZoneRules.localToUtc(
      site.timeZoneId,
      date.year,
      date.month,
      date.day,
      12,
    );
    final NightWindow night = NightWindow.compute(observer, localNoonUtc);
    final MoonState moonAtMidnight = MoonState.at(
      night.solarMidnight,
      observer,
    );

    if (night.darkness == Darkness.polarDay) {
      return BestNightEntry(
        eveningDate: date,
        night: night,
        moonAtMidnight: moonAtMidnight,
        moonUpFraction: 0,
        moonScore: 0,
        weather: null,
        totalScore: 0,
        rating: BestNightRating.polarDay,
      );
    }

    final ({DateTime from, DateTime to}) darkWindow =
        night.darkestPeriod ?? (from: night.start, to: night.end);

    final double moonUpFraction = _moonUpFraction(
      observer: observer,
      fromUtc: darkWindow.from,
      toUtc: darkWindow.to,
    );

    final int moonScore = computeMoonScore(
      illuminatedFraction: moonAtMidnight.illuminatedFraction,
      moonUpFraction: moonUpFraction,
      darkness: night.darkness,
    );

    final NightWeatherSummary? weather = forecast == null
        ? null
        : WeatherConditions.summarizeNight(
            forecast,
            fromUtc: darkWindow.from,
            toUtc: darkWindow.to,
          );

    final int totalScore = weather == null
        ? moonScore
        : (weatherWeight * weather.verdictScore + moonWeight * moonScore)
              .round()
              .clamp(0, 100);

    return BestNightEntry(
      eveningDate: date,
      night: night,
      moonAtMidnight: moonAtMidnight,
      moonUpFraction: moonUpFraction,
      moonScore: moonScore,
      weather: weather,
      totalScore: totalScore,
      rating: ratingForScore(totalScore),
    );
  }

  /// Pure formula for moon-darkness quality (0..100).
  ///
  /// A new moon (or any moon that stays below the horizon throughout the dark
  /// window) scores near 100; a full moon up all night scores near 0. Nights
  /// without true astronomical darkness receive a mild twilight cap.
  static int computeMoonScore({
    required double illuminatedFraction,
    required double moonUpFraction,
    required Darkness darkness,
  }) {
    if (darkness == Darkness.polarDay) {
      return 0;
    }
    final double illum = illuminatedFraction.clamp(0.0, 1.0);
    final double up = moonUpFraction.clamp(0.0, 1.0);
    // Moon penalty scales smoothly with both phase brightness and time up.
    final double raw = 100.0 * (1.0 - illum * (0.20 + 0.80 * up));
    final double twilightCap = switch (darkness) {
      Darkness.astronomical => 100.0,
      Darkness.nautical => 82.0,
      Darkness.civil => 60.0,
      Darkness.bright => 40.0,
      Darkness.polarDay => 0.0,
    };
    return raw.clamp(0.0, twilightCap).round();
  }

  /// Maps a 0..100 combined score to a [BestNightRating].
  static BestNightRating ratingForScore(int score) {
    if (score >= 75) {
      return BestNightRating.excellent;
    }
    if (score >= 55) {
      return BestNightRating.good;
    }
    if (score >= 35) {
      return BestNightRating.fair;
    }
    return BestNightRating.poor;
  }

  /// Returns the highest-scoring non-polar-day entry (earliest date on ties),
  /// or `null` if [entries] is empty or all nights are polar day.
  static BestNightEntry? bestOf(List<BestNightEntry> entries) {
    BestNightEntry? best;
    for (final BestNightEntry e in entries) {
      if (e.rating == BestNightRating.polarDay) {
        continue;
      }
      if (best == null || e.totalScore > best.totalScore) {
        best = e;
      }
    }
    return best;
  }

  static double _moonUpFraction({
    required Observer observer,
    required DateTime fromUtc,
    required DateTime toUtc,
  }) {
    final int spanMs = toUtc.toUtc().difference(fromUtc.toUtc()).inMilliseconds;
    if (spanMs <= 0) {
      final MoonState m = MoonState.at(fromUtc, observer);
      return m.isUp ? 1.0 : 0.0;
    }
    int upCount = 0;
    for (int i = 0; i < _moonSamples; i++) {
      final double t = _moonSamples == 1 ? 0.5 : i / (_moonSamples - 1);
      final DateTime instant = fromUtc.toUtc().add(
        Duration(milliseconds: (spanMs * t).round()),
      );
      if (MoonState.at(instant, observer).isUp) {
        upCount++;
      }
    }
    return upCount / _moonSamples;
  }
}
