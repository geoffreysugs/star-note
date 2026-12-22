import '../../core/content/tutorial.dart';

/// Block-level element parsed from a tutorial Markdown document.
enum TutorialBlockKind {
  h1,
  h2,
  h3,
  paragraph,
  bullet,
  numbered,
  quote,
  codeBlock,
  image,
  screenshotPlaceholder,
}

/// One parsed Markdown block.
class TutorialBlock {
  const TutorialBlock({
    required this.kind,
    required this.text,
    this.number,
    this.indentLevel = 0,
    this.assetPath,
    this.relativePath,
  });

  final TutorialBlockKind kind;

  /// Raw text (for headings/paragraphs/lists/quotes/code), alt text (for
  /// images), or description (for `<!-- screenshot: ... -->` markers).
  final String text;

  /// Leading ordinal for [TutorialBlockKind.numbered].
  final String? number;

  /// Nesting depth (`0` for top-level, `1+` for indented sub-bullets).
  final int indentLevel;

  /// Resolved Flutter asset path for [TutorialBlockKind.image], e.g.
  /// `assets/content/tutorials/sharpcap-basics/images/polar-align.png`.
  final String? assetPath;

  /// Original relative path inside the tutorial folder, e.g. `images/foo.png`.
  final String? relativePath;
}

/// Inline Markdown span kinds supported by `docs/CONTENT_GUIDE.md` §3.
enum InlineSpanKind {
  text,
  bold,
  italic,
  code,
  tutorialLink,
  termLink,
  externalLink,
}

/// One inline span inside a paragraph, list item, or quote.
class InlineSpanToken {
  const InlineSpanToken({required this.kind, required this.text, this.target});

  final InlineSpanKind kind;
  final String text;

  /// Tutorial id for [InlineSpanKind.tutorialLink], glossary id for
  /// [InlineSpanKind.termLink], or `https://...` URL for
  /// [InlineSpanKind.externalLink].
  final String? target;
}

/// One numbered stage in a workflow tutorial (e.g. `m42-tonight`).
class WorkflowStep {
  const WorkflowStep({
    required this.index,
    required this.title,
    required this.blocks,
    required this.linkedTutorialIds,
  });

  /// 1-based step number.
  final int index;
  final String title;
  final List<TutorialBlock> blocks;

  /// Unique `tutorial:<id>` targets referenced in this step, in order.
  final List<String> linkedTutorialIds;
}

/// Structured representation of a workflow tutorial document.
class ParsedWorkflow {
  const ParsedWorkflow({
    required this.title,
    required this.introBlocks,
    required this.steps,
    this.checklistTitle,
    this.checklistIntroBlocks = const <TutorialBlock>[],
    this.checklistItems = const <String>[],
    this.checklistOutroBlocks = const <TutorialBlock>[],
  });

  final String title;
  final List<TutorialBlock> introBlocks;
  final List<WorkflowStep> steps;
  final String? checklistTitle;
  final List<TutorialBlock> checklistIntroBlocks;
  final List<String> checklistItems;
  final List<TutorialBlock> checklistOutroBlocks;
}

/// One symptom → cause → fix entry inside a troubleshooting stage.
class TroubleshootingItem {
  const TroubleshootingItem({
    required this.stageTitle,
    required this.symptom,
    required this.cause,
    required this.fix,
    required this.linkedTutorialIds,
  });

  final String stageTitle;
  final String symptom;
  final String cause;
  final String fix;
  final List<String> linkedTutorialIds;

  bool matchesQuery(String normalizedQuery) {
    if (normalizedQuery.isEmpty) {
      return true;
    }
    return stageTitle.toLowerCase().contains(normalizedQuery) ||
        symptom.toLowerCase().contains(normalizedQuery) ||
        cause.toLowerCase().contains(normalizedQuery) ||
        fix.toLowerCase().contains(normalizedQuery) ||
        linkedTutorialIds.any((String id) => id.contains(normalizedQuery));
  }
}

/// One stage section in the troubleshooting index (e.g. "Guiding", "Focusing").
class TroubleshootingStage {
  const TroubleshootingStage({required this.title, required this.items});

  final String title;
  final List<TroubleshootingItem> items;
}

