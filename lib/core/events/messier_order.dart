// The order in which to catch the Messier objects on one night at one place
// (梅西耶馬拉松觀測順序).

import 'dart:math' as math;
import 'dart:typed_data';

import '../astro/astro_engine.dart';
import '../astro/night.dart';
import '../astro/types.dart';
import '../geo/horizon_profile.dart';

/// Catalogue position (J2000) of one Messier object.
typedef MessierTarget = ({int number, double raHours, double decDeg});

enum MessierVisibility {
  /// Visible with the Sun at least 12° down.
  dark,

  /// Only up while the sky is still bright (Sun 9° to 12° down).
  twilight,

  /// Never high enough while the sky is dark enough on this date.
  notTonight,

  /// Never climbs high enough from this latitude.
  latitude,
}

class MessierOrderEntry {
  const MessierOrderEntry({
    required this.number,
    required this.visibility,
    this.fromUtc,
    this.untilUtc,
    this.suggestedUtc,
  });

  final int number;
  final MessierVisibility visibility;

  /// The stretch of the night in which to catch it.
  final DateTime? fromUtc;
  final DateTime? untilUtc;
  final DateTime? suggestedUtc;

  bool get isVisible => suggestedUtc != null;

  /// Less than half an hour to find it.
  bool get isShortWindow =>
      fromUtc != null &&
      untilUtc!.difference(fromUtc!) < const Duration(minutes: 30);
}

class MessierOrder {
  const MessierOrder({
    required this.entries,
    required this.darkStartUtc,
    required this.darkEndUtc,
  });

  /// Visible objects in observing order, then the others by number.
  final List<MessierOrderEntry> entries;

  /// Sun 12° below the horizon; `null` when it never gets that far.
  final DateTime? darkStartUtc;
  final DateTime? darkEndUtc;

  int get visibleCount =>
      entries.where((MessierOrderEntry e) => e.isVisible).length;

  static const Duration sampleStep = Duration(minutes: 5);
  static const double minAltitudeDeg = 5;
  static const double _darkSunDeg = -12;
  static const double _twilightSunDeg = -9;

  /// Plans [night] for [observer]: each object is timed by the one that will
  /// be lost soonest among those above [minAltitudeDeg] (and above [horizon])
  /// at that moment.
  static MessierOrder compute(
    Observer observer,
    NightWindow night,
    List<MessierTarget> targets, {
    HorizonProfile? horizon,
  }) {
    final List<DateTime> times = <DateTime>[];
    final List<double> sun = <double>[];
    for (
      DateTime t = night.start;
      !t.isAfter(night.end);
      t = t.add(sampleStep)
    ) {
      final double alt = AstroEngine.position(
        Body.sun,
        t,
        observer,
        refraction: false,
      ).horizontal.altitudeDeg;
      if (alt <= _twilightSunDeg) {
        times.add(t);
        sun.add(alt);
      }
    }

    final Float64List ra = Float64List.fromList(<double>[
      for (final MessierTarget m in targets) m.raHours,
    ]);
    final Float64List dec = Float64List.fromList(<double>[
      for (final MessierTarget m in targets) m.decDeg,
    ]);
    // up[target][sample]: high enough to look for.
    final List<List<bool>> up = <List<bool>>[
      for (int i = 0; i < targets.length; i++)
        List<bool>.filled(times.length, false),
    ];
    for (int s = 0; s < times.length; s++) {
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
          AstroEngine.fixedHorizon(ra, dec, times[s], observer);
      for (int i = 0; i < targets.length; i++) {
        final double floor = math.max(
          minAltitudeDeg,
          horizon?.altitudeAt(h.azimuthDeg[i]) ?? 0,
        );
        up[i][s] = h.altitudeDeg[i] >= floor;
      }
    }

    final bool anyDark = sun.any((double a) => a <= _darkSunDeg);
    final List<MessierOrderEntry> hidden = <MessierOrderEntry>[];
    final Map<int, MessierVisibility> visible = <int, MessierVisibility>{};
    for (int i = 0; i < targets.length; i++) {
      final MessierTarget m = targets[i];
      if (90 - (observer.latitudeDeg - m.decDeg).abs() < minAltitudeDeg) {
        hidden.add(
          MessierOrderEntry(
            number: m.number,
            visibility: MessierVisibility.latitude,
          ),
        );
        continue;
      }
      final bool dark = <int>[for (int s = 0; s < times.length; s++) s]
          .any((int s) => up[i][s] && sun[s] <= _darkSunDeg);
      if (dark) {
        // Twilight samples do not extend the window of an object that can
        // be had in a dark sky.
        for (int s = 0; s < times.length; s++) {
          up[i][s] = up[i][s] && (!anyDark || sun[s] <= _darkSunDeg);
        }
        visible[i] = MessierVisibility.dark;
      } else if (up[i].contains(true)) {
        visible[i] = MessierVisibility.twilight;
      } else {
        hidden.add(
          MessierOrderEntry(
            number: m.number,
            visibility: MessierVisibility.notTonight,
          ),
        );
      }
    }

    final List<MessierOrderEntry> ordered = _schedule(
      targets,
      times,
      up,
      visible,
    );
    hidden.sort(
      (MessierOrderEntry a, MessierOrderEntry b) =>
          a.number.compareTo(b.number),
    );
    return MessierOrder(
      entries: List<MessierOrderEntry>.unmodifiable(<MessierOrderEntry>[
        ...ordered,
        ...hidden,
      ]),
      darkStartUtc: night.nauticalDusk,
      darkEndUtc: night.nauticalDawn,
    );
  }

