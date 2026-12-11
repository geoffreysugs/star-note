import '../../core/astro/astro_engine.dart';
import '../../core/astro/night.dart';
import '../../core/astro/types.dart';

/// One solar-system body in the debug ephemeris.
class EphemerisRow {
  const EphemerisRow({
    required this.body,
    required this.position,
    required this.magnitude,
    required this.illuminatedFraction,
    required this.nextRise,
    required this.nextTransit,
    required this.nextSet,
  });

  final Body body;
  final BodyPosition position;
  final double magnitude;
  final double illuminatedFraction;

  /// `null` when the event does not happen within two days (circumpolar or
  /// never-rising bodies, polar day and night).
  final DateTime? nextRise;
  final Culmination nextTransit;
  final DateTime? nextSet;
}

/// Everything the debug page shows for one place and moment.
///
/// Kept free of Flutter so that it can be unit tested and, later, computed
/// in a background isolate.
class EphemerisReport {
  const EphemerisReport({
    required this.observer,
    required this.time,
    required this.rows,
    required this.night,
    required this.moon,
    required this.nextQuarter,
  });

  final Observer observer;

  /// The requested moment, in UTC.
  final DateTime time;
  final List<EphemerisRow> rows;

  /// The noon-to-noon night containing the requested moment.
  final NightWindow night;
  final MoonState moon;
  final ({int quarter, DateTime time}) nextQuarter;

  /// Bodies listed, in display order.
  static const List<Body> bodies = <Body>[Body.sun, Body.moon, ...Body.planets];

  /// Computes the report for [observer] at [time]. [utcOffset] is the
  /// observer's offset from UTC; it only decides which local noon opens the
  /// night window.
  static EphemerisReport compute(
    Observer observer,
    DateTime time,
    Duration utcOffset,
  ) {
    final DateTime t = time.toUtc();
    final List<EphemerisRow> rows = <EphemerisRow>[
      for (final Body body in bodies) _row(body, observer, t),
    ];
    return EphemerisReport(
      observer: observer,
      time: t,
      rows: rows,
      night: NightWindow.compute(observer, localNoonUtc(t, utcOffset)),
      moon: MoonState.at(t, observer),
      nextQuarter: AstroEngine.nextMoonQuarter(t),
    );
  }

  static EphemerisRow _row(Body body, Observer observer, DateTime t) {
    final Illumination illum = AstroEngine.illumination(body, t);
    return EphemerisRow(
      body: body,
      position: AstroEngine.position(body, t, observer),
      magnitude: illum.magnitude,
      illuminatedFraction: illum.illuminatedFraction,
      nextRise: AstroEngine.nextRise(body, observer, t),
      nextTransit: AstroEngine.nextCulmination(body, observer, t),
      nextSet: AstroEngine.nextSet(body, observer, t),
    );
  }
}

/// The local noon that opens the observing night containing [time],
/// returned in UTC.
///
/// A night runs from noon to noon and belongs to the date of its evening,
/// so 01:00 on the 12th falls in the night of the 11th.
DateTime localNoonUtc(DateTime time, Duration utcOffset) {
  final DateTime local = time.toUtc().add(utcOffset);
  DateTime noon = DateTime.utc(local.year, local.month, local.day, 12);
  if (local.isBefore(noon)) {
    noon = noon.subtract(const Duration(days: 1));
  }
  return noon.subtract(utcOffset);
}
