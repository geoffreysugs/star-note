import 'dart:math' as math;

import '../sky/observability.dart' show WeatherCondition;
import 'weather_models.dart';

/// Estimates astronomical transparency, seeing, dew risk, and an overall
/// "worth heading out" verdict from Open-Meteo meteorological data.
abstract final class WeatherConditions {
  /// Evaluates a single [HourlyWeather] sample.
  static HourlyAstronomyConditions evaluateHour(HourlyWeather weather) {
    final double effCloudFrac = effectiveCloudFraction(weather);
    final double? dewSpread = weather.temperatureC == null
        ? null
        : weather.temperatureC! - weather.dewPointC;
    final bool dewRisk =
        (dewSpread != null && dewSpread <= 2.5) ||
        weather.relativeHumidityPct >= 88.0;

    final double trans = _transparencyIndex(
      effectiveCloudFraction: effCloudFrac,
      relativeHumidityPct: weather.relativeHumidityPct,
      dewSpreadC: dewSpread,
    );
    final double seeing = _seeingIndex(
      windSpeedKmh: weather.windSpeedKmh,
      windGustsKmh: weather.windGustsKmh,
      windSpeed250hPaKmh: weather.windSpeed250hPaKmh,
      effectiveCloudFraction: effCloudFrac,
    );

    return HourlyAstronomyConditions(
      timeUtc: weather.timeUtc,
      weather: weather,
      effectiveCloudPct: effCloudFrac * 100.0,
      transparencyIndex: trans,
      transparency: transparencyLevel(trans),
      seeingIndex: seeing,
      seeing: seeingLevel(seeing),
      dewSpreadC: dewSpread,
      dewRisk: dewRisk,
    );
  }

  /// Converts an [HourlyAstronomyConditions] sample into a [WeatherCondition]
  /// for [ObservabilityModel.score].
  static WeatherCondition toObservabilityCondition(
    HourlyAstronomyConditions conditions,
  ) => WeatherCondition(
    effectiveCloudFraction: (conditions.effectiveCloudPct / 100.0).clamp(
      0.0,
      1.0,
    ),
    transparency: conditions.transparencyIndex,
    seeing: conditions.seeingIndex,
  );

  /// Weighted cloud obstruction in `0..1` (low clouds block completely, mid
  /// clouds strongly, high cirrus partially).
  static double effectiveCloudFraction(HourlyWeather w) {
    final double low = (w.cloudLowPct / 100.0).clamp(0.0, 1.0);
    final double mid = (w.cloudMidPct / 100.0).clamp(0.0, 1.0);
    final double high = (w.cloudHighPct / 100.0).clamp(0.0, 1.0);
    final double total = (w.cloudCoverPct / 100.0).clamp(0.0, 1.0);
    final double layerSum = low + mid + high;
    if (layerSum == 0.0 && total > 0.0) {
      return total;
    }
    // Independent-layer overlap weighted by optical thickness.
    final double weighted =
        1.0 - (1.0 - low) * (1.0 - 0.85 * mid) * (1.0 - 0.55 * high);
    // Floor at half the reported total cloud cover when low/mid/high are sparse.
    return math.max(weighted, 0.5 * total).clamp(0.0, 1.0);
  }

  static double _transparencyIndex({
    required double effectiveCloudFraction,
    required double relativeHumidityPct,
    double? dewSpreadC,
  }) {
    final double cloudClear = (1.0 - effectiveCloudFraction).clamp(0.0, 1.0);
    // Dry air (<= 45% RH) has minimal aerosol swelling; humid air (> 50%)
    // steadily degrades transparency via haze and scattered light.
    final double rhExcess = ((relativeHumidityPct - 45.0) / 55.0).clamp(
      0.0,
      1.0,
    );
    final double humidityFactor = 1.0 - 0.48 * rhExcess * rhExcess;

    double dewFactor = 1.0;
    if (dewSpreadC != null && dewSpreadC < 3.0) {
      // Approaching saturation indicates mist/fog risk.
      final double deficit = ((3.0 - dewSpreadC) / 3.0).clamp(0.0, 1.0);
      dewFactor = 1.0 - 0.30 * deficit;
    }
    return (cloudClear * humidityFactor * dewFactor).clamp(0.0, 1.0);
  }

  static double _seeingIndex({
    required double windSpeedKmh,
    required double effectiveCloudFraction,
    double? windGustsKmh,
    double? windSpeed250hPaKmh,
  }) {
    // Surface wind boundary-layer turbulence.
    final double surfaceExcess = ((windSpeedKmh - 8.0) / 37.0).clamp(0.0, 1.0);
    final double surfaceFactor = 1.0 - 0.65 * surfaceExcess;

    // Gustiness adds low-level eddies and shakes telescopes.
    double gustFactor = 1.0;
    if (windGustsKmh != null && windGustsKmh > windSpeedKmh + 8.0) {
      final double gustSpread = ((windGustsKmh - windSpeedKmh - 8.0) / 25.0)
          .clamp(0.0, 1.0);
      gustFactor = 1.0 - 0.25 * gustSpread;
    }

    // Upper-tropospheric jet stream (250 hPa) drives high-frequency scintillation.
    double jetFactor = 1.0;
    if (windSpeed250hPaKmh != null) {
      final double jetExcess = ((windSpeed250hPaKmh - 45.0) / 115.0).clamp(
        0.0,
        1.0,
      );
      jetFactor = 1.0 - 0.55 * jetExcess;
    }

    // Frontal/convective cloud cover modestly correlates with unstable air.
    final double stabilityFactor = 1.0 - 0.15 * effectiveCloudFraction;

    return (surfaceFactor * gustFactor * jetFactor * stabilityFactor).clamp(
      0.0,
      1.0,
    );
  }

