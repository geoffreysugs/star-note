import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/core/store/user_database.dart' show PreferenceKeys;
import 'package:star_note/core/weather/weather_models.dart';

WeatherForecast _buildForecast({
  required DateTime startUtc,
  required int hours,
  required double cloudPct,
  double humidityPct = 55,
  double windKmh = 10,
}) {
  return WeatherForecast(
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    fetchedAtUtc: startUtc,
    hourly: <HourlyWeather>[
      for (int i = 0; i < hours; i++)
        HourlyWeather(
          timeUtc: startUtc.add(Duration(hours: i)),
          cloudCoverPct: cloudPct,
          cloudLowPct: cloudPct,
          cloudMidPct: 0,
          cloudHighPct: 0,
          relativeHumidityPct: humidityPct,
          dewPointC: 12,
          windSpeedKmh: windKmh,
          temperatureC: 18,
        ),
    ],
  );
}

void main() {
  final DateTime now = DateTime.utc(2026, 12, 20, 12);
  final DateTime nightStart = DateTime.utc(2026, 12, 21, 10);
  final DateTime nightEnd = DateTime.utc(2026, 12, 21, 20);

  group('ReminderEngine.clearNewMoon', () {
    test('triggers when night is clear, dark moon, and enough clear hours', () {
      final WeatherForecast forecast = _buildForecast(
        startUtc: nightStart,
        hours: 10,
        cloudPct: 12,
      );
      final List<ReminderItem> items = ReminderEngine.evaluate(
        ReminderEvaluationInput(
          nowUtc: now,
          siteId: 'taipei',
          siteName: 'Taipei',
          nightStartUtc: nightStart,
          nightEndUtc: nightEnd,
          moonIlluminationPct: 4.5,
          forecast: forecast,
        ),
        const ReminderRuleSettings(),
      );

      expect(items, hasLength(1));
      final ReminderItem item = items.single;
      expect(item.kind, ReminderRuleKind.clearNewMoon);
      expect(item.id, 'clear-new-moon:taipei:2026-12-21');
      expect(
        item.scheduledAtUtc,
        nightStart.subtract(const Duration(hours: 3)),
      );
      expect(item.moonIllumPct, closeTo(4.5, 0.001));
      expect(item.cloudPct, closeTo(12.0, 0.001));
      expect(item.clearHours, greaterThanOrEqualTo(3.0));
      expect(item.isDismissed, isFalse);
    });

    test('clamps scheduled time to now when already within lead window', () {
      final DateTime soonNow = nightStart.subtract(const Duration(minutes: 45));
      final List<ReminderItem> items = ReminderEngine.evaluate(
        ReminderEvaluationInput(
          nowUtc: soonNow,
          siteId: 'taipei',
          nightStartUtc: nightStart,
          nightEndUtc: nightEnd,
          moonIlluminationPct: 2.0,
          forecast: _buildForecast(startUtc: nightStart, hours: 8, cloudPct: 5),
        ),
        const ReminderRuleSettings(),
      );

      expect(items, hasLength(1));
      expect(items.single.scheduledAtUtc, soonNow);
      expect(items.single.isDueAt(soonNow), isTrue);
    });

    test('does not trigger when moon is too bright or sky is too cloudy', () {
      final WeatherForecast clear = _buildForecast(
        startUtc: nightStart,
        hours: 8,
        cloudPct: 10,
      );
      final WeatherForecast cloudy = _buildForecast(
        startUtc: nightStart,
        hours: 8,
        cloudPct: 55,
      );

      expect(
        ReminderEngine.evaluate(
          ReminderEvaluationInput(
            nowUtc: now,
            nightStartUtc: nightStart,
            nightEndUtc: nightEnd,
            moonIlluminationPct: 40,
            forecast: clear,
          ),
          const ReminderRuleSettings(),
        ),
        isEmpty,
      );
      expect(
        ReminderEngine.evaluate(
          ReminderEvaluationInput(
            nowUtc: now,
            nightStartUtc: nightStart,
            nightEndUtc: nightEnd,
            moonIlluminationPct: 3,
            forecast: cloudy,
          ),
          const ReminderRuleSettings(),
        ),
        isEmpty,
      );
    });

    test('respects disabled flag and dismissedIds', () {
      final ReminderEvaluationInput input = ReminderEvaluationInput(
        nowUtc: now,
        siteId: 'hehuan',
        nightStartUtc: nightStart,
        nightEndUtc: nightEnd,
        moonIlluminationPct: 3,
        forecast: _buildForecast(startUtc: nightStart, hours: 8, cloudPct: 8),
      );

      expect(
        ReminderEngine.evaluate(
          input,
          const ReminderRuleSettings(clearNewMoonEnabled: false),
        ),
        isEmpty,
      );

      final List<ReminderItem> dismissed = ReminderEngine.evaluate(
        input,
        const ReminderRuleSettings(),
        dismissedIds: <String>{'clear-new-moon:hehuan:2026-12-21'},
      );
      expect(dismissed.single.isDismissed, isTrue);
    });
  });

  group('ReminderEngine.eventStarting', () {
    test('includes upcoming events inside lookahead and skips others', () {
      final List<ReminderItem> items = ReminderEngine.evaluate(
        ReminderEvaluationInput(
          nowUtc: now,
          events: <UpcomingEventInput>[
            UpcomingEventInput(
              id: 'past-eclipse',
              kind: ReminderEventKind.solarEclipse,
              startsAtUtc: now.subtract(const Duration(hours: 5)),
              endsAtUtc: now.subtract(const Duration(hours: 2)),
            ),
            UpcomingEventInput(
              id: 'soon-eclipse',
              kind: ReminderEventKind.solarEclipse,
              startsAtUtc: now.add(const Duration(hours: 6)),
              endsAtUtc: now.add(const Duration(hours: 8)),
              eclipseKind: 'partial',
              obscuration: 0.42,
            ),
            UpcomingEventInput(
              id: 'soon-eclipse',
              kind: ReminderEventKind.solarEclipse,
              startsAtUtc: now.add(const Duration(hours: 6)),
            ),
            UpcomingEventInput(
              id: 'far-transit',
              kind: ReminderEventKind.planetaryTransit,
              startsAtUtc: now.add(const Duration(days: 30)),
              transitBody: 'mercury',
            ),
          ],
        ),
        const ReminderRuleSettings(),
      );

      expect(items, hasLength(1));
      expect(items.single.id, 'event:soon-eclipse');
      expect(items.single.scheduledAtUtc, now.add(const Duration(hours: 4)));
      expect(items.single.event?.eclipseKind, 'partial');
    });

    test('clamps lead time to now when event starts inside lead window', () {
      final List<ReminderItem> items = ReminderEngine.evaluate(
        ReminderEvaluationInput(
          nowUtc: now,
          events: <UpcomingEventInput>[
            UpcomingEventInput(
              id: 'imminent',
              kind: ReminderEventKind.other,
              startsAtUtc: now.add(const Duration(minutes: 30)),
              title: 'Geminids peak',
            ),
          ],
        ),
        const ReminderRuleSettings(),
      );

      expect(items.single.scheduledAtUtc, now);
      expect(items.single.isDueAt(now), isTrue);
    });
  });

  group('ReminderEngine.weatherImproving', () {
    test('triggers on significant cloud drop into observable range', () {
      final List<ReminderItem> items = ReminderEngine.evaluate(
        ReminderEvaluationInput(
          nowUtc: now,
          siteId: 'taipei',
          nightStartUtc: nightStart,
          nightEndUtc: nightEnd,
          previousForecast: _buildForecast(
            startUtc: nightStart,
            hours: 8,
            cloudPct: 80,
          ),
          forecast: _buildForecast(
            startUtc: nightStart,
            hours: 8,
            cloudPct: 25,
          ),
        ),
        const ReminderRuleSettings(),
      );

      expect(items, hasLength(1));
      final ReminderItem item = items.single;
      expect(item.kind, ReminderRuleKind.weatherImproving);
      expect(item.previousCloudPct, closeTo(80, 0.001));
      expect(item.cloudPct, closeTo(25, 0.001));
      expect(item.scheduledAtUtc, now);
    });

    test('skips small drops or still-overcast forecasts', () {
      final WeatherForecast overcast = _buildForecast(
        startUtc: nightStart,
        hours: 8,
        cloudPct: 95,
      );
      final WeatherForecast stillCloudy = _buildForecast(
        startUtc: nightStart,
        hours: 8,
        cloudPct: 60,
      );
      final WeatherForecast slightDrop = _buildForecast(
        startUtc: nightStart,
        hours: 8,
        cloudPct: 40,
      );
      final WeatherForecast moderate = _buildForecast(
        startUtc: nightStart,
        hours: 8,
        cloudPct: 30,
      );

      // Large drop (95 -> 60), but still overcast (> 45%).
      expect(
        ReminderEngine.evaluate(
          ReminderEvaluationInput(
            nowUtc: now,
            nightStartUtc: nightStart,
            nightEndUtc: nightEnd,
            previousForecast: overcast,
            forecast: stillCloudy,
          ),
          const ReminderRuleSettings(),
        ),
        isEmpty,
      );

      // Small drop (40 -> 30 < 25%).
      expect(
        ReminderEngine.evaluate(
          ReminderEvaluationInput(
            nowUtc: now,
            nightStartUtc: nightStart,
            nightEndUtc: nightEnd,
            previousForecast: slightDrop,
            forecast: moderate,
          ),
          const ReminderRuleSettings(),
        ),
        isEmpty,
      );
    });
  });

  group('ReminderEngine.partition', () {
    test('separates active, upcoming, and dismissed reminders', () {
      final ReminderItem due = ReminderItem(
        id: 'due',
        kind: ReminderRuleKind.weatherImproving,
        scheduledAtUtc: now,
      );
      final ReminderItem futureEarly = ReminderItem(
        id: 'future-1',
        kind: ReminderRuleKind.clearNewMoon,
        scheduledAtUtc: now.add(const Duration(hours: 3)),
      );
      final ReminderItem futureLate = ReminderItem(
        id: 'future-2',
        kind: ReminderRuleKind.eventStarting,
        scheduledAtUtc: now.add(const Duration(days: 1)),
      );
      final ReminderItem dismissed = ReminderItem(
        id: 'old',
        kind: ReminderRuleKind.clearNewMoon,
        scheduledAtUtc: now.subtract(const Duration(hours: 1)),
        isDismissed: true,
      );

      final ReminderSchedule schedule = ReminderEngine.partition(<ReminderItem>[
        futureLate,
        dismissed,
        due,
        futureEarly,
      ], now);

      expect(schedule.active.map((ReminderItem r) => r.id), <String>['due']);
      expect(schedule.upcoming.map((ReminderItem r) => r.id), <String>[
        'future-1',
        'future-2',
      ]);
      expect(schedule.dismissed.map((ReminderItem r) => r.id), <String>['old']);
      expect(schedule.nextUpcoming?.id, 'future-1');
    });
  });

  group('ReminderStore & ReminderRuleSettings', () {
    test(
      'persists under local.* keys and falls back on corrupt JSON',
      () async {
        final MemoryPreferenceStore prefs = MemoryPreferenceStore();
        final ReminderStore store = ReminderStore(prefs);

        expect(
          ReminderPreferenceKeys.settings.startsWith(
            PreferenceKeys.localPrefix,
          ),
          isTrue,
        );
        expect(
          ReminderPreferenceKeys.dismissedIds.startsWith(
            PreferenceKeys.localPrefix,
          ),
          isTrue,
        );

        const ReminderRuleSettings custom = ReminderRuleSettings(
          clearNewMoonEnabled: false,
          clearNewMoonMaxCloudPct: 20,
          eventLeadTime: Duration(minutes: 45),
          weatherMinCloudDropPct: 35,
        );
        await store.saveSettings(custom);
        expect(await store.loadSettings(), custom);

        final List<String> manyIds = <String>[
          for (int i = 0; i < ReminderStore.maxDismissedIds + 25; i++) 'id-$i',
        ];
        await store.saveDismissedIds(manyIds);
        final Set<String> loaded = await store.loadDismissedIds();
        expect(loaded.length, ReminderStore.maxDismissedIds);
        expect(loaded.contains('id-0'), isFalse);
        expect(
          loaded.contains('id-${ReminderStore.maxDismissedIds + 24}'),
          isTrue,
        );

        await prefs.setString(ReminderPreferenceKeys.settings, '{broken json');
        await prefs.setString(
          ReminderPreferenceKeys.dismissedIds,
          'not-a-list',
        );
        expect(await store.loadSettings(), const ReminderRuleSettings());
        expect(await store.loadDismissedIds(), isEmpty);
      },
    );

    test('clamps out-of-range settings during JSON decode', () {
      final ReminderRuleSettings decoded = ReminderRuleSettings.fromJson(
        <String, Object?>{
          'clearNewMoonMaxCloudPct': 200,
          'clearNewMoonMaxMoonIllumPct': -10,
          'eventLeadMinutes': 1,
          'weatherMinCloudDropPct': 0,
        },
      );
      expect(decoded.clearNewMoonMaxCloudPct, 100);
      expect(decoded.clearNewMoonMaxMoonIllumPct, 0);
      expect(decoded.eventLeadTime, const Duration(minutes: 5));
      expect(decoded.weatherMinCloudDropPct, 5);
    });
  });
}
