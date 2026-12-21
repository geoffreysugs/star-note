// Local-only persistence for reminder rule settings and dismissed IDs.
//
// Uses `local.*` preference keys so notification preferences stay on the
// device and are excluded from cloud sync.

import 'dart:convert' show jsonDecode, jsonEncode;

import '../store/preference_store.dart';
import '../store/user_database.dart' show PreferenceKeys;
import 'reminder_models.dart';

/// Preference keys for local reminder settings and dismissed notifications.
abstract final class ReminderPreferenceKeys {
  static const String settings =
      '${PreferenceKeys.localPrefix}notify.settings_v1';
  static const String dismissedIds =
      '${PreferenceKeys.localPrefix}notify.dismissed_v1';
  static const String deliveredIds =
      '${PreferenceKeys.localPrefix}notify.delivered_v1';
}

/// Persists [ReminderRuleSettings], dismissed reminder IDs, and delivered
/// system notification IDs in a [PreferenceStore].
class ReminderStore {
  ReminderStore(this._preferences);

  static const int maxDismissedIds = 200;
  static const int maxDeliveredIds = 300;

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
