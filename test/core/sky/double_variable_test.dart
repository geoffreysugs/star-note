// Double-star splitting and variable-star brightness, against observers' common
// experience and published events.

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/sky/double_star.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/sky/variable_star.dart';

void main() {
  final Instrument binoculars = Instrument.binoculars(
    apertureMm: 50,
    magnification: 10,
  );
  final Instrument telescope = Instrument.telescope(apertureMm: 100);
  const Instrument eye = Instrument.nakedEye();

  double split(double sep, double m1, double m2, Instrument instrument) =>
      DoubleStarResolution.factor(
        separationArcsec: sep,
        deltaMagnitude: m2 - m1,
        instrument: instrument,
      );

  group('double-star resolution', () {
    test('Albireo (34") splits in 10x50 binoculars but not by eye', () {
      // Tight but real: most observers manage it with steady hands.
      expect(split(34.3, 3.19, 4.68, binoculars), greaterThan(0.8));
      expect(split(34.3, 3.19, 4.68, eye), 0);
    });

    test('Mizar and Alcor (708") split by eye', () {
      expect(split(708, 2.2, 4.0, eye), greaterThan(0.9));
    });

    test('Porrima-like 3" pair needs a telescope', () {
      expect(split(3, 3.5, 3.5, telescope), 1);
      expect(split(3, 3.5, 3.5, binoculars), 0);
    });

    test('a faint companion needs more room than an equal one', () {
      final double equal = DoubleStarResolution.requiredSeparationArcsec(
        deltaMagnitude: 0,
        instrument: telescope,
      );
      final double unequal = DoubleStarResolution.requiredSeparationArcsec(
        deltaMagnitude: 6,
        instrument: telescope,
      );
      expect(unequal, greaterThan(3 * equal));
    });

    test('poor seeing widens the limit', () {
      expect(
        DoubleStarResolution.requiredSeparationArcsec(
          deltaMagnitude: 0,
          instrument: telescope,
          seeing: 0,
        ),
        closeTo(3, 0.001),
      );
    });
  });

  group('ObservabilityModel.scoreDoubleStar', () {
    Observability at(double sep, {double altitude = 60}) =>
        ObservabilityModel.scoreDoubleStar(
          primaryMagnitude: 3,
          secondaryMagnitude: 5,
          separationArcsec: sep,
          altitudeDeg: altitude,
          darkSky: SkyBrightness.fromSqm(20.5),
          sunAltitudeDeg: -30,
          instrument: binoculars,
        );

    test('a wide bright pair scores high', () {
      final Observability wide = at(60);
      expect(wide.score, greaterThan(90));
      expect(wide.limitingFactor, LimitingFactor.none);
    });

    test('a pair too tight for the instrument scores zero and says why', () {
      final Observability tight = at(5);
      expect(tight.score, 0);
      expect(tight.limitingFactor, LimitingFactor.resolution);
    });

    test('below the horizon the reason stays altitude', () {
      expect(at(5, altitude: -5).limitingFactor, LimitingFactor.altitude);
    });
  });

  group('variable stars', () {
    // beta Persei from the packed catalogue: V 2.09–3.3, P 2.867343 d,
    // minimum at JD 2457675.72.
    const double algolEpoch = 2457675.72;
    const double algolPeriod = 2.867343;

    DateTime fromJulian(double jd) => DateTime.fromMillisecondsSinceEpoch(
      ((jd - 2440587.5) * Duration.millisecondsPerDay).round(),
      isUtc: true,
    );

    VariableEstimate algol(double cycles) => VariableStarModel.estimate(
      type: 'EA/SD',
      maxMagnitude: 2.09,
      minMagnitude: 3.3,
      periodDays: algolPeriod,
      epochJulian: algolEpoch,
      time: fromJulian(algolEpoch + cycles * algolPeriod),
    );

    test('julianDate matches the J2000 epoch', () {
      expect(
        VariableStarModel.julianDate(DateTime.utc(2000, 1, 1, 12)),
        2451545.0,
      );
    });

    test('an eclipsing star dips only around mid-eclipse', () {
      expect(algol(100).magnitude, closeTo(3.3, 0.01));
      expect(algol(100.5).magnitude, 2.09);
      expect(algol(99.9).magnitude, 2.09);
    });

    test('a Mira is bright at the epoch and faint half a period later', () {
      VariableEstimate mira(double cycles) => VariableStarModel.estimate(
        type: 'M',
        maxMagnitude: 2.0,
        minMagnitude: 10.1,
        periodDays: 331.3,
        epochJulian: 2458457,
        time: fromJulian(2458457 + cycles * 331.3),
      );
      expect(mira(3).magnitude, closeTo(2.0, 0.01));
      expect(mira(3.5).magnitude, closeTo(10.1, 0.01));
      expect(mira(-2).phased, isTrue);
    });

    test('without a usable cycle the estimate is the middle of the range', () {
      for (final ({String type, double? period, double? epoch}) c
          in <({String type, double? period, double? epoch})>[
            (type: 'SRC', period: 423, epoch: 2455000),
            (type: 'LB', period: null, epoch: null),
            (type: 'M', period: 300, epoch: null),
          ]) {
        final VariableEstimate e = VariableStarModel.estimate(
          type: c.type,
          maxMagnitude: 0,
          minMagnitude: 1.6,
          periodDays: c.period,
          epochJulian: c.epoch,
          time: DateTime.utc(2026, 12, 22),
        );
        expect(e.phased, isFalse, reason: c.type);
        expect(e.magnitude, 0.8, reason: c.type);
      }
    });

    test('VSX type strings are classified by their main part', () {
      expect(
        VariableBehaviour.fromType('EA+DSCT'),
        VariableBehaviour.eclipsing,
      );
      expect(VariableBehaviour.fromType('DCEPS'), VariableBehaviour.pulsating);
      expect(VariableBehaviour.fromType('RRAB'), VariableBehaviour.pulsating);
      expect(VariableBehaviour.fromType('M:'), VariableBehaviour.pulsating);
      // kappa Pavonis is catalogued as plain CW.
      expect(VariableBehaviour.fromType('CW'), VariableBehaviour.pulsating);
      expect(VariableBehaviour.fromType('SRB'), VariableBehaviour.irregular);
      expect(VariableBehaviour.fromType('GCAS'), VariableBehaviour.irregular);
    });
  });
}
