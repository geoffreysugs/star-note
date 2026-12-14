import 'dart:async';
import 'dart:convert' show jsonEncode;
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/place_search.dart' show HttpReply;
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/weather/weather.dart';

String _openMeteoJson({
  required DateTime startUtc,
  required int hours,
  double cloudTotal = 10,
  double cloudLow = 5,
  double cloudMid = 5,
  double cloudHigh = 0,
  double humidity = 45,
  double dewPointC = 4.0,
  double temperatureC = 14.0,
  double wind10m = 6.0,
  double? gusts10m = 9.0,
  double? wind250 = 35.0,
}) {
  final List<String> times = <String>[];
  final List<double> cTot = <double>[];
  final List<double> cLow = <double>[];
  final List<double> cMid = <double>[];
  final List<double> cHigh = <double>[];
  final List<double> rh = <double>[];
  final List<double> dp = <double>[];
  final List<double> temp = <double>[];
  final List<double> w10 = <double>[];
  final List<double?> g10 = <double?>[];
  final List<double?> w250 = <double?>[];
  for (int i = 0; i < hours; i++) {
    final DateTime t = startUtc.toUtc().add(Duration(hours: i));
    final String iso =
        '${t.year.toString().padLeft(4, '0')}-'
        '${t.month.toString().padLeft(2, '0')}-'
        '${t.day.toString().padLeft(2, '0')}T'
        '${t.hour.toString().padLeft(2, '0')}:00';
    times.add(iso);
    cTot.add(cloudTotal);
    cLow.add(cloudLow);
    cMid.add(cloudMid);
    cHigh.add(cloudHigh);
    rh.add(humidity);
    dp.add(dewPointC);
    temp.add(temperatureC);
    w10.add(wind10m);
    g10.add(gusts10m);
    w250.add(wind250);
  }
  return jsonEncode(<String, Object?>{
    'latitude': 24.14,
    'longitude': 121.28,
    'hourly': <String, Object?>{
      'time': times,
      'cloud_cover': cTot,
      'cloud_cover_low': cLow,
      'cloud_cover_mid': cMid,
      'cloud_cover_high': cHigh,
      'relative_humidity_2m': rh,
      'dew_point_2m': dp,
      'temperature_2m': temp,
      'wind_speed_10m': w10,
      'wind_gusts_10m': g10,
      'wind_speed_250hPa': w250,
    },
  });
}

