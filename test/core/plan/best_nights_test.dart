import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/best_nights.dart';
import 'package:star_note/core/plan/tonight_plan.dart' show LocalDate;
import 'package:star_note/core/weather/weather.dart';

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  late final ObservingSite taipei;
  late final ObservingSite tromso;

  setUpAll(() {
    taipei = ObservingSite(
      id: 'taipei',
      name: 'Taipei',
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 20,
      timeZoneId: 'Asia/Taipei',
    );
    tromso = ObservingSite(
      id: 'tromso',
      name: 'Tromso',
      latitudeDeg: 69.649,
      longitudeDeg: 18.955,
      elevationM: 10,
      timeZoneId: 'Europe/Berlin',
    );
  });

  WeatherForecast makeUniformForecast({
    required DateTime startUtc,
    required int hours,
    required double cloudPct,
    double humidityPct = 55,
    double windKmh = 8,
  }) {
    final List<HourlyWeather> list = <HourlyWeather>[
      for (int i = 0; i < hours; i++)
        HourlyWeather(
          timeUtc: startUtc.add(Duration(hours: i)),
          cloudCoverPct: cloudPct,
          cloudLowPct: cloudPct,
          cloudMidPct: 0,
          cloudHighPct: 0,
          relativeHumidityPct: humidityPct,
          dewPointC: 12,
          temperatureC: 18,
          windSpeedKmh: windKmh,
          windSpeed250hPaKmh: 35,
        ),
    ];
    return WeatherForecast(
      latitudeDeg: taipei.latitudeDeg,
      longitudeDeg: taipei.longitudeDeg,
      fetchedAtUtc: startUtc,
      hourly: list,
    );
  }

  group('BestNightsCalendar.computeMoonScore', () {
    test('scores new moon as 100 under astronomical darkness', () {
      expect(
        BestNightsCalendar.computeMoonScore(
          illuminatedFraction: 0.0,
          moonUpFraction: 1.0,
          darkness: Darkness.astronomical,
        ),
        100,
      );
    });

    test('penalizes full moon up all night heavily', () {
      final int fullAllNight = BestNightsCalendar.computeMoonScore(
        illuminatedFraction: 1.0,
        moonUpFraction: 1.0,
        darkness: Darkness.astronomical,
      );
      final int fullDownAllNight = BestNightsCalendar.computeMoonScore(
        illuminatedFraction: 1.0,
        moonUpFraction: 0.0,
        darkness: Darkness.astronomical,
      );
      expect(fullAllNight, 0);
      expect(fullDownAllNight, 80);
    });

    test('applies twilight caps and returns 0 on polar day', () {
      expect(
        BestNightsCalendar.computeMoonScore(
          illuminatedFraction: 0,
          moonUpFraction: 0,
          darkness: Darkness.nautical,
        ),
        82,
      );
      expect(
        BestNightsCalendar.computeMoonScore(
          illuminatedFraction: 0,
          moonUpFraction: 0,
          darkness: Darkness.civil,
        ),
        60,
      );
      expect(
        BestNightsCalendar.computeMoonScore(
          illuminatedFraction: 0,
          moonUpFraction: 0,
          darkness: Darkness.bright,
        ),
        40,
      );
      expect(
        BestNightsCalendar.computeMoonScore(
          illuminatedFraction: 0,
          moonUpFraction: 0,
          darkness: Darkness.polarDay,
        ),
        0,
      );
    });
  });

  group('BestNightsCalendar.ratingForScore', () {
    test('maps thresholds consistently', () {
      expect(BestNightsCalendar.ratingForScore(75), BestNightRating.excellent);
      expect(BestNightsCalendar.ratingForScore(74), BestNightRating.good);
      expect(BestNightsCalendar.ratingForScore(55), BestNightRating.good);
      expect(BestNightsCalendar.ratingForScore(54), BestNightRating.fair);
      expect(BestNightsCalendar.ratingForScore(35), BestNightRating.fair);
      expect(BestNightsCalendar.ratingForScore(34), BestNightRating.poor);
    });
  });

  group('BestNightsCalendar.weatherWeightForLead', () {
    test('steps down from 65% to 50% to 35% with forecast lead nights', () {
      expect(BestNightsCalendar.weatherWeightForLead(0), 0.65);
      expect(BestNightsCalendar.weatherWeightForLead(4), 0.65);
      expect(BestNightsCalendar.weatherWeightForLead(5), 0.50);
      expect(BestNightsCalendar.weatherWeightForLead(9), 0.50);
      expect(BestNightsCalendar.weatherWeightForLead(10), 0.35);
      expect(BestNightsCalendar.weatherWeightForLead(13), 0.35);
    });
  });

  group('BestNightsCalendar.compute', () {
    test('produces sequential 7-night and 14-night lists', () {
      const LocalDate start = LocalDate(2026, 12, 8);
      final List<BestNightEntry> week = BestNightsCalendar.compute(
        site: taipei,
        startDate: start,
        nights: 7,
      );
      expect(week, hasLength(7));
      expect(week.first.eveningDate, start);
      expect(week.last.eveningDate, start.addDays(6));

      final List<BestNightEntry> fortnight = BestNightsCalendar.compute(
        site: taipei,
        startDate: start,
      );
      expect(fortnight, hasLength(14));
      expect(fortnight.last.eveningDate, start.addDays(13));
    });

    test('new moon scores higher than full moon in moon-only mode', () {
      final BestNightEntry newMoonNight = BestNightsCalendar.evaluateNight(
        site: taipei,
        date: const LocalDate(2026, 12, 9),
      );
      final BestNightEntry fullMoonNight = BestNightsCalendar.evaluateNight(
        site: taipei,
        date: const LocalDate(2026, 12, 24),
      );
      expect(newMoonNight.hasWeather, isFalse);
      expect(newMoonNight.totalScore, newMoonNight.moonScore);
      expect(newMoonNight.moonScore, greaterThan(85));
      expect(fullMoonNight.moonScore, lessThan(25));
      expect(newMoonNight.totalScore, greaterThan(fullMoonNight.totalScore));
    });

    test(
      'combines weather with moon and falls back to moon-only beyond forecast',
      () {
        const LocalDate start = LocalDate(2026, 12, 9);
        // Cover only the first 2 days with clear skies.
        final WeatherForecast clearForecast = makeUniformForecast(
          startUtc: DateTime.utc(2026, 12, 9),
          hours: 52,
          cloudPct: 5,
        );
        final WeatherForecast overcastForecast = makeUniformForecast(
          startUtc: DateTime.utc(2026, 12, 9),
          hours: 52,
          cloudPct: 95,
          humidityPct: 92,
          windKmh: 38,
        );

        final List<BestNightEntry> clearEntries = BestNightsCalendar.compute(
          site: taipei,
          startDate: start,
          nights: 7,
          forecast: clearForecast,
        );
        final List<BestNightEntry> cloudyEntries = BestNightsCalendar.compute(
          site: taipei,
          startDate: start,
          nights: 7,
          forecast: overcastForecast,
        );

        expect(clearEntries.first.hasWeather, isTrue);
        expect(cloudyEntries.first.hasWeather, isTrue);
        expect(
          clearEntries.first.totalScore,
          greaterThan(cloudyEntries.first.totalScore),
        );

        // Day 6 is beyond the 52h forecast window.
        expect(clearEntries.last.hasWeather, isFalse);
        expect(clearEntries.last.totalScore, clearEntries.last.moonScore);
      },
    );

    test('handles polar day and bestOf returns null when all polar day', () {
      final List<BestNightEntry> entries = BestNightsCalendar.compute(
        site: tromso,
        startDate: const LocalDate(2026, 6, 20),
        nights: 7,
      );
      expect(
        entries.every(
          (BestNightEntry e) => e.rating == BestNightRating.polarDay,
        ),
        isTrue,
      );
      expect(entries.every((BestNightEntry e) => e.totalScore == 0), isTrue);
      expect(BestNightsCalendar.bestOf(entries), isNull);
    });

    test('bestOf returns earliest night on score ties', () {
      final BestNightEntry a = BestNightsCalendar.evaluateNight(
        site: tromso,
        date: const LocalDate(2026, 6, 20),
      );
      final BestNightEntry b = BestNightsCalendar.evaluateNight(
        site: taipei,
        date: const LocalDate(2026, 12, 9),
      );
      final BestNightEntry c = BestNightsCalendar.evaluateNight(
        site: taipei,
        date: const LocalDate(2026, 12, 10),
      );
      final BestNightEntry forcedC = BestNightEntry(
        eveningDate: c.eveningDate,
        night: c.night,
        moonAtMidnight: c.moonAtMidnight,
        moonUpFraction: c.moonUpFraction,
        moonScore: b.moonScore,
        weather: null,
        totalScore: b.totalScore,
        rating: b.rating,
      );
      expect(
        BestNightsCalendar.bestOf(<BestNightEntry>[a, b, forcedC])?.eveningDate,
        b.eveningDate,
      );
    });

    test('falls back to moon-only when forecast covers only first 40% of dark window', () {
      const LocalDate date = LocalDate(2026, 12, 9);
      final BestNightEntry baseline = BestNightsCalendar.evaluateNight(
        site: taipei,
        date: date,
      );
      final ({DateTime from, DateTime to}) dark = baseline.night.darkestPeriod!;
      final int totalHours = dark.to.difference(dark.from).inMinutes ~/ 60;
      final int partialHours = (totalHours * 0.4).floor();
      expect(partialHours, greaterThanOrEqualTo(1));

      final WeatherForecast partialForecast = makeUniformForecast(
        startUtc: DateTime.utc(
          dark.from.year,
          dark.from.month,
          dark.from.day,
          dark.from.hour,
        ),
        hours: partialHours,
        cloudPct: 95,
        humidityPct: 92,
        windKmh: 38,
      );

      final BestNightEntry evaluated = BestNightsCalendar.evaluateNight(
        site: taipei,
        date: date,
        forecast: partialForecast,
      );
      expect(evaluated.hasWeather, isFalse);
      expect(evaluated.weatherWeight, 0.0);
      expect(evaluated.totalScore, evaluated.moonScore);
    });

    test(
      'bestOf prefers weather-backed nights over higher moon-only scores',
      () {
        final BestNightEntry baseA = BestNightsCalendar.evaluateNight(
          site: taipei,
          date: const LocalDate(2026, 12, 9),
          forecast: makeUniformForecast(
            startUtc: DateTime.utc(2026, 12, 9),
            hours: 48,
            cloudPct: 20,
          ),
        );
        final BestNightEntry baseB = BestNightsCalendar.evaluateNight(
          site: taipei,
          date: const LocalDate(2026, 12, 10),
        );
        expect(baseA.weather, isNotNull);

        final BestNightEntry withWeather70 = BestNightEntry(
          eveningDate: baseA.eveningDate,
          night: baseA.night,
          moonAtMidnight: baseA.moonAtMidnight,
          moonUpFraction: baseA.moonUpFraction,
          moonScore: baseA.moonScore,
          weather: baseA.weather,
          totalScore: 70,
          rating: BestNightsCalendar.ratingForScore(70),
          weatherWeight: 0.65,
        );
        final BestNightEntry moonOnly95 = BestNightEntry(
          eveningDate: baseB.eveningDate,
          night: baseB.night,
          moonAtMidnight: baseB.moonAtMidnight,
          moonUpFraction: baseB.moonUpFraction,
          moonScore: 95,
          weather: null,
          totalScore: 95,
          rating: BestNightsCalendar.ratingForScore(95),
        );

        expect(
          BestNightsCalendar.bestOf(<BestNightEntry>[moonOnly95, withWeather70])
              ?.eveningDate,
          withWeather70.eveningDate,
        );
      },
    );

    test('compute applies decreasing weather weight over 14 nights', () {
      const LocalDate start = LocalDate(2026, 12, 9);
      final WeatherForecast forecast = makeUniformForecast(
        startUtc: DateTime.utc(2026, 12, 9),
        hours: 15 * 24,
        cloudPct: 5,
      );
      final List<BestNightEntry> entries = BestNightsCalendar.compute(
        site: taipei,
        startDate: start,
        forecast: forecast,
      );

      expect(entries[0].weatherWeight, 0.65);
      expect(entries[4].weatherWeight, 0.65);
      expect(entries[5].weatherWeight, 0.50);
      expect(entries[9].weatherWeight, 0.50);
      expect(entries[10].weatherWeight, 0.35);
      expect(entries[13].weatherWeight, 0.35);
    });
  });
}
