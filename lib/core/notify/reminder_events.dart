// Gathers the upcoming events that can be observed from one site, as inputs for
// the "before astronomical events" rule.
//
// Pure Dart + synchronous FFI, so it runs on a background isolate.

import '../astro/astro_engine.dart';
import '../astro/types.dart';
import '../events/celestial_events.dart';
import '../events/conjunctions.dart';
import '../events/satellites/satellite_pass.dart';
import '../events/satellites/tle.dart';
import '../geo/horizon_profile.dart';
import '../solar/solar_events.dart';
import 'reminder_engine.dart';
import 'reminder_ids.dart';
import 'reminder_models.dart';

/// What to search: everything here can be sent to another isolate.
class ReminderEventRequest {
  ReminderEventRequest({
    required this.observer,
    required DateTime nowUtc,
    required this.horizon,
    this.horizonProfile,
    this.stationTles = const <Tle>[],
  }) : nowUtc = nowUtc.toUtc();

  final Observer observer;
  final DateTime nowUtc;
  final Duration horizon;
  final HorizonProfile? horizonProfile;
  final List<Tle> stationTles;
}

abstract final class ReminderEvents {
  static const Duration passLeadTime = Duration(minutes: 10);

  /// Orbit data older than this predicts station passes too poorly to use.
  static const Duration maxTleAge = Duration(days: 10);

  static const double _darkSunDeg = -6.0;

  static const Set<Body> _faint = <Body>{Body.uranus, Body.neptune};

  static List<UpcomingEventInput> compute(ReminderEventRequest request) =>
      <UpcomingEventInput>[
        ...solar(request),
        ...night(request),
        ...stationPasses(request),
      ];

  /// Solar eclipses seen from the site and transits with the Sun up.
  static List<UpcomingEventInput> solar(ReminderEventRequest request) {
    final SolarSpecialEvents found = SolarEventsService.upcoming(
      request.observer,
      request.nowUtc,
      maxLocalEclipses: 1,
      maxGlobalEclipses: 0,
      localEclipseHorizon: request.horizon,
    );
    bool sunUp(DateTime t) => _altitude(Body.sun, t, request.observer) > 0;
    return ReminderEngine.eventsFromSolar(
      SolarSpecialEvents(
        fromUtc: found.fromUtc,
        localEclipses: found.localEclipses,
        globalEclipses: const <GlobalSolarEclipse>[],
        transits: <PlanetaryTransit>[
          for (final PlanetaryTransit t in found.transits)
            if (sunUp(t.start) || sunUp(t.peak) || sunUp(t.finish)) t,
        ],
      ),
    );
  }

  /// Meteor shower maxima, conjunctions, oppositions, elongations,
  /// occultations and lunar eclipses.
  static List<UpcomingEventInput> night(ReminderEventRequest request) {
    // The search starts early and ends late because the best time to look can
    // be up to a day away from the exact instant of the event.
    const Duration margin = Duration(days: 1);
    final CelestialEventsBundle bundle = CelestialEventsService.upcoming(
      request.observer,
      request.nowUtc.subtract(margin),
      horizon: request.horizon + margin * 2,
      requireLunarEclipseVisible: true,
    );
    final List<UpcomingEventInput> out = <UpcomingEventInput>[];
    for (final CelestialEventItem item in bundle.allChronological) {
      final UpcomingEventInput? input = fromCelestial(item, request.observer);
      if (input != null) {
        out.add(input);
      }
    }
    return out;
  }

