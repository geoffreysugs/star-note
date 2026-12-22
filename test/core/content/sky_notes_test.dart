import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/moon_features.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/content/target_notes.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/plan/tonight_plan.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TargetNotesLibrary library;

  setUpAll(() async {
    library = await TargetNotesLibrary.load(
      (String path) => File(path).readAsString(),
    );
  });

  test('the Moon and the seven planets have a note and a story', () {
    for (final Body body in <Body>[Body.moon, ...Body.planets]) {
      final CatalogCandidate c = CatalogCandidate.fromBody(body);
      final TargetNote? note = library.lookup(
        id: c.id,
        designation: c.designation,
      );
      expect(note?.kind, TargetNoteKind.solarSystem, reason: body.name);
      expect(note?.story, isNotNull, reason: body.name);
    }
  });

  test('double and variable notes belong to targets the app lists', () async {
    final CatalogDatabase db = await CatalogDatabase.openAsset();
    addTearDown(db.close);
    final Map<String, CatalogCandidate> candidates = <String, CatalogCandidate>{
      for (final CatalogCandidate c in await TonightPlanner.loadCandidates(db))
        c.id: c,
    };
    final List<TargetNote> doubles = library.byKind(TargetNoteKind.doubleStar);
    final List<TargetNote> variables = library.byKind(
      TargetNoteKind.variableStar,
    );
    expect(doubles.length, greaterThanOrEqualTo(25));
    expect(variables.length, greaterThanOrEqualTo(14));
    for (final TargetNote note in doubles) {
      expect(candidates[note.id]?.doublePairs, isNotEmpty, reason: note.id);
      expect(note.story, isNotNull, reason: note.id);
    }
    for (final TargetNote note in variables) {
      expect(candidates[note.id]?.variable, isNotNull, reason: note.id);
      expect(note.story, isNotNull, reason: note.id);
    }
  });

  test('bright stars with a spectral note carry their story', () {
    for (final String id in <String>[
      'VSX9237', // Mira
      'HYG27919', // Betelgeuse
      'WDS06288-0702', // Beta Monocerotis
    ]) {
      expect(library.byId(id)?.story, isNotNull, reason: id);
    }
  });

  test('all lunar landmarks have a Chinese name', () {
    expect(moonFeatures, hasLength(33));
    for (final MoonFeature f in moonFeatures) {
      expect(f.zhName, matches(RegExp(r'^[一-鿿]+$')), reason: f.name);
    }
  });
}
