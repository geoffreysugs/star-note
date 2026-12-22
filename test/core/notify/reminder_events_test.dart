import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/celestial_events.dart';
import 'package:star_note/core/notify/notify.dart';

void main() {
  const Observer taipei = Observer(
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 20,
  );

  double altitude(Body body, DateTime t) =>
      AstroEngine.position(body, t, taipei).horizontal.altitudeDeg;

  test('finds the Geminid maximum at a dark hour with a usable radiant', () {
    final List<UpcomingEventInput> events = ReminderEvents.night(
      ReminderEventRequest(
        observer: taipei,
        nowUtc: DateTime.utc(2026, 12, 10),
        horizon: const Duration(days: 8),
      ),
    );
    final UpcomingEventInput gem = events.singleWhere(
      (UpcomingEventInput e) => e.id == 'meteor:GEM:2026',
    );
    expect(gem.kind, ReminderEventKind.meteorShower);
    expect(altitude(Body.sun, gem.startsAtUtc), lessThan(-6));
    expect(
      gem.startsAtUtc.difference(DateTime.utc(2026, 12, 14, 12)).inHours.abs(),
      lessThan(36),
    );
  });

  test('every night event is seen from the site at the reminded time', () {
    final List<UpcomingEventInput> events = ReminderEvents.night(
      ReminderEventRequest(
        observer: taipei,
        nowUtc: DateTime.utc(2027),
        horizon: const Duration(days: 90),
      ),
    );
    expect(
      events.map((UpcomingEventInput e) => e.kind).toSet(),
      containsAll(<ReminderEventKind>[
        ReminderEventKind.meteorShower,
        ReminderEventKind.conjunction,
        ReminderEventKind.opposition,
      ]),
    );
    for (final UpcomingEventInput e in events) {
      expect(e.endsAtUtc!.isBefore(e.startsAtUtc), isFalse, reason: e.id);
      if (e.kind == ReminderEventKind.conjunction) {
        final ConjunctionEventItem item = e.celestial! as ConjunctionEventItem;
        expect(
          <Body>{
            item.event.primary,
            item.event.secondary,
          }.intersection(<Body>{Body.uranus, Body.neptune}),
          isEmpty,
          reason: e.id,
        );
      }
      if (e.kind == ReminderEventKind.conjunction ||
          e.kind == ReminderEventKind.opposition ||
          e.kind == ReminderEventKind.meteorShower) {
        expect(altitude(Body.sun, e.startsAtUtc), lessThan(-5.9), reason: e.id);
      }
    }
  });

  test('a lunar eclipse appears only where the Moon is up', () {
    // Total lunar eclipse of 2028-12-31, seen from Asia, not from Brazil.
    List<String> eclipses(Observer observer) =>
        ReminderEvents.night(
              ReminderEventRequest(
                observer: observer,
                nowUtc: DateTime.utc(2028, 12, 28),
                horizon: const Duration(days: 7),
              ),
            )
            .where(
              (UpcomingEventInput e) =>
                  e.kind == ReminderEventKind.lunarEclipse,
            )
            .map((UpcomingEventInput e) => e.id)
            .toList();

    expect(eclipses(taipei), hasLength(1));
    expect(
      eclipses(const Observer(latitudeDeg: -15.8, longitudeDeg: -47.9)),
      isEmpty,
    );
  });

  test('pass IDs match across small time shifts but not across orbits', () {
    final DateTime peak = DateTime.utc(2026, 12, 21, 11);
    String id(Duration shift, [int norad = 25544]) =>
        'event:${ReminderIds.pass(norad, peak.add(shift))}';
    final Set<String> sent = <String>{id(Duration.zero)};

    expect(ReminderIds.contains(sent, id(const Duration(minutes: 3))), isTrue);
    expect(
      ReminderIds.contains(sent, id(const Duration(minutes: 92))),
      isFalse,
    );
    expect(ReminderIds.contains(sent, id(Duration.zero, 48274)), isFalse);
    expect(ReminderIds.contains(sent, 'event:meteor:GEM:2026'), isFalse);
  });
}