  /// Returns null when [item] cannot be observed from [observer].
  static UpcomingEventInput? fromCelestial(
    CelestialEventItem item,
    Observer observer,
  ) {
    UpcomingEventInput make(
      ReminderEventKind kind,
      DateTime start,
      DateTime end, {
      bool nearSun = false,
    }) => UpcomingEventInput(
      id: item.id,
      kind: kind,
      startsAtUtc: start,
      endsAtUtc: end,
      celestial: item,
      nearSun: nearSun,
    );
    const Duration hour = Duration(hours: 1);

    switch (item) {
      case MeteorShowerEventItem(event: final e):
        final DateTime? best = e.peakRadiantTimeUtc;
        if (best == null || (e.peakRadiantAltitudeDeg ?? -90) < 10) {
          return null;
        }
        return make(ReminderEventKind.meteorShower, best, best.add(hour));
      case ConjunctionEventItem(event: final e):
        // Neither planet shows to the eye beside the Moon or a bright planet,
        // and the Moon passes both every month: not worth a notification.
        if (_faint.contains(e.primary) || _faint.contains(e.secondary)) {
          return null;
        }
        final double limit = e.kind == ConjunctionKind.lunar ? 6.0 : 3.0;
        final DateTime? best = _bestDarkTime(
          e.closestApproachUtc,
          observer,
          score: (DateTime t) {
            final BodyPosition a = AstroEngine.position(e.primary, t, observer);
            final BodyPosition b = AstroEngine.position(
              e.secondary,
              t,
              observer,
            );
            if (a.horizontal.altitudeDeg < 5 ||
                b.horizontal.altitudeDeg < 5 ||
                angularSeparationDeg(a.ofDate, b.ofDate) > limit) {
              return null;
            }
            return -t
                .difference(e.closestApproachUtc)
                .inMinutes
                .abs()
                .toDouble();
          },
        );
        return best == null
            ? null
            : make(
                ReminderEventKind.conjunction,
                best,
                best.add(hour),
                nearSun: e.needsSunSafetyWarning,
              );
      case OppositionEventItem(event: final e):
        final DateTime? best = _bestDarkTime(
          e.timeUtc,
          observer,
          score: (DateTime t) {
            final double alt = _altitude(e.body, t, observer);
            return alt < 10 ? null : alt;
          },
        );
        return best == null
            ? null
            : make(ReminderEventKind.opposition, best, best.add(hour));
      case MaxElongationEventItem(event: final e):
        if ((e.altitudeAtTwilightDeg ?? -90) < 5) {
          return null;
        }
        final bool evening = e.side == ElongationSide.eastern;
        final DateTime from = e.timeUtc.subtract(const Duration(hours: 12));
        final DateTime? twilight = evening
            ? AstroEngine.nextSet(Body.sun, observer, from, limitDays: 2)
            : AstroEngine.nextRise(Body.sun, observer, from, limitDays: 2);
        if (twilight == null) {
          return null;
        }
        return make(
          ReminderEventKind.elongation,
          evening ? twilight : twilight.subtract(hour),
          evening ? twilight.add(hour) : twilight,
          nearSun: e.needsSunSafetyWarning,
        );
      case LunarOccultationEventItem(event: final e):
        return e.isNighttime && e.isAboveHorizon
            ? make(ReminderEventKind.occultation, e.immersionUtc, e.emersionUtc)
            : null;
      case PlanetOccultationEventItem(event: final e):
        return e.isNighttime && e.isAboveHorizon
            ? make(
                ReminderEventKind.occultation,
                e.immersionStartUtc,
                e.emersionEndUtc,
                nearSun:
                    e.sunElongationDeg <
                    ConjunctionEvent.sunSafetyWarningThresholdDeg,
              )
            : null;
      case LunarEclipseEventItem(event: final e):
        return e.isVisible
            ? make(
                ReminderEventKind.lunarEclipse,
                e.eclipse.partialBegin ?? e.eclipse.penumbralBegin,
                e.eclipse.partialEnd ?? e.eclipse.penumbralEnd,
              )
            : null;
    }
  }

  /// Visible passes of the space stations in [ReminderEventRequest.stationTles].
  static List<UpcomingEventInput> stationPasses(ReminderEventRequest request) {
    final List<UpcomingEventInput> out = <UpcomingEventInput>[];
    for (final Tle tle in request.stationTles) {
      if (!BrightSatelliteCatalog.isStation(tle.noradId) ||
          request.nowUtc.difference(tle.epochUtc) > maxTleAge) {
        continue;
      }
      for (final SatellitePass pass in SatellitePassPredictor.predictPasses(
        tle,
        request.observer,
        request.nowUtc,
        horizon: request.horizon,
        horizonProfile: request.horizonProfile,
      )) {
        final DateTime? start = pass.visibleStartUtc;
        if (start == null) {
          continue;
        }
        out.add(
          UpcomingEventInput(
            id: ReminderIds.pass(pass.noradId, pass.maxTimeUtc),
            kind: ReminderEventKind.satellitePass,
            startsAtUtc: start,
            endsAtUtc: pass.visibleEndUtc,
            satelliteName: pass.name,
            maxElevationDeg: pass.maxElevationDeg,
            leadTime: passLeadTime,
          ),
        );
      }
    }
    return out;
  }

  /// The highest-scoring instant within 12 hours of [around] with the sky dark;
  /// [score] returns null when the target cannot be seen.
  static DateTime? _bestDarkTime(
    DateTime around,
    Observer observer, {
    required double? Function(DateTime) score,
  }) {
    DateTime? best;
    double bestScore = double.negativeInfinity;
    for (int minutes = -720; minutes <= 720; minutes += 30) {
      final DateTime t = around.add(Duration(minutes: minutes));
      if (_altitude(Body.sun, t, observer) > _darkSunDeg) {
        continue;
      }
      final double? value = score(t);
      if (value != null && value > bestScore) {
        bestScore = value;
        best = t;
      }
    }
    return best;
  }

  static double _altitude(Body body, DateTime t, Observer observer) =>
      AstroEngine.position(body, t, observer).horizontal.altitudeDeg;
}
