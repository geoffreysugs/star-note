import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';

void main() {
  Duration h(num hours) => Duration(minutes: (hours * 60).round());

  test('fixed offsets', () {
    final DateTime t = DateTime.utc(2026, 12, 11, 12);
    expect(TimeZoneRules.offsetAt('Asia/Taipei', t), h(8));
    expect(TimeZoneRules.offsetAt('Asia/Kolkata', t), h(5.5));
    expect(TimeZoneRules.offsetAt('Asia/Kathmandu', t), h(5.75));
    expect(TimeZoneRules.offsetAt('Pacific/Kiritimati', t), h(14));
    expect(TimeZoneRules.offsetAt('Etc/GMT+9', t), h(-9));
    expect(TimeZoneRules.offsetAt('Etc/GMT-12', t), h(12));
  });

  test('daylight saving, northern and southern hemisphere', () {
    expect(
      TimeZoneRules.offsetAt('America/New_York', DateTime.utc(2026, 1, 15)),
      h(-5),
    );
    expect(
      TimeZoneRules.offsetAt('America/New_York', DateTime.utc(2026, 7)),
      h(-4),
    );
    expect(
      TimeZoneRules.offsetAt('Australia/Sydney', DateTime.utc(2026, 1, 15)),
      h(11),
    );
    expect(
      TimeZoneRules.offsetAt('Australia/Sydney', DateTime.utc(2026, 7)),
      h(10),
    );
    // Lord Howe Island moves by half an hour.
    expect(
      TimeZoneRules.offsetAt('Australia/Lord_Howe', DateTime.utc(2026, 1, 15)),
      h(11),
    );
    expect(
      TimeZoneRules.offsetAt('Australia/Lord_Howe', DateTime.utc(2026, 7)),
      h(10.5),
    );
    expect(
      TimeZoneRules.offsetAt('Pacific/Chatham', DateTime.utc(2026, 1, 15)),
      h(13.75),
    );
  });

  test('the change happens at the published instant', () {
    // US: second Sunday of March 2026 = 8 March, 02:00 EST = 07:00 UTC.
    expect(
      TimeZoneRules.offsetAt(
        'America/New_York',
        DateTime.utc(2026, 3, 8, 6, 59),
      ),
      h(-5),
    );
    expect(
      TimeZoneRules.offsetAt('America/New_York', DateTime.utc(2026, 3, 8, 7)),
      h(-4),
    );
    // EU: last Sunday of March 2026 = 29 March, 01:00 UTC.
    expect(
      TimeZoneRules.offsetAt('Europe/Berlin', DateTime.utc(2026, 3, 29, 0, 59)),
      h(1),
    );
    expect(
      TimeZoneRules.offsetAt('Europe/Berlin', DateTime.utc(2026, 3, 29, 1)),
      h(2),
    );
  });

  test('abbreviations', () {
    expect(
      TimeZoneRules.abbreviationAt('America/New_York', DateTime.utc(2026, 7)),
      'EDT',
    );
    expect(
      TimeZoneRules.abbreviationAt('Asia/Taipei', DateTime.utc(2026, 7)),
      'CST',
    );
  });

  group('localToUtc', () {
    test('ordinary times', () {
      expect(
        TimeZoneRules.localToUtc('Asia/Taipei', 2026, 12, 11, 21, 30),
        DateTime.utc(2026, 12, 11, 13, 30),
      );
      expect(
        TimeZoneRules.localToUtc('America/New_York', 2026, 7, 4, 22),
        DateTime.utc(2026, 7, 5, 2),
      );
      expect(
        TimeZoneRules.localToUtc('Pacific/Kiritimati', 2026, 1, 1),
        DateTime.utc(2025, 12, 31, 10),
      );
    });

    test('a time skipped in spring moves past the gap', () {
      // 02:30 does not exist on 8 March 2026 in New York → 03:30 EDT.
      expect(
        TimeZoneRules.localToUtc('America/New_York', 2026, 3, 8, 2, 30),
        DateTime.utc(2026, 3, 8, 7, 30),
      );
      // Sydney springs forward 4 Oct 2026 at 02:00 AEST (16:00 UTC on 3 Oct).
      expect(
        TimeZoneRules.localToUtc('Australia/Sydney', 2026, 10, 4, 2, 30),
        DateTime.utc(2026, 10, 3, 16, 30),
      );
    });

    test('a time repeated in autumn takes the first occurrence', () {
      // 01:30 happens twice on 1 Nov 2026 in New York; first is EDT.
      expect(
        TimeZoneRules.localToUtc('America/New_York', 2026, 11, 1, 1, 30),
        DateTime.utc(2026, 11, 1, 5, 30),
      );
      // 02:30 happens twice on 5 Apr 2026 in Sydney; first is AEDT.
      expect(
        TimeZoneRules.localToUtc('Australia/Sydney', 2026, 4, 5, 2, 30),
        DateTime.utc(2026, 4, 4, 15, 30),
      );
    });

    test('round-trips through offsetAt', () {
      for (int day = 1; day <= 365; day += 7) {
        final DateTime utc = TimeZoneRules.localToUtc(
          'Europe/Berlin',
          2026,
          1,
          day,
          22,
        );
        final DateTime wall = utc.add(
          TimeZoneRules.offsetAt('Europe/Berlin', utc),
        );
        expect(wall.hour, 22, reason: 'day $day');
      }
    });
  });

  test('rejects unknown zones and local DateTimes', () {
    expect(
      () => TimeZoneRules.offsetAt('Mars/Olympus_Mons', DateTime.utc(2026)),
      throwsArgumentError,
    );
    expect(
      () => TimeZoneRules.offsetAt('Asia/Taipei', DateTime(2026)),
      throwsArgumentError,
    );
    expect(TimeZoneRules.isKnown('Asia/Taipei'), isTrue);
    expect(TimeZoneRules.isKnown('Asia/Taipeh'), isFalse);
  });
}
