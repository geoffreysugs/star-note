import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';

class _CorruptStore implements EquipmentStore {
  int setAsideCalls = 0;

  @override
  Future<EquipmentBook> load() async => throw const FormatException('corrupt');

  @override
  Future<void> save(EquipmentBook book) async {}

  @override
  Future<String?> setAsideUnreadable() async {
    setAsideCalls++;
    return 'equipment.json.unreadable-20261214';
  }
}

class _LockedStore implements EquipmentStore {
  int saves = 0;

  @override
  Future<EquipmentBook> load() async => throw const FileSystemException('lock');

  @override
  Future<void> save(EquipmentBook book) async {
    saves++;
  }

  @override
  Future<String?> setAsideUnreadable() async => null;
}

void main() {
  group('EquipmentController', () {
    test('puts, selects, removes, and completes setup', () async {
      final MemoryEquipmentStore store = MemoryEquipmentStore();
      int seq = 0;
      final EquipmentController c = EquipmentController(
        store,
        newId: () => 'id-${++seq}',
      );
      addTearDown(c.dispose);
      await c.load();
      expect(c.loaded, isTrue);

      final EquipmentProfile bino = EquipmentProfile(
        id: c.newId(),
        name: '10x50',
        opticsKind: OpticsKind.binoculars,
        apertureMm: 50,
        magnification: 10,
      );
      await c.put(bino);
      expect(c.value.selected, bino);
      expect(store.saves, 1);

      await c.setExperienceLevel(ExperienceLevel.advanced);
      expect(c.value.experienceLevel, ExperienceLevel.advanced);
      expect(store.saves, 2);

      final EquipmentProfile scope = EquipmentProfile(
        id: c.newId(),
        name: '200mm Dob',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
      );
      await c.completeSetup(
        experienceLevel: ExperienceLevel.beginner,
        profile: scope,
      );
      expect(c.value.setupCompleted, isTrue);
      expect(c.value.experienceLevel, ExperienceLevel.beginner);
      expect(c.value.selected, scope);
      expect(c.value.profiles.length, 2);

      await c.remove(scope.id);
      expect(c.value.selected, bino);
    });

    test('moves corrupt data aside on load', () async {
      final _CorruptStore store = _CorruptStore();
      final EquipmentController c = EquipmentController(store);
      addTearDown(c.dispose);
      await c.load();
      expect(c.loaded, isTrue);
      expect(store.setAsideCalls, 1);
      expect(c.setAsidePath, 'equipment.json.unreadable-20261214');
      expect(c.readFailed, isFalse);
    });

    test('does not overwrite unreadable file when load fails', () async {
      final _LockedStore store = _LockedStore();
      final EquipmentController c = EquipmentController(store);
      addTearDown(c.dispose);
      await c.load();
      expect(c.readFailed, isTrue);

      await c.setExperienceLevel(ExperienceLevel.advanced);
      expect(c.value.experienceLevel, ExperienceLevel.advanced);
      expect(store.saves, 0);
    });
  });
}
