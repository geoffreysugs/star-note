import 'astro_engine.dart';
import 'types.dart';

/// How dark the night gets, judged by the Sun's altitude at solar midnight.
enum Darkness {
  /// Sun reaches -18° or lower: true astronomical night exists.
  astronomical,

  /// Sun bottoms out between -18° and -12°: nautical twilight all night.
  nautical,

  /// Between -12° and -6°: civil-to-nautical twilight all night.
  civil,

  /// Between -6° and the horizon: bright twilight all night ("white night").
  bright,

  /// The Sun never sets (polar day).
  polarDay,
}

/// Twilight boundaries (Sun centre, geometric altitude).
abstract final class TwilightAltitude {
  static const double civil = -6;
  static const double nautical = -12;
  static const double astronomical = -18;
}

/// The Sun's timetable for one night, from a given noon to the next.
///
/// Any event that does not happen (high latitudes, polar day or night) is
/// `null`; [darkness] says why.
class NightWindow {
  const NightWindow({
    required this.start,
    required this.end,
    required this.solarMidnight,
    required this.sunAltitudeAtMidnightDeg,
    required this.darkness,
    this.sunset,
    this.civilDusk,
    this.nauticalDusk,
    this.astronomicalDusk,
    this.astronomicalDawn,
    this.nauticalDawn,
    this.civilDawn,
    this.sunrise,
  });

  /// Window searched: [start] (usually local noon) to [end] (+24 h).
  final DateTime start;
  final DateTime end;

  /// Sun's lower culmination: the darkest moment.
  final DateTime solarMidnight;
  final double sunAltitudeAtMidnightDeg;
  final Darkness darkness;

  final DateTime? sunset;
  final DateTime? civilDusk;
  final DateTime? nauticalDusk;
  final DateTime? astronomicalDusk;
  final DateTime? astronomicalDawn;
  final DateTime? nauticalDawn;
  final DateTime? civilDawn;
  final DateTime? sunrise;

  /// True when the Sun stays below the horizon the whole window (polar night).
  bool get isPolarNight => sunset == null && sunrise == null && !_sunUp;

  bool get _sunUp => darkness == Darkness.polarDay;

  /// Start and end of the darkest usable period: astronomical night if any,
  /// otherwise the deepest twilight level reached. `null` during polar day.
  ({DateTime from, DateTime to})? get darkestPeriod {
    DateTime? a;
    DateTime? b;
    switch (darkness) {
      case Darkness.astronomical:
        (a, b) = (astronomicalDusk, astronomicalDawn);
      case Darkness.nautical:
        (a, b) = (nauticalDusk, nauticalDawn);
      case Darkness.civil:
        (a, b) = (civilDusk, civilDawn);
      case Darkness.bright:
        (a, b) = (sunset, sunrise);
      case Darkness.polarDay:
        return null;
    }
    return (from: a ?? start, to: b ?? end);
  }

  /// Computes the night following [start] (pass local noon of the evening's
  /// date) for [observer].
  static NightWindow compute(Observer observer, DateTime start) {
    final DateTime s = start.toUtc();
    final DateTime e = s.add(const Duration(days: 1));
    final Culmination midnight = AstroEngine.nextLowerCulmination(
      Body.sun,
      observer,
      s,
    );
    // Geometric altitude at solar midnight, comparable with the thresholds.
    final double lowest = AstroEngine.position(
      Body.sun,
      midnight.time,
      observer,
      refraction: false,
    ).horizontal.altitudeDeg;

    final Darkness darkness = switch (lowest) {
      <= TwilightAltitude.astronomical => Darkness.astronomical,
      <= TwilightAltitude.nautical => Darkness.nautical,
      <= TwilightAltitude.civil => Darkness.civil,
      // Standard sunset definition: upper limb with refraction ≈ -0.833°.
      <= -0.8333 => Darkness.bright,
      _ => Darkness.polarDay,
    };

    final double toMidnight = _days(s, midnight.time);
    final double fromMidnight = _days(midnight.time, e);

    DateTime? dusk(double alt) => alt < lowest
        ? null
        : AstroEngine.altitudeCrossing(
            Body.sun,
            observer,
            s,
            alt,
            ascending: false,
            limitDays: toMidnight,
          );
    DateTime? dawn(double alt) => alt < lowest
        ? null
        : AstroEngine.altitudeCrossing(
            Body.sun,
            observer,
            midnight.time,
            alt,
            ascending: true,
            limitDays: fromMidnight,
          );

    return NightWindow(
      start: s,
      end: e,
      solarMidnight: midnight.time,
      sunAltitudeAtMidnightDeg: lowest,
      darkness: darkness,
      sunset: AstroEngine.nextSet(Body.sun, observer, s, limitDays: toMidnight),
      sunrise: AstroEngine.nextRise(
        Body.sun,
        observer,
        midnight.time,
        limitDays: fromMidnight,
      ),
      civilDusk: dusk(TwilightAltitude.civil),
      nauticalDusk: dusk(TwilightAltitude.nautical),
      astronomicalDusk: dusk(TwilightAltitude.astronomical),
      astronomicalDawn: dawn(TwilightAltitude.astronomical),
      nauticalDawn: dawn(TwilightAltitude.nautical),
      civilDawn: dawn(TwilightAltitude.civil),
    );
  }

  static double _days(DateTime a, DateTime b) =>
      b.difference(a).inMilliseconds / Duration.millisecondsPerDay;
}

/// The Moon's state at one moment, as it matters for observing.
class MoonState {
  const MoonState({
    required this.time,
    required this.phaseAngleDeg,
    required this.illuminatedFraction,
    required this.position,
  });

  final DateTime time;

  /// 0 new, 90 first quarter, 180 full, 270 last quarter.
  final double phaseAngleDeg;

  /// 0..1.
  final double illuminatedFraction;
  final BodyPosition position;

  bool get isUp => position.horizontal.altitudeDeg > 0;

  /// Waxing between new and full.
  bool get isWaxing => phaseAngleDeg < 180;

  /// Angular distance from the Moon to a catalogue (J2000) position.
  double separationFromDeg(Equatorial j2000) =>
      angularSeparationDeg(position.j2000, j2000);

  static MoonState at(DateTime time, Observer observer) => MoonState(
    time: time.toUtc(),
    phaseAngleDeg: AstroEngine.moonPhaseDeg(time),
    illuminatedFraction: AstroEngine.illumination(
      Body.moon,
      time,
    ).illuminatedFraction,
    position: AstroEngine.position(Body.moon, time, observer),
  );
}
