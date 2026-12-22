// Unified celestial events aggregator for upcoming event lists and single-night
// observing summaries.

import '../astro/astro_engine.dart';
import '../astro/night.dart';
import '../astro/types.dart';
import '../sky/sky_brightness.dart';
import 'conjunctions.dart';
import 'elongations.dart';
import 'lunar_eclipses.dart';
import 'lunar_occultations.dart';
import 'meteor_showers.dart';
import 'oppositions.dart';

/// Category of a special celestial event.
enum CelestialEventKind {
  meteorShower,
  lunarConjunction,
  planetaryConjunction,
  opposition,
  maxElongation,
  lunarOccultation,
  lunarEclipse,
}

/// Polymorphic wrapper around any special celestial event for chronological
/// listing, filtering, and reminder integration.
sealed class CelestialEventItem {
  CelestialEventItem({
    required this.id,
    required this.kind,
    required DateTime peakUtc,
    DateTime? startUtc,
    DateTime? endUtc,
  }) : peakUtc = peakUtc.toUtc(),
       startUtc = (startUtc ?? peakUtc).toUtc(),
       endUtc = (endUtc ?? peakUtc).toUtc();

  /// Stable deterministic identifier for deduplication and reminders.
  final String id;
  final CelestialEventKind kind;
  final DateTime peakUtc;
  final DateTime startUtc;
  final DateTime endUtc;
}

final class MeteorShowerEventItem extends CelestialEventItem {
  MeteorShowerEventItem(this.event)
    : super(
        id: 'meteor:${event.shower.code}:${event.peakUtc.year}',
        kind: CelestialEventKind.meteorShower,
        peakUtc: event.peakUtc,
        startUtc: event.activeStartUtc,
        endUtc: event.activeEndUtc,
      );

  final MeteorShowerEvent event;
}

final class ConjunctionEventItem extends CelestialEventItem {
  ConjunctionEventItem(this.event)
    : super(
        id:
            'conj:${event.primary.name}-${event.secondary.name}:'
            '${_dayKey(event.closestApproachUtc)}',
        kind: event.kind == ConjunctionKind.lunar
            ? CelestialEventKind.lunarConjunction
            : CelestialEventKind.planetaryConjunction,
        peakUtc: event.closestApproachUtc,
      );

  final ConjunctionEvent event;
}

final class OppositionEventItem extends CelestialEventItem {
  OppositionEventItem(this.event)
    : super(
        id: 'opp:${event.body.name}:${_dayKey(event.timeUtc)}',
        kind: CelestialEventKind.opposition,
        peakUtc: event.timeUtc,
      );

  final OppositionEvent event;
}

final class MaxElongationEventItem extends CelestialEventItem {
  MaxElongationEventItem(this.event)
    : super(
        id:
            'elong:${event.body.name}:${event.side.name}:'
            '${_dayKey(event.timeUtc)}',
        kind: CelestialEventKind.maxElongation,
        peakUtc: event.timeUtc,
      );

  final MaxElongationEvent event;
}

final class LunarOccultationEventItem extends CelestialEventItem {
  LunarOccultationEventItem(this.event)
    : super(
        id:
            'occ:HIP${event.star.hip}:'
            '${_dayKey(event.closestApproachUtc)}',
        kind: CelestialEventKind.lunarOccultation,
        peakUtc: event.closestApproachUtc,
        startUtc: event.immersionUtc,
        endUtc: event.emersionUtc,
      );

  final LunarOccultationEvent event;
}

/// Listed with the star occultations: same kind, different target.
final class PlanetOccultationEventItem extends CelestialEventItem {
  PlanetOccultationEventItem(this.event)
    : super(
        id:
            'occ:${event.planet.name}:'
            '${_dayKey(event.closestApproachUtc)}',
        kind: CelestialEventKind.lunarOccultation,
        peakUtc: event.closestApproachUtc,
        startUtc: event.immersionStartUtc,
        endUtc: event.emersionEndUtc,
      );

  final PlanetOccultationEvent event;
}

