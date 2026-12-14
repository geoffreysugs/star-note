import 'dart:convert' show JsonEncoder, jsonDecode;

/// One hourly meteorological sample from Open-Meteo (all timestamps UTC).
class HourlyWeather {
  HourlyWeather({
    required DateTime timeUtc,
    required this.cloudCoverPct,
    required this.cloudLowPct,
    required this.cloudMidPct,
    required this.cloudHighPct,
    required this.relativeHumidityPct,
    required this.dewPointC,
    required this.windSpeedKmh,
    this.temperatureC,
    this.windGustsKmh,
    this.windSpeed250hPaKmh,
  }) : timeUtc = timeUtc.toUtc();

  factory HourlyWeather.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('hourly weather entry is not an object');
    }
    final Object? rawTime = json['timeUtc'];
    if (rawTime is! String) {
      throw const FormatException('hourly weather timeUtc is missing');
    }
    final DateTime? time = DateTime.tryParse(rawTime)?.toUtc();
    if (time == null) {
      throw const FormatException('hourly weather timeUtc is invalid');
    }

    double reqDouble(String key) {
      final Object? v = json[key];
      if (v is num && v.isFinite) {
        return v.toDouble();
      }
      throw FormatException('hourly weather "$key" is missing or invalid');
    }

    double? optDouble(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is num && v.isFinite) {
        return v.toDouble();
      }
      throw FormatException('hourly weather "$key" is mistyped');
    }

    return HourlyWeather(
      timeUtc: time,
      cloudCoverPct: reqDouble('cloudCoverPct').clamp(0.0, 100.0),
      cloudLowPct: reqDouble('cloudLowPct').clamp(0.0, 100.0),
      cloudMidPct: reqDouble('cloudMidPct').clamp(0.0, 100.0),
      cloudHighPct: reqDouble('cloudHighPct').clamp(0.0, 100.0),
      relativeHumidityPct: reqDouble('relativeHumidityPct').clamp(0.0, 100.0),
      dewPointC: reqDouble('dewPointC'),
      windSpeedKmh: reqDouble('windSpeedKmh').clamp(0.0, 500.0),
      temperatureC: optDouble('temperatureC'),
      windGustsKmh: optDouble('windGustsKmh')?.clamp(0.0, 500.0),
      windSpeed250hPaKmh: optDouble('windSpeed250hPaKmh')?.clamp(0.0, 600.0),
    );
  }

  final DateTime timeUtc;

  /// Total cloud cover, 0..100%.
  final double cloudCoverPct;

  /// Low-level cloud cover (< 3 km), 0..100%.
  final double cloudLowPct;

  /// Mid-level cloud cover (3–8 km), 0..100%.
  final double cloudMidPct;

  /// High-level cloud cover (> 8 km, cirrus), 0..100%.
  final double cloudHighPct;

  /// Relative humidity at 2 m, 0..100%.
  final double relativeHumidityPct;

  /// Dew point temperature at 2 m, °C.
  final double dewPointC;

  /// Wind speed at 10 m, km/h.
  final double windSpeedKmh;

  /// Air temperature at 2 m, °C (optional, used for dew spread).
  final double? temperatureC;

  /// Wind gusts at 10 m, km/h (optional, used for surface turbulence).
  final double? windGustsKmh;

  /// Upper-level jet-stream wind speed at 250 hPa, km/h (optional, used for seeing).
  final double? windSpeed250hPaKmh;

  /// Linearly interpolates between [a] and [b] at fraction [t] in `0..1`.
  static HourlyWeather lerp(HourlyWeather a, HourlyWeather b, double t) {
    final double clamped = t.clamp(0.0, 1.0);
    double mix(double x, double y) => x + (y - x) * clamped;
    double? mixOpt(double? x, double? y) {
      if (x != null && y != null) {
        return mix(x, y);
      }
      return clamped < 0.5 ? (x ?? y) : (y ?? x);
    }

    final int dtUs = b.timeUtc.difference(a.timeUtc).inMicroseconds;
    final DateTime time = a.timeUtc.add(
      Duration(microseconds: (dtUs * clamped).round()),
    );
    return HourlyWeather(
      timeUtc: time,
      cloudCoverPct: mix(a.cloudCoverPct, b.cloudCoverPct),
      cloudLowPct: mix(a.cloudLowPct, b.cloudLowPct),
      cloudMidPct: mix(a.cloudMidPct, b.cloudMidPct),
      cloudHighPct: mix(a.cloudHighPct, b.cloudHighPct),
      relativeHumidityPct: mix(a.relativeHumidityPct, b.relativeHumidityPct),
      dewPointC: mix(a.dewPointC, b.dewPointC),
      windSpeedKmh: mix(a.windSpeedKmh, b.windSpeedKmh),
      temperatureC: mixOpt(a.temperatureC, b.temperatureC),
      windGustsKmh: mixOpt(a.windGustsKmh, b.windGustsKmh),
      windSpeed250hPaKmh: mixOpt(a.windSpeed250hPaKmh, b.windSpeed250hPaKmh),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'timeUtc': timeUtc.toIso8601String(),
    'cloudCoverPct': cloudCoverPct,
    'cloudLowPct': cloudLowPct,
    'cloudMidPct': cloudMidPct,
    'cloudHighPct': cloudHighPct,
    'relativeHumidityPct': relativeHumidityPct,
    'dewPointC': dewPointC,
    'windSpeedKmh': windSpeedKmh,
    if (temperatureC != null) 'temperatureC': temperatureC,
    if (windGustsKmh != null) 'windGustsKmh': windGustsKmh,
    if (windSpeed250hPaKmh != null) 'windSpeed250hPaKmh': windSpeed250hPaKmh,
  };

  @override
  bool operator ==(Object other) =>
      other is HourlyWeather &&
      other.timeUtc == timeUtc &&
      other.cloudCoverPct == cloudCoverPct &&
      other.cloudLowPct == cloudLowPct &&
      other.cloudMidPct == cloudMidPct &&
      other.cloudHighPct == cloudHighPct &&
      other.relativeHumidityPct == relativeHumidityPct &&
      other.dewPointC == dewPointC &&
      other.windSpeedKmh == windSpeedKmh &&
      other.temperatureC == temperatureC &&
      other.windGustsKmh == windGustsKmh &&
      other.windSpeed250hPaKmh == windSpeed250hPaKmh;

  @override
  int get hashCode => Object.hash(
    timeUtc,
    cloudCoverPct,
    cloudLowPct,
    cloudMidPct,
    cloudHighPct,
    relativeHumidityPct,
    dewPointC,
    windSpeedKmh,
    temperatureC,
    windGustsKmh,
    windSpeed250hPaKmh,
  );
}