/// Structured representation of a troubleshooting index document.
class ParsedTroubleshooting {
  const ParsedTroubleshooting({
    required this.title,
    required this.introBlocks,
    required this.howToUseTitle,
    required this.howToUseBlocks,
    required this.stages,
  });

  final String title;
  final List<TutorialBlock> introBlocks;
  final String? howToUseTitle;
  final List<TutorialBlock> howToUseBlocks;
  final List<TroubleshootingStage> stages;

  List<TroubleshootingItem> get allItems => <TroubleshootingItem>[
    for (final TroubleshootingStage s in stages) ...s.items,
  ];
}

final RegExp _numberedPattern = RegExp(r'^(\d+)\.\s+(.*)$');
final RegExp _imagePattern = RegExp(r'^!\[([^\]]*)\]\(([^)]+)\)$');
final RegExp _screenshotCommentPattern = RegExp(
  r'^<!--\s*screenshot:\s*(.+?)\s*-->$',
  caseSensitive: false,
);
final RegExp _inlineTokenPattern = RegExp(
  r'\[([^\]]+)\]\(([^)]+)\)|\*\*(.+?)\*\*|`([^`]+)`|\*([^*]+)\*',
);
final RegExp _tutorialLinkPattern = RegExp(r'\[[^\]]+\]\(tutorial:([^)]+)\)');
final RegExp _boldOnlyPattern = RegExp(r'^\*\*(.+)\*\*$');

/// Parses a tutorial Markdown document following `docs/CONTENT_GUIDE.md` §3.
List<TutorialBlock> parseTutorialMarkdown(
  String raw, {
  required String tutorialId,
}) {
  final List<TutorialBlock> blocks = <TutorialBlock>[];
  final List<String> lines = raw.replaceAll('\r\n', '\n').split('\n');
  final StringBuffer paragraph = StringBuffer();
  final StringBuffer quote = StringBuffer();
  final StringBuffer code = StringBuffer();
  bool inCodeBlock = false;

  void flushParagraph() {
    final String text = paragraph.toString().trim();
    if (text.isNotEmpty) {
      blocks.add(TutorialBlock(kind: TutorialBlockKind.paragraph, text: text));
    }
    paragraph.clear();
  }

  void flushQuote() {
    final String text = quote.toString().trim();
    if (text.isNotEmpty) {
      blocks.add(TutorialBlock(kind: TutorialBlockKind.quote, text: text));
    }
    quote.clear();
  }

  for (final String rawLine in lines) {
    final String trimmed = rawLine.trim();

    if (trimmed.startsWith('```')) {
      flushParagraph();
      flushQuote();
      if (inCodeBlock) {
        blocks.add(
          TutorialBlock(
            kind: TutorialBlockKind.codeBlock,
            text: code.toString().trimRight(),
          ),
        );
        code.clear();
        inCodeBlock = false;
      } else {
        inCodeBlock = true;
      }
      continue;
    }

    if (inCodeBlock) {
      if (code.isNotEmpty) {
        code.writeln();
      }
      code.write(rawLine);
      continue;
    }

    if (trimmed.isEmpty) {
      flushParagraph();
      flushQuote();
      continue;
    }

    final RegExpMatch? shotMatch = _screenshotCommentPattern.firstMatch(
      trimmed,
    );
    if (shotMatch != null) {
      flushParagraph();
      flushQuote();
      blocks.add(
        TutorialBlock(
          kind: TutorialBlockKind.screenshotPlaceholder,
          text: shotMatch.group(1)!.trim(),
        ),
      );
      continue;
    }

    if (trimmed.startsWith('<!--') && trimmed.endsWith('-->')) {
      flushParagraph();
      flushQuote();
      continue;
    }

    if (trimmed.startsWith('> ')) {
      flushParagraph();
      if (quote.isNotEmpty) {
        quote.write(' ');
      }
      quote.write(trimmed.substring(2).trim());
      continue;
    } else if (trimmed == '>') {
      flushParagraph();
      continue;
    } else {
      flushQuote();
    }

    final RegExpMatch? imgMatch = _imagePattern.firstMatch(trimmed);
    if (imgMatch != null) {
      flushParagraph();
      final String alt = imgMatch.group(1)!.trim();
      final String rel = imgMatch.group(2)!.trim();
      blocks.add(
        TutorialBlock(
          kind: TutorialBlockKind.image,
          text: alt,
          relativePath: rel,
          assetPath: '$tutorialsRoot/$tutorialId/$rel',
        ),
      );
      continue;
    }

    if (trimmed.startsWith('### ')) {
      flushParagraph();
      blocks.add(
        TutorialBlock(
          kind: TutorialBlockKind.h3,
          text: trimmed.substring(4).trim(),
        ),
      );
      continue;
    }
    if (trimmed.startsWith('## ')) {
      flushParagraph();
      blocks.add(
        TutorialBlock(
          kind: TutorialBlockKind.h2,
          text: trimmed.substring(3).trim(),
        ),
      );
      continue;
    }
    if (trimmed.startsWith('# ')) {
      flushParagraph();
      blocks.add(
        TutorialBlock(
          kind: TutorialBlockKind.h1,
          text: trimmed.substring(2).trim(),
        ),
      );
      continue;
    }

    if (trimmed.startsWith('- ')) {
      flushParagraph();
      final int leadingSpaces = rawLine.length - rawLine.trimLeft().length;
      final int indent = leadingSpaces >= 2 ? 1 : 0;
      blocks.add(
        TutorialBlock(
          kind: TutorialBlockKind.bullet,
          text: trimmed.substring(2).trim(),
          indentLevel: indent,
        ),
      );
      continue;
    }

    final RegExpMatch? numMatch = _numberedPattern.firstMatch(trimmed);
    if (numMatch != null) {
      flushParagraph();
      blocks.add(
        TutorialBlock(
          kind: TutorialBlockKind.numbered,
          number: numMatch.group(1),
          text: numMatch.group(2)!.trim(),
        ),
      );
      continue;
    }

    if (paragraph.isNotEmpty) {
      paragraph.write(' ');
    }
    paragraph.write(trimmed);
  }

  flushParagraph();
  flushQuote();
  if (inCodeBlock && code.isNotEmpty) {
    blocks.add(
      TutorialBlock(
        kind: TutorialBlockKind.codeBlock,
        text: code.toString().trimRight(),
      ),
    );
  }
  return List<TutorialBlock>.unmodifiable(blocks);
}

