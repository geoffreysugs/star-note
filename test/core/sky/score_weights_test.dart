import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/score_weights.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

void main() {
  final List<Instrument> all = <Instrument>[
    const Instrument.nakedEye(),
    Instrument.binoculars(apertureMm: 50, magnification: 10),
    Instrument.telescope(apertureMm: 200),
  ];
  const WeatherCondition hazy = WeatherCondition(
    effectiveCloudFraction: 0.4,
    transparency: 0.6,
    seeing: 0.5,
  );

  /// Every combination of target, altitude, sky, instrument and weather.
  void forEachCase(
    void Function(Observability Function(ScoreWeights) score) check,
  ) {
    for (final double mag in <double>[-1, 4, 7, 10, 14]) {
      for (final double? size in <double?>[null, 30]) {
        for (final double alt in <double>[-5, 0, 5, 12, 25, 60]) {
          for (final int bortle in <int>[2, 8]) {
            for (final Instrument instrument in all) {
              for (final WeatherCondition? weather in <WeatherCondition?>[
                null,
                hazy,
              ]) {
                check(
                  (ScoreWeights w) => ObservabilityModel.score(
                    target: TargetPhotometry(
                      magnitude: mag,
                      majorArcmin: size,
                      minorArcmin: size,
                    ),
                    altitudeDeg: alt,
                    darkSky: SkyBrightness.fromBortle(bortle),
                    sunAltitudeDeg: -30,
                    instrument: instrument,
                    weather: weather,
                    weights: w,
                  ),
                );
              }
            }
          }
        }
      }
    }
  }

  final List<ScoreWeights> samples = <ScoreWeights>[
    for (final double a in <double>[0, 2])
      for (final double s in <double>[0, 2])
        for (final double e in <double>[0, 2])
          for (final double w in <double>[0, 2])
            for (final double d in <double>[0, 2])
              ScoreWeights(
                altitude: a,
                skyBrightness: s,
                equipment: e,
                weather: w,
                difficulty: d,
              ),
  ];

  test('default weights reproduce the v1 formula exactly', () {
    expect(ScoreWeights().isDefault, isTrue);
    forEachCase((score) {
      final Observability o = score(ScoreWeights.standard);
      expect(score(ScoreWeights()).score, o.score);
      final double? margin = o.marginMag;
      if (margin == null) return;
      expect(
        o.score,
        100 *
            (1 / (1 + math.exp(-ObservabilityModel.marginSlope * margin))) *
            ObservabilityModel.altitudeFactor(o.altitudeDeg, 10) *
            o.weatherFactor,
      );
    });
  });

  test('a barely changed weight stays close to the default score', () {
    forEachCase((score) {
      expect(
        score(ScoreWeights(altitude: 1.000001)).score,
        closeTo(score(ScoreWeights.standard).score, 0.001),
      );
    });
  });

  test('weighted scores stay in range and never reveal the impossible', () {
    forEachCase((score) {
      final Observability standard = score(ScoreWeights.standard);
      final double? margin = standard.marginMag;
      for (final ScoreWeights w in samples) {
        final Observability o = score(w);
        expect(o.score, inInclusiveRange(0, 100));
        expect(o.limitingFactor, standard.limitingFactor);
        if (standard.altitudeDeg <= 10) {
          expect(o.score, 0);
        }
        if (margin != null && margin < 0) {
          expect(o.score, lessThanOrEqualTo(standard.score));
        }
      }
    });
  });

  test('a horizon obstruction and overcast stay at zero', () {
    final ScoreWeights off = ScoreWeights(
      altitude: 0,
      skyBrightness: 0,
      equipment: 0,
      weather: 0,
    );
    Observability score({double horizon = 0, WeatherCondition? weather}) =>
        ObservabilityModel.score(
          target: const TargetPhotometry(magnitude: 1),
          altitudeDeg: 30,
          darkSky: SkyBrightness.fromBortle(3),
          sunAltitudeDeg: -30,
          instrument: const Instrument.nakedEye(),
          horizonAltitudeDeg: horizon,
          weather: weather,
          weights: off,
        );
    expect(score().score, 100);
    expect(score(horizon: 40).score, 0);
    expect(
      score(
        weather: const WeatherCondition(
          effectiveCloudFraction: 1,
          transparency: 1,
          seeing: 1,
        ),
      ).score,
      0,
    );
  });

  test('a pair too close to split is never raised', () {
    for (final double separation in <double>[0.05, 0.5, 2, 100]) {
      for (final Instrument instrument in all) {
        Observability score(ScoreWeights w) =>
            ObservabilityModel.scoreDoubleStar(
              primaryMagnitude: 2,
              secondaryMagnitude: 5,
              separationArcsec: separation,
              altitudeDeg: 25,
              darkSky: SkyBrightness.fromBortle(5),
              sunAltitudeDeg: -30,
              instrument: instrument,
              weights: w,
            );
        final Observability standard = score(ScoreWeights.standard);
        for (final ScoreWeights w in samples) {
          final double s = score(w).score;
          expect(s, inInclusiveRange(0, 100));
          if (standard.limitingFactor == LimitingFactor.resolution) {
            expect(s, lessThanOrEqualTo(standard.score));
          }
        }
      }
    }
  });

  test('weights survive a round trip and bad data gives the default', () {
    final ScoreWeights w = ScoreWeights(altitude: 0.5, difficulty: 1.25);
    expect(ScoreWeights.parse(w.toJsonString()), w);
    expect(ScoreWeights.parse(null).isDefault, isTrue);
    expect(ScoreWeights.parse('not json').isDefault, isTrue);
    expect(ScoreWeights.parse('[1]').isDefault, isTrue);
    expect(ScoreWeights(altitude: 9, weather: double.nan).altitude, 2);
    expect(ScoreWeights(weather: double.nan).weather, 1);
  });

  test('a type preference only raises targets that can be seen', () {
    final ScoreWeights liked = ScoreWeights(
      preference: 2,
      preferredTypes: <String>{'galaxy'},
    );
    expect(liked.isDefault, isFalse);
    expect(liked.modelIsDefault, isTrue);
    expect(ScoreWeights(preference: 2).isDefault, isTrue);
    expect(ScoreWeights.parse(liked.toJsonString()), liked);
    int raised = 0;
    for (final double mag in <double>[-1, 4, 7, 10, 14]) {
      for (final double alt in <double>[-5, 5, 12, 25, 60]) {
        for (final int bortle in <int>[2, 5, 8]) {
          for (final Instrument instrument in all) {
            Observability score(ScoreWeights w, bool preferred) =>
                ObservabilityModel.score(
                  target: TargetPhotometry(magnitude: mag),
                  altitudeDeg: alt,
                  darkSky: SkyBrightness.fromBortle(bortle),
                  sunAltitudeDeg: -30,
                  instrument: instrument,
                  weights: w,
                  preferred: preferred,
                );
            final Observability base = score(ScoreWeights.standard, false);
            final Observability o = score(liked, true);
            expect(score(liked, false).score, base.score);
            expect(o.limitingFactor, base.limitingFactor);
            expect(o.score, inInclusiveRange(base.score, 100));
            if (base.score < ObservabilityModel.preferenceFloor ||
                (base.marginMag ?? -1) < 0) {
              expect(o.score, base.score);
            } else if (o.score > base.score) {
              raised++;
            }
          }
        }
      }
    }
    expect(raised, greaterThan(0));
  });
}
