import '../astro/astro_engine.dart';
import '../astro/types.dart';

/// Upcoming solar eclipses (both local to the observer and global) and
/// planetary transits (Mercury and Venus) computed offline via [AstroEngine].
class SolarSpecialEvents {
  SolarSpecialEvents({
    required DateTime fromUtc,
    required List<LocalSolarEclipse> localEclipses,
    required List<GlobalSolarEclipse> globalEclipses,
    required List<PlanetaryTransit> transits,
  }) : fromUtc = fromUtc.toUtc(),
       localEclipses = List<LocalSolarEclipse>.unmodifiable(localEclipses),
       globalEclipses = List<GlobalSolarEclipse>.unmodifiable(globalEclipses),
       transits = List<PlanetaryTransit>.unmodifiable(transits);

  final DateTime fromUtc;

  /// Upcoming solar eclipses where at least part of the eclipse occurs above
  /// the observer's horizon.
  final List<LocalSolarEclipse> localEclipses;

  /// Upcoming solar eclipses worldwide within the search horizon.
  final List<GlobalSolarEclipse> globalEclipses;

  /// Upcoming transits of Mercury and Venus across the Sun's disc, sorted
  /// chronologically by [PlanetaryTransit.peak].
  final List<PlanetaryTransit> transits;
}

/// Computes upcoming solar eclipses and Mercury/Venus transits using
/// Astronomy Engine's offline ephemeris.
abstract final class SolarEventsService {
  /// Computes upcoming solar eclipses and Mercury/Venus transits starting from
  /// [from].
  ///
  /// - [localEclipses] collects up to [maxLocalEclipses] eclipses visible from
  ///   [observer] (at least one contact above the horizon) within
  ///   [localEclipseHorizon].
  /// - [globalEclipses] collects up to [maxGlobalEclipses] global solar
  ///   eclipses within [globalEclipseHorizon].
  /// - [transits] always includes the next Mercury transit and the next Venus
  ///   transit (unless [maxMercuryTransits] / [maxVenusTransits] is 0), sorted
  ///   by peak time.
  static SolarSpecialEvents upcoming(
    Observer observer,
    DateTime from, {
    int maxLocalEclipses = 3,
    int maxGlobalEclipses = 3,
    int maxMercuryTransits = 1,
    int maxVenusTransits = 1,
    Duration localEclipseHorizon = const Duration(days: 365 * 10),
    Duration globalEclipseHorizon = const Duration(days: 365 * 3),
  }) {
    final DateTime origin = from.toUtc();
    final DateTime localLimit = origin.add(localEclipseHorizon);
    final DateTime globalLimit = origin.add(globalEclipseHorizon);

    final List<LocalSolarEclipse> local = <LocalSolarEclipse>[];
    if (maxLocalEclipses > 0) {
      LocalSolarEclipse current = AstroEngine.searchLocalSolarEclipse(
        observer,
        origin,
      );
      // Cap total iterations to guard against extreme latitudes where many
      // theoretical below-horizon eclipses could intervene.
      for (int iter = 0; iter < 40 && local.length < maxLocalEclipses; iter++) {
        if (current.peak.time.isAfter(localLimit)) {
          break;
        }
        if (current.isVisible) {
          local.add(current);
        }
        current = AstroEngine.nextLocalSolarEclipse(
          observer,
          current.peak.time,
        );
      }
    }

    final List<GlobalSolarEclipse> global = <GlobalSolarEclipse>[];
    if (maxGlobalEclipses > 0) {
      GlobalSolarEclipse current = AstroEngine.searchGlobalSolarEclipse(origin);
      for (
        int iter = 0;
        iter < 20 && global.length < maxGlobalEclipses;
        iter++
      ) {
        if (current.peak.isAfter(globalLimit)) {
          break;
        }
        global.add(current);
        current = AstroEngine.nextGlobalSolarEclipse(current.peak);
      }
    }

    final List<PlanetaryTransit> transits = <PlanetaryTransit>[];
    void addTransits(Body body, int count) {
      if (count <= 0) {
        return;
      }
      PlanetaryTransit current = AstroEngine.searchTransit(body, origin);
      for (int i = 0; i < count; i++) {
        transits.add(current);
        if (i + 1 < count) {
          current = AstroEngine.nextTransit(body, current.peak);
        }
      }
    }

    addTransits(Body.mercury, maxMercuryTransits);
    addTransits(Body.venus, maxVenusTransits);
    transits.sort(
      (PlanetaryTransit a, PlanetaryTransit b) => a.peak.compareTo(b.peak),
    );

    return SolarSpecialEvents(
      fromUtc: origin,
      localEclipses: local,
      globalEclipses: global,
      transits: transits,
    );
  }
}