final class LunarEclipseEventItem extends CelestialEventItem {
  LunarEclipseEventItem(this.event)
    : super(
        id: 'lecl:${event.eclipse.kind.name}:${_dayKey(event.eclipse.peak)}',
        kind: CelestialEventKind.lunarEclipse,
        peakUtc: event.eclipse.peak,
        startUtc: event.eclipse.penumbralBegin,
        endUtc: event.eclipse.penumbralEnd,
      );

  final LunarEclipseEvent event;
}

String _dayKey(DateTime utc) {
  final DateTime u = utc.toUtc();
  final String y = u.year.toString().padLeft(4, '0');
  final String m = u.month.toString().padLeft(2, '0');
  final String d = u.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Complete collection of special celestial events over a time window.
class CelestialEventsBundle {
  CelestialEventsBundle({
    required this.observer,
    required DateTime fromUtc,
    required DateTime toUtc,
    required List<MeteorShowerEvent> meteorShowers,
    required List<ConjunctionEvent> lunarConjunctions,
    required List<ConjunctionEvent> planetaryConjunctions,
    required List<OppositionEvent> oppositions,
    required List<MaxElongationEvent> maxElongations,
    required List<LunarOccultationEvent> lunarOccultations,
    required List<LunarEclipseEvent> lunarEclipses,
    List<PlanetOccultationEvent> planetOccultations =
        const <PlanetOccultationEvent>[],
  }) : fromUtc = fromUtc.toUtc(),
       toUtc = toUtc.toUtc(),
       meteorShowers = List<MeteorShowerEvent>.unmodifiable(meteorShowers),
       lunarConjunctions = List<ConjunctionEvent>.unmodifiable(
         lunarConjunctions,
       ),
       planetaryConjunctions = List<ConjunctionEvent>.unmodifiable(
         planetaryConjunctions,
       ),
       oppositions = List<OppositionEvent>.unmodifiable(oppositions),
       maxElongations = List<MaxElongationEvent>.unmodifiable(maxElongations),
       lunarOccultations = List<LunarOccultationEvent>.unmodifiable(
         lunarOccultations,
       ),
       lunarEclipses = List<LunarEclipseEvent>.unmodifiable(lunarEclipses),
       planetOccultations = List<PlanetOccultationEvent>.unmodifiable(
         planetOccultations,
       ),
       allChronological = List<CelestialEventItem>.unmodifiable(
         _mergeChronological(
           meteorShowers: meteorShowers,
           lunarConjunctions: lunarConjunctions,
           planetaryConjunctions: planetaryConjunctions,
           oppositions: oppositions,
           maxElongations: maxElongations,
           lunarOccultations: lunarOccultations,
           lunarEclipses: lunarEclipses,
           planetOccultations: planetOccultations,
         ),
       );

  final Observer observer;
  final DateTime fromUtc;
  final DateTime toUtc;

  final List<MeteorShowerEvent> meteorShowers;
  final List<ConjunctionEvent> lunarConjunctions;
  final List<ConjunctionEvent> planetaryConjunctions;
  final List<OppositionEvent> oppositions;
  final List<MaxElongationEvent> maxElongations;
  final List<LunarOccultationEvent> lunarOccultations;
  final List<LunarEclipseEvent> lunarEclipses;
  final List<PlanetOccultationEvent> planetOccultations;

  /// All events merged and sorted chronologically by [CelestialEventItem.peakUtc].
  final List<CelestialEventItem> allChronological;

  bool get isEmpty => allChronological.isEmpty;

  static List<CelestialEventItem> _mergeChronological({
    required List<MeteorShowerEvent> meteorShowers,
    required List<ConjunctionEvent> lunarConjunctions,
    required List<ConjunctionEvent> planetaryConjunctions,
    required List<OppositionEvent> oppositions,
    required List<MaxElongationEvent> maxElongations,
    required List<LunarOccultationEvent> lunarOccultations,
    required List<LunarEclipseEvent> lunarEclipses,
    required List<PlanetOccultationEvent> planetOccultations,
  }) {
    final List<CelestialEventItem> items = <CelestialEventItem>[
      for (final MeteorShowerEvent e in meteorShowers) MeteorShowerEventItem(e),
      for (final ConjunctionEvent e in lunarConjunctions)
        ConjunctionEventItem(e),
      for (final ConjunctionEvent e in planetaryConjunctions)
        ConjunctionEventItem(e),
      for (final OppositionEvent e in oppositions) OppositionEventItem(e),
      for (final MaxElongationEvent e in maxElongations)
        MaxElongationEventItem(e),
      for (final LunarOccultationEvent e in lunarOccultations)
        LunarOccultationEventItem(e),
      for (final LunarEclipseEvent e in lunarEclipses) LunarEclipseEventItem(e),
      for (final PlanetOccultationEvent e in planetOccultations)
        PlanetOccultationEventItem(e),
    ];
    items.sort((CelestialEventItem a, CelestialEventItem b) {
      final int cmp = a.peakUtc.compareTo(b.peakUtc);
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    });
    return items;
  }
}

/// High-level entry point for computing upcoming special celestial events.
///
/// Pure Dart + synchronous FFI: safe to run inside a background isolate.
abstract final class CelestialEventsService {
  /// Computes all special celestial events for [observer] from [fromUtc] over
  /// [horizon] (default 90 days).
  static CelestialEventsBundle upcoming(
    Observer observer,
    DateTime fromUtc, {
    Duration horizon = const Duration(days: 90),
    SkyBrightness? darkSky,
    double maxLunarConjunctionDeg = 6.0,
    double maxPlanetaryConjunctionDeg = 3.0,
    double minSunElongationDeg = 10.0,
    bool requireOccultationAboveHorizon = true,
    bool requireLunarEclipseVisible = false,
  }) {
    final DateTime start = fromUtc.toUtc();
    final DateTime end = start.add(horizon);
    return CelestialEventsBundle(
      observer: observer,
      fromUtc: start,
      toUtc: end,
      meteorShowers: MeteorShowerCalculator.search(
        observer,
        start,
        end,
        darkSky: darkSky,
      ),
      lunarConjunctions: ConjunctionCalculator.searchLunar(
        observer,
        start,
        end,
        maxSeparationDeg: maxLunarConjunctionDeg,
        minSunElongationDeg: minSunElongationDeg,
      ),
      planetaryConjunctions: ConjunctionCalculator.searchPlanetary(
        observer,
        start,
        end,
        maxSeparationDeg: maxPlanetaryConjunctionDeg,
        minSunElongationDeg: minSunElongationDeg,
      ),
      oppositions: OppositionCalculator.search(start, end),
      maxElongations: MaxElongationCalculator.search(observer, start, end),
      lunarOccultations: LunarOccultationCalculator.search(
        observer,
        start,
        end,
        requireAboveHorizon: requireOccultationAboveHorizon,
      ),
      lunarEclipses: LunarEclipseCalculator.search(
        observer,
        start,
        end,
        requireVisible: requireLunarEclipseVisible,
      ),
      planetOccultations: PlanetOccultationCalculator.search(
        observer,
        start,
        end,
        requireAboveHorizon: requireOccultationAboveHorizon,
        minSunElongationDeg: minSunElongationDeg,
      ),
    );
  }

  /// Computes special celestial events relevant to a single observing [night]:
  /// - Meteor showers currently active on that night (including near-peak
  ///   showers).
  /// - Conjunctions whose closest approach falls within
  ///   `[night.start - 12h, night.end + 12h]` and whose separation at the
  ///   night's darkest midpoint is still within the separation threshold
  ///   (populated on [ConjunctionEvent.separationAtNightDeg]).
  /// - Oppositions and greatest elongations within
  ///   `[night.start - 12h, night.end + 12h]` that are closer to this night's
  ///   midpoint than to the previous or next night's midpoint.
  /// - Lunar occultations and visible lunar eclipses occurring during
  ///   `[night.start, night.end]`.
  static CelestialEventsBundle forNight(
    Observer observer,
    NightWindow night, {
    SkyBrightness? darkSky,
    double maxLunarConjunctionDeg = 6.0,
    double maxPlanetaryConjunctionDeg = 3.0,
    double minSunElongationDeg = 10.0,
  }) {
    final DateTime start = night.start.toUtc();
    final DateTime end = night.end.toUtc();
    final DateTime paddedStart = start.subtract(const Duration(hours: 12));
    final DateTime paddedEnd = end.add(const Duration(hours: 12));
    final ({DateTime from, DateTime to})? dark = night.darkestPeriod;
    final DateTime nightMid = dark != null
        ? _midpoint(dark.from.toUtc(), dark.to.toUtc())
        : _midpoint(start, end);

    List<ConjunctionEvent> filterForNight(
      List<ConjunctionEvent> candidates,
      double maxSepDeg,
    ) {
      final List<ConjunctionEvent> kept = <ConjunctionEvent>[];
      for (final ConjunctionEvent e in candidates) {
        final BodyPosition p1 = AstroEngine.position(
          e.primary,
          nightMid,
          observer,
        );
        final BodyPosition p2 = AstroEngine.position(
          e.secondary,
          nightMid,
          observer,
        );
        final double sepAtNight = angularSeparationDeg(p1.ofDate, p2.ofDate);
        if (sepAtNight <= maxSepDeg) {
          kept.add(e.withSeparationAtNight(sepAtNight));
        }
      }
      return kept;
    }

    // Half-open [-12h, +12h) around nightMid assigns every instant to exactly
    // one observing night (closer to this night's midpoint than to +/- 24h).
    bool belongsToNight(DateTime eventUtc) {
      final int diffMs =
          eventUtc.toUtc().millisecondsSinceEpoch -
          nightMid.millisecondsSinceEpoch;
      const int halfDayMs = 12 * Duration.millisecondsPerHour;
      return diffMs >= -halfDayMs && diffMs < halfDayMs;
    }

    return CelestialEventsBundle(
      observer: observer,
      fromUtc: start,
      toUtc: end,
      meteorShowers: MeteorShowerCalculator.activeDuring(
        observer,
        start,
        end,
        darkSky: darkSky,
      ),
      lunarConjunctions: filterForNight(
        ConjunctionCalculator.searchLunar(
          observer,
          paddedStart,
          paddedEnd,
          maxSeparationDeg: maxLunarConjunctionDeg,
          minSunElongationDeg: minSunElongationDeg,
        ),
        maxLunarConjunctionDeg,
      ),
      planetaryConjunctions: filterForNight(
        ConjunctionCalculator.searchPlanetary(
          observer,
          paddedStart,
          paddedEnd,
          maxSeparationDeg: maxPlanetaryConjunctionDeg,
          minSunElongationDeg: minSunElongationDeg,
        ),
        maxPlanetaryConjunctionDeg,
      ),
      oppositions: OppositionCalculator.search(
        paddedStart,
        paddedEnd,
      ).where((OppositionEvent e) => belongsToNight(e.timeUtc)).toList(),
      maxElongations: MaxElongationCalculator.search(
        observer,
        paddedStart,
        paddedEnd,
      ).where((MaxElongationEvent e) => belongsToNight(e.timeUtc)).toList(),
      lunarOccultations: LunarOccultationCalculator.search(
        observer,
        start,
        end,
      ),
      lunarEclipses: LunarEclipseCalculator.search(
        observer,
        start,
        end,
        requireVisible: true,
      ),
      planetOccultations: PlanetOccultationCalculator.search(
        observer,
        start,
        end,
        minSunElongationDeg: minSunElongationDeg,
      ),
    );
  }

  static DateTime _midpoint(DateTime a, DateTime b) =>
      DateTime.fromMillisecondsSinceEpoch(
        ((a.millisecondsSinceEpoch + b.millisecondsSinceEpoch) / 2).round(),
        isUtc: true,
      );
}