/// Parses inline Markdown spans (`**bold**`, `*italic*`, `` `code` ``,
/// `[label](tutorial:id)`, and `[label](https://...)`).
List<InlineSpanToken> parseInlineMarkdown(String source) {
  final List<InlineSpanToken> tokens = <InlineSpanToken>[];
  int cursor = 0;
  for (final RegExpMatch match in _inlineTokenPattern.allMatches(source)) {
    if (match.start > cursor) {
      tokens.add(
        InlineSpanToken(
          kind: InlineSpanKind.text,
          text: source.substring(cursor, match.start),
        ),
      );
    }
    final String? linkLabel = match.group(1);
    final String? linkTarget = match.group(2);
    final String? boldText = match.group(3);
    final String? codeText = match.group(4);
    final String? italicText = match.group(5);

    if (linkLabel != null && linkTarget != null) {
      if (linkTarget.startsWith('tutorial:')) {
        tokens.add(
          InlineSpanToken(
            kind: InlineSpanKind.tutorialLink,
            text: linkLabel,
            target: linkTarget.substring('tutorial:'.length),
          ),
        );
      } else if (linkTarget.startsWith('term:')) {
        tokens.add(
          InlineSpanToken(
            kind: InlineSpanKind.termLink,
            text: linkLabel,
            target: linkTarget.substring('term:'.length),
          ),
        );
      } else if (linkTarget.startsWith('https://')) {
        tokens.add(
          InlineSpanToken(
            kind: InlineSpanKind.externalLink,
            text: linkLabel,
            target: linkTarget,
          ),
        );
      } else {
        tokens.add(InlineSpanToken(kind: InlineSpanKind.text, text: linkLabel));
      }
    } else if (boldText != null) {
      tokens.add(InlineSpanToken(kind: InlineSpanKind.bold, text: boldText));
    } else if (codeText != null) {
      tokens.add(InlineSpanToken(kind: InlineSpanKind.code, text: codeText));
    } else if (italicText != null) {
      tokens.add(
        InlineSpanToken(kind: InlineSpanKind.italic, text: italicText),
      );
    }
    cursor = match.end;
  }
  if (cursor < source.length) {
    tokens.add(
      InlineSpanToken(
        kind: InlineSpanKind.text,
        text: source.substring(cursor),
      ),
    );
  }
  return List<InlineSpanToken>.unmodifiable(tokens);
}

