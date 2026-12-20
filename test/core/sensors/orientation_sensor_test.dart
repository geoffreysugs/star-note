import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sensors/sensors.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

void main() {
  group('EnuVector & OrientationReading', () {
    test('round-trips horizontal coordinates across all quadrants', () {
      const List<(double, double)> cases = <(double, double)>[
        (0, 0),
        (90, 0),
        (180, 0),
        (270, 0),
        (37.5, 42.25),
        (312.8, -15.5),
        (180, 89.5),
      ];
      for (final (double az, double alt) in cases) {
        final EnuVector v = EnuVector.fromHorizontal(
          azimuthDeg: az,
          altitudeDeg: alt,
        );
        expect(v.length, closeTo(1.0, 1e-9));
        expect(
          SkyPointerMath.shortestDeltaAzimuth(az, v.azimuthDeg).abs(),
          lessThan(1e-6),
        );
        expect(v.altitudeDeg, closeTo(alt, 1e-6));
      }
    });

    test('fromAim places phone back (-Z) at requested sky position', () {
      for (final (double az, double alt) in const <(double, double)>[
        (0, 0),
        (90, 30),
        (180, 60),
        (270, 15),
        (45, 90),
      ]) {
        final OrientationReading r = OrientationReading.fromAim(
          azimuthDeg: az,
          altitudeDeg: alt,
        );
        expect(r.altitudeDeg, closeTo(alt, 1e-6));
        if (alt < 89) {
          expect(
            SkyPointerMath.shortestDeltaAzimuth(az, r.azimuthDeg).abs(),
            lessThan(1e-6),
          );
        }
        // Orthonormality check.
        expect(r.aimVector.dot(r.screenRightVector), closeTo(0, 1e-6));
        expect(r.aimVector.dot(r.screenUpVector), closeTo(0, 1e-6));
        expect(r.screenRightVector.dot(r.screenUpVector), closeTo(0, 1e-6));
      }
    });

    test('smoothedToward interpolates and preserves unit axes', () {
      final OrientationReading a = OrientationReading.fromAim(
        azimuthDeg: 350,
        altitudeDeg: 20,
        declinationDeg: -4.5,
      );
      final OrientationReading b = OrientationReading.fromAim(
        azimuthDeg: 10,
        altitudeDeg: 40,
        declinationDeg: -4.5,
      );
      final OrientationReading mid = a.smoothedToward(b, 0.5);
      expect(
        SkyPointerMath.shortestDeltaAzimuth(0, mid.azimuthDeg).abs(),
        lessThan(2.0),
      );
      expect(mid.altitudeDeg, closeTo(30, 1.5));
      expect(mid.aimVector.length, closeTo(1.0, 1e-6));
      expect(mid.aimVector.dot(mid.screenUpVector), closeTo(0, 1e-6));
      expect(mid.declinationDeg, closeTo(-4.5, 1e-9));
    });

    test('withDeclination rotates magnetic north to true north', () {
      final OrientationReading magnetic = OrientationReading.fromAim(
        azimuthDeg: 100,
        altitudeDeg: 30,
      );
      final OrientationReading trueNorth = magnetic.withDeclination(10.0);
      expect(trueNorth.azimuthDeg, closeTo(110.0, 0.01));
      expect(trueNorth.altitudeDeg, closeTo(30.0, 1e-6));
      expect(trueNorth.declinationDeg, closeTo(10.0, 1e-9));
      // Orthonormality preserved after Up-axis rotation.
      expect(trueNorth.aimVector.length, closeTo(1.0, 1e-6));
      expect(
        trueNorth.aimVector.dot(trueNorth.screenRightVector),
        closeTo(0, 1e-6),
      );
      expect(
        trueNorth.aimVector.dot(trueNorth.screenUpVector),
        closeTo(0, 1e-6),
      );

      // Wraparound across north for positive and negative declination.
      final OrientationReading wrappedPos = OrientationReading.fromAim(
        azimuthDeg: 355,
        altitudeDeg: 15,
      ).withDeclination(10.0);
      expect(wrappedPos.azimuthDeg, closeTo(5.0, 0.01));
      expect(wrappedPos.altitudeDeg, closeTo(15.0, 1e-6));

      final OrientationReading wrappedNeg = OrientationReading.fromAim(
        azimuthDeg: 2,
        altitudeDeg: 45,
      ).withDeclination(-5.0);
      expect(wrappedNeg.azimuthDeg, closeTo(357.0, 0.01));
      expect(wrappedNeg.altitudeDeg, closeTo(45.0, 1e-6));
    });
  });

  group('SkyPointerMath', () {
    test('shortestDeltaAzimuth wraps cleanly across north', () {
      expect(SkyPointerMath.shortestDeltaAzimuth(359, 1), closeTo(2, 1e-9));
      expect(SkyPointerMath.shortestDeltaAzimuth(1, 359), closeTo(-2, 1e-9));
      expect(SkyPointerMath.shortestDeltaAzimuth(90, 270), closeTo(-180, 1e-9));
    });

    test(
      'computeGuidance reports on-target and cardinal screen directions',
      () {
        final OrientationReading aimNorth = OrientationReading.fromAim(
          azimuthDeg: 0,
          altitudeDeg: 30,
        );

        final SkyPointerGuidance onTarget = SkyPointerMath.computeGuidance(
          reading: aimNorth,
          targetAzimuthDeg: 2,
          targetAltitudeDeg: 31,
        );
        expect(onTarget.isOnTarget, isTrue);
        expect(onTarget.isBehindObserver, isFalse);

        final SkyPointerGuidance right = SkyPointerMath.computeGuidance(
          reading: aimNorth,
          targetAzimuthDeg: 25,
          targetAltitudeDeg: 30,
        );
        expect(right.isOnTarget, isFalse);
        expect(right.deltaAzimuthDeg, closeTo(25, 1e-6));
        expect(right.screenArrowAngleRad, greaterThan(0));
        expect(right.screenArrowAngleRad, lessThan(math.pi));

        final SkyPointerGuidance left = SkyPointerMath.computeGuidance(
          reading: aimNorth,
          targetAzimuthDeg: 335,
          targetAltitudeDeg: 30,
        );
        expect(left.deltaAzimuthDeg, closeTo(-25, 1e-6));
        expect(left.screenArrowAngleRad, lessThan(0));

        final SkyPointerGuidance above = SkyPointerMath.computeGuidance(
          reading: aimNorth,
          targetAzimuthDeg: 0,
          targetAltitudeDeg: 60,
        );
        expect(above.screenArrowAngleRad, closeTo(0, 1e-5));
        expect(above.deltaAltitudeDeg, closeTo(30, 1e-6));

        final SkyPointerGuidance below = SkyPointerMath.computeGuidance(
          reading: aimNorth,
          targetAzimuthDeg: 0,
          targetAltitudeDeg: 5,
        );
        expect(below.screenArrowAngleRad.abs(), closeTo(math.pi, 1e-5));

        final SkyPointerGuidance behind = SkyPointerMath.computeGuidance(
          reading: aimNorth,
          targetAzimuthDeg: 180,
          targetAltitudeDeg: -30,
        );
        expect(behind.isBehindObserver, isTrue);
        expect(behind.separationDeg, closeTo(180, 1e-5));
        expect(behind.screenArrowAngleRad.abs(), closeTo(math.pi, 1e-5));
      },
    );
  });

  group('AndroidOrientationSensor.parseEvent', () {
    test('parses valid event payload and rejects malformed inputs', () {
      final OrientationReading valid = OrientationReading.fromAim(
        azimuthDeg: 120,
        altitudeDeg: 45,
      );
      final OrientationReading? parsed = AndroidOrientationSensor.parseEvent(
        <String, Object?>{
          'matrix': valid.rotationMatrix,
          'accuracy': 3,
          'source': 'rotation_vector',
          'timestampMs': 123456789,
        },
      );
      expect(parsed, isNotNull);
      expect(parsed!.accuracy, OrientationAccuracy.high);
      expect(parsed.source, OrientationSensorSource.rotationVector);
      expect(parsed.timestampMs, 123456789);
      expect(parsed.azimuthDeg, closeTo(120, 1e-6));
      expect(parsed.altitudeDeg, closeTo(45, 1e-6));
      expect(parsed.declinationDeg, isNull);

      final OrientationReading? withDecl = AndroidOrientationSensor.parseEvent(
        <String, Object?>{
          'matrix': valid.rotationMatrix,
          'accuracy': 3,
          'source': 'rotation_vector',
          'timestampMs': 123456789,
          'declinationDeg': -4.5,
        },
      );
      expect(withDecl, isNotNull);
      expect(withDecl!.azimuthDeg, closeTo(115.5, 0.01));
      expect(withDecl.altitudeDeg, closeTo(45, 1e-6));
      expect(withDecl.declinationDeg, closeTo(-4.5, 1e-9));

      expect(AndroidOrientationSensor.parseEvent('bad'), isNull);
      expect(
        AndroidOrientationSensor.parseEvent(<String, Object?>{
          'matrix': <double>[1, 0, 0],
        }),
        isNull,
      );
      expect(
        AndroidOrientationSensor.parseEvent(<String, Object?>{
          'matrix': <double>[1, 0, 0, 0, double.nan, 0, 0, 0, 1],
        }),
        isNull,
      );
    });
  });

  group('TargetPositionInterpolator', () {
    test('interpolates across north wraparound and handles out-of-window', () {
      final DateTime start = DateTime.utc(2026, 12, 20, 12);
      final NightGrid grid = NightGrid(
        start: start,
        step: const Duration(minutes: 10),
        count: 3,
      );
      const List<Horizontal> positions = <Horizontal>[
        Horizontal(350, 20),
        Horizontal(10, 30),
        Horizontal(30, 35),
      ];
      final TargetTrack track = TargetTrack(
        id: 'M42',
        positions: positions,
        scores: const <double>[70, 80, 75],
      );
      final PlannedTarget target = PlannedTarget(
        candidate: const CatalogCandidate(
          id: 'NGC1976',
          designation: 'M42',
          englishName: 'Orion Nebula',
          chineseName: '獵戶座大星雲',
          category: TargetCategory.nebula,
          dsoType: 'HII',
          constellation: 'Ori',
          raHours: 5.588,
          decDeg: -5.391,
          photometry: TargetPhotometry(magnitude: 4.0),
          messierNumber: 42,
        ),
        raHours: 5.588,
        decDeg: -5.391,
        magnitude: 4.0,
        bestScore: 80,
        bestTime: start.add(const Duration(minutes: 10)),
        bestPosition: positions[1],
        bestLimitingFactor: LimitingFactor.none,
        peakAltitudeDeg: 35,
        visibleSpans: const [],
        track: track,
      );
      final NightWindow night = NightWindow(
        start: start,
        end: grid.end,
        solarMidnight: start.add(const Duration(minutes: 10)),
        sunAltitudeAtMidnightDeg: -65,
        darkness: Darkness.astronomical,
        sunset: start,
        sunrise: grid.end,
      );
      final TonightPlan plan = TonightPlan(
        site: ObservingSite(
          id: 's1',
          name: 'Taipei',
          latitudeDeg: 25.03,
          longitudeDeg: 121.56,
          elevationM: 10,
          timeZoneId: 'Asia/Taipei',
        ),
        eveningDate: const LocalDate(2026, 12, 20),
        night: night,
        viewport: TimeSpan(start, grid.end),
        grid: grid,
        darkSky: SkyBrightness.fromBortle(4),
        skyGlowCovered: true,
        instrument: const Instrument.nakedEye(),
        moon: const MoonNightSummary(
          phaseAngleDeg: 120,
          illuminatedFraction: 0.2,
          isWaxing: true,
          maxAltitudeDeg: -20,
          isUpDuringDark: false,
        ),
        suitabilityScore: 80,
        suitability: NightSuitability.good,
        schedule: const NightSchedule(
          entries: <ScheduledObservation>[],
          unscheduled: <String>[],
          value: 0,
        ),
        targets: <PlannedTarget>[target],
        topRecommendations: <PlannedTarget>[target],
        visibleCount: 1,
      );

      final InterpolatedTargetPosition mid = TargetPositionInterpolator.at(
        target: target,
        plan: plan,
        utcTime: start.add(const Duration(minutes: 5)),
      );
      expect(mid.isLiveInWindow, isTrue);
      expect(
        SkyPointerMath.shortestDeltaAzimuth(0, mid.position.azimuthDeg).abs(),
        lessThan(2.0),
      );
      expect(mid.position.altitudeDeg, closeTo(25, 1.0));

      final InterpolatedTargetPosition outside = TargetPositionInterpolator.at(
        target: target,
        plan: plan,
        utcTime: start.subtract(const Duration(hours: 2)),
      );
      expect(outside.isLiveInWindow, isFalse);
      expect(outside.position.azimuthDeg, closeTo(10, 1e-6));
    });
  });
}
