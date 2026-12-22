/// Content checks for the tutorial centre, run by the test suite against the
/// bundled assets (and later against downloaded updates before they are
/// accepted). Each check returns human-readable problems instead of throwing
/// so a writer sees every mistake in one run.
library;

import 'tutorial.dart';

final RegExp _idPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Cross-entry rules for a parsed catalogue.
List<String> validateIndex(TutorialIndex index) {
  final List<String> problems = <String>[];
  final Map<String, TutorialEntry> byId = <String, TutorialEntry>{};

  for (final TutorialEntry t in index.tutorials) {
    if (!_idPattern.hasMatch(t.id)) {
      problems.add('${t.id}: id must be lowercase kebab-case (a-z, 0-9, -)');
    }
    if (byId.containsKey(t.id)) {
      problems.add('${t.id}: id is used more than once');
    }
    byId[t.id] = t;
  }

  for (final TutorialEntry t in index.tutorials) {
    final Set<String> seen = <String>{};
    for (final String dep in t.requires) {
      if (dep == t.id) {
        problems.add('${t.id}: requires itself');
      } else if (!byId.containsKey(dep)) {
        problems.add('${t.id}: requires unknown tutorial "$dep"');
      }
      if (!seen.add(dep)) problems.add('${t.id}: requires "$dep" twice');
    }
    if (t.software.isNotEmpty && t.links.isEmpty) {
      problems.add('${t.id}: software tutorials need an official link');
    }
    final Set<String> names = <String>{};
    for (final SoftwareRef s in t.software) {
      if (!names.add(s.name)) {
        problems.add('${t.id}: software "${s.name}" listed twice');
      }
    }
    if (t.solar &&
        t.id != solarSafetyId &&
        !t.requires.contains(solarSafetyId)) {
      problems.add(
        '${t.id}: solar tutorials must require "$solarSafetyId" first',
      );
    }
  }

  final TutorialEntry? safety = byId[solarSafetyId];
  if (safety != null &&
      (safety.category != TutorialCategory.safety || !safety.solar)) {
    problems.add('$solarSafetyId: must have category "safety" and solar: true');
  }

  final List<String>? cycle = _findCycle(index.tutorials, byId);
  if (cycle != null) {
    problems.add('dependency cycle: ${cycle.join(' → ')}');
  }
  return problems;
}

List<String>? _findCycle(
  List<TutorialEntry> all,
  Map<String, TutorialEntry> byId,
) {
  // 0 = unvisited, 1 = on the current path, 2 = done.
  final Map<String, int> state = <String, int>{};
  final List<String> path = <String>[];

  List<String>? visit(String id) {
    final int s = state[id] ?? 0;
    if (s == 2) return null;
    if (s == 1) return <String>[...path.sublist(path.indexOf(id)), id];
    state[id] = 1;
    path.add(id);
    for (final String dep in byId[id]?.requires ?? const <String>[]) {
      if (dep == id || !byId.containsKey(dep)) continue; // reported above
      final List<String>? c = visit(dep);
      if (c != null) return c;
    }
    path.removeLast();
    state[id] = 2;
    return null;
  }

  for (final TutorialEntry t in all) {
    final List<String>? c = visit(t.id);
    if (c != null) return c;
  }
  return null;
}

/// What a Markdown document links to, used to compare translations.
class DocumentOutline {
  const DocumentOutline({
    required this.sectionCount,
    required this.images,
    this.screenshotMarkers = 0,
  });

  /// Number of `##` sections.
  final int sectionCount;

  /// Image paths in reading order.
  final List<String> images;

  /// Number of `<!-- screenshot: ... -->` lines still waiting for an image.
  final int screenshotMarkers;
}

final RegExp _heading = RegExp(r'^(#{1,6})\s+(.*?)\s*$');
final RegExp _link = RegExp(r'(!?)\[([^\]]*)\]\(([^)\s]*)\)');
final RegExp _html = RegExp(r'<[A-Za-z/!][^>]*>');

/// A whole line marking a screenshot still to be taken. The reader shows it as
/// a placeholder, so it is the one HTML-like syntax that is allowed.
final RegExp _screenshotMarker = RegExp(
  r'^\s*<!--\s*screenshot:\s*[^<>]+-->\s*$',
);
final RegExp _imagePath = RegExp(
  r'^images/[a-z0-9][a-z0-9_-]*\.(png|jpg|webp)$',
);