void main() {
  final DateTime baseUtc = DateTime.utc(2026, 12, 14, 10);

  group('OpenMeteoParser', () {
    test('builds valid Open-Meteo HTTPS URI with required parameters', () {
      final Uri uri = OpenMeteoParser.buildUri(
        latitudeDeg: 24.14234,
        longitudeDeg: 121.27512,
      );
      expect(uri.scheme, 'https');
      expect(uri.host, 'api.open-meteo.com');
      expect(uri.path, '/v1/forecast');
      expect(uri.queryParameters['latitude'], '24.14');
      expect(uri.queryParameters['longitude'], '121.28');
      expect(uri.queryParameters['timezone'], 'GMT');
      expect(uri.queryParameters['forecast_days'], '7');
      expect(uri.queryParameters['wind_speed_unit'], 'kmh');
      expect(
        uri.queryParameters['hourly'],
        contains('cloud_cover_low,cloud_cover_mid,cloud_cover_high'),
      );
    });

    test('rounds coordinates to 0.01 deg (~1 km) matching siteKey', () {
      final Uri uri = OpenMeteoParser.buildUri(
        latitudeDeg: 24.12345,
        longitudeDeg: 121.27345,
      );
      expect(uri.queryParameters['latitude'], '24.12');
      expect(uri.queryParameters['longitude'], '121.27');
    });

    test('parses hourly forecast and normalizes timestamps to UTC', () {
      final String body = _openMeteoJson(
        startUtc: baseUtc,
        hours: 6,
        cloudTotal: 25,
        cloudLow: 10,
        cloudMid: 15,
        cloudHigh: 20,
        humidity: 60,
        dewPointC: 6.5,
        temperatureC: 14.5,
        wind10m: 12,
        gusts10m: 18,
        wind250: 55,
      );
      final WeatherForecast fc = OpenMeteoParser.parseResponse(
        body,
        latitudeDeg: 24.142,
        longitudeDeg: 121.275,
        fetchedAtUtc: baseUtc,
      );
      expect(fc.hourly, hasLength(6));
      expect(fc.hourly.first.timeUtc, baseUtc);
      expect(fc.hourly.first.timeUtc.isUtc, isTrue);
      expect(fc.hourly.first.cloudLowPct, 10);
      expect(fc.hourly.first.cloudMidPct, 15);
      expect(fc.hourly.first.cloudHighPct, 20);
      expect(fc.hourly.first.relativeHumidityPct, 60);
      expect(fc.hourly.first.dewPointC, 6.5);
      expect(fc.hourly.first.temperatureC, 14.5);
      expect(fc.hourly.first.windSpeedKmh, 12);
      expect(fc.hourly.first.windGustsKmh, 18);
      expect(fc.hourly.first.windSpeed250hPaKmh, 55);
    });

    test('rejects error payloads and malformed JSON', () {
      expect(
        () => OpenMeteoParser.parseResponse(
          '{"error": true, "reason": "bad coordinates"}',
          latitudeDeg: 0,
          longitudeDeg: 0,
          fetchedAtUtc: baseUtc,
        ),
        throwsFormatException,
      );
      expect(
        () => OpenMeteoParser.parseResponse(
          'not-json',
          latitudeDeg: 0,
          longitudeDeg: 0,
          fetchedAtUtc: baseUtc,
        ),
        throwsFormatException,
      );
      expect(
        () => OpenMeteoParser.parseResponse(
          '{"hourly": {"time": ["2026-12-14T10:00"]}}',
          latitudeDeg: 0,
          longitudeDeg: 0,
          fetchedAtUtc: baseUtc,
        ),
        throwsFormatException,
      );
    });
  });

  group('WeatherForecast sampling and serialization', () {
    test('interpolates between hours and returns null outside range', () {
      final WeatherForecast fc = WeatherForecast(
        latitudeDeg: 24.14,
        longitudeDeg: 121.28,
        fetchedAtUtc: baseUtc,
        hourly: <HourlyWeather>[
          HourlyWeather(
            timeUtc: baseUtc,
            cloudCoverPct: 0,
            cloudLowPct: 0,
            cloudMidPct: 0,
            cloudHighPct: 0,
            relativeHumidityPct: 40,
            dewPointC: 4,
            windSpeedKmh: 10,
          ),
          HourlyWeather(
            timeUtc: baseUtc.add(const Duration(hours: 1)),
            cloudCoverPct: 80,
            cloudLowPct: 80,
            cloudMidPct: 0,
            cloudHighPct: 0,
            relativeHumidityPct: 80,
            dewPointC: 8,
            windSpeedKmh: 20,
          ),
        ],
      );

      final HourlyWeather? mid = fc.sampleAt(
        baseUtc.add(const Duration(minutes: 30)),
      );
      expect(mid, isNotNull);
      expect(mid!.cloudCoverPct, closeTo(40, 1e-6));
      expect(mid.relativeHumidityPct, closeTo(60, 1e-6));
      expect(mid.windSpeedKmh, closeTo(15, 1e-6));

      // Within 60 min edge tolerance returns edge sample; beyond returns null.
      expect(
        fc.sampleAt(baseUtc.subtract(const Duration(minutes: 30))),
        isNotNull,
      );
      expect(fc.sampleAt(baseUtc.add(const Duration(hours: 4))), isNull);

      // JSON round-trip.
      final WeatherForecast restored = WeatherForecast.parse(fc.encode());
      expect(restored.hourly, fc.hourly);
      expect(restored.fetchedAtUtc, fc.fetchedAtUtc);
    });
  });

  group('WeatherConditions', () {
    test('low clouds block more strongly than high cirrus of same %', () {
      final HourlyWeather lowDeck = HourlyWeather(
        timeUtc: baseUtc,
        cloudCoverPct: 80,
        cloudLowPct: 80,
        cloudMidPct: 0,
        cloudHighPct: 0,
        relativeHumidityPct: 60,
        dewPointC: 8,
        windSpeedKmh: 10,
      );
      final HourlyWeather highCirrus = HourlyWeather(
        timeUtc: baseUtc,
        cloudCoverPct: 80,
        cloudLowPct: 0,
        cloudMidPct: 0,
        cloudHighPct: 80,
        relativeHumidityPct: 60,
        dewPointC: 8,
        windSpeedKmh: 10,
      );
      expect(
        WeatherConditions.effectiveCloudFraction(lowDeck),
        greaterThan(WeatherConditions.effectiveCloudFraction(highCirrus)),
      );
    });

    test('distinguishes clear dry calm night, humid/dew night, and windy jet night', () {
      final HourlyAstronomyConditions ideal = WeatherConditions.evaluateHour(
        HourlyWeather(
          timeUtc: baseUtc,
          cloudCoverPct: 0,
          cloudLowPct: 0,
          cloudMidPct: 0,
          cloudHighPct: 0,
          relativeHumidityPct: 35,
          dewPointC: 1,
          temperatureC: 12,
          windSpeedKmh: 5,
          windGustsKmh: 7,
          windSpeed250hPaKmh: 30,
        ),
      );
      expect(ideal.transparency, TransparencyLevel.excellent);
      expect(ideal.seeing, SeeingLevel.excellent);
      expect(ideal.dewRisk, isFalse);

      final HourlyAstronomyConditions dewy = WeatherConditions.evaluateHour(
        HourlyWeather(
          timeUtc: baseUtc,
          cloudCoverPct: 10,
          cloudLowPct: 10,
          cloudMidPct: 0,
          cloudHighPct: 0,
          relativeHumidityPct: 94,
          dewPointC: 11.2,
          temperatureC: 12.0,
          windSpeedKmh: 5,
        ),
      );
      expect(dewy.dewRisk, isTrue);
      expect(dewy.transparencyIndex, lessThan(ideal.transparencyIndex));

      final HourlyAstronomyConditions turbulent =
          WeatherConditions.evaluateHour(
            HourlyWeather(
              timeUtc: baseUtc,
              cloudCoverPct: 0,
              cloudLowPct: 0,
              cloudMidPct: 0,
              cloudHighPct: 0,
              relativeHumidityPct: 40,
              dewPointC: 2,
              temperatureC: 12,
              windSpeedKmh: 35,
              windGustsKmh: 60,
              windSpeed250hPaKmh: 150,
            ),
          );
      expect(turbulent.seeingIndex, lessThan(0.30));
      expect(turbulent.seeing, anyOf(SeeingLevel.poor, SeeingLevel.bad));
    });

    test(
      'summarizes night verdict for go, marginal, stayHome, and out-of-range',
      () {
        WeatherForecast makeNight({
          required double cloud,
          required double humidity,
          required double wind,
        }) => WeatherForecast(
          latitudeDeg: 24.14,
          longitudeDeg: 121.28,
          fetchedAtUtc: baseUtc,
          hourly: <HourlyWeather>[
            for (int i = 0; i < 10; i++)
              HourlyWeather(
                timeUtc: baseUtc.add(Duration(hours: i)),
                cloudCoverPct: cloud,
                cloudLowPct: cloud,
                cloudMidPct: 0,
                cloudHighPct: 0,
                relativeHumidityPct: humidity,
                dewPointC: 4,
                temperatureC: 12,
                windSpeedKmh: wind,
                windSpeed250hPaKmh: 35,
              ),
          ],
        );

        final DateTime from = baseUtc.add(const Duration(hours: 1));
        final DateTime to = baseUtc.add(const Duration(hours: 8));

        final NightWeatherSummary? clearSummary =
            WeatherConditions.summarizeNight(
              makeNight(cloud: 5, humidity: 45, wind: 6),
              fromUtc: from,
              toUtc: to,
            );
        expect(clearSummary, isNotNull);
        expect(clearSummary!.verdict, ObservingVerdict.go);
        expect(clearSummary.verdictScore, greaterThanOrEqualTo(75));

        final NightWeatherSummary? partialSummary =
            WeatherConditions.summarizeNight(
              makeNight(cloud: 50, humidity: 70, wind: 18),
              fromUtc: from,
              toUtc: to,
            );
        expect(partialSummary, isNotNull);
        expect(partialSummary!.verdict, ObservingVerdict.marginal);

        final NightWeatherSummary? overcastSummary =
            WeatherConditions.summarizeNight(
              makeNight(cloud: 95, humidity: 90, wind: 25),
              fromUtc: from,
              toUtc: to,
            );
        expect(overcastSummary, isNotNull);
        expect(overcastSummary!.verdict, ObservingVerdict.stayHome);

        // Out of forecast range returns null.
        expect(
          WeatherConditions.summarizeNight(
            makeNight(cloud: 5, humidity: 45, wind: 6),
            fromUtc: baseUtc.add(const Duration(days: 10)),
            toUtc: baseUtc.add(const Duration(days: 10, hours: 6)),
          ),
          isNull,
        );
      },
    );
  });

  group('OpenMeteoService (mock HTTP, cache & offline fallback)', () {
    test(
      'fetches live, serves fresh cache, refreshes after TTL, deduplicates',
      () async {
        DateTime now = baseUtc;
        int calls = 0;
        final Completer<HttpReply> gate = Completer<HttpReply>();
        final MemoryWeatherCacheStore cache = MemoryWeatherCacheStore();
        final OpenMeteoService service = OpenMeteoService(
          cacheStore: cache,
          clock: () => now,
          get: (Uri uri, Map<String, String> headers) async {
            calls++;
            if (calls == 1) {
              return gate.future;
            }
            return (
              status: 200,
              body: _openMeteoJson(startUtc: now, hours: 24, cloudTotal: 20),
            );
          },
        );

        // Two concurrent calls share one HTTP request.
        final Future<WeatherFetchResult> f1 = service.fetch(
          latitudeDeg: 24.142,
          longitudeDeg: 121.275,
        );
        final Future<WeatherFetchResult> f2 = service.fetch(
          latitudeDeg: 24.142,
          longitudeDeg: 121.275,
        );
        gate.complete((
          status: 200,
          body: _openMeteoJson(startUtc: now, hours: 24, cloudTotal: 10),
        ));
        final List<WeatherFetchResult> both = await Future.wait(
          <Future<WeatherFetchResult>>[f1, f2],
        );
        expect(calls, 1);
        expect(both[0].source, WeatherDataSource.live);
        expect(both[1].source, WeatherDataSource.live);
        expect(cache.saves, 1);

        // Within TTL: served from cache without HTTP.
        now = now.add(const Duration(minutes: 20));
        final WeatherFetchResult cached = await service.fetch(
          latitudeDeg: 24.142,
          longitudeDeg: 121.275,
        );
        expect(calls, 1);
        expect(cached.source, WeatherDataSource.cache);

        // Force refresh bypasses TTL.
        final WeatherFetchResult forced = await service.fetch(
          latitudeDeg: 24.142,
          longitudeDeg: 121.275,
          forceRefresh: true,
        );
        expect(calls, 2);
        expect(forced.source, WeatherDataSource.live);
        expect(forced.forecast!.hourly.first.cloudCoverPct, 20);

        // After TTL expires, fetches live again.
        now = now.add(const Duration(hours: 2));
        final WeatherFetchResult expired = await service.fetch(
          latitudeDeg: 24.142,
          longitudeDeg: 121.275,
        );
        expect(calls, 3);
        expect(expired.source, WeatherDataSource.live);
      },
    );

    test('degrades to staleCache on offline/service/parse errors, or unavailable without cache', () async {
      DateTime now = baseUtc;
      final MemoryWeatherCacheStore cache = MemoryWeatherCacheStore();
      bool shouldThrow = false;
      int nextStatus = 200;
      String nextBody = _openMeteoJson(startUtc: baseUtc, hours: 12);

      final OpenMeteoService service = OpenMeteoService(
        cacheStore: cache,
        clock: () => now,
        cacheTtl: const Duration(minutes: 30),
        get: (Uri uri, Map<String, String> headers) async {
          if (shouldThrow) {
            throw const SocketException('offline');
          }
          return (status: nextStatus, body: nextBody);
        },
      );

      // Offline with no cache → unavailable.
      shouldThrow = true;
      final WeatherFetchResult noCacheOffline = await service.fetch(
        latitudeDeg: 25.0,
        longitudeDeg: 121.5,
      );
      expect(noCacheOffline.source, WeatherDataSource.unavailable);
      expect(noCacheOffline.hasData, isFalse);
      expect(noCacheOffline.error, WeatherServiceError.offline);

      // Seed cache with live response.
      shouldThrow = false;
      final WeatherFetchResult live = await service.fetch(
        latitudeDeg: 25.0,
        longitudeDeg: 121.5,
      );
      expect(live.source, WeatherDataSource.live);

      // Expire TTL and fail with offline → staleCache.
      now = now.add(const Duration(hours: 2));
      shouldThrow = true;
      final WeatherFetchResult staleOffline = await service.fetch(
        latitudeDeg: 25.0,
        longitudeDeg: 121.5,
      );
      expect(staleOffline.source, WeatherDataSource.staleCache);
      expect(staleOffline.isStale, isTrue);
      expect(staleOffline.hasData, isTrue);
      expect(staleOffline.error, WeatherServiceError.offline);

      // HTTP 503 → staleCache with serviceError.
      shouldThrow = false;
      nextStatus = 503;
      final WeatherFetchResult stale503 = await service.fetch(
        latitudeDeg: 25.0,
        longitudeDeg: 121.5,
      );
      expect(stale503.source, WeatherDataSource.staleCache);
      expect(stale503.error, WeatherServiceError.serviceError);

      // Bad JSON → staleCache with badResponse.
      nextStatus = 200;
      nextBody = '{"broken": true}';
      final WeatherFetchResult staleBad = await service.fetch(
        latitudeDeg: 25.0,
        longitudeDeg: 121.5,
      );
      expect(staleBad.source, WeatherDataSource.staleCache);
      expect(staleBad.error, WeatherServiceError.badResponse);
    });

    test(
      'FileWeatherCacheStore persists atomically and ignores corrupt files',
      () async {
        final Directory tmp = Directory.systemTemp.createTempSync(
          'star_note_weather_test_',
        );
        addTearDown(() {
          if (tmp.existsSync()) {
            tmp.deleteSync(recursive: true);
          }
        });

        final FileWeatherCacheStore store = FileWeatherCacheStore(tmp);
        final WeatherForecast fc = OpenMeteoParser.parseResponse(
          _openMeteoJson(startUtc: baseUtc, hours: 6),
          latitudeDeg: 24.14,
          longitudeDeg: 121.28,
          fetchedAtUtc: baseUtc,
        );

        await store.save('24.14_121.28', fc);
        final WeatherForecast? loaded = await store.load('24.14_121.28');
        expect(loaded, isNotNull);
        expect(loaded!.hourly, fc.hourly);
        expect(await store.load('0.00_0.00'), isNull);

        // Corrupt cache file is treated as a cache miss without throwing.
        store.fileFor('24.14_121.28').writeAsStringSync('{corrupt');
        expect(await store.load('24.14_121.28'), isNull);
      },
    );
  });

  group('ObservabilityModel weather modifier & TonightPlanner integration', () {
    const TargetPhotometry jupiter = TargetPhotometry(magnitude: -2.5);
    const TargetPhotometry m42 = TargetPhotometry(
      magnitude: 4.0,
      majorArcmin: 85,
      minorArcmin: 60,
    );
    final SkyBrightness darkSky = SkyBrightness.fromBortle(3);
    final Instrument scope = Instrument.telescope(apertureMm: 150);

    test('null weather leaves score unchanged with weatherFactor == 1.0', () {
      final Observability o = ObservabilityModel.score(
        target: m42,
        altitudeDeg: 60,
        darkSky: darkSky,
        sunAltitudeDeg: -25,
        instrument: scope,
      );
      expect(o.weatherFactor, 1.0);
      expect(o.score, greaterThan(80));
    });

    test('planets weight seeing more than DSOs; DSOs weight transparency & clouds more', () {
      // Clear sky, high transparency, terrible seeing (e.g. jet stream).
      const WeatherCondition badSeeing = WeatherCondition(
        effectiveCloudFraction: 0.0,
        transparency: 0.95,
        seeing: 0.15,
      );
      final double planetBadSeeing = ObservabilityModel.weatherFactor(
        badSeeing,
        sensitivity: WeatherSensitivity.planetary,
      );
      final double dsoBadSeeing = ObservabilityModel.weatherFactor(badSeeing);
      expect(planetBadSeeing, lessThan(dsoBadSeeing - 0.30));

      // Thin clouds + hazy transparency, but calm laminar seeing.
      const WeatherCondition hazyCalm = WeatherCondition(
        effectiveCloudFraction: 0.25,
        transparency: 0.25,
        seeing: 0.95,
      );
      final double planetHazy = ObservabilityModel.weatherFactor(
        hazyCalm,
        sensitivity: WeatherSensitivity.planetary,
      );
      final double dsoHazy = ObservabilityModel.weatherFactor(hazyCalm);
      expect(dsoHazy, lessThan(planetHazy - 0.25));
    });

    test('overcast weather drops score and reports LimitingFactor.weather', () {
      final Observability overcast = ObservabilityModel.score(
        target: jupiter,
        altitudeDeg: 60,
        darkSky: darkSky,
        sunAltitudeDeg: -25,
        instrument: scope,
        weather: const WeatherCondition(
          effectiveCloudFraction: 0.95,
          transparency: 0.05,
          seeing: 0.5,
        ),
        weatherSensitivity: WeatherSensitivity.planetary,
      );
      expect(overcast.score, lessThan(10));
      expect(overcast.limitingFactor, LimitingFactor.weather);
    });

    test('TonightPlanner applies forecast to target scores and NightWeatherSummary', () {
      final ObservingSite site = ObservingSite(
        id: 'hehuan',
        name: 'Hehuanshan',
        latitudeDeg: 24.142,
        longitudeDeg: 121.275,
        elevationM: 3275,
        timeZoneId: 'Asia/Taipei',
      );
      final List<CatalogCandidate> candidates = <CatalogCandidate>[
        CatalogCandidate.fromBody(Body.jupiter),
        const CatalogCandidate(
          id: 'NGC1976',
          designation: 'M42',
          englishName: 'Orion Nebula',
          category: TargetCategory.nebula,
          dsoType: 'HII',
          raHours: 5.588,
          decDeg: -5.391,
          photometry: m42,
        ),
      ];

      final WeatherForecast clearFc = OpenMeteoParser.parseResponse(
        _openMeteoJson(
          startUtc: DateTime.utc(2026, 12, 14, 6),
          hours: 36,
          cloudTotal: 5,
          cloudLow: 5,
          cloudMid: 0,
          cloudHigh: 0,
          humidity: 40,
          wind10m: 6,
          wind250: 30,
        ),
        latitudeDeg: site.latitudeDeg,
        longitudeDeg: site.longitudeDeg,
        fetchedAtUtc: DateTime.utc(2026, 12, 14, 10),
      );
      final WeatherForecast cloudyFc = OpenMeteoParser.parseResponse(
        _openMeteoJson(
          startUtc: DateTime.utc(2026, 12, 14, 6),
          hours: 36,
          cloudTotal: 90,
          cloudLow: 90,
          cloudMid: 0,
          cloudHigh: 0,
          humidity: 92,
          wind10m: 30,
          wind250: 110,
        ),
        latitudeDeg: site.latitudeDeg,
        longitudeDeg: site.longitudeDeg,
        fetchedAtUtc: DateTime.utc(2026, 12, 14, 10),
      );

      final TonightPlan clearPlan = TonightPlanner.build(
        site: site,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: scope,
        darkSky: darkSky,
        candidates: candidates,
        weatherForecast: clearFc,
      );
      final TonightPlan cloudyPlan = TonightPlanner.build(
        site: site,
        eveningDate: const LocalDate(2026, 12, 14),
        instrument: scope,
        darkSky: darkSky,
        candidates: candidates,
        weatherForecast: cloudyFc,
      );

      expect(clearPlan.weather, isNotNull);
      expect(clearPlan.weather!.verdict, ObservingVerdict.go);
      expect(cloudyPlan.weather, isNotNull);
      expect(cloudyPlan.weather!.verdict, ObservingVerdict.stayHome);

      final PlannedTarget clearM42 = clearPlan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'NGC1976',
      );
      final PlannedTarget cloudyM42 = cloudyPlan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'NGC1976',
      );
      expect(cloudyM42.bestScore, lessThan(clearM42.bestScore * 0.25));
      expect(cloudyM42.bestLimitingFactor, LimitingFactor.weather);
    });

    test('cloud cover is only applied once in weatherFactor scoring path', () {
      // Pure 30% cloud with ideal transparency and seeing → 0.7^1.4.
      final double dso30 = ObservabilityModel.weatherFactor(
        const WeatherCondition(
          effectiveCloudFraction: 0.3,
          transparency: 1.0,
          seeing: 1.0,
        ),
      );
      expect(dso30, closeTo(math.pow(0.7, 1.4).toDouble(), 0.01));

      // Evaluate a 30% low-cloud hour and verify evaluateHour →
      // toObservabilityCondition → weatherFactor matches direct cloud-free
      // transparency and cloud-independent seeing.
      final HourlyWeather clearRef = HourlyWeather(
        timeUtc: baseUtc,
        cloudCoverPct: 0,
        cloudLowPct: 0,
        cloudMidPct: 0,
        cloudHighPct: 0,
        relativeHumidityPct: 60,
        dewPointC: 6.0,
        temperatureC: 14.0,
        windSpeedKmh: 10.0,
        windGustsKmh: 14.0,
        windSpeed250hPaKmh: 55.0,
      );
      final HourlyWeather partlyCloudy = HourlyWeather(
        timeUtc: baseUtc,
        cloudCoverPct: 30,
        cloudLowPct: 30,
        cloudMidPct: 0,
        cloudHighPct: 0,
        relativeHumidityPct: 60,
        dewPointC: 6.0,
        temperatureC: 14.0,
        windSpeedKmh: 10.0,
        windGustsKmh: 14.0,
        windSpeed250hPaKmh: 55.0,
      );

      final HourlyAstronomyConditions clearEval =
          WeatherConditions.evaluateHour(clearRef);
      final HourlyAstronomyConditions cloudyEval =
          WeatherConditions.evaluateHour(partlyCloudy);

      // Cloud-free transparency and seeing must not be penalized by clouds.
      expect(
        cloudyEval.aerosolTransparencyIndex,
        closeTo(clearEval.aerosolTransparencyIndex, 1e-12),
      );
      expect(cloudyEval.seeingIndex, closeTo(clearEval.seeingIndex, 1e-12));

      final WeatherCondition obsCond =
          WeatherConditions.toObservabilityCondition(cloudyEval);
      final double fromPipeline = ObservabilityModel.weatherFactor(obsCond);
      final double direct = ObservabilityModel.weatherFactor(
        WeatherCondition(
          effectiveCloudFraction: 0.3,
          transparency: clearEval.aerosolTransparencyIndex,
          seeing: clearEval.seeingIndex,
        ),
      );
      expect(fromPipeline, closeTo(direct, 1e-12));
    });
  });
}
