import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../equipment/equipment_profile.dart';
import '../equipment/equipment_store.dart';
import 'user_database.dart';

/// SQLite-backed [EquipmentStore] over [UserDatabase].
///
/// When [legacyDirectory] is provided, the first [load] migrates any existing
/// `equipment.json` into `user.sqlite` while leaving the original file
/// untouched. Unreadable legacy files are renamed aside via
/// [setAsideUnreadable].
///
/// A database row that cannot be decoded (for example a filter or optics kind
/// written by a newer app version or pulled in by sync) is skipped by [load]
/// instead of failing the whole book, and [save] leaves such rows untouched
/// rather than tombstoning them.
class DatabaseEquipmentStore implements EquipmentStore {
  DatabaseEquipmentStore(this.db, {Directory? legacyDirectory})
    : _legacyStore = legacyDirectory == null
          ? null
          : FileEquipmentStore(legacyDirectory);

  final UserDatabase db;
  final FileEquipmentStore? _legacyStore;
  bool _pendingLegacyUnreadable = false;
  final Set<String> _unreadableRowIds = <String>{};

  /// Ids of rows the last [load] could not decode; [save] never tombstones them.
  Set<String> get unreadableRowIds =>
      Set<String>.unmodifiable(_unreadableRowIds);

  @override
  Future<EquipmentBook> load() async {
    final EquipmentBook? imported = await _maybeImportLegacy();
    if (imported != null) {
      return imported;
    }

    final List<UserEquipmentRow> rows = await db.activeEquipment();
    final String? selectedId = await db.getPreference(
      PreferenceKeys.selectedEquipmentId,
    );
    final String? rawExp = await db.getPreference(
      PreferenceKeys.experienceLevel,
    );
    final String? rawSetup = await db.getPreference(
      PreferenceKeys.setupCompleted,
    );

    // An unknown level (e.g. written by a newer app) falls back to beginner,
    // like DatabaseDisplayStore does for display settings.
    final ExperienceLevel experienceLevel =
        ExperienceLevel.values
            .where((ExperienceLevel e) => e.name == rawExp)
            .firstOrNull ??
        ExperienceLevel.beginner;
    final bool setupCompleted = rawSetup == 'true';

    _unreadableRowIds.clear();
    final List<EquipmentProfile> profiles = <EquipmentProfile>[];
    for (final UserEquipmentRow row in rows) {
      try {
        profiles.add(_rowToProfile(row));
      } on FormatException {
        _unreadableRowIds.add(row.id);
      }
    }
    return EquipmentBook(
      profiles: profiles,
      selectedId: selectedId,
      experienceLevel: experienceLevel,
      setupCompleted: setupCompleted,
    );
  }

  @override
  Future<void> save(EquipmentBook book) async {
    await db.transaction(() async {
      final int now = db.nowEpochMs();
      await _writeBookInTx(book, now);
      if (_legacyStore != null &&
          await db.getPreference(PreferenceKeys.legacyImportEquipment) ==
              null) {
        await db.setPreference(
          PreferenceKeys.legacyImportEquipment,
          'skipped',
          timestampMs: now,
        );
      }
    });
  }

  @override
  Future<String?> setAsideUnreadable() async {
    final FileEquipmentStore? legacy = _legacyStore;
    if (!_pendingLegacyUnreadable || legacy == null) {
      return null;
    }
    _pendingLegacyUnreadable = false;
    final String? moved = await legacy.setAsideUnreadable();
    await db.setPreference(PreferenceKeys.legacyImportEquipment, 'unreadable');
    return moved;
  }

  Future<EquipmentBook?> _maybeImportLegacy() async {
    final FileEquipmentStore? legacy = _legacyStore;
    if (legacy == null) {
      return null;
    }
    final String? status = await db.getPreference(
      PreferenceKeys.legacyImportEquipment,
    );
    if (status != null) {
      return null;
    }
    final List<UserEquipmentRow> existing = await db
        .allEquipmentIncludingDeleted();
    if (existing.isNotEmpty) {
      await db.setPreference(PreferenceKeys.legacyImportEquipment, 'skipped');
      return null;
    }
    if (!legacy.file.existsSync()) {
      await db.setPreference(PreferenceKeys.legacyImportEquipment, 'none');
      return null;
    }

    _pendingLegacyUnreadable = false;
    final EquipmentBook imported;
    try {
      imported = await legacy.load();
    } on FormatException {
      _pendingLegacyUnreadable = true;
      rethrow;
    }

    await db.transaction(() async {
      final int now = db.nowEpochMs();
      await _writeBookInTx(imported, now);
      await db.setPreference(
        PreferenceKeys.legacyImportEquipment,
        'imported',
        timestampMs: now,
      );
    });
    return imported;
  }

