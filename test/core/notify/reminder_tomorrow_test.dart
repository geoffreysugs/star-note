import 'dart:convert';

import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/core/weather/weather_models.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/notify/reminder_input_builder.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';

WeatherForecast _forecast(
  DateTime startUtc, {
  required double cloudPct,
  int hours = 72,
  DateTime? fetchedAtUtc,
}) => WeatherForecast(
  latitudeDeg: 25.033,
  longitudeDeg: 121.565,
  fetchedAtUtc: fetchedAtUtc ?? startUtc,
  hourly: <HourlyWeather>[
    for (int i = 0; i < hours; i++)
      HourlyWeather(
        timeUtc: startUtc.add(Duration(hours: i)),
        cloudCoverPct: cloudPct,
        cloudLowPct: cloudPct,
        cloudMidPct: 0,
        cloudHighPct: 0,
        relativeHumidityPct: 55,
        dewPointC: 12,
        windSpeedKmh: 8,
      ),
  ],
);

void main() {
  // 16:00 in Taipei.
  final DateTime now = DateTime.utc(2027, 3, 7, 8);
  final DateTime tonight = DateTime.utc(2027, 3, 7, 11);
  final DateTime tomorrow = tonight.add(const Duration(days: 1));
  const Duration night = Duration(hours: 9);
  final DateTime midnight = DateTime.utc(2027, 3, 7, 16);

  ReminderEvaluationInput input({
    DateTime? at,
    double cloudPct = 5,
    double moonPct = 2,
    bool withTonight = false,
  }) => ReminderEvaluationInput(
    nowUtc: at ?? now,
    siteId: 'taipei',
    nightStartUtc: withTonight ? tonight : null,
    nightEndUtc: withTonight ? tonight.add(night) : null,
    moonIlluminationPct: withTonight ? moonPct : null,
    tomorrowStartUtc: tomorrow,
    tomorrowEndUtc: tomorrow.add(night),
    tomorrowMoonIlluminationPct: moonPct,
    tomorrowNoticeUntilUtc: midnight,
    forecast: _forecast(now, cloudPct: cloudPct),
  );

  List<ReminderItem> evaluate(ReminderEvaluationInput i) =>
      ReminderEngine.evaluate(i, const ReminderRuleSettings());

  test('announces a clear dark night the day before', () {
    final ReminderItem item = evaluate(input()).single;
    expect(item.isTomorrow, isTrue);
    expect(item.id, 'clear-new-moon:taipei:2027-03-08');
    expect(item.scheduledAtUtc, now);
    expect(item.expiresAtUtc, midnight);
    // Early in the day it waits for the usual afternoon time.
    expect(
      evaluate(input(at: DateTime.utc(2027, 3, 7, 1))).single.scheduledAtUtc,
      tonight.subtract(const Duration(hours: 3)),
    );
  });

  test('words it as tomorrow and says how sure it is', () {
    final NotificationPayload payload = ReminderCenterPage.buildPayload(
      lookupAppLocalizations(const Locale('en')),
      evaluate(input()).single,
      null,
    );
    expect(payload.title, startsWith('Tomorrow night'));
    expect(payload.body, contains('Forecast'));
    expect(payload.body, contains('check again tomorrow'));
  });

  test('says nothing when cloudy, moonlit, too late or switched off', () {
    expect(evaluate(input(cloudPct: 70)), isEmpty);
    expect(evaluate(input(moonPct: 60)), isEmpty);
    expect(evaluate(input(at: midnight)), isEmpty);
    expect(
      ReminderEngine.evaluate(
        input(),
        const ReminderRuleSettings(clearNewMoonEnabled: false),
      ),
      isEmpty,
    );
  });

  test('the night keeps one ID, so it is never sent twice', () {
    final List<ReminderItem> before = evaluate(input(withTonight: true));
    expect(before.map((ReminderItem i) => i.id).toSet(), hasLength(2));
    // A day later that night is "tonight".
    final ReminderItem onTheDay = evaluate(
      ReminderEvaluationInput(
        nowUtc: now.add(const Duration(days: 1)),
        siteId: 'taipei',
        nightStartUtc: tomorrow,
        nightEndUtc: tomorrow.add(night),
        moonIlluminationPct: 2,
        forecast: _forecast(now, cloudPct: 5),
      ),
    ).single;
    expect(onTheDay.id, before.last.id);
  });

  test('"tomorrow" is not offered between midnight and dawn', () {
    final ObservingSite site = ObservingSite(
      id: 'taipei',
      name: 'Taipei',
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 20,
      timeZoneId: 'Asia/Taipei',
    );
    final ReminderTomorrow afternoon = reminderTomorrowFor(site, now)!;
    expect(afternoon.noticeUntilUtc, midnight);
    expect(afternoon.night.darkStartUtc!.day, 8);
    expect(reminderTomorrowFor(site, DateTime.utc(2027, 3, 7, 18)), isNull);
  });

  test('a previous forecast covering too little is not compared', () {
    ReminderEvaluationInput with_(WeatherForecast previous) =>
        ReminderEvaluationInput(
          nowUtc: now,
          nightStartUtc: tonight,
          nightEndUtc: tonight.add(night),
          forecast: _forecast(now, cloudPct: 20),
          previousForecast: previous,
        );
    expect(evaluate(with_(_forecast(now, cloudPct: 80))), hasLength(1));
    expect(evaluate(with_(_forecast(now, cloudPct: 80, hours: 5))), isEmpty);
  });

  test('stored forecasts are trimmed, limited and survive bad data', () async {
    final MemoryPreferenceStore prefs = MemoryPreferenceStore();
    final ReminderStore store = ReminderStore(prefs);
    final WeatherForecast long = _forecast(
      now.subtract(const Duration(days: 1)),
      cloudPct: 40,
      hours: 24 * 14,
      fetchedAtUtc: now,
    );
    for (int i = 0; i < 7; i++) {
      await store.saveForecasts('site$i', (current: long, previous: long));
    }
    expect(await store.loadForecasts('site0'), isNull);
    final ReminderForecasts kept = (await store.loadForecasts('site6'))!;
    expect(kept.current.fetchedAtUtc, now);
    expect(kept.current.hourly.length, lessThanOrEqualTo(73));
    expect(kept.previous, isNotNull);
    final String raw = (await prefs.getString(
      ReminderPreferenceKeys.forecasts,
    ))!;
    expect(jsonDecode(raw), hasLength(ReminderStore.maxForecastSites));
    expect(raw.length, lessThan(200000));

    for (final String bad in <String>['{', '7', '[{"site":"a"}]']) {
      await prefs.setString(ReminderPreferenceKeys.forecasts, bad);
      expect(await store.loadForecasts('a'), isNull);
    }
  });
}
