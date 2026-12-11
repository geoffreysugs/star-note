import '../../core/astro/types.dart';

/// Which input field failed to parse.
enum QueryField { date, time, utcOffset, latitude, longitude, elevation }

/// A parsed request for the debug ephemeris: a local date and time with its
/// UTC offset, and a place.
class EphemerisQuery {
  const EphemerisQuery({
    required this.utc,
    required this.utcOffset,
    required this.observer,
  });

  /// The requested moment in UTC.
  final DateTime utc;
  final Duration utcOffset;
  final Observer observer;

  /// Parses the raw text fields. Returns the query, or the first field that
  /// is not valid.
  static ({EphemerisQuery? query, QueryField? error}) parse({
    required String date,
    required String time,
    required String utcOffset,
    required String latitude,
    required String longitude,
    required String elevation,
  }) {
    ({EphemerisQuery? query, QueryField? error}) fail(QueryField f) =>
        (query: null, error: f);

    final RegExpMatch? d = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$')
        .firstMatch(date.trim());
    if (d == null) {
      return fail(QueryField.date);
    }
    final int year = int.parse(d[1]!);
    final int month = int.parse(d[2]!);
    final int day = int.parse(d[3]!);
    // DateTime silently rolls 02-30 over to March; reject that instead.
    final DateTime probe = DateTime.utc(year, month, day);
    if (probe.month != month || probe.day != day) {
      return fail(QueryField.date);
    }

    final RegExpMatch? t = RegExp(r'^(\d{1,2}):(\d{2})$')
        .firstMatch(time.trim());
    if (t == null) {
      return fail(QueryField.time);
    }
    final int hour = int.parse(t[1]!);
    final int minute = int.parse(t[2]!);
    if (hour > 23 || minute > 59) {
      return fail(QueryField.time);
    }

    final Duration? offset = parseUtcOffset(utcOffset);
    if (offset == null) {
      return fail(QueryField.utcOffset);
    }

    final double? lat = _number(latitude);
    if (lat == null || lat < -90 || lat > 90) {
      return fail(QueryField.latitude);
    }
    final double? lon = _number(longitude);
    if (lon == null || lon < -180 || lon > 180) {
      return fail(QueryField.longitude);
    }
    final double? elev = elevation.trim().isEmpty ? 0 : _number(elevation);
    // Dead Sea shore to well above any observatory.
    if (elev == null || elev < -500 || elev > 9000) {
      return fail(QueryField.elevation);
    }

    final DateTime utc = DateTime.utc(
      year,
      month,
      day,
      hour,
      minute,
    ).subtract(offset);
    return (
      query: EphemerisQuery(
        utc: utc,
        utcOffset: offset,
        observer: Observer(
          latitudeDeg: lat,
          longitudeDeg: lon,
          elevationM: elev,
        ),
      ),
      error: null,
    );
  }

  /// Accepts `8`, `+8`, `-3.5`, `+05:30`, `−3` (typographic minus).
  /// Real offsets run from −12:00 to +14:00.
  static Duration? parseUtcOffset(String raw) {
    final String s = raw.trim().replaceAll('−', '-');
    final RegExpMatch? hm = RegExp(r'^([+-]?)(\d{1,2}):(\d{2})$').firstMatch(s);
    int minutes;
    if (hm != null) {
      final int m = int.parse(hm[3]!);
      if (m > 59) {
        return null;
      }
      minutes = int.parse(hm[2]!) * 60 + m;
      if (hm[1] == '-') {
        minutes = -minutes;
      }
    } else {
      final double? h = double.tryParse(s);
      if (h == null || !h.isFinite) {
        return null;
      }
      minutes = (h * 60).round();
    }
    if (minutes < -12 * 60 || minutes > 14 * 60) {
      return null;
    }
    return Duration(minutes: minutes);
  }

  static double? _number(String raw) {
    final double? v = double.tryParse(raw.trim().replaceAll('−', '-'));
    return (v == null || !v.isFinite) ? null : v;
  }
}
