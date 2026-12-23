import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/content/target_notes.dart';
import 'package:star_note/core/content/target_photos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, TargetPhoto> photos = TargetPhotos.parse(
    File(targetPhotoCreditsPath).readAsStringSync(),
  );
  final List<File> images = <File>[
    for (final FileSystemEntity e in Directory(targetPhotoDirectory).listSync())
      if (e is File && !e.path.endsWith('.json')) e,
  ];

  test('every image has a complete credit and every credit an image', () {
    expect(
      <String>{for (final File f in images) f.uri.pathSegments.last},
      <String>{for (final TargetPhoto p in photos.values) p.file},
    );
    // Public domain or a Creative Commons licence without NC or ND terms.
    final RegExp free = RegExp(
      r'^(Public domain|CC0|CC BY(-SA)? [234]\.\d( us| igo)?)$',
    );
    for (final TargetPhoto p in photos.values) {
      expect(p.author.trim(), isNotEmpty, reason: p.id);
      expect(p.licence, matches(free), reason: p.id);
      if (p.licence.startsWith('CC')) {
        expect(
          p.licenceUrl,
          startsWith('https://creativecommons.org/'),
          reason: p.id,
        );
      }
      expect(
        p.source,
        startsWith('https://commons.wikimedia.org/wiki/File:'),
        reason: p.id,
      );
      expect(p.title, isNotEmpty, reason: p.id);
      expect(p.modified, isTrue, reason: p.id);
      expect(p.changes, isNotEmpty, reason: p.id);
      expect(p.width, inInclusiveRange(1, 640), reason: p.id);
      expect(p.height, inInclusiveRange(1, 640), reason: p.id);
    }
  });

  test(
    'covers the Moon, the planets and the noted deep-sky objects, not the Sun',
    () {
      expect(
        photos.keys,
        containsAll(<String>[
          Body.moon.name,
          for (final Body b in Body.planets) b.name,
          for (int m = 1; m <= 110; m++) 'm$m',
        ]),
      );
      expect(photos.keys, isNot(contains(Body.sun.name)));
      final TargetNotesLibrary notes = TargetNotesLibrary.parse(
        File(targetNotesAssetPath).readAsStringSync(),
      );
      for (final TargetNote n in notes.notes) {
        if (n.kind == TargetNoteKind.dso) {
          expect(
            photos.keys,
            contains(TargetPhoto.keyFor(catalogId: n.catalogId ?? n.id)),
          );
        }
      }
    },
  );

  test('catalogue ids read as designations', () {
    expect(TargetPhoto.designationFor('ngc0188'), 'NGC 188');
    expect(TargetPhoto.designationFor('eso056-115'), 'ESO 56-115');
    expect(TargetPhoto.designationFor('c014'), 'C 14');
    expect(TargetPhoto.designationFor('m31'), 'M31');
  });

  test('stays within 20 MB and is declared as an asset', () {
    final int bytes = images.fold(0, (int n, File f) => n + f.lengthSync());
    expect(bytes, lessThanOrEqualTo(20 * 1000 * 1000));
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('    - $targetPhotoDirectory'),
    );
  });
}