/// Multi-day hourly weather forecast for a specific site coordinate.
class WeatherForecast {
  WeatherForecast({
    required this.latitudeDeg,
    required this.longitudeDeg,
    required DateTime fetchedAtUtc,
    required List<HourlyWeather> hourly,
  }) : fetchedAtUtc = fetchedAtUtc.toUtc(),
       hourly = List<HourlyWeather>.unmodifiable(
         List<HourlyWeather>.of(hourly)..sort(
           (HourlyWeather a, HourlyWeather b) => a.timeUtc.compareTo(b.timeUtc),
         ),
       );

  factory WeatherForecast.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('weather forecast cache is not an object');
    }
    final Object? lat = json['latitudeDeg'];
    final Object? lon = json['longitudeDeg'];
    final Object? fetched = json['fetchedAtUtc'];
    final Object? rawHourly = json['hourly'];
    if (lat is! num ||
        !lat.isFinite ||
        lon is! num ||
        !lon.isFinite ||
        fetched is! String ||
        rawHourly is! List<Object?>) {
      throw const FormatException('weather forecast cache fields are invalid');
    }
    final DateTime? fetchedAt = DateTime.tryParse(fetched)?.toUtc();
    if (fetchedAt == null) {
      throw const FormatException('weather forecast fetchedAtUtc is invalid');
    }
    final List<HourlyWeather> items = <HourlyWeather>[
      for (final Object? item in rawHourly) HourlyWeather.fromJson(item),
    ];
    if (items.isEmpty) {
      throw const FormatException('weather forecast has no hourly entries');
    }
    return WeatherForecast(
      latitudeDeg: lat.toDouble(),
      longitudeDeg: lon.toDouble(),
      fetchedAtUtc: fetchedAt,
      hourly: items,
    );
  }

  static WeatherForecast parse(String text) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      throw FormatException('invalid weather cache JSON: ${e.message}');
    }
    return WeatherForecast.fromJson(decoded);
  }

  final double latitudeDeg;
  final double longitudeDeg;
  final DateTime fetchedAtUtc;
  final List<HourlyWeather> hourly;

  static const Duration _edgeTolerance = Duration(minutes: 60);

  /// Interpolated weather at [instantUtc], or `null` if [instantUtc] lies
  /// outside the forecast coverage (beyond [_edgeTolerance] from the ends).
  HourlyWeather? sampleAt(DateTime instantUtc) {
    if (hourly.isEmpty) {
      return null;
    }
    final DateTime t = instantUtc.toUtc();
    final HourlyWeather first = hourly.first;
    final HourlyWeather last = hourly.last;
    if (t.isBefore(first.timeUtc)) {
      return first.timeUtc.difference(t) <= _edgeTolerance ? first : null;
    }
    if (t.isAfter(last.timeUtc)) {
      return t.difference(last.timeUtc) <= _edgeTolerance ? last : null;
    }
    // Binary search for the rightmost entry <= t.
    int lo = 0;
    int hi = hourly.length - 1;
    while (lo < hi) {
      final int mid = (lo + hi + 1) >> 1;
      if (!hourly[mid].timeUtc.isAfter(t)) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    final HourlyWeather left = hourly[lo];
    if (left.timeUtc == t || lo == hourly.length - 1) {
      return left;
    }
    final HourlyWeather right = hourly[lo + 1];
    final int spanUs = right.timeUtc.difference(left.timeUtc).inMicroseconds;
    if (spanUs <= 0) {
      return left;
    }
    final double frac = t.difference(left.timeUtc).inMicroseconds / spanUs;
    return HourlyWeather.lerp(left, right, frac);
  }

  /// Hourly samples falling inside `[fromUtc, toUtc]`.
  ///
  /// When the window lies between two adjacent forecast hours (shorter than 1 h),
  /// falls back to the midpoint interpolated sample if covered.
  List<HourlyWeather> slice(DateTime fromUtc, DateTime toUtc) {
    final DateTime a = fromUtc.toUtc();
    final DateTime b = toUtc.toUtc();
    if (hourly.isEmpty || b.isBefore(a)) {
      return const <HourlyWeather>[];
    }
    final List<HourlyWeather> inside = <HourlyWeather>[
      for (final HourlyWeather h in hourly)
        if (!h.timeUtc.isBefore(a) && !h.timeUtc.isAfter(b)) h,
    ];
    if (inside.isNotEmpty) {
      return inside;
    }
    final DateTime mid = a.add(
      Duration(microseconds: b.difference(a).inMicroseconds ~/ 2),
    );
    final HourlyWeather? s = sampleAt(mid);
    return s == null ? const <HourlyWeather>[] : <HourlyWeather>[s];
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'version': 1,
    'latitudeDeg': latitudeDeg,
    'longitudeDeg': longitudeDeg,
    'fetchedAtUtc': fetchedAtUtc.toIso8601String(),
    'hourly': <Map<String, Object?>>[
      for (final HourlyWeather h in hourly) h.toJson(),
    ],
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());
}

