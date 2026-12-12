/// Reads latitude, longitude and elevation as people type them.
///
/// Accepted forms (any case, spaces optional):
/// `25.033`, `-33.868`, `−33.868`, `25.033N`, `S 33.868`,
/// `25°02′N`, `33°52'04.8"S`, `121 33 54 E`, `121:33.9E`.
/// A sign and a hemisphere letter together are rejected, as is a minute or
/// second field of 60 or more, or a fraction anywhere but the last field.
abstract final class CoordinateInput {
  /// Latitude in degrees, north positive, or null if unreadable or beyond
  /// ±90°.
  static double? latitude(String text) => _parse(text, 'N', 'S', 90);

  /// Longitude in degrees, east positive, or null if unreadable or beyond
  /// ±180°.
  static double? longitude(String text) => _parse(text, 'E', 'W', 180);

  /// Elevation in metres; an empty field means sea level.
  static double? elevation(String text) {
    String t = text.trim().replaceAll('−', '-');
    if (t.isEmpty) {
      return 0;
    }
    if (t.toLowerCase().endsWith('m')) {
      t = t.substring(0, t.length - 1).trim();
    }
    if (!_number.hasMatch(t)) {
      return null;
    }
    return double.parse(t);
  }

  /// Decimal degrees with up to six places (about 0.1 m), trailing zeros
  /// removed, for putting a stored value back into a text field.
  static String plain(double value) {
    String s = value.toStringAsFixed(6);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s == '-0' ? '0' : s;
  }

  static final RegExp _number = RegExp(r'^[+-]?(\d+(\.\d*)?|\.\d+)$');
  static final RegExp _unsigned = RegExp(r'^(\d+(\.\d*)?|\.\d+)$');
  static final RegExp _separators = RegExp('[°º˚\'′"″:\\s]+');

  static double? _parse(String text, String plus, String minus, double limit) {
    String t = text.trim().toUpperCase().replaceAll('−', '-');
    if (t.isEmpty) {
      return null;
    }

    int sign = 1;
    bool hemisphere = false;
    for (final String letter in <String>[plus, minus]) {
      if (t.startsWith(letter) || t.endsWith(letter)) {
        if (hemisphere) {
          return null;
        }
        hemisphere = true;
        sign = letter == minus ? -1 : 1;
        t = t.startsWith(letter)
            ? t.substring(1)
            : t.substring(0, t.length - 1);
        t = t.trim();
      }
    }
    if (t.startsWith('+') || t.startsWith('-')) {
      if (hemisphere) {
        return null;
      }
      sign = t.startsWith('-') ? -1 : 1;
      t = t.substring(1).trim();
    }

    final List<String> parts = t
        .split(_separators)
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty || parts.length > 3) {
      return null;
    }
    double value = 0;
    double scale = 1;
    for (int i = 0; i < parts.length; i++) {
      final String p = parts[i];
      if (!_unsigned.hasMatch(p)) {
        return null;
      }
      final bool last = i == parts.length - 1;
      if (!last && p.contains('.')) {
        return null;
      }
      final double v = double.parse(p);
      if (i > 0 && v >= 60) {
        return null;
      }
      value += v / scale;
      scale *= 60;
    }
    if (value > limit) {
      return null;
    }
    return value == 0 ? 0 : sign * value;
  }
}
