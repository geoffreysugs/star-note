// Evaluates the next 7–14 observing nights for a site by combining real lunar
// darkness (phase illumination and time the Moon spends above the horizon during
// the darkest window) with Open-Meteo weather forecasts when available.

import 'dart:math' as math;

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
    this.weatherWeight = 0.0,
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

  /// Weight (0..1) applied to [weather] in [totalScore], or 0 when no weather
  /// forecast covers this night (or during polar day).
  final double weatherWeight;

  bool get hasWeather => weather != null;
}

/// Computes multi-night observing quality rankings for the next 7–14 nights.
abstract final class BestNightsCalendar {
  /// Minimum fraction of the darkest window that must have hourly weather
  /// samples before weather is folded into the night's score.
  static const double minWeatherCoverage = 0.8;

  /// Number of sample points across the darkest window used to estimate how
  /// long the Moon stays above the horizon.
  static const int _moonSamples = 5;

  /// Returns the weather weight for a forecast [leadNights] nights ahead
  /// (0 = tonight). Forecast reliability drops past a few days, so weather
  /// weight steps down from 65% (nights 0–4) to 50% (nights 5–9) and 35%
  /// (nights 10+).
  static double weatherWeightForLead(int leadNights) {
    if (leadNights < 5) {
      return 0.65;
    }
    if (leadNights < 10) {
      return 0.50;
    }
    return 0.35;
  }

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
      entries.add(
        evaluateNight(
          site: site,
          date: date,
          forecast: forecast,
          leadNights: i,
        ),
      );
    }
    return List<BestNightEntry>.unmodifiable(entries);
  }

  /// Evaluates a single evening [date] at [site] with optional [forecast] and
  /// [leadNights] offset from the calendar start date (0 = tonight).
  static BestNightEntry evaluateNight({
    required ObservingSite site,
    required LocalDate date,
    WeatherForecast? forecast,
    int leadNights = 0,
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

    final NightWeatherSummary? rawWeather = forecast == null
        ? null
        : WeatherConditions.summarizeNight(
            forecast,
            fromUtc: darkWindow.from,
            toUtc: darkWindow.to,
          );
    final int expectedHours = math.max(
      1,
      darkWindow.to.difference(darkWindow.from).inMinutes ~/ 60,
    );
    final NightWeatherSummary? weather =
        (rawWeather != null &&
            rawWeather.sampleCount >=
                (expectedHours * minWeatherCoverage).ceil())
        ? rawWeather
        : null;

    final double appliedWeatherWeight = weather == null
        ? 0.0
        : weatherWeightForLead(leadNights);
    final double appliedMoonWeight = 1.0 - appliedWeatherWeight;

    final int totalScore = weather == null
        ? moonScore
        : (appliedWeatherWeight * weather.verdictScore +
                  appliedMoonWeight * moonScore)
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
      weatherWeight: appliedWeatherWeight,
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
  ///
  /// When at least one night has weather coverage, only weather-backed nights
  /// compete for the top pick. Moon-only scores (up to 100 on a new moon) are
  /// not directly comparable to weather-weighted scores (where even a clear
  /// night typically scores around 80), so mixing the two would wrongly favor
  /// an unforecasted night over a verified clear night.
  static BestNightEntry? bestOf(List<BestNightEntry> entries) {
    final bool anyWeather = entries.any(
      (BestNightEntry e) =>
          e.rating != BestNightRating.polarDay && e.hasWeather,
    );
    BestNightEntry? best;
    for (final BestNightEntry e in entries) {
      if (e.rating == BestNightRating.polarDay) {
        continue;
      }
      if (anyWeather && !e.hasWeather) {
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
