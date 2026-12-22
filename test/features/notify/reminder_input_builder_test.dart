import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/weather/weather_models.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/notify/reminder_input_builder.dart';

WeatherForecast _forecast({
  required DateTime fetchedAtUtc,
  required DateTime startUtc,
  required double cloudPct,
}) => WeatherForecast(
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  fetchedAtUtc: fetchedAtUtc,
  hourly: <HourlyWeather>[
    for (int i = 0; i < 8; i++)
      HourlyWeather(
        timeUtc: startUtc.add(Duration(hours: i)),
        cloudCoverPct: cloudPct,
        cloudLowPct: cloudPct,
        cloudMidPct: 0,
        cloudHighPct: 0,
        relativeHumidityPct: 55,
        dewPointC: 12,
        windSpeedKmh: 8,
        temperatureC: 18,
      ),
  ],
);

void main() {
  final ObservingSite taipei = ObservingSite(
    id: 'taipei',
    name: 'Taipei',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
    timeZoneId: 'Asia/Taipei',
  );
  // 2026-12-09 08:00 UTC = 2026-12-09 16:00 Asia/Taipei (tonight is 2026-12-09).
  final DateTime nowUtc = DateTime.utc(2026, 12, 9, 8);
  final DateTime dusk = DateTime.utc(2026, 12, 9, 10, 30);

  group('buildReminderInput', () {
    test('returns only nowUtc when site is null', () {
      final WeatherForecast fc = _forecast(
        fetchedAtUtc: nowUtc,
        startUtc: dusk,
        cloudPct: 10,
      );
      final ReminderEvaluationInput input = buildReminderInput(
        nowUtc: nowUtc,
        forecast: fc,
        previousForecast: fc,
      );

      expect(input.nowUtc, nowUtc);
      expect(input.siteId, isNull);
      expect(input.siteName, isNull);
      expect(input.nightStartUtc, isNull);
      expect(input.nightEndUtc, isNull);
      expect(input.moonIlluminationPct, isNull);
      expect(input.forecast, isNull);
      expect(input.previousForecast, isNull);
      expect(input.events, isEmpty);
    });

    test('keeps night bounds null during polar day', () {
      final ObservingSite tromso = ObservingSite(
        id: 'tromso',
        name: 'Tromso',
        latitudeDeg: 69.649,
        longitudeDeg: 18.955,
        elevationM: 10,
        timeZoneId: 'Europe/Berlin',
      );
      final DateTime summerNow = DateTime.utc(2026, 6, 21, 12);
      final ReminderNight night = reminderNightFor(tromso, summerNow);
      expect(night.darkStartUtc, isNull);
      expect(night.darkEndUtc, isNull);

      final ReminderEvaluationInput input = buildReminderInput(
        nowUtc: summerNow,
        site: tromso,
        night: night,
        forecast: _forecast(
          fetchedAtUtc: summerNow,
          startUtc: DateTime.utc(2026, 6, 21, 20),
          cloudPct: 5,
        ),
      );
      expect(
        ReminderEngine.evaluate(input, const ReminderRuleSettings()),
        isEmpty,
      );
    });

    test('before 06:00 local the night is the one that began yesterday', () {
      // 05:00 on 10 December in Taipei.
      final ReminderNight early = reminderNightFor(
        taipei,
        DateTime.utc(2026, 12, 9, 21),
      );
      final ReminderNight evening = reminderNightFor(
        taipei,
        DateTime.utc(2026, 12, 9, 12),
      );
      expect(early.darkStartUtc, evening.darkStartUtc);
      expect(early.darkStartUtc!.day, 9);
    });

    test('populates night bounds, moon illumination, and forecasts', () {
      // New moon on 2026-12-09.
      final ReminderNight night = reminderNightFor(taipei, nowUtc);
      final WeatherForecast fc = _forecast(
        fetchedAtUtc: nowUtc,
        startUtc: dusk,
        cloudPct: 15,
      );
      final ReminderEvaluationInput input = buildReminderInput(
        nowUtc: nowUtc,
        site: taipei,
        night: night,
        forecast: fc,
      );

      expect(input.siteId, 'taipei');
      expect(input.siteName, 'Taipei');
      expect(input.nightStartUtc, night.darkStartUtc);
      expect(input.nightEndUtc, night.darkEndUtc);
      expect(input.moonIlluminationPct, lessThan(5));
      expect(input.forecast, same(fc));
    });
  });

  group('ReminderController.updateForecast', () {
    test('rotates newer forecast for same site and ignores older ones', () {
      final ReminderController ctrl = ReminderController(clock: () => nowUtc);
      final WeatherForecast first = _forecast(
        fetchedAtUtc: DateTime.utc(2026, 12, 9, 6),
        startUtc: dusk,
        cloudPct: 80,
      );
      final WeatherForecast second = _forecast(
        fetchedAtUtc: DateTime.utc(2026, 12, 9, 8),
        startUtc: dusk,
        cloudPct: 20,
      );
      final WeatherForecast stale = _forecast(
        fetchedAtUtc: DateTime.utc(2026, 12, 9, 7),
        startUtc: dusk,
        cloudPct: 50,
      );

      ctrl.updateForecast('taipei', first);
      expect(ctrl.currentForecast, same(first));
      expect(ctrl.previousForecast, isNull);

      // Same timestamp does not rotate.
      ctrl.updateForecast('taipei', first);
      expect(ctrl.currentForecast, same(first));
      expect(ctrl.previousForecast, isNull);

      // Strictly newer timestamp rotates current into previous.
      ctrl.updateForecast('taipei', second);
      expect(ctrl.currentForecast, same(second));
      expect(ctrl.previousForecast, same(first));
      expect(ctrl.previousForecastFor('taipei'), same(first));
      expect(ctrl.previousForecastFor('other'), isNull);

      // Older timestamp is ignored.
      ctrl.updateForecast('taipei', stale);
      expect(ctrl.currentForecast, same(second));
      expect(ctrl.previousForecast, same(first));
    });

    test('clears previous forecast when site changes', () {
      final ReminderController ctrl = ReminderController(clock: () => nowUtc);
      final WeatherForecast first = _forecast(
        fetchedAtUtc: DateTime.utc(2026, 12, 9, 6),
        startUtc: dusk,
        cloudPct: 80,
      );
      final WeatherForecast second = _forecast(
        fetchedAtUtc: DateTime.utc(2026, 12, 9, 8),
        startUtc: dusk,
        cloudPct: 20,
      );
      final WeatherForecast otherSiteForecast = _forecast(
        fetchedAtUtc: DateTime.utc(2026, 12, 9, 9),
        startUtc: dusk,
        cloudPct: 10,
      );

      ctrl.updateForecast('taipei', first);
      ctrl.updateForecast('taipei', second);
      expect(ctrl.previousForecast, same(first));

      ctrl.updateForecast('hehuan', otherSiteForecast);
      expect(ctrl.forecastSiteKey, 'hehuan');
      expect(ctrl.currentForecast, same(otherSiteForecast));
      expect(ctrl.previousForecast, isNull);
      expect(ctrl.previousForecastFor('taipei'), isNull);
      expect(ctrl.previousForecastFor('hehuan'), isNull);
    });
  });
}
