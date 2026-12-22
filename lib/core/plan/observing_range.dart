import '../astro/time_span.dart';
import '../geo/time_zone_rules.dart';

/// A user-chosen part of one observing night, as local wall-clock times.
///
/// A night runs from local noon to the next local noon, so 22:00–01:30
/// crosses midnight and 01:00–03:00 is the morning after the evening date.
class ObservingTimeRange {
  const ObservingTimeRange(this.startMinute, this.endMinute)
    : assert(startMinute >= 0 && startMinute < minutesPerDay),
      assert(endMinute >= 0 && endMinute < minutesPerDay);

  static const int minutesPerDay = 24 * 60;

  /// Shortest range accepted, so at least one target fits in it.
  static const int minLengthMinutes = 30;

  /// Minutes after local midnight.
  final int startMinute;
  final int endMinute;

  static int _sinceNoon(int minute) =>
      (minute - 12 * 60 + minutesPerDay) % minutesPerDay;

  /// Null when the range runs forwards within one noon-to-noon night and is at
  /// least [minLengthMinutes] long.
  static bool isValid(int startMinute, int endMinute) {
    final int end = _sinceNoon(endMinute);
    return (end == 0 ? minutesPerDay : end) - _sinceNoon(startMinute) >=
        minLengthMinutes;
  }

  /// Reads `20:00`, `2000`, `8:05` or `20`; null for anything else.
  static int? parseClock(String text) {
    final RegExpMatch? m = RegExp(r'^(\d{1,2})(?:[:：.]?(\d{2}))?$')
        .firstMatch(text.trim());
    if (m == null) return null;
    final int hour = int.parse(m.group(1)!);
    final int minute = int.parse(m.group(2) ?? '0');
    return hour < 24 && minute < 60 ? hour * 60 + minute : null;
  }

  static String formatClock(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:'
      '${(minute % 60).toString().padLeft(2, '0')}';

  String get label => '${formatClock(startMinute)}–${formatClock(endMinute)}';

  /// The instants this range covers on the night of the given evening date in
  /// [timeZoneId]; null when daylight saving removes it from that night.
  TimeSpan? resolve(String timeZoneId, int year, int month, int day) {
    DateTime at(int minute) {
      final DateTime date = DateTime.utc(
        year,
        month,
        day,
      ).add(Duration(days: minute < 12 * 60 ? 1 : 0));
      return TimeZoneRules.localToUtc(
        timeZoneId,
        date.year,
        date.month,
        date.day,
        minute ~/ 60,
        minute % 60,
      );
    }

    final DateTime start = at(startMinute);
    // 12:00 as an end means the noon that closes the night.
    final DateTime end = endMinute == 12 * 60
        ? at(endMinute).add(const Duration(days: 1))
        : at(endMinute);
    return end.isAfter(start) ? TimeSpan(start, end) : null;
  }

  @override
  bool operator ==(Object other) =>
      other is ObservingTimeRange &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute;

  @override
  int get hashCode => Object.hash(startMinute, endMinute);

  @override
  String toString() => 'ObservingTimeRange($label)';
}

/// How a chosen [ObservingTimeRange] sits in the night it was applied to.
enum RangeStatus {
  /// No range chosen.
  none,

  /// Includes part of the darkest period.
  dark,

  /// The Sun is down, but never as far as it gets that night.
  twilight,

  /// The Sun stays up for the whole range, so nothing is listed.
  daylight,

  /// The clock change removes the range from that night; the whole night is
  /// used instead.
  skipped,
}