  /// Earliest deadline first: at each moment take the object that drops out
  /// of reach soonest.
  static List<MessierOrderEntry> _schedule(
    List<MessierTarget> targets,
    List<DateTime> times,
    List<List<bool>> up,
    Map<int, MessierVisibility> visible,
  ) {
    if (visible.isEmpty) {
      return <MessierOrderEntry>[];
    }
    int runStart(int i, int s) {
      while (s > 0 && up[i][s - 1]) {
        s--;
      }
      return s;
    }

    int runEnd(int i, int s) {
      while (s < times.length - 1 && up[i][s + 1]) {
        s++;
      }
      return s;
    }

    // Spread the objects over the night, at most five minutes each.
    final int stepUs = sampleStep.inMicroseconds;
    final int slotUs = math.min(
      stepUs,
      (times.length * stepUs) ~/ visible.length,
    );
    final Set<int> waiting = visible.keys.toSet();
    final List<MessierOrderEntry> out = <MessierOrderEntry>[];

    void take(int i, int s, DateTime at) {
      waiting.remove(i);
      out.add(
        MessierOrderEntry(
          number: targets[i].number,
          visibility: visible[i]!,
          fromUtc: times[runStart(i, s)],
          untilUtc: times[runEnd(i, s)],
          suggestedUtc: at,
        ),
      );
    }

    for (int us = 0; us < times.length * stepUs && waiting.isNotEmpty;) {
      final int s = us ~/ stepUs;
      int? best;
      for (final int i in waiting) {
        if (!up[i][s]) {
          continue;
        }
        if (best == null) {
          best = i;
          continue;
        }
        int order = runEnd(i, s).compareTo(runEnd(best, s));
        if (order == 0) {
          order = runStart(i, s).compareTo(runStart(best, s));
        }
        if (order < 0) {
          best = i;
        }
      }
      if (best == null) {
        us = (s + 1) * stepUs;
        continue;
      }
      take(best, s, times[s].add(Duration(microseconds: us - s * stepUs)));
      us += slotUs;
    }
    // Objects whose window closed before their turn: at its last moment.
    for (final int i in waiting.toList()) {
      final int s = up[i].lastIndexOf(true);
      take(i, s, times[s]);
    }
    out.sort((MessierOrderEntry a, MessierOrderEntry b) {
      final int byTime = a.suggestedUtc!.compareTo(b.suggestedUtc!);
      return byTime != 0 ? byTime : a.number.compareTo(b.number);
    });
    return out;
  }
}
