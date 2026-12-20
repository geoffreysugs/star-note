import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/sensors/sensors.dart';

void main() {
  group('HorizonScanner', () {
    test('empty session builds clear profile or preserves baseProfile', () {
      final HorizonScanner fresh = HorizonScanner();
      expect(fresh.snapshot().hasSamples, isFalse);
      expect(fresh.snapshot().coveredBinCount, 0);
      expect(fresh.buildProfile(), HorizonProfile.clear());

      final HorizonProfile base = HorizonProfile.uniform(18);
      final HorizonScanner withBase = HorizonScanner(baseProfile: base);
      expect(withBase.buildProfile(), base);
    });

    test('sliding-window median rejects spikes and allows re-scanning', () {
      final HorizonScanner scanner = HorizonScanner(windowSize: 5);
      // 4 steady samples around 20° + 1 wild 75° spike at azimuth 90°.
      scanner.recordSample(azimuthDeg: 90, altitudeDeg: 19.8);
      scanner.recordSample(azimuthDeg: 90, altitudeDeg: 20.2);
      scanner.recordSample(azimuthDeg: 90, altitudeDeg: 75.0);
      scanner.recordSample(azimuthDeg: 90, altitudeDeg: 20.0);
      scanner.recordSample(azimuthDeg: 90, altitudeDeg: 20.1);

      final HorizonScanSnapshot snap1 = scanner.snapshot();
      expect(snap1.sampledBinCount, 1);
      expect(
        snap1.altitudesDeg[HorizonProfile.nearestBin(90)],
        closeTo(20.1, 0.2),
      );

      // Re-scan the same sector at 35° to push old window values out.
      for (int i = 0; i < 5; i++) {
        scanner.recordSample(azimuthDeg: 90, altitudeDeg: 35.0);
      }
      final HorizonScanSnapshot snap2 = scanner.snapshot();
      expect(snap2.altitudesDeg[HorizonProfile.nearestBin(90)], 35.0);
    });

    test('clamps altitudes to 0..90 and rejects non-finite values', () {
      final HorizonScanner scanner = HorizonScanner();
      expect(
        scanner.recordSample(azimuthDeg: double.nan, altitudeDeg: 10),
        isFalse,
      );
      expect(
        scanner.recordSample(azimuthDeg: 10, altitudeDeg: double.infinity),
        isFalse,
      );
      expect(scanner.recordSample(azimuthDeg: 0, altitudeDeg: -12.5), isTrue);
      expect(scanner.recordSample(azimuthDeg: 180, altitudeDeg: 112.0), isTrue);

      final HorizonScanSnapshot snap = scanner.snapshot();
      expect(snap.altitudesDeg[0], 0.0);
      expect(snap.altitudesDeg[36], 90.0);
    });

    test('bridges short continuous sweep gaps without overwriting sampled bins', () {
      final HorizonScanner scanner = HorizonScanner();
      // Pre-sample bin at 15° directly with 40°.
      scanner.recordSample(azimuthDeg: 15, altitudeDeg: 40, allowBridge: false);
      scanner.breakContinuity();

      // Sweep from 10° (10° alt) to 25° (25° alt): bridges 20°, preserves 15°.
      scanner.recordSample(azimuthDeg: 10, altitudeDeg: 10, timestampMs: 1000);
      scanner.recordSample(azimuthDeg: 25, altitudeDeg: 25, timestampMs: 1300);

      final HorizonScanSnapshot snap = scanner.snapshot();
      expect(
        snap.statuses[HorizonProfile.nearestBin(10)],
        HorizonBinStatus.sampled,
      );
      expect(
        snap.statuses[HorizonProfile.nearestBin(15)],
        HorizonBinStatus.sampled,
      );
      expect(
        snap.statuses[HorizonProfile.nearestBin(20)],
        HorizonBinStatus.interpolated,
      );
      expect(
        snap.statuses[HorizonProfile.nearestBin(25)],
        HorizonBinStatus.sampled,
      );
      expect(snap.altitudesDeg[HorizonProfile.nearestBin(15)], 40.0);
      expect(
        snap.altitudesDeg[HorizonProfile.nearestBin(20)],
        closeTo(20.0, 0.2),
      );
    });

    test(
      'bridges across 355° -> 0° north in both clockwise and CCW directions',
      () {
        final HorizonScanner cw = HorizonScanner();
        cw.recordSample(azimuthDeg: 350, altitudeDeg: 10, timestampMs: 1000);
        cw.recordSample(azimuthDeg: 10, altitudeDeg: 30, timestampMs: 1400);

        final HorizonScanSnapshot cwSnap = cw.snapshot();
        expect(
          cwSnap.statuses[HorizonProfile.nearestBin(355)],
          HorizonBinStatus.interpolated,
        );
        expect(cwSnap.statuses[0], HorizonBinStatus.interpolated);
        expect(cwSnap.statuses[1], HorizonBinStatus.interpolated);
        expect(cwSnap.altitudesDeg[0], closeTo(20.0, 0.2));

        final HorizonScanner ccw = HorizonScanner();
        ccw.recordSample(azimuthDeg: 10, altitudeDeg: 30, timestampMs: 1000);
        ccw.recordSample(azimuthDeg: 350, altitudeDeg: 10, timestampMs: 1400);

        final HorizonScanSnapshot ccwSnap = ccw.snapshot();
        expect(ccwSnap.statuses[0], HorizonBinStatus.interpolated);
        expect(ccwSnap.altitudesDeg[0], closeTo(20.0, 0.2));
      },
    );

    test(
      'does not bridge after breakContinuity, large jump, or large time gap',
      () {
        final HorizonScanner scanner = HorizonScanner();
        scanner.recordSample(azimuthDeg: 0, altitudeDeg: 20, timestampMs: 1000);
        scanner.breakContinuity();
        scanner.recordSample(
          azimuthDeg: 15,
          altitudeDeg: 20,
          timestampMs: 1100,
        );
        expect(scanner.snapshot().statuses[1], HorizonBinStatus.unscanned);
        expect(scanner.snapshot().statuses[2], HorizonBinStatus.unscanned);

        // Large angular jump (40° > 25°).
        scanner.recordSample(
          azimuthDeg: 55,
          altitudeDeg: 20,
          timestampMs: 1200,
        );
        expect(
          scanner.snapshot().statuses[HorizonProfile.nearestBin(35)],
          HorizonBinStatus.unscanned,
        );

        // Large time gap (3000ms > 1500ms).
        scanner.recordSample(
          azimuthDeg: 70,
          altitudeDeg: 20,
          timestampMs: 4200,
        );
        expect(
          scanner.snapshot().statuses[HorizonProfile.nearestBin(60)],
          HorizonBinStatus.unscanned,
        );
      },
    );

    test('skips unreliable readings by default and breaks continuity', () {
      final HorizonScanner scanner = HorizonScanner();
      final bool ok1 = scanner.recordReading(
        OrientationReading.fromAim(
          azimuthDeg: 0,
          altitudeDeg: 15,
          timestampMs: 1000,
        ),
      );
      final bool bad = scanner.recordReading(
        OrientationReading.fromAim(
          azimuthDeg: 10,
          altitudeDeg: 80,
          accuracy: OrientationAccuracy.unreliable,
          timestampMs: 1100,
        ),
      );
      final bool ok2 = scanner.recordReading(
        OrientationReading.fromAim(
          azimuthDeg: 15,
          altitudeDeg: 15,
          accuracy: OrientationAccuracy.medium,
          timestampMs: 1200,
        ),
      );

      expect(ok1, isTrue);
      expect(bad, isFalse);
      expect(ok2, isTrue);
      final HorizonScanSnapshot snap = scanner.snapshot();
      expect(snap.rejectedUnreliableCount, 1);
      // Because the unreliable reading broke continuity, 5° and 10° were not bridged.
      expect(snap.statuses[1], HorizonBinStatus.unscanned);
      expect(snap.statuses[2], HorizonBinStatus.unscanned);
    });

    test('buildProfile fills only narrow fresh gaps (<= 30°) or merges over base', () {
      // Single recorded point must NOT inflate the whole circle.
      final HorizonScanner single = HorizonScanner();
      single.recordSample(azimuthDeg: 90, altitudeDeg: 40, allowBridge: false);
      final HorizonProfile singleProfile = single.buildProfile();
      expect(singleProfile.altitudeAt(90), 40.0);
      expect(singleProfile.altitudeAt(270), 0.0);
      expect(singleProfile.altitudeAt(0), 0.0);

      // Narrow gap (0° -> 20°, 3 unscanned bins <= 6) interpolates; opposite
      // wide gap stays clear (0°).
      final HorizonScanner narrow = HorizonScanner();
      narrow.recordSample(azimuthDeg: 0, altitudeDeg: 20, allowBridge: false);
      narrow.recordSample(azimuthDeg: 20, altitudeDeg: 40, allowBridge: false);
      final HorizonProfile narrowProfile = narrow.buildProfile();
      expect(narrowProfile.altitudeAt(10), closeTo(30.0, 0.2));
      expect(narrowProfile.altitudeAt(180), 0.0);

      // Exact boundary: 6 unscanned bins (0° -> 35°) fills; 7 unscanned bins
      // (0° -> 40°) stays 0°.
      final HorizonScanner maxFill = HorizonScanner();
      maxFill.recordSample(azimuthDeg: 0, altitudeDeg: 10, allowBridge: false);
      maxFill.recordSample(azimuthDeg: 35, altitudeDeg: 45, allowBridge: false);
      expect(maxFill.buildProfile().altitudeAt(15), closeTo(25.0, 0.2));

      final HorizonScanner tooWide = HorizonScanner();
      tooWide.recordSample(azimuthDeg: 0, altitudeDeg: 10, allowBridge: false);
      tooWide.recordSample(azimuthDeg: 40, altitudeDeg: 50, allowBridge: false);
      expect(tooWide.buildProfile().altitudeAt(20), 0.0);

      // Narrow gap wrapping across north (350° -> 10°, 3 unscanned bins).
      final HorizonScanner wrap = HorizonScanner();
      wrap.recordSample(azimuthDeg: 350, altitudeDeg: 10, allowBridge: false);
      wrap.recordSample(azimuthDeg: 10, altitudeDeg: 30, allowBridge: false);
      final HorizonProfile wrapProfile = wrap.buildProfile();
      expect(wrapProfile.altitudeAt(0), closeTo(20.0, 0.2));
      expect(wrapProfile.altitudeAt(180), 0.0);

      // Wide fresh scan gaps (0° = 20°, 180° = 40°) stay 0° at 90° and 270°.
      final HorizonScanner fresh = HorizonScanner();
      fresh.recordSample(azimuthDeg: 0, altitudeDeg: 20, allowBridge: false);
      fresh.recordSample(azimuthDeg: 180, altitudeDeg: 40, allowBridge: false);

      final HorizonProfile interp = fresh.buildProfile();
      expect(interp.altitudeAt(0), 20.0);
      expect(interp.altitudeAt(90), 0.0);
      expect(interp.altitudeAt(180), 40.0);
      expect(interp.altitudeAt(270), 0.0);

      final HorizonProfile raw = narrow.buildProfile(interpolateGaps: false);
      expect(raw.altitudeAt(10), 0.0);

      // Re-scanning part of an existing base profile preserves unscanned bins.
      final HorizonProfile base = HorizonProfile.uniform(12);
      final HorizonScanner merge = HorizonScanner(baseProfile: base);
      merge.recordSample(azimuthDeg: 90, altitudeDeg: 35, allowBridge: false);
      final HorizonProfile merged = merge.buildProfile();
      expect(merged.altitudeAt(90), 35.0);
      expect(merged.altitudeAt(270), 12.0);
    });

    test(
      'full 360° sweep reaches 100% coverage and reset clears all state',
      () {
        final HorizonScanner scanner = HorizonScanner();
        for (int az = 0; az < 360; az += 5) {
          scanner.recordSample(
            azimuthDeg: az.toDouble(),
            altitudeDeg: 10.0 + (az % 30) * 0.5,
            timestampMs: 1000 + az * 10,
          );
        }
        final HorizonScanSnapshot full = scanner.snapshot();
        expect(full.isComplete, isTrue);
        expect(full.coveredBinCount, HorizonProfile.binCount);
        expect(full.coverageFraction, 1.0);
        expect(full.missingBinCount, 0);

        scanner.reset();
        final HorizonScanSnapshot cleared = scanner.snapshot();
        expect(cleared.hasSamples, isFalse);
        expect(cleared.coveredBinCount, 0);
        expect(cleared.sampleCount, 0);
      },
    );
  });
}
