import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';

void main() {
  group('FileEquipmentStore', () {
    late Directory dir;
    late FileEquipmentStore store;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('star_note_eq_test_');
      store = FileEquipmentStore(dir);
    });

    tearDown(() async {
      if (dir.existsSync()) {
        await dir.delete(recursive: true);
      }
    });

    test('returns an empty book when file does not exist', () async {
      final EquipmentBook book = await store.load();
      expect(book.profiles, isEmpty);
      expect(book.setupCompleted, isFalse);
      expect(book.experienceLevel, ExperienceLevel.beginner);
    });

    test('saves and loads atomically without leaving .tmp behind', () async {
      final EquipmentBook book = EquipmentBook(
        profiles: <EquipmentProfile>[
          EquipmentProfile(
            id: 'dob8',
            name: '8" Dobsonian',
            opticsKind: OpticsKind.telescope,
            apertureMm: 200,
            focalLengthMm: 1200,
            eyepieceFocalLengthsMm: const <double>[25, 10],
          ),
        ],
        selectedId: 'dob8',
        experienceLevel: ExperienceLevel.advanced,
        setupCompleted: true,
      );

      await store.save(book);
      expect(File('${store.file.path}.tmp').existsSync(), isFalse);

      final EquipmentBook loaded = await store.load();
      expect(loaded.profiles, book.profiles);
      expect(loaded.selectedId, 'dob8');
      expect(loaded.experienceLevel, ExperienceLevel.advanced);
      expect(loaded.setupCompleted, isTrue);
    });

    test('tolerates UTF-8 BOM', () async {
      final EquipmentBook book = EquipmentBook(setupCompleted: true);
      await store.file.writeAsString('\uFEFF${book.toJsonString()}');
      final EquipmentBook loaded = await store.load();
      expect(loaded.setupCompleted, isTrue);
    });

    test('throws FormatException on corrupt data and sets it aside', () async {
      await store.file.writeAsString('{broken json');
      await expectLater(store.load(), throwsFormatException);

      final String? moved = await store.setAsideUnreadable();
      expect(moved, isNotNull);
      expect(File(moved!).existsSync(), isTrue);
      expect(store.file.existsSync(), isFalse);
    });
  });
}
