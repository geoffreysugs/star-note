import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// UTC offsets and daylight-saving rules from the IANA tz database bundled
/// with `package:timezone`, so results do not depend on the device's zone.
///
/// All instants in and out are UTC [DateTime]s (see docs/ARCHITECTURE.md);
/// local wall-clock time is only described as plain fields.
abstract final class TimeZoneRules {
  static bool _ready = false;

  /// Loads the database once. Called by the other members; cheap afterwards.
  static void ensureInitialized() {
    if (!_ready) {
      tzdata.initializeTimeZones();
      _ready = true;
    }
  }

  /// Whether [zoneId] is in the bundled database.
  static bool isKnown(String zoneId) {
    ensureInitialized();
    return tz.timeZoneDatabase.locations.containsKey(zoneId);
  }

  /// Offset from UTC in [zoneId] at the instant [utc].
  ///
  /// Throws [ArgumentError] for an unknown zone or a non-UTC time.
  static Duration offsetAt(String zoneId, DateTime utc) {
    _checkUtc(utc);
    return tz.TZDateTime.from(utc, _location(zoneId)).timeZoneOffset;
  }

  /// Zone abbreviation in force at [utc] (`CST`, `AEDT`, `+0545`…), as the
  /// tz database spells it.
  static String abbreviationAt(String zoneId, DateTime utc) {
    _checkUtc(utc);
    return tz.TZDateTime.from(utc, _location(zoneId)).timeZoneName;
  }

  /// The UTC instant of a local wall-clock time in [zoneId].
  ///
  /// A time skipped by a spring-forward change is moved past the gap
  /// (02:30 → 03:30); a time that occurs twice in autumn resolves to the
  /// first occurrence (the daylight-saving one).
  static DateTime localToUtc(
    String zoneId,
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
  ]) {
    final tz.Location location = _location(zoneId);
    // The wall time read as if it were UTC; the answer is wall − offset.
    final DateTime wall = DateTime.utc(year, month, day, hour, minute);
    Duration offsetAt(DateTime utc) =>
        tz.TZDateTime.from(utc, location).timeZoneOffset;

    // Offsets on either side of any change near this wall time (real
    // offsets stay within ±14 h, and zones never change twice in 60 h).
    const Duration margin = Duration(hours: 30);
    final Duration before = offsetAt(wall.subtract(margin));
    final Duration after = offsetAt(wall.add(margin));

    DateTime? earliest;
    for (final Duration o in <Duration>{before, after}) {
      final DateTime candidate = wall.subtract(o);
      if (offsetAt(candidate) == o &&
          (earliest == null || candidate.isBefore(earliest))) {
        earliest = candidate;
      }
    }
    // No candidate: the wall time is inside a spring-forward gap. Reading it
    // with the old offset lands just after the change.
    return earliest ?? wall.subtract(before);
  }

  static tz.Location _location(String zoneId) {
    ensureInitialized();
    final tz.Location? l = tz.timeZoneDatabase.locations[zoneId];
    if (l == null) {
      throw ArgumentError.value(zoneId, 'zoneId', 'unknown time zone');
    }
    return l;
  }

  static void _checkUtc(DateTime t) {
    if (!t.isUtc) {
      throw ArgumentError.value(t, 'utc', 'must be a UTC DateTime');
    }
  }
}
