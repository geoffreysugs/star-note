import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/events.dart';
import 'package:star_note/core/notify/notify.dart';

/// Local predictions of the National Astronomical Observatory of Japan,
/// "Local Prediction of Lunar Occultation of Planet"
/// (https://eco.mtk.nao.ac.jp/cgi-bin/koyomi/occuly_p_en.cgi), read on
/// 2026-12-22 for the coordinates below, converted from its local standard
/// time to UTC. "starts" and "ends" are the first and second contacts of the
/// disc with the Moon's limb.
typedef _Case = ({
  String name,
  Body planet,
  Observer observer,
  DateTime immersionStart,
  DateTime immersionEnd,
  DateTime closest,
  DateTime emersionStart,
});

final List<_Case> _cases = <_Case>[
  (
    name: 'Saturn 2024-07-24, Tokyo',
    planet: Body.saturn,
    observer: const Observer(latitudeDeg: 35.65, longitudeDeg: 139.73333),
    immersionStart: DateTime.utc(2024, 7, 24, 21, 30),
    immersionEnd: DateTime.utc(2024, 7, 24, 21, 30, 42),
    closest: DateTime.utc(2024, 7, 24, 21, 57, 39),
    emersionStart: DateTime.utc(2024, 7, 24, 22, 23, 34),
  ),
  (
    name: 'Saturn 2024-07-24, Taipei',
    planet: Body.saturn,
    observer: const Observer(latitudeDeg: 25.03333, longitudeDeg: 121.56667),
    immersionStart: DateTime.utc(2024, 7, 24, 21, 7, 52),
    immersionEnd: DateTime.utc(2024, 7, 24, 21, 8, 46),
    closest: DateTime.utc(2024, 7, 24, 21, 36, 15),
    emersionStart: DateTime.utc(2024, 7, 24, 22, 2, 48),
  ),
  (
    name: 'Mars 2025-01-14, New York',
    planet: Body.mars,
    observer: const Observer(latitudeDeg: 40.71667, longitudeDeg: -74),
    immersionStart: DateTime.utc(2025, 1, 14, 2, 21, 2),
    immersionEnd: DateTime.utc(2025, 1, 14, 2, 21, 36),
    closest: DateTime.utc(2025, 1, 14, 2, 58, 36),
    emersionStart: DateTime.utc(2025, 1, 14, 3, 36, 38),
  ),
  (
    name: 'Venus 2023-11-09, London (daytime)',
    planet: Body.venus,
    observer: const Observer(latitudeDeg: 51.5, longitudeDeg: -0.11667),
    immersionStart: DateTime.utc(2023, 11, 9, 9, 46, 40),
    immersionEnd: DateTime.utc(2023, 11, 9, 9, 48, 4),
    closest: DateTime.utc(2023, 11, 9, 10, 17, 41),
    emersionStart: DateTime.utc(2023, 11, 9, 10, 46, 46),
  ),
  (
    name: 'Jupiter 2023-05-17, New York',
    planet: Body.jupiter,
    observer: const Observer(latitudeDeg: 40.71667, longitudeDeg: -74),
    immersionStart: DateTime.utc(2023, 5, 17, 11, 39, 51),
    immersionEnd: DateTime.utc(2023, 5, 17, 11, 41, 3),
    closest: DateTime.utc(2023, 5, 17, 12, 14, 49),
    emersionStart: DateTime.utc(2023, 5, 17, 12, 49, 22),
  ),
];

List<PlanetOccultationEvent> _around(_Case c) =>
    PlanetOccultationCalculator.search(
      c.observer,
      c.closest.subtract(const Duration(days: 3)),
      c.closest.add(const Duration(days: 3)),
      planets: <Body>[c.planet],
    );

void main() {
  /// Measured errors: contacts 8..30 s, closest approach 10..35 s.
  const int contactToleranceS = 45;
  const int closestToleranceS = 60;

  for (final _Case c in _cases) {
    test('matches NAOJ: ${c.name}', () {
      final PlanetOccultationEvent e = _around(c).single;
      int error(DateTime? mine, DateTime reference) =>
          mine!.difference(reference).inSeconds.abs();
      final List<int> contacts = <int>[
        error(e.immersionStartUtc, c.immersionStart),
        error(e.immersionEndUtc, c.immersionEnd),
        error(e.emersionStartUtc, c.emersionStart),
      ];
      final int closest = error(e.closestApproachUtc, c.closest);
      printOnFailure('contacts $contacts s, closest $closest s');
      for (final int s in contacts) {
        expect(s, lessThanOrEqualTo(contactToleranceS));
      }
      expect(closest, lessThanOrEqualTo(closestToleranceS));
      expect(e.isPartial, isFalse);
      expect(e.emersionEndUtc.isAfter(e.emersionStartUtc!), isTrue);
    });
  }

  test('a site far from the track sees nothing', () {
    expect(
      PlanetOccultationCalculator.search(
        const Observer(latitudeDeg: 51.5, longitudeDeg: -0.11667),
        DateTime.utc(2024, 7, 23),
        DateTime.utc(2024, 7, 27),
        planets: <Body>[Body.saturn],
      ),
      isEmpty,
    );
  });

  test('reaches the event list and the reminder inputs', () {
    final _Case mars = _cases[2];
    final CelestialEventsBundle bundle = CelestialEventsService.upcoming(
      mars.observer,
      DateTime.utc(2025, 1, 12),
      horizon: const Duration(days: 4),
    );
    final PlanetOccultationEventItem item = bundle.allChronological
        .whereType<PlanetOccultationEventItem>()
        .single;
    expect(item.id, 'occ:mars:2025-01-14');
    expect(item.kind, CelestialEventKind.lunarOccultation);

    final UpcomingEventInput input = ReminderEvents.fromCelestial(
      item,
      mars.observer,
    )!;
    expect(input.kind, ReminderEventKind.occultation);
    expect(input.startsAtUtc, item.event.immersionStartUtc);
    expect(input.needsSolarSafety, isFalse);
  });

  test('a daytime occultation is flagged and sends no reminder', () {
    final _Case venus = _cases[3];
    final PlanetOccultationEvent e = _around(venus).single;
    expect(e.isDaytime, isTrue);
    expect(e.isNighttime, isFalse);
    expect(
      ReminderEvents.fromCelestial(
        PlanetOccultationEventItem(e),
        venus.observer,
      ),
      isNull,
    );
  });
}