  static TransparencyLevel transparencyLevel(double index) {
    if (index >= 0.80) {
      return TransparencyLevel.excellent;
    }
    if (index >= 0.62) {
      return TransparencyLevel.aboveAverage;
    }
    if (index >= 0.42) {
      return TransparencyLevel.average;
    }
    if (index >= 0.22) {
      return TransparencyLevel.belowAverage;
    }
    return TransparencyLevel.poor;
  }

  static SeeingLevel seeingLevel(double index) {
    if (index >= 0.80) {
      return SeeingLevel.excellent;
    }
    if (index >= 0.62) {
      return SeeingLevel.good;
    }
    if (index >= 0.42) {
      return SeeingLevel.average;
    }
    if (index >= 0.22) {
      return SeeingLevel.poor;
    }
    return SeeingLevel.bad;
  }

  /// Summarizes [forecast] across `[fromUtc, toUtc]` (typically the night's
  /// darkest period or full viewport).
  ///
  /// Returns `null` when [forecast] does not cover the requested window.
  static NightWeatherSummary? summarizeNight(
    WeatherForecast forecast, {
    required DateTime fromUtc,
    required DateTime toUtc,
  }) {
    final List<HourlyWeather> samples = forecast.slice(fromUtc, toUtc);
    if (samples.isEmpty) {
      return null;
    }
    final List<HourlyAstronomyConditions> evals = <HourlyAstronomyConditions>[
      for (final HourlyWeather w in samples) evaluateHour(w),
    ];
    final int n = evals.length;

    double sumCloud = 0;
    double sumLow = 0;
    double sumMid = 0;
    double sumHigh = 0;
    double sumEffCloud = 0;
    double minCloud = 100;
    double sumRh = 0;
    double sumDew = 0;
    double sumWind = 0;
    double maxWind = 0;
    double sumTrans = 0;
    double sumSeeing = 0;
    bool anyDewRisk = false;
    int clearSamples = 0;

    for (final HourlyAstronomyConditions c in evals) {
      final HourlyWeather w = c.weather;
      sumCloud += w.cloudCoverPct;
      sumLow += w.cloudLowPct;
      sumMid += w.cloudMidPct;
      sumHigh += w.cloudHighPct;
      sumEffCloud += c.effectiveCloudPct;
      if (w.cloudCoverPct < minCloud) {
        minCloud = w.cloudCoverPct;
      }
      sumRh += w.relativeHumidityPct;
      sumDew += w.dewPointC;
      sumWind += w.windSpeedKmh;
      if (w.windSpeedKmh > maxWind) {
        maxWind = w.windSpeedKmh;
      }
      sumTrans += c.transparencyIndex;
      sumSeeing += c.seeingIndex;
      if (c.dewRisk) {
        anyDewRisk = true;
      }
      if (c.effectiveCloudPct <= 35.0) {
        clearSamples++;
      }
    }

    final double meanCloud = sumCloud / n;
    final double meanEffCloud = sumEffCloud / n;
    final double meanTrans = sumTrans / n;
    final double meanSeeing = sumSeeing / n;
    final double meanWind = sumWind / n;

    // Estimate clear hours proportionally across the window duration.
    final double windowHours = math.max(
      1.0,
      toUtc.toUtc().difference(fromUtc.toUtc()).inMinutes / 60.0,
    );
    final double clearHours = n == 1
        ? (clearSamples > 0 ? windowHours : 0.0)
        : (clearSamples / n) * windowHours;

    // Composite "worth heading out" score (0..100).
    final double cloudPts = 55.0 * (1.0 - meanEffCloud / 100.0).clamp(0.0, 1.0);
    final double transPts = 20.0 * meanTrans;
    final double seeingPts = 15.0 * meanSeeing;
    final double windCalm = 1.0 - ((maxWind - 15.0) / 35.0).clamp(0.0, 1.0);
    final double windPts = 10.0 * windCalm;
    double rawScore = cloudPts + transPts + seeingPts + windPts;
    if (maxWind >= 40.0) {
      rawScore -= 12.0;
    }
    if (anyDewRisk && meanEffCloud > 45.0) {
      rawScore -= 5.0;
    }
    final int score = rawScore.round().clamp(0, 100);

    final ObservingVerdict verdict;
    if (meanEffCloud >= 75.0 && clearHours < 1.0) {
      verdict = ObservingVerdict.stayHome;
    } else if (score >= 65 && (clearHours >= 1.5 || meanEffCloud <= 40.0)) {
      verdict = ObservingVerdict.go;
    } else if (score >= 38) {
      verdict = ObservingVerdict.marginal;
    } else {
      verdict = ObservingVerdict.stayHome;
    }

    return NightWeatherSummary(
      meanCloudPct: meanCloud,
      meanCloudLowPct: sumLow / n,
      meanCloudMidPct: sumMid / n,
      meanCloudHighPct: sumHigh / n,
      minCloudPct: minCloud,
      meanHumidityPct: sumRh / n,
      meanDewPointC: sumDew / n,
      meanWindKmh: meanWind,
      maxWindKmh: maxWind,
      transparencyIndex: meanTrans,
      transparency: transparencyLevel(meanTrans),
      seeingIndex: meanSeeing,
      seeing: seeingLevel(meanSeeing),
      dewRisk: anyDewRisk,
      clearHours: clearHours,
      verdictScore: score,
      verdict: verdict,
      sampleCount: n,
    );
  }
}