/// Checks one Markdown file against the subset the app renders.
///
/// [knownIds] are the catalogue ids, for `tutorial:<id>` cross links.
/// [assetExists] receives an image path relative to the tutorial folder.
/// Returns the problems plus an outline for [compareTranslations].
({List<String> problems, DocumentOutline outline}) validateDocument({
  required TutorialEntry entry,
  required ContentLang lang,
  required String markdown,
  required Set<String> knownIds,
  required bool Function(String relativePath) assetExists,
  Set<String> knownTermIds = const <String>{},
}) {
  final String where = '${entry.id}/${lang.code}.md';
  final List<String> problems = <String>[];
  final List<String> images = <String>[];
  int sections = 0;
  int markers = 0;
  int h1Count = 0;
  bool inFence = false;
  bool sawContent = false;

  final List<String> lines = markdown.replaceAll('\r\n', '\n').split('\n');
  for (int i = 0; i < lines.length; i++) {
    final String line = lines[i];
    final String at = '$where:${i + 1}';
    if (line.trimLeft().startsWith('```')) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    if (line.trim().isEmpty) continue;

    final RegExpMatch? h = _heading.firstMatch(line);
    if (!sawContent) {
      sawContent = true;
      final String expected = entry.title.of(lang);
      if (h == null || h[1] != '#' || h[2] != expected) {
        problems.add(
          '$at: must start with "# $expected" (title in index.json)',
        );
      }
    }
    if (h != null) {
      final int level = h[1]!.length;
      if (level == 1) h1Count++;
      if (level == 2) sections++;
      if (level > 3) problems.add('$at: use at most ### headings');
    }
    if (_screenshotMarker.hasMatch(line)) {
      markers++;
      continue;
    }
    if (_html.hasMatch(line)) {
      problems.add('$at: raw HTML is not rendered; use Markdown');
    }
    for (final RegExpMatch m in _link.allMatches(line)) {
      final bool isImage = m[1] == '!';
      final String text = m[2]!;
      final String target = m[3]!;
      if (isImage) {
        if (text.trim().isEmpty) {
          problems.add('$at: image needs alt text describing it');
        }
        if (!_imagePath.hasMatch(target)) {
          problems.add(
            '$at: image "$target" must be images/<name>.png|jpg|webp '
            '(lowercase)',
          );
        } else if (!assetExists(target)) {
          problems.add('$at: image "$target" does not exist');
        }
        images.add(target);
      } else if (target.startsWith('tutorial:')) {
        final String id = target.substring('tutorial:'.length);
        if (!knownIds.contains(id)) {
          problems.add('$at: links to unknown tutorial "$id"');
        }
      } else if (target.startsWith('term:')) {
        final String id = target.substring('term:'.length);
        if (!knownTermIds.contains(id)) {
          problems.add('$at: links to unknown glossary term "$id"');
        }
      } else {
        final Uri? uri = Uri.tryParse(target);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
          problems.add(
            '$at: link "$target" must be https://…, tutorial:<id> or term:<id>',
          );
        }
        if (text.trim().isEmpty) problems.add('$at: link needs text');
      }
    }
  }

  if (!sawContent) problems.add('$where: file is empty');
  if (h1Count > 1) problems.add('$where: only one # heading (the title)');
  if (inFence) problems.add('$where: code block is not closed');

  return (
    problems: problems,
    outline: DocumentOutline(
      sectionCount: sections,
      images: images,
      screenshotMarkers: markers,
    ),
  );
}

/// The two languages must have the same structure so neither drifts out of
/// date: same number of `##` sections and the same screenshots in order.
List<String> compareTranslations(
  String id,
  Map<ContentLang, DocumentOutline> outlines,
) {
  final List<String> problems = <String>[];
  final DocumentOutline? zh = outlines[ContentLang.zhTW];
  final DocumentOutline? en = outlines[ContentLang.en];
  if (zh == null || en == null) return problems;
  if (zh.sectionCount != en.sectionCount) {
    problems.add(
      '$id: zh_TW has ${zh.sectionCount} ## sections, en has '
      '${en.sectionCount}',
    );
  }
  if (zh.screenshotMarkers != en.screenshotMarkers) {
    problems.add(
      '$id: zh_TW and en must mark the same number of pending screenshots',
    );
  }
  if (zh.images.join('\n') != en.images.join('\n')) {
    problems.add(
      '$id: zh_TW and en must use the same images in the same order',
    );
  }
  return problems;
}
