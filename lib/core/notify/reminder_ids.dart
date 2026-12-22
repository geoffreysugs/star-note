/// Matching of reminder IDs for "already sent" and "dismissed" checks.
abstract final class ReminderIds {
  static const String _passPrefix = 'event:sat:';

  /// A station pass is identified by its peak minute, which moves a little
  /// when new orbit data arrives. Two passes of one station are at least an
  /// orbit (about 90 minutes) apart, so IDs this close are the same pass.
  static const int passToleranceMinutes = 45;

  static String pass(int noradId, DateTime peakUtc) =>
      'sat:$noradId:${peakUtc.millisecondsSinceEpoch ~/ 60000}';

  static bool contains(Set<String> ids, String id) {
    if (ids.contains(id)) {
      return true;
    }
    if (!id.startsWith(_passPrefix)) {
      return false;
    }
    final int split = id.lastIndexOf(':');
    final int? minute = int.tryParse(id.substring(split + 1));
    if (minute == null) {
      return false;
    }
    final String station = id.substring(0, split + 1);
    return ids.any((String other) {
      if (!other.startsWith(station)) {
        return false;
      }
      final int? m = int.tryParse(other.substring(station.length));
      return m != null && (m - minute).abs() <= passToleranceMinutes;
    });
  }
}
