import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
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

TonightPlan _stubPlan({
  required ObservingSite site,
  required LocalDate eveningDate,
  required NightWindow night,
  double moonIllumFraction = 0.05,
}) => TonightPlan(
  site: site,
  eveningDate: eveningDate,
  night: night,
  viewport: TimeSpan(night.start, night.end),
  grid: NightGrid(
    start: night.start,
    step: const Duration(minutes: 10),
    count: 2,
  ),
  darkSky: SkyBrightness.fromBortle(4),
  skyGlowCovered: true,
  instrument: const Instrument.nakedEye(),
  moon: MoonNightSummary(
    phaseAngleDeg: 165,
    illuminatedFraction: moonIllumFraction,
    isWaxing: true,
    maxAltitudeDeg: 12,
    isUpDuringDark: false,
  ),
  suitabilityScore: 90,
  suitability: NightSuitability.excellent,
  schedule: const NightSchedule(
    entries: <ScheduledObservation>[],
    unscheduled: <String>[],
    value: 0,
  ),
  targets: const <PlannedTarget>[],
  topRecommendations: const <PlannedTarget>[],
  visibleCount: 0,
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
  final DateTime dawn = DateTime.utc(2026, 12, 9, 21);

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
      final TonightPlan polarPlan = _stubPlan(
        site: tromso,
        eveningDate: const LocalDate(2026, 6, 21),
        night: NightWindow(
          start: DateTime.utc(2026, 6, 21, 10),
          end: DateTime.utc(2026, 6, 22, 10),
          solarMidnight: DateTime.utc(2026, 6, 21, 22, 45),
          sunAltitudeAtMidnightDeg: 3.1,
          darkness: Darkness.polarDay,
        ),
        moonIllumFraction: 0.02,
      );
      final WeatherForecast clear = _forecast(
        fetchedAtUtc: summerNow,
        startUtc: DateTime.utc(2026, 6, 21, 20),
        cloudPct: 5,
      );

      final ReminderEvaluationInput input = buildReminderInput(
        nowUtc: summerNow,
        site: tromso,
        plan: polarPlan,
        forecast: clear,
      );

      expect(input.siteId, 'tromso');
      expect(input.nightStartUtc, isNull);
      expect(input.nightEndUtc, isNull);
      expect(
        ReminderEngine.evaluate(input, const ReminderRuleSettings()),
        isEmpty,
      );
    });

    test('omits plan and forecasts when plan date is not tonight', () {
      final TonightPlan nextMonthPlan = _stubPlan(
        site: taipei,
        eveningDate: const LocalDate(2027, 1, 9),
        night: NightWindow(
          start: DateTime.utc(2027, 1, 9, 4),
          end: DateTime.utc(2027, 1, 10, 4),
          solarMidnight: DateTime.utc(2027, 1, 9, 16),
          sunAltitudeAtMidnightDeg: -75,
          darkness: Darkness.astronomical,
          astronomicalDusk: DateTime.utc(2027, 1, 9, 10, 30),
          astronomicalDawn: DateTime.utc(2027, 1, 9, 21),
        ),
        moonIllumFraction: 0.03,
      );
      final WeatherForecast fc = _forecast(
        fetchedAtUtc: nowUtc,
        startUtc: dusk,
        cloudPct: 10,
      );

      final ReminderEvaluationInput input = buildReminderInput(
        nowUtc: nowUtc,
        site: taipei,
        plan: nextMonthPlan,
        forecast: fc,
        previousForecast: fc,
      );

      expect(input.siteId, 'taipei');
      expect(input.siteName, 'Taipei');
      expect(input.nightStartUtc, isNull);
      expect(input.nightEndUtc, isNull);
      expect(input.moonIlluminationPct, isNull);
      expect(input.forecast, isNull);
      expect(input.previousForecast, isNull);
    });

    test(
      'populates night bounds, moon illumination, and forecasts for tonight',
      () {
        final TonightPlan tonightPlan = _stubPlan(
          site: taipei,
          eveningDate: const LocalDate(2026, 12, 9),
          night: NightWindow(
            start: DateTime.utc(2026, 12, 9, 4),
            end: DateTime.utc(2026, 12, 10, 4),
            solarMidnight: DateTime.utc(2026, 12, 9, 16),
            sunAltitudeAtMidnightDeg: -75,
            darkness: Darkness.astronomical,
            astronomicalDusk: dusk,
            astronomicalDawn: dawn,
          ),
        );
        final WeatherForecast prev = _forecast(
          fetchedAtUtc: nowUtc.subtract(const Duration(hours: 2)),
          startUtc: dusk,
          cloudPct: 80,
        );
        final WeatherForecast curr = _forecast(
          fetchedAtUtc: nowUtc,
          startUtc: dusk,
          cloudPct: 15,
        );

        final ReminderEvaluationInput input = buildReminderInput(
          nowUtc: nowUtc,
          site: taipei,
          plan: tonightPlan,
          forecast: curr,
          previousForecast: prev,
        );

        expect(input.siteId, 'taipei');
        expect(input.nightStartUtc, dusk);
        expect(input.nightEndUtc, dawn);
        expect(input.moonIlluminationPct, closeTo(5.0, 0.001));
        expect(input.forecast, same(curr));
        expect(input.previousForecast, same(prev));
      },
    );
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