/// Estimated atmospheric transparency (clarity for faint deep-sky targets).
enum TransparencyLevel { excellent, aboveAverage, average, belowAverage, poor }

/// Estimated atmospheric seeing (steadiness for high-power planetary viewing).
enum SeeingLevel { excellent, good, average, poor, bad }

/// Plain-language "is tonight worth going out?" verdict derived from weather.
enum ObservingVerdict { go, marginal, stayHome }

/// Astronomical observing conditions derived from one [HourlyWeather] sample.
class HourlyAstronomyConditions {
  const HourlyAstronomyConditions({
    required this.timeUtc,
    required this.weather,
    required this.effectiveCloudPct,
    required this.aerosolTransparencyIndex,
    required this.transparencyIndex,
    required this.transparency,
    required this.seeingIndex,
    required this.seeing,
    required this.dewRisk,
    this.dewSpreadC,
  });

  final DateTime timeUtc;
  final HourlyWeather weather;

  /// Cloud obstruction weighted by altitude layer (low > mid > high), 0..100%.
  final double effectiveCloudPct;

  /// Cloud-free atmospheric transparency from humidity and dew spread, 0..1.
  ///
  /// Passed to [ObservabilityModel.score] so cloud cover is not counted twice.
  final double aerosolTransparencyIndex;

