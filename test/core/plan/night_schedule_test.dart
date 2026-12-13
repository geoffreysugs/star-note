import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/plan/night_schedule.dart';

final DateTime _t0 = DateTime.utc(2026, 1, 1, 11);

/// 10 hours, a sample every 10 minutes.
final NightGrid _grid = NightGrid(
  start: _t0,
  step: const Duration(minutes: 10),
  count: 61,
);

TargetTrack _track(
  String id,
  double Function(double min) score, {
  double az = 180,
  double alt = 45,
  Duration dwell = const Duration(minutes: 15),
}) {
  final List<double> minutes = <double>[
    for (int i = 0; i < _grid.count; i++) i * 10.0,
  ];
  return TargetTrack(
    id: id,
    scores: <double>[for (final double m in minutes) score(m)],
    positions: <Horizontal>[for (final _ in minutes) Horizontal(az, alt)],
    dwell: dwell,
  );
}

double _always(double _) => 80;

void main() {
  group('NightScheduler.plan', () {
    test('observes a target setting in the west before one that stays up', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[
          _track('east', _always, az: 90),
          _track('west', (double m) => m <= 120 ? 80 : 0, az: 270),
        ],
      );
      expect(s.entries.map((ScheduledObservation e) => e.id), <String>[
        'west',
        'east',
      ]);
      expect(s.unscheduled, isEmpty);
    });

    test('waits for a rising target and records the wait', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[
          _track('rising', (double m) => m >= 100 ? 70 : 0),
        ],
      );
      expect(s.entries, hasLength(1));
      final ScheduledObservation e = s.entries.single;
      expect(e.start, _t0.add(const Duration(minutes: 100)));
      expect(e.end, _t0.add(const Duration(minutes: 115)));
      expect(e.wait, const Duration(minutes: 100));
      expect(e.slew, Duration.zero);
      expect(e.meanScore, closeTo(70, 1e-9));
    });

    test('does not wait longer than maxWait', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[_track('late', (double m) => m >= 300 ? 70 : 0)],
      );
      expect(s.entries, isEmpty);
      expect(s.unscheduled, <String>['late']);
    });

    test('a waiting target does not block one that is ready now', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[
          _track('later', (double m) => m >= 60 ? 80 : 0),
          _track('now', (double m) => m <= 50 ? 60 : 0, az: 200),
        ],
      );
      expect(s.entries.map((ScheduledObservation e) => e.id), <String>[
        'now',
        'later',
      ]);
    });

    test('skips targets that never reach the minimum score', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[
          _track('faint', (double _) => 30),
          _track('ok', _always),
        ],
      );
      expect(s.entries.map((ScheduledObservation e) => e.id), <String>['ok']);
      expect(s.unscheduled, <String>['faint']);
    });

    test('never schedules a slot where the score dips below the minimum', () {
      // One good sample; with linear interpolation the score is ≥ 40 for
      // about 9 minutes — too short for a 15-minute slot.
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[_track('brief', (double m) => m == 60 ? 90 : 0)],
      );
      expect(s.entries, isEmpty);
    });

    test('slots do not overlap and stay inside the night', () {
      final List<TargetTrack> tracks = <TargetTrack>[
        for (int i = 0; i < 60; i++)
          _track(
            'T$i',
            // Each target good for 3 hours, windows staggered.
            (double m) => (m >= i * 7 && m <= i * 7 + 180) ? 50 + i % 40 : 0,
            az: (i * 37) % 360,
            alt: 20 + (i * 13) % 60,
          ),
      ];
      final NightSchedule s = NightScheduler.plan(grid: _grid, tracks: tracks);
      expect(s.entries, isNotEmpty);
      expect(s.unscheduled, isNotEmpty, reason: 'not enough time for all');
      expect(s.entries.length + s.unscheduled.length, tracks.length);
      DateTime prevEnd = _t0;
      for (final ScheduledObservation e in s.entries) {
        expect(e.start.isBefore(prevEnd), isFalse);
        expect(
          e.start.difference(prevEnd).inMicroseconds,
          closeTo((e.slew + e.wait).inMicroseconds, 2),
        );
        expect(e.end.difference(e.start), const Duration(minutes: 15));
        expect(e.end.isAfter(_grid.end), isFalse);
        expect(e.meanScore, greaterThanOrEqualTo(40));
        prevEnd = e.end;
      }
    });

    test('groups targets in the same part of the sky', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[
          _track('N1', _always, az: 0),
          _track('S1', _always, az: 180),
          _track('N2', _always, az: 10),
          _track('S2', _always, az: 190),
        ],
      );
      expect(s.entries, hasLength(4));
      double turned = 0;
      for (int i = 1; i < s.entries.length; i++) {
        turned += NightScheduler.separationDeg(
          s.entries[i - 1].position,
          s.entries[i].position,
        );
      }
      // Grouped: ~7 + 90 + 7 degrees; alternating would be ~3 × 90.
      expect(turned, lessThan(120));
    });

    test('value is the sum of slot scores minus idle cost', () {
      const ScheduleOptions o = ScheduleOptions(idleCostPerHour: 45);
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        options: o,
        tracks: <TargetTrack>[
          _track('a', _always, az: 30),
          _track('b', (double m) => m >= 40 ? 90 : 0, az: 120),
          _track('c', (double m) => m <= 200 ? 60 : 0, az: 300),
        ],
      );
      double expected = 0;
      for (final ScheduledObservation e in s.entries) {
        final double idleMin = (e.slew + e.wait).inMicroseconds / 6e7;
        expected += e.meanScore - o.idleCostPerHour * idleMin / 60;
      }
      expect(s.value, closeTo(expected, 1e-6));
    });

    test('starts no earlier than "from"', () {
      final DateTime from = _t0.add(const Duration(minutes: 125));
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        from: from,
        tracks: <TargetTrack>[_track('a', _always), _track('b', _always)],
      );
      expect(s.entries, hasLength(2));
      expect(s.entries.first.start, from);
    });

    test('does not run past the end of the night', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        from: _t0.add(const Duration(minutes: 590)),
        tracks: <TargetTrack>[_track('a', _always)],
      );
      expect(s.entries, isEmpty);
    });

    test(
      'leaves a lone target unscheduled when waiting costs more than its score',
      () {
        // 2-hour wait costs 60 points at default idleCostPerHour=30; a score-45
        // target setting right after its 15-minute window would even have a
        // positive urgency-boosted greedy key (45 × 1.5 − 60 > 0), yet its net
        // contribution to the night is 45 − 60 = −15 < 0.
        final NightSchedule s = NightScheduler.plan(
          grid: _grid,
          tracks: <TargetTrack>[
            _track('marginal', (double m) => (m >= 120 && m <= 140) ? 45 : 0),
          ],
        );
        expect(s.entries, isEmpty);
        expect(s.unscheduled, <String>['marginal']);
        expect(s.value, 0);
      },
    );

    test(
      'does not append a trailing target whose wait and slew exceed its score',
      () {
        final NightSchedule s = NightScheduler.plan(
          grid: _grid,
          tracks: <TargetTrack>[
            _track('ready', (double m) => m <= 30 ? 80 : 0),
            // After 'ready' finishes at 15 min + 2 min settle, waiting to 130
            // min costs 30 × 115 / 60 = 57.5 > 45.
            _track('tail', (double m) => m >= 130 ? 45 : 0),
          ],
        );
        expect(s.entries.map((ScheduledObservation e) => e.id), <String>[
          'ready',
        ]);
        expect(s.unscheduled, <String>['tail']);
        expect(s.value, closeTo(80, 1e-9));
      },
    );

    test('local search drops a target that becomes net-negative after reordering', () {
      // Greedy takes 'C' first (high urgency: first window closes at ~35 min,
      // key ≈ 124 > ~100 for 'A'/'B'), pushing 'A' and 'B' into their 40-pt
      // tails (total 85 + 39 + 39 = 163). Local search moves 'C' behind 'A'
      // and 'B' so both catch their 90+ peaks; 'C' then falls into its late
      // 140-min window with a net contribution of 40 − 54 = −14 (total ≈ 165,
      // already better than 163), and the drop step removes 'C' to reach ~179.
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[
          _track(
            'C',
            (double m) => m <= 30 ? 85 : (m >= 140 ? 40 : 0),
            dwell: const Duration(minutes: 30),
          ),
          _track('A', (double m) => m <= 20 ? 92 : (m <= 120 ? 40 : 0)),
          _track('B', (double m) => m <= 30 ? 90 : (m <= 120 ? 40 : 0)),
        ],
      );
      expect(s.entries.map((ScheduledObservation e) => e.id), <String>[
        'A',
        'B',
      ]);
      expect(s.unscheduled, <String>['C']);
      expect(s.value, greaterThan(175));
    });

    test('fills an unavoidable wait before a bright rising target when total value improves', () {
      final TargetTrack warmUp = _track(
        'warmUp',
        (double m) => (m >= 100 && m <= 120) ? 40 : 0,
      );
      final TargetTrack mainTarget = _track(
        'main',
        (double m) => m >= 120 ? 95 : 0,
      );
      // Alone, 'warmUp' (score 40, wait 100 min → cost 50) is rejected.
      expect(
        NightScheduler.plan(grid: _grid, tracks: <TargetTrack>[warmUp]).entries,
        isEmpty,
      );
      final NightSchedule soloMain = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[mainTarget],
      );
      // Together, observing 'warmUp' during 100..115 turns 15 minutes of idle
      // waiting into observing and raises total value well above solo 'main'.
      final NightSchedule both = NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[warmUp, mainTarget],
      );
      expect(both.entries.map((ScheduledObservation e) => e.id), <String>[
        'warmUp',
        'main',
      ]);
      expect(both.value, greaterThan(soloMain.value + 40));
    });

    test('schedules a slot ending right at dawn across non-integer steps', () {
      final NightGrid oddGrid = NightGrid(
        start: _t0,
        step: const Duration(minutes: 7),
        count: 15, // 98 minutes total
      );
      final List<double> mins = <double>[
        for (int i = 0; i < oddGrid.count; i++) i * 7.0,
      ];
      final TargetTrack dawnTarget = TargetTrack(
        id: 'dawn',
        scores: <double>[for (final double m in mins) m >= 63 ? 75 : 0],
        positions: <Horizontal>[for (final _ in mins) const Horizontal(90, 35)],
        dwell: const Duration(minutes: 35),
      );
      final NightSchedule s = NightScheduler.plan(
        grid: oddGrid,
        from: _t0.add(const Duration(minutes: 63)),
        tracks: <TargetTrack>[dawnTarget],
      );
      expect(s.entries, hasLength(1));
      expect(s.entries.single.end, oddGrid.end);
    });

    test('handles zero urgencyHorizon without NaN', () {
      final NightSchedule s = NightScheduler.plan(
        grid: _grid,
        options: const ScheduleOptions(urgencyHorizon: Duration.zero),
        tracks: <TargetTrack>[
          _track('stay', _always),
          _track('setting', (double m) => m <= 15 ? 80 : 0),
        ],
      );
      expect(s.entries.map((ScheduledObservation e) => e.id), <String>[
        'setting',
        'stay',
      ]);
    });

    test('is deterministic', () {
      List<String> ids() => NightScheduler.plan(
        grid: _grid,
        tracks: <TargetTrack>[
          for (int i = 0; i < 12; i++)
            _track('T$i', _always, az: (i * 53) % 360),
        ],
      ).entries.map((ScheduledObservation e) => e.id).toList();
      expect(ids(), ids());
    });

    test('rejects malformed input', () {
      expect(
        () => NightScheduler.plan(
          grid: _grid,
          tracks: <TargetTrack>[_track('a', _always), _track('a', _always)],
        ),
        throwsArgumentError,
      );
      expect(
        () => NightScheduler.plan(
          grid: NightGrid(
            start: _t0,
            step: const Duration(minutes: 10),
            count: 10,
          ),
          tracks: <TargetTrack>[_track('a', _always)],
        ),
        throwsArgumentError,
      );
      expect(
        () => TargetTrack(
          id: 'x',
          scores: const <double>[1, 2],
          positions: const <Horizontal>[Horizontal(0, 0)],
        ),
        throwsArgumentError,
      );
      expect(
        () => NightGrid(start: _t0, step: Duration.zero, count: 5),
        throwsArgumentError,
      );
    });
  });

  group('NightScheduler.simulate', () {
    test(
      'times targets in the given order and lists omitted or infeasible ones',
      () {
        // 'east' stays up all night while 'west' sets at 120 min; plan() would
        // put 'west' first, whereas simulate() respects ['east', 'west'] and
        // skips 'gone' (already below minScore by the time its turn arrives).
        final NightSchedule s = NightScheduler.simulate(
          grid: _grid,
          tracks: <TargetTrack>[
            _track('east', _always, az: 90),
            _track('west', (double m) => m <= 120 ? 80 : 0, az: 270),
            _track('gone', (double m) => m <= 20 ? 75 : 0, az: 260),
            _track('omitted', _always, az: 45),
          ],
          order: const <String>['east', 'west', 'gone'],
        );
        expect(s.entries.map((ScheduledObservation e) => e.id), <String>[
          'east',
          'west',
        ]);
        expect(s.unscheduled, <String>['gone', 'omitted']);
      },
    );

    test('rejects unknown or duplicate track ids in order', () {
      final List<TargetTrack> tracks = <TargetTrack>[
        _track('a', _always),
        _track('b', _always),
      ];
      expect(
        () => NightScheduler.simulate(
          grid: _grid,
          tracks: tracks,
          order: const <String>['a', 'missing'],
        ),
        throwsArgumentError,
      );
      expect(
        () => NightScheduler.simulate(
          grid: _grid,
          tracks: tracks,
          order: const <String>['a', 'a'],
        ),
        throwsArgumentError,
      );
    });
  });

  group('NightScheduler.separationDeg', () {
    test('known distances', () {
      expect(
        NightScheduler.separationDeg(
          const Horizontal(0, 0),
          const Horizontal(90, 0),
        ),
        closeTo(90, 1e-9),
      );
      expect(
        NightScheduler.separationDeg(
          const Horizontal(123, 90),
          const Horizontal(10, 30),
        ),
        closeTo(60, 1e-9),
      );
      expect(
        NightScheduler.separationDeg(
          const Horizontal(350, 40),
          const Horizontal(10, 40),
        ),
        closeTo(15.3, 0.1),
      );
    });
  });
}
