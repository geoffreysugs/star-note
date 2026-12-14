import 'user_database.dart';

/// Typed key/value preference store for user preferences.
abstract interface class PreferenceStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String? value);

  Future<bool?> getBool(String key);
  Future<void> setBool(String key, bool? value);

  Future<int?> getInt(String key);
  Future<void> setInt(String key, int? value);

  Future<void> remove(String key);
}

/// SQLite-backed [PreferenceStore] over [UserDatabase.userPreferences].
class DatabasePreferenceStore implements PreferenceStore {
  DatabasePreferenceStore(this.db);

  final UserDatabase db;

  @override
  Future<String?> getString(String key) => db.getPreference(key);

  @override
  Future<void> setString(String key, String? value) =>
      db.setPreference(key, value);

  @override
  Future<bool?> getBool(String key) async {
    final String? raw = await db.getPreference(key);
    if (raw == 'true') {
      return true;
    }
    if (raw == 'false') {
      return false;
    }
    return null;
  }

  @override
  Future<void> setBool(String key, bool? value) =>
      db.setPreference(key, value == null ? null : (value ? 'true' : 'false'));

  @override
  Future<int?> getInt(String key) async {
    final String? raw = await db.getPreference(key);
    return raw == null ? null : int.tryParse(raw);
  }

  @override
  Future<void> setInt(String key, int? value) =>
      db.setPreference(key, value?.toString());

  @override
  Future<void> remove(String key) => db.setPreference(key, null);
}

/// In-memory [PreferenceStore] for tests and session-only fallback.
class MemoryPreferenceStore implements PreferenceStore {
  MemoryPreferenceStore([Map<String, String>? initial])
    : _values = initial == null
          ? <String, String>{}
          : Map<String, String>.of(initial);

  final Map<String, String> _values;

  @override
  Future<String?> getString(String key) async => _values[key];

  @override
  Future<void> setString(String key, String? value) async {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }

  @override
  Future<bool?> getBool(String key) async {
    final String? raw = _values[key];
    if (raw == 'true') {
      return true;
    }
    if (raw == 'false') {
      return false;
    }
    return null;
  }

  @override
  Future<void> setBool(String key, bool? value) =>
      setString(key, value == null ? null : (value ? 'true' : 'false'));

  @override
  Future<int?> getInt(String key) async {
    final String? raw = _values[key];
    return raw == null ? null : int.tryParse(raw);
  }

  @override
  Future<void> setInt(String key, int? value) =>
      setString(key, value?.toString());

  @override
  Future<void> remove(String key) => setString(key, null);
}
