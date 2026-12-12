/// Locale-independent formatting of coordinates and times.
///
/// Astronomical notation is the same in every language, so these strings
/// are not localised. They are meant to be set in the monospaced figures
/// style so that columns line up.
abstract final class SkyFormat {
  /// Typographic minus; the same width as `+` in IBM Plex Mono.
  static const String minus = '−';

  /// Placeholder for an event that does not happen.
  static const String none = '—';

  /// Right ascension as `05h 35m 17.3s`.
  static String ra(double hours) {
    // Work in tenths of a second so rounding carries into minutes and hours.
    int tenths = (_wrap(hours, 24) * 36000).round();
    tenths %= 24 * 36000;
    final int h = tenths ~/ 36000;
    final int m = (tenths % 36000) ~/ 600;
    final int s = tenths % 600;
    return '${_two(h)}h ${_two(m)}m ${_two(s ~/ 10)}.${s % 10}s';
  }

  /// Declination as `+22° 00′ 52″`.
  static String dec(double degrees) {
    final String sign = degrees < 0 ? minus : '+';
    final int arcsec = (degrees.abs() * 3600).round();
    final int d = arcsec ~/ 3600;
    final int m = (arcsec % 3600) ~/ 60;
    final int s = arcsec % 60;
    return '$sign${_two(d)}° ${_two(m)}′ ${_two(s)}″';
  }

  /// Azimuth as `123.4°`, padded to three integer digits.
  static String azimuth(double degrees) {
    final double a = (_wrap(degrees, 360) * 10).round() / 10;
    return '${(a >= 360 ? 0 : a).toStringAsFixed(1).padLeft(5, '0')}°';
  }

  /// Signed altitude (or any small signed angle) as `+12.3°`.
  static String signedDeg(double degrees, {int digits = 1}) {
    final String body = degrees.abs().toStringAsFixed(digits);
    // Avoid "−0.0" for values that round to zero.
    final bool negative = degrees < 0 && double.parse(body) != 0;
    return '${negative ? minus : '+'}$body°';
  }

  /// Signed number without a unit, e.g. a magnitude: `−4.1`.
  static String signed(double value, {int digits = 1}) {
    final String body = value.abs().toStringAsFixed(digits);
    final bool negative = value < 0 && double.parse(body) != 0;
    return '${negative ? minus : '+'}$body';
  }

  /// Local time as `21:05` for [time] shifted by [utcOffset].
  static String clock(DateTime? time, Duration utcOffset) {
    if (time == null) {
      return none;
    }
    final DateTime l = time.toUtc().add(utcOffset);
    return '${_two(l.hour)}:${_two(l.minute)}';
  }

  /// Local date and time as `12-11 21:05`, for events that may fall on
  /// another day.
  static String dateClock(DateTime? time, Duration utcOffset) {
    if (time == null) {
      return none;
    }
    final DateTime l = time.toUtc().add(utcOffset);
    return '${_two(l.month)}-${_two(l.day)} ${clock(time, utcOffset)}';
  }

  /// Offset as `UTC+08:00`.
  static String utcOffset(Duration offset) {
    final int minutes = offset.inMinutes;
    final String sign = minutes < 0 ? minus : '+';
    final int a = minutes.abs();
    return 'UTC$sign${_two(a ~/ 60)}:${_two(a % 60)}';
  }

  /// Latitude as `25.0330° N` (four places, about 11 m).
  static String latitude(double degrees) => _hemisphere(degrees, 'N', 'S');

  /// Longitude as `121.5650° E`.
  static String longitude(double degrees) => _hemisphere(degrees, 'E', 'W');

  /// Elevation as `2862 m` (whole metres).
  static String elevation(double metres) {
    final int m = metres.round();
    return '${m < 0 ? minus : ''}${m.abs()} m';
  }

  static String _hemisphere(double degrees, String plus, String minusSide) {
    final String body = degrees.abs().toStringAsFixed(4);
    final bool negative = degrees < 0 && double.parse(body) != 0;
    return '$body° ${negative ? minusSide : plus}';
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static double _wrap(double v, double period) {
    final double r = v % period;
    return r < 0 ? r + period : r;
  }
}
