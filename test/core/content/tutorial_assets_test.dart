import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/content/glossary.dart';
import 'package:star_note/core/content/tutorial.dart';
import 'package:star_note/core/content/tutorial_library.dart';
import 'package:star_note/core/content/tutorial_validator.dart';

/// Validates the tutorial content actually shipped in assets/. Every new or
/// edited tutorial is checked here, so a broken link, a missing translation
/// or a forgotten pubspec entry fails CI instead of reaching users.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<String> readFile(String path) => File(path).readAsString();

  late TutorialLibrary library;

  setUpAll(() async {
    library = await TutorialLibrary.load(readFile);
  });

  test('index.json passes the catalogue rules', () {
    expect(validateIndex(library.index), isEmpty);
  });

  test('every tutorial has valid zh_TW and en documents', () async {
    final Set<String> ids = <String>{
      for (final TutorialEntry t in library.tutorials) t.id,
    };
    final Glossary glossary = await Glossary.load(readFile);
    final Set<String> termIds = <String>{
      for (final GlossaryTerm g in glossary.terms) g.id,
    };
    final List<String> problems = <String>[];
    for (final TutorialEntry t in library.tutorials) {
      final Map<ContentLang, DocumentOutline> outlines =
          <ContentLang, DocumentOutline>{};
      for (final ContentLang lang in ContentLang.values) {
        final File file = File(t.documentPath(lang));
        if (!file.existsSync()) {
          problems.add('${t.id}: missing ${lang.code}.md');
          continue;
        }
        final result = validateDocument(
          entry: t,
          lang: lang,
          markdown: await file.readAsString(),
          knownIds: ids,
          knownTermIds: termIds,
          assetExists: (String rel) =>
              File('$tutorialsRoot/${t.id}/$rel').existsSync(),
        );
        problems.addAll(result.problems);
        outlines[lang] = result.outline;
      }
      problems.addAll(compareTranslations(t.id, outlines));
    }
    expect(problems, isEmpty);
  });

  test('tutorial folders match the index and are declared in pubspec', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    bool declared(String dir) => pubspec.contains('    - $dir/\n');

    expect(declared(tutorialsRoot), isTrue);
    final Set<String> ids = <String>{
      for (final TutorialEntry t in library.tutorials) t.id,
    };
    final List<String> problems = <String>[];
    for (final FileSystemEntity e in Directory(tutorialsRoot).listSync()) {
      if (e is! Directory) continue;
      final String name = e.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      if (!ids.contains(name)) {
        problems.add('folder $name is not listed in index.json');
      }
    }
    for (final String id in ids) {
      final String dir = '$tutorialsRoot/$id';
      if (!declared(dir)) problems.add('pubspec.yaml lacks "- $dir/"');
      if (Directory('$dir/images').existsSync() && !declared('$dir/images')) {
        problems.add('pubspec.yaml lacks "- $dir/images/"');
      }
    }
    expect(problems, isEmpty);
  });

  test('the app bundle serves the catalogue and documents', () async {
    final TutorialLibrary bundled = await TutorialLibrary.load(
      rootBundle.loadString,
    );
    expect(
      bundled.tutorials.map((t) => t.id),
      library.tutorials.map((t) => t.id),
    );
    for (final TutorialEntry t in bundled.tutorials) {
      for (final ContentLang lang in ContentLang.values) {
        expect(await bundled.document(t.id, lang), isNotEmpty);
      }
    }
  });
}
