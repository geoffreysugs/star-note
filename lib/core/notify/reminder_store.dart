// Local-only persistence for reminder rule settings and dismissed IDs.
//
// Uses `local.*` preference keys so notification preferences stay on the
// device and are excluded from cloud sync.

import 'dart:convert' show jsonDecode, jsonEncode;

import '../store/preference_store.dart';
import '../store/user_database.dart' show PreferenceKeys;
import '../weather/weather_models.dart';
import 'reminder_models.dart';

/// Preference keys for local reminder settings and dismissed notifications.
abstract final class ReminderPreferenceKeys {
  static const String settings =
      '${PreferenceKeys.localPrefix}notify.settings_v1';
  static const String dismissedIds =
      '${PreferenceKeys.localPrefix}notify.dismissed_v1';
  static const String deliveredIds =
      '${PreferenceKeys.localPrefix}notify.delivered_v1';
  static const String forecasts =
      '${PreferenceKeys.localPrefix}notify.forecasts_v1';
}

/// The forecast the rules evaluated last for a site, and the one before it.
typedef ReminderForecasts = ({
  WeatherForecast current,
  WeatherForecast? previous,
});

/// Persists [ReminderRuleSettings], dismissed reminder IDs, and delivered
/// system notification IDs in a [PreferenceStore].
class ReminderStore {
  ReminderStore(this._preferences);

  static const int maxDismissedIds = 200;
  static const int maxDeliveredIds = 300;

  /// Sites whose forecasts are kept, the most recently saved ones.
  static const int maxForecastSites = 5;

  /// Hours kept around the moment a forecast was fetched: enough for tonight
  /// and tomorrow night when it is compared with a newer one.
  static const Duration forecastBefore = Duration(hours: 12);
  static const Duration forecastAfter = Duration(hours: 60);

  final PreferenceStore _preferences;

  Future<ReminderRuleSettings> loadSettings() async {
    final String? raw = await _preferences.getString(
      ReminderPreferenceKeys.settings,
    );
    if (raw == null || raw.isEmpty) {
      return const ReminderRuleSettings();
    }
    try {
      return ReminderRuleSettings.fromJson(jsonDecode(raw));
    } on FormatException {
      return const ReminderRuleSettings();
    }
  }

  Future<void> saveSettings(ReminderRuleSettings settings) async {
    await _preferences.setString(
      ReminderPreferenceKeys.settings,
      jsonEncode(settings.toJson()),
    );
  }

  Future<Set<String>> loadDismissedIds() =>
      _loadIdSet(ReminderPreferenceKeys.dismissedIds);

  Future<void> saveDismissedIds(Iterable<String> ids) => _saveIdSet(
    ReminderPreferenceKeys.dismissedIds,
    ids,
    maxCount: maxDismissedIds,
  );

  Future<Set<String>> loadDeliveredIds() =>
      _loadIdSet(ReminderPreferenceKeys.deliveredIds);

  Future<void> saveDeliveredIds(Iterable<String> ids) => _saveIdSet(
    ReminderPreferenceKeys.deliveredIds,
    ids,
    maxCount: maxDeliveredIds,
  );

  Future<ReminderForecasts?> loadForecasts(String siteKey) async {
    for (final Map<String, Object?> site in await _forecastSites()) {
      if (site['site'] != siteKey) {
        continue;
      }
      try {
        return (
          current: WeatherForecast.fromJson(site['current']),
          previous: site['previous'] == null
              ? null
              : WeatherForecast.fromJson(site['previous']),
        );
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  Future<void> saveForecasts(String siteKey, ReminderForecasts value) async {
    final Map<String, Object?>? current = _trimmed(value.current);
    if (current == null) {
      return;
    }
    final WeatherForecast? previous = value.previous;
    final List<Map<String, Object?>> sites = <Map<String, Object?>>[
      <String, Object?>{
        'site': siteKey,
        'current': current,
        'previous': previous == null ? null : _trimmed(previous),
      },
      for (final Map<String, Object?> other in await _forecastSites())
        if (other['site'] != siteKey) other,
    ];
    await _preferences.setString(
      ReminderPreferenceKeys.forecasts,
      jsonEncode(sites.take(maxForecastSites).toList()),
    );
  }

  Future<List<Map<String, Object?>>> _forecastSites() async {
    final String? raw = await _preferences.getString(
      ReminderPreferenceKeys.forecasts,
    );
    if (raw == null || raw.isEmpty) {
      return <Map<String, Object?>>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is List<Object?>
          ? decoded.whereType<Map<String, Object?>>().toList()
          : <Map<String, Object?>>[];
    } on FormatException {
      return <Map<String, Object?>>[];
    }
  }

  static Map<String, Object?>? _trimmed(WeatherForecast f) {
    final DateTime from = f.fetchedAtUtc.subtract(forecastBefore);
    final DateTime to = f.fetchedAtUtc.add(forecastAfter);
    final List<HourlyWeather> hours = f.slice(from, to);
    return hours.isEmpty
        ? null
        : WeatherForecast(
            latitudeDeg: f.latitudeDeg,
            longitudeDeg: f.longitudeDeg,
            fetchedAtUtc: f.fetchedAtUtc,
            hourly: hours,
          ).toJson();
  }

  Future<Set<String>> _loadIdSet(String key) async {
    final String? raw = await _preferences.getString(key);
    if (raw == null || raw.isEmpty) {
      return <String>{};
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return <String>{};
      }
      return <String>{
        for (final Object? entry in decoded)
          if (entry is String && entry.isNotEmpty) entry,
      };
    } on FormatException {
      return <String>{};
    }
  }

  Future<void> _saveIdSet(
    String key,
    Iterable<String> ids, {
    required int maxCount,
  }) async {
    final List<String> list = ids.toList(growable: false);
    final List<String> trimmed = list.length <= maxCount
        ? list
        : list.sublist(list.length - maxCount);
    await _preferences.setString(key, jsonEncode(trimmed));
  }
}