  Future<void> _writeBookInTx(EquipmentBook book, int now) async {
    final Map<String, UserEquipmentRow> existingById =
        <String, UserEquipmentRow>{
          for (final UserEquipmentRow row
              in await db.allEquipmentIncludingDeleted())
            row.id: row,
        };
    final Set<String> activeIds = <String>{};

    for (int i = 0; i < book.profiles.length; i++) {
      final EquipmentProfile p = book.profiles[i];
      activeIds.add(p.id);
      final String eyepiecesJson = jsonEncode(p.eyepieceFocalLengthsMm);
      final String? cameraJson = p.camera == null
          ? null
          : jsonEncode(p.camera!.toJson());
      final String filtersJson = jsonEncode(<String>[
        for (final ObservingFilter f in ObservingFilter.values)
          if (p.filters.contains(f)) f.name,
      ]);

      final UserEquipmentRow? existing = existingById[p.id];
      if (existing != null &&
          existing.deletedAt == null &&
          _matchesRow(
            existing,
            p,
            eyepiecesJson: eyepiecesJson,
            cameraJson: cameraJson,
            filtersJson: filtersJson,
            sortOrder: i,
          )) {
        continue;
      }

      await db
          .into(db.userEquipment)
          .insertOnConflictUpdate(
            UserEquipmentCompanion(
              id: Value<String>(p.id),
              name: Value<String>(p.name),
              opticsKind: Value<String>(p.opticsKind.name),
              apertureMm: Value<double?>(p.apertureMm),
              magnification: Value<double?>(p.magnification),
              focalLengthMm: Value<double?>(p.focalLengthMm),
              lightLossMag: Value<double>(p.lightLossMag),
              eyepiecesJson: Value<String>(eyepiecesJson),
              cameraJson: Value<String?>(cameraJson),
              hasEquatorialMount: Value<bool>(p.hasEquatorialMount),
              hasGuider: Value<bool>(p.hasGuider),
              filtersJson: Value<String>(filtersJson),
              spectrograph: Value<String>(p.spectrograph.name),
              sortOrder: Value<int>(i),
              updatedAt: Value<int>(now),
              deletedAt: const Value<int?>(null),
            ),
          );
    }

    for (final UserEquipmentRow row in existingById.values) {
      if (row.deletedAt == null &&
          !activeIds.contains(row.id) &&
          !_unreadableRowIds.contains(row.id)) {
        await (db.update(
          db.userEquipment,
        )..where((UserEquipment t) => t.id.equals(row.id))).write(
          UserEquipmentCompanion(
            updatedAt: Value<int>(now),
            deletedAt: Value<int?>(now),
          ),
        );
      }
    }

    await db.setPreference(
      PreferenceKeys.selectedEquipmentId,
      book.selectedId,
      timestampMs: now,
    );
    await db.setPreference(
      PreferenceKeys.experienceLevel,
      book.experienceLevel.name,
      timestampMs: now,
    );
    await db.setPreference(
      PreferenceKeys.setupCompleted,
      book.setupCompleted ? 'true' : 'false',
      timestampMs: now,
    );
  }

  static bool _matchesRow(
    UserEquipmentRow row,
    EquipmentProfile p, {
    required String eyepiecesJson,
    required String? cameraJson,
    required String filtersJson,
    required int sortOrder,
  }) =>
      row.name == p.name &&
      row.opticsKind == p.opticsKind.name &&
      row.apertureMm == p.apertureMm &&
      row.magnification == p.magnification &&
      row.focalLengthMm == p.focalLengthMm &&
      row.lightLossMag == p.lightLossMag &&
      row.eyepiecesJson == eyepiecesJson &&
      row.cameraJson == cameraJson &&
      row.hasEquatorialMount == p.hasEquatorialMount &&
      row.hasGuider == p.hasGuider &&
      row.filtersJson == filtersJson &&
      row.spectrograph == p.spectrograph.name &&
      row.sortOrder == sortOrder;

  static EquipmentProfile _rowToProfile(UserEquipmentRow row) {
    final OpticsKind opticsKind = _parseEnum(
      OpticsKind.values,
      row.opticsKind,
      'opticsKind',
    );
    final SpectrographKind spectrograph = _parseEnum(
      SpectrographKind.values,
      row.spectrograph,
      'spectrograph',
    );

    final Object? rawEyepieces = jsonDecode(row.eyepiecesJson);
    if (rawEyepieces is! List<Object?>) {
      throw const FormatException('equipment eyepiecesJson is not a list');
    }
    final List<double> eyepieces = <double>[
      for (final Object? item in rawEyepieces)
        if (item is num)
          item.toDouble()
        else
          throw const FormatException('equipment eyepiecesJson has non-num'),
    ];

    final CameraSpec? camera = row.cameraJson == null
        ? null
        : CameraSpec.fromJson(jsonDecode(row.cameraJson!));

    final Object? rawFilters = jsonDecode(row.filtersJson);
    if (rawFilters is! List<Object?>) {
      throw const FormatException('equipment filtersJson is not a list');
    }
    final Set<ObservingFilter> filters = <ObservingFilter>{
      for (final Object? item in rawFilters)
        if (item is String)
          _parseEnum(ObservingFilter.values, item, 'filters')
        else
          throw const FormatException('equipment filtersJson has non-string'),
    };

    final EquipmentProblem? problem = EquipmentProfile.validate(
      name: row.name,
      opticsKind: opticsKind,
      apertureMm: row.apertureMm,
      magnification: row.magnification,
      focalLengthMm: row.focalLengthMm,
      lightLossMag: row.lightLossMag,
      eyepieceFocalLengthsMm: eyepieces,
      camera: camera,
    );
    if (row.id.isEmpty || problem != null) {
      throw FormatException(
        'equipment "${row.id}" is invalid: ${problem ?? 'empty id'}',
      );
    }

    return EquipmentProfile(
      id: row.id,
      name: row.name,
      opticsKind: opticsKind,
      apertureMm: row.apertureMm,
      magnification: row.magnification,
      focalLengthMm: row.focalLengthMm,
      lightLossMag: row.lightLossMag,
      eyepieceFocalLengthsMm: eyepieces,
      camera: camera,
      hasEquatorialMount: row.hasEquatorialMount,
      hasGuider: row.hasGuider,
      filters: filters,
      spectrograph: spectrograph,
    );
  }

  static T _parseEnum<T extends Enum>(
    List<T> values,
    String name,
    String field,
  ) {
    for (final T value in values) {
      if (value.name == name) {
        return value;
      }
    }
    throw FormatException('unknown $field value "$name"');
  }
}