  /// Overall transparency including cloud cover, 0..1 (1 = crystal clear, dry).
  final double transparencyIndex;
  final TransparencyLevel transparency;

  /// Normalized atmospheric seeing, 0..1 (1 = steady laminar air).
  final double seeingIndex;
  final SeeingLevel seeing;

  /// Temperature minus dew point in °C when temperature is available.
  final double? dewSpreadC;

  /// True when optics are likely to fog up without dew heaters.
  final bool dewRisk;
}

/// Aggregated weather and observing verdict across one night's dark window.
class NightWeatherSummary {
  const NightWeatherSummary({
    required this.meanCloudPct,
    required this.meanCloudLowPct,
    required this.meanCloudMidPct,
    required this.meanCloudHighPct,
    required this.minCloudPct,
    required this.meanHumidityPct,
    required this.meanDewPointC,
    required this.meanWindKmh,
    required this.maxWindKmh,
    required this.transparencyIndex,
    required this.transparency,
    required this.seeingIndex,
    required this.seeing,
    required this.dewRisk,
    required this.clearHours,
    required this.verdictScore,
    required this.verdict,
    required this.sampleCount,
  });

  final double meanCloudPct;
  final double meanCloudLowPct;
  final double meanCloudMidPct;
  final double meanCloudHighPct;
  final double minCloudPct;
  final double meanHumidityPct;
  final double meanDewPointC;
  final double meanWindKmh;
  final double maxWindKmh;
  final double transparencyIndex;
  final TransparencyLevel transparency;
  final double seeingIndex;
  final SeeingLevel seeing;
  final bool dewRisk;

  /// Hours inside the dark window with effective cloud cover <= 35%.
  final double clearHours;

  /// 0..100 composite weather suitability score.
  final int verdictScore;
  final ObservingVerdict verdict;
  final int sampleCount;
}

/// Provenance of weather data returned by [OpenMeteoService].
enum WeatherDataSource {
  /// Freshly downloaded from Open-Meteo.
  live,

  /// Served from local cache within its freshness window.
  cache,

  /// Network fetch failed; serving older cached forecast for offline fallback.
  staleCache,

  /// Network fetch failed and no local cache exists for this site.
  unavailable,
}

/// Typed failure reason when Open-Meteo cannot be reached or parsed.
enum WeatherServiceError {
  /// No connection, DNS failure, TLS error, or timeout.
  offline,

  /// Server returned a non-200 HTTP status.
  serviceError,

  /// Response body could not be parsed as expected Open-Meteo JSON.
  badResponse,
}

/// Typed result of fetching weather for a site.
class WeatherFetchResult {
  const WeatherFetchResult({required this.source, this.forecast, this.error});

  final WeatherDataSource source;
  final WeatherForecast? forecast;
  final WeatherServiceError? error;

  bool get hasData => forecast != null;
  bool get isStale => source == WeatherDataSource.staleCache;
}