/// Extracts all unique `tutorial:<id>` ids referenced anywhere in [blocks].
List<String> extractLinkedTutorialIds(Iterable<TutorialBlock> blocks) {
  final List<String> ids = <String>[];
  final Set<String> seen = <String>{};
  for (final TutorialBlock b in blocks) {
    for (final RegExpMatch m in _tutorialLinkPattern.allMatches(b.text)) {
      final String id = m.group(1)!.trim();
      if (id.isNotEmpty && seen.add(id)) {
        ids.add(id);
      }
    }
  }
  return List<String>.unmodifiable(ids);
}

/// Parses a workflow tutorial (e.g. `m42-tonight`) into sequential steps and
/// an optional interactive checklist section.
ParsedWorkflow parseWorkflowDocument(String raw, {required String tutorialId}) {
  final List<TutorialBlock> blocks = parseTutorialMarkdown(
    raw,
    tutorialId: tutorialId,
  );
  String title = '';
  final List<TutorialBlock> intro = <TutorialBlock>[];
  final List<_Section> sections = <_Section>[];
  _Section? current;

  for (final TutorialBlock block in blocks) {
    if (block.kind == TutorialBlockKind.h1 && title.isEmpty) {
      title = block.text;
      continue;
    }
    if (block.kind == TutorialBlockKind.h2) {
      current = _Section(block.text, <TutorialBlock>[]);
      sections.add(current);
      continue;
    }
    if (current == null) {
      intro.add(block);
    } else {
      current.blocks.add(block);
    }
  }

  String? checklistTitle;
  List<TutorialBlock> checklistIntro = const <TutorialBlock>[];
  List<String> checklistItems = const <String>[];
  List<TutorialBlock> checklistOutro = const <TutorialBlock>[];
  final List<WorkflowStep> steps = <WorkflowStep>[];

  for (int i = 0; i < sections.length; i++) {
    final _Section sec = sections[i];
    final bool isLast = i == sections.length - 1;
    final String lowerTitle = sec.title.toLowerCase();
    final bool looksLikeChecklist =
        isLast &&
        (lowerTitle.contains('checklist') || sec.title.contains('清單')) &&
        sec.blocks.any((TutorialBlock b) => b.kind == TutorialBlockKind.bullet);

    if (looksLikeChecklist) {
      checklistTitle = sec.title;
      final List<TutorialBlock> introBlocks = <TutorialBlock>[];
      final List<String> items = <String>[];
      final List<TutorialBlock> outro = <TutorialBlock>[];
      bool seenBullets = false;
      for (final TutorialBlock b in sec.blocks) {
        if (b.kind == TutorialBlockKind.bullet) {
          seenBullets = true;
          items.add(b.text);
        } else if (seenBullets) {
          outro.add(b);
        } else {
          introBlocks.add(b);
        }
      }
      checklistIntro = List<TutorialBlock>.unmodifiable(introBlocks);
      checklistItems = List<String>.unmodifiable(items);
      checklistOutro = List<TutorialBlock>.unmodifiable(outro);
    } else {
      steps.add(
        WorkflowStep(
          index: steps.length + 1,
          title: sec.title,
          blocks: List<TutorialBlock>.unmodifiable(sec.blocks),
          linkedTutorialIds: extractLinkedTutorialIds(sec.blocks),
        ),
      );
    }
  }

  return ParsedWorkflow(
    title: title,
    introBlocks: List<TutorialBlock>.unmodifiable(intro),
    steps: List<WorkflowStep>.unmodifiable(steps),
    checklistTitle: checklistTitle,
    checklistIntroBlocks: checklistIntro,
    checklistItems: checklistItems,
    checklistOutroBlocks: checklistOutro,
  );
}

