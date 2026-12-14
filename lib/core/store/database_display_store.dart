import 'dart:io';

import 'package:drift/drift.dart';

import '../../ui/theme/palette.dart';
import '../settings/display_settings.dart';
import '../settings/display_store.dart';
import 'user_database.dart';

/// SQLite-backed [DisplayStore] over [UserDatabase].
///
/// When [legacyDirectory] is provided, the first [load] migrates any existing
/// `display.json` into `user.sqlite` while leaving the original file untouched.
/// Unreadable legacy files are renamed aside via [setAsideUnreadable].
class DatabaseDisplayStore implements DisplayStore {
  DatabaseDisplayStore(this.db, {Directory? legacyDirectory})
    : _legacyStore = legacyDirectory == null
          ? null
          : FileDisplayStore(legacyDirectory);

  final UserDatabase db;
  final FileDisplayStore? _legacyStore;
  bool _pendingLegacyUnreadable = false;

  @override
  Future<DisplaySettings> load() async {
    final DisplaySettings? imported = await _maybeImportLegacy();
    if (imported != null) {
      return imported;
    }

    final UserDisplaySettingsRow? row = await db.activeDisplaySettings();
    if (row == null) {
      return const DisplaySettings();
    }
    return _rowToSettings(row);
  }

  @override
  Future<void> save(DisplaySettings settings) async {
    await db.transaction(() async {
      final int now = db.nowEpochMs();
      await _writeSettingsInTx(settings, now);
      if (_legacyStore != null &&
          await db.getPreference(PreferenceKeys.legacyImportDisplay) == null) {
        await db.setPreference(
          PreferenceKeys.legacyImportDisplay,
          'skipped',
          timestampMs: now,
        );
      }
    });
  }

  @override
  Future<String?> setAsideUnreadable() async {
    final FileDisplayStore? legacy = _legacyStore;
    if (!_pendingLegacyUnreadable || legacy == null) {
      return null;
    }
    _pendingLegacyUnreadable = false;
    final String? moved = await legacy.setAsideUnreadable();
    await db.setPreference(PreferenceKeys.legacyImportDisplay, 'unreadable');
    return moved;
  }

  Future<DisplaySettings?> _maybeImportLegacy() async {
    final FileDisplayStore? legacy = _legacyStore;
    if (legacy == null) {
      return null;
    }
    final String? status = await db.getPreference(
      PreferenceKeys.legacyImportDisplay,
    );
    if (status != null) {
      return null;
    }
    final UserDisplaySettingsRow? existing = await db
        .displaySettingsRowIncludingDeleted();
    if (existing != null) {
      await db.setPreference(PreferenceKeys.legacyImportDisplay, 'skipped');
      return null;
    }
    if (!legacy.file.existsSync()) {
      await db.setPreference(PreferenceKeys.legacyImportDisplay, 'none');
      return null;
    }

    _pendingLegacyUnreadable = false;
    final DisplaySettings imported;
    try {
      imported = await legacy.load();
    } on FormatException {
      _pendingLegacyUnreadable = true;
      rethrow;
    }

    await db.transaction(() async {
      final int now = db.nowEpochMs();
      await _writeSettingsInTx(imported, now);
      await db.setPreference(
        PreferenceKeys.legacyImportDisplay,
        'imported',
        timestampMs: now,
      );
    });
    return imported;
  }

  Future<void> _writeSettingsInTx(DisplaySettings settings, int now) async {
    final UserDisplaySettingsRow? existing = await db
        .displaySettingsRowIncludingDeleted();
    if (existing != null &&
        existing.deletedAt == null &&
        existing.appearance == settings.appearance.name &&
        existing.redBrightness == settings.redBrightness &&
        existing.textSize == settings.textSize.name &&
        existing.lastNonRedAppearance == settings.lastNonRedAppearance.name &&
        existing.weatherForecastEnabled == settings.weatherForecastEnabled) {
      return;
    }

    await db
        .into(db.userDisplaySettings)
        .insertOnConflictUpdate(
          UserDisplaySettingsCompanion(
            id: const Value<String>(UserDatabase.defaultDisplayId),
            appearance: Value<String>(settings.appearance.name),
            redBrightness: Value<double>(settings.redBrightness),
            textSize: Value<String>(settings.textSize.name),
            lastNonRedAppearance: Value<String>(
              settings.lastNonRedAppearance.name,
            ),
            weatherForecastEnabled: Value<bool>(
              settings.weatherForecastEnabled,
            ),
            updatedAt: Value<int>(now),
            deletedAt: const Value<int?>(null),
          ),
        );
  }

  static DisplaySettings _rowToSettings(UserDisplaySettingsRow row) {
    final Appearance appearance =
        _tryParseAppearance(row.appearance) ?? Appearance.night;
    final Appearance lastNonRed =
        _tryParseAppearance(row.lastNonRedAppearance) ??
        (appearance == Appearance.red ? Appearance.night : appearance);
    final TextSizeMode textSize =
        TextSizeMode.tryParse(row.textSize) ?? TextSizeMode.standard;
    final double brightness = row.redBrightness.isFinite
        ? row.redBrightness
        : Palette.maxRedBrightness;
    return DisplaySettings(
      appearance: appearance,
      redBrightness: brightness,
      textSize: textSize,
      lastNonRedAppearance: lastNonRed,
      weatherForecastEnabled: row.weatherForecastEnabled,
    );
  }

  static Appearance? _tryParseAppearance(String raw) => switch (raw) {
    'night' => Appearance.night,
    'day' => Appearance.day,
    'red' => Appearance.red,
    _ => null,
  };
}