/// Parses a troubleshooting index document into searchable stages and
/// symptom → cause → fix entries.
ParsedTroubleshooting parseTroubleshootingDocument(
  String raw, {
  required String tutorialId,
}) {
  final List<TutorialBlock> blocks = parseTutorialMarkdown(
    raw,
    tutorialId: tutorialId,
  );
  String title = '';
  final List<TutorialBlock> intro = <TutorialBlock>[];
  final List<_Section> sections = <_Section>[];
  _Section? current;

  for (final TutorialBlock block in blocks) {
    if (block.kind == TutorialBlockKind.h1 && title.isEmpty) {
      title = block.text;
      continue;
    }
    if (block.kind == TutorialBlockKind.h2) {
      current = _Section(block.text, <TutorialBlock>[]);
      sections.add(current);
      continue;
    }
    if (current == null) {
      intro.add(block);
    } else {
      current.blocks.add(block);
    }
  }

  String? howToTitle;
  List<TutorialBlock> howToBlocks = const <TutorialBlock>[];
  final List<TroubleshootingStage> stages = <TroubleshootingStage>[];

  for (final _Section sec in sections) {
    final List<TroubleshootingItem> items = _parseTroubleshootingStage(
      sec.title,
      sec.blocks,
    );
    if (items.isEmpty) {
      if (howToTitle == null) {
        howToTitle = sec.title;
        howToBlocks = List<TutorialBlock>.unmodifiable(sec.blocks);
      }
    } else {
      stages.add(TroubleshootingStage(title: sec.title, items: items));
    }
  }

  return ParsedTroubleshooting(
    title: title,
    introBlocks: List<TutorialBlock>.unmodifiable(intro),
    howToUseTitle: howToTitle,
    howToUseBlocks: howToBlocks,
    stages: List<TroubleshootingStage>.unmodifiable(stages),
  );
}

List<TroubleshootingItem> _parseTroubleshootingStage(
  String stageTitle,
  List<TutorialBlock> blocks,
) {
  final List<TroubleshootingItem> items = <TroubleshootingItem>[];
  String? currentSymptom;
  String cause = '';
  String fix = '';
  final List<String> links = <String>[];

  void flushItem() {
    final String? symptom = currentSymptom;
    if (symptom != null && (cause.isNotEmpty || fix.isNotEmpty)) {
      items.add(
        TroubleshootingItem(
          stageTitle: stageTitle,
          symptom: symptom,
          cause: cause,
          fix: fix,
          linkedTutorialIds: List<String>.unmodifiable(links),
        ),
      );
    }
    currentSymptom = null;
    cause = '';
    fix = '';
    links.clear();
  }

  for (final TutorialBlock block in blocks) {
    if (block.kind == TutorialBlockKind.paragraph) {
      final RegExpMatch? m = _boldOnlyPattern.firstMatch(block.text.trim());
      if (m != null) {
        flushItem();
        currentSymptom = m.group(1)!.trim();
        continue;
      }
    }
    if (currentSymptom != null && block.kind == TutorialBlockKind.bullet) {
      final String text = block.text.trim();
      final String? causeValue = _stripPrefix(text, const <String>[
        '原因：',
        '原因:',
        'Causes:',
        'Cause:',
      ]);
      if (causeValue != null) {
        cause = causeValue;
        continue;
      }
      final String? fixValue = _stripPrefix(text, const <String>[
        '解法：',
        '解法:',
        'Fixes:',
        'Fix:',
      ]);
      if (fixValue != null) {
        fix = fixValue;
        continue;
      }
      final String? moreValue = _stripPrefix(text, const <String>[
        '詳見：',
        '詳見:',
        'More:',
        'See:',
        'Details:',
      ]);
      if (moreValue != null) {
        for (final RegExpMatch linkMatch in _tutorialLinkPattern.allMatches(
          moreValue,
        )) {
          final String id = linkMatch.group(1)!.trim();
          if (id.isNotEmpty && !links.contains(id)) {
            links.add(id);
          }
        }
        continue;
      }
    }
  }
  flushItem();
  return List<TroubleshootingItem>.unmodifiable(items);
}

String? _stripPrefix(String text, List<String> prefixes) {
  for (final String prefix in prefixes) {
    if (text.startsWith(prefix)) {
      return text.substring(prefix.length).trim();
    }
  }
  return null;
}

class _Section {
  _Section(this.title, this.blocks);

  final String title;
  final List<TutorialBlock> blocks;
}
