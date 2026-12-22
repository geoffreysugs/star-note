import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/content/tutorial.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/tutorials/tutorial_markdown.dart';
import 'package:star_note/features/tutorials/tutorial_matcher.dart';
import 'package:star_note/features/tutorials/tutorials_controller.dart';

Future<String> _diskReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

CatalogCandidate _candidate({
  required String id,
  required String designation,
  required TargetCategory category,
  int? messierNumber,
}) => CatalogCandidate(
  id: id,
  designation: designation,
  englishName: designation,
  chineseName: designation,
  category: category,
  messierNumber: messierNumber,
);

void main() {
  group('parseTutorialMarkdown & parseInlineMarkdown', () {
    test(
      'parses headings, nested bullets, quotes, code, images and comments',
      () {
        const String sample = '''
# Title
Intro paragraph with **bold**, *italic*, `code`, [SharpCap](tutorial:sharpcap-basics), and [Site](https://example.org).

## Section One
### Subheading
1. First step
   - Indented detail
- Top bullet

> Safety line 1
> Safety line 2

```
line A
line B
```

![Histogram view](images/histogram.png)

<!-- screenshot: SharpCap histogram panel -->
''';
        final List<TutorialBlock> blocks = parseTutorialMarkdown(
          sample,
          tutorialId: 'sharpcap-basics',
        );
        expect(
          blocks.map((TutorialBlock b) => b.kind).toList(),
          <TutorialBlockKind>[
            TutorialBlockKind.h1,
            TutorialBlockKind.paragraph,
            TutorialBlockKind.h2,
            TutorialBlockKind.h3,
            TutorialBlockKind.numbered,
            TutorialBlockKind.bullet,
            TutorialBlockKind.bullet,
            TutorialBlockKind.quote,
            TutorialBlockKind.codeBlock,
            TutorialBlockKind.image,
            TutorialBlockKind.screenshotPlaceholder,
          ],
        );
        expect(blocks[5].indentLevel, 1);
        expect(blocks[6].indentLevel, 0);
        expect(blocks[7].text, 'Safety line 1 Safety line 2');
        expect(blocks[8].text, 'line A\nline B');
        expect(
          blocks[9].assetPath,
          'assets/content/tutorials/sharpcap-basics/images/histogram.png',
        );
        expect(blocks[9].text, 'Histogram view');
        expect(blocks[10].text, 'SharpCap histogram panel');

        final List<InlineSpanToken> tokens = parseInlineMarkdown(
          blocks[1].text,
        );
        expect(
          tokens
              .where((InlineSpanToken t) => t.kind == InlineSpanKind.bold)
              .single
              .text,
          'bold',
        );
        expect(
          tokens
              .where((InlineSpanToken t) => t.kind == InlineSpanKind.italic)
              .single
              .text,
          'italic',
        );
        expect(
          tokens
              .where((InlineSpanToken t) => t.kind == InlineSpanKind.code)
              .single
              .text,
          'code',
        );
        final InlineSpanToken tutLink = tokens.firstWhere(
          (InlineSpanToken t) => t.kind == InlineSpanKind.tutorialLink,
        );
        expect(tutLink.text, 'SharpCap');
        expect(tutLink.target, 'sharpcap-basics');
        final InlineSpanToken extLink = tokens.firstWhere(
          (InlineSpanToken t) => t.kind == InlineSpanKind.externalLink,
        );
        expect(extLink.target, 'https://example.org');
      },
    );
  });

  group('Real bundled workflow & troubleshooting parsing', () {
    test('parseWorkflowDocument parses m42-tonight in zh_TW and en', () {
      for (final String lang in const <String>['zh_TW', 'en']) {
        final String md = File('assets/content/tutorials/m42-tonight/$lang.md')
            .readAsStringSync();
        final ParsedWorkflow workflow = parseWorkflowDocument(
          md,
          tutorialId: 'm42-tonight',
        );
        expect(workflow.title, isNotEmpty);
        expect(workflow.steps.length, 8, reason: 'm42-tonight ($lang) steps');
        expect(
          workflow.checklistItems.length,
          greaterThanOrEqualTo(5),
          reason: 'm42-tonight ($lang) checklist',
        );
        expect(
          workflow.checklistIntroBlocks,
          isNotEmpty,
          reason: 'm42-tonight ($lang) checklist intro',
        );
        expect(
          workflow.checklistIntroBlocks.first.text,
          contains(lang == 'zh_TW' ? '出門前' : 'before heading out'),
        );
        expect(
          workflow.checklistOutroBlocks,
          isNotEmpty,
          reason: 'm42-tonight ($lang) checklist outro',
        );
        final Set<String> allLinked = <String>{
          for (final WorkflowStep s in workflow.steps) ...s.linkedTutorialIds,
        };
        expect(
          allLinked,
          containsAll(<String>[
            'sharpcap-basics',
            'phd2-basics',
            'nina-basics',
            'astap-basics',
            'siril-deep-sky',
          ]),
        );
      }
    });

    test('parseTroubleshootingDocument parses troubleshooting-index in zh_TW and en', () {
      for (final String lang in const <String>['zh_TW', 'en']) {
        final String md = File(
          'assets/content/tutorials/troubleshooting-index/$lang.md',
        ).readAsStringSync();
        final ParsedTroubleshooting parsed = parseTroubleshootingDocument(
          md,
          tutorialId: 'troubleshooting-index',
        );
        expect(parsed.title, isNotEmpty);
        expect(parsed.howToUseTitle, isNotNull);
        expect(
          parsed.stages.length,
          greaterThanOrEqualTo(8),
          reason: 'stages ($lang)',
        );
        expect(
          parsed.allItems.length,
          greaterThanOrEqualTo(20),
          reason: 'symptom items ($lang)',
        );
        for (final TroubleshootingItem item in parsed.allItems) {
          expect(item.symptom, isNotEmpty);
          expect(item.cause, isNotEmpty);
          expect(item.fix, isNotEmpty);
          expect(item.linkedTutorialIds, isNotEmpty);
        }
      }
    });
  });

  group('TargetTutorialMatcher', () {
    test('maps M42, deep-sky, planet, and star targets accurately', () {
      final TargetTutorialSuggestion m42 = TargetTutorialMatcher.match(
        _candidate(
          id: 'dso:M42',
          designation: 'M42',
          category: TargetCategory.nebula,
          messierNumber: 42,
        ),
      );
      expect(m42.kind, TargetImagingKind.m42Workflow);
      expect(m42.primaryTutorialId, 'm42-tonight');

      final TargetTutorialSuggestion galaxy = TargetTutorialMatcher.match(
        _candidate(
          id: 'dso:M31',
          designation: 'M31',
          category: TargetCategory.galaxy,
          messierNumber: 31,
        ),
      );
      expect(galaxy.kind, TargetImagingKind.deepSky);
      expect(galaxy.primaryTutorialId, 'nina-basics');
      expect(galaxy.supportingTutorialIds, isNot(contains('m42-tonight')));

      for (final TargetCategory category in <TargetCategory>[
        TargetCategory.cluster,
        TargetCategory.nebula,
      ]) {
        final TargetTutorialSuggestion other = TargetTutorialMatcher.match(
          _candidate(id: 'dso:x', designation: 'NGC 1', category: category),
        );
        expect(other.primaryTutorialId, isNot('m42-tonight'));
      }

      final TargetTutorialSuggestion sun = TargetTutorialMatcher.match(
        CatalogCandidate.fromBody(Body.sun),
      );
      expect(sun.kind, TargetImagingKind.solar);
      expect(sun.primaryTutorialId, 'sun-today');
      expect(sun.supportingTutorialIds.first, 'solar-safety');

      expect(
        TargetTutorialMatcher.match(CatalogCandidate.fromBody(Body.moon))
            .primaryTutorialId,
        'sharpcap-basics',
      );

      final TargetTutorialSuggestion jupiter = TargetTutorialMatcher.match(
        _candidate(
          id: 'planet:jupiter',
          designation: 'Jupiter',
          category: TargetCategory.planet,
        ),
      );
      expect(jupiter.kind, TargetImagingKind.planetary);
      expect(jupiter.primaryTutorialId, 'planet-tonight');
      expect(jupiter.supportingTutorialIds, contains('lucky-imaging-stacking'));

      final TargetTutorialSuggestion vega = TargetTutorialMatcher.match(
        _candidate(
          id: 'star:vega',
          designation: 'Vega',
          category: TargetCategory.star,
        ),
      );
      expect(vega.kind, TargetImagingKind.starSpectroscopy);
      expect(vega.primaryTutorialId, 'star-spectrum-tonight');

      // Listed as a double when the setup shows its companion.
      TargetImagingKind doubleKind(String id) => TargetTutorialMatcher.match(
        _candidate(
          id: id,
          designation: id,
          category: TargetCategory.doubleStar,
        ),
      ).kind;
      expect(doubleKind('HYG91262'), TargetImagingKind.starSpectroscopy);
      expect(doubleKind('WDS00000+0000'), TargetImagingKind.planetary);
    });
  });

  group('TutorialsController', () {
    test(
      'loads all 22 tutorials and filters by category, software, level, query',
      () async {
        final TutorialsController controller = TutorialsController(
          contentReader: _diskReader,
        );
        addTearDown(controller.dispose);

        await controller.load();
        expect(controller.value.error, isNull);
        expect(controller.value.library, isNotNull);
        expect(controller.value.filtered(ContentLang.zhTW).length, 22);
        expect(
          controller.value.availableSoftware,
          containsAll(<String>[
            'SharpCap',
            'PHD2',
            'N.I.N.A.',
            'ASTAP',
            'Siril',
          ]),
        );

        controller.setSoftware('PHD2');
        expect(
          controller.value
              .filtered(ContentLang.zhTW)
              .map((TutorialEntry e) => e.id),
          <String>['phd2-basics', 'phd2-tuning'],
        );

        controller.clearFilters();
        controller.setCategory(TutorialCategory.workflow);
        expect(
          controller.value
              .filtered(ContentLang.en)
              .map((TutorialEntry e) => e.id),
          <String>[
            'first-observation',
            'm42-tonight',
            'stellarium-observing-list',
            'planet-tonight',
            'sun-today',
            'star-spectrum-tonight',
          ],
        );

        controller.clearFilters();
        controller.setSearchQuery('Siril');
        final List<String> sirilMatches = controller.value
            .filtered(ContentLang.zhTW)
            .map((TutorialEntry e) => e.id)
            .toList();
        expect(sirilMatches, contains('siril-deep-sky'));
        expect(sirilMatches, contains('m42-tonight'));

        controller.clearFilters();
        controller.setLevel(TutorialLevel.advanced);
        expect(
          controller.value
              .filtered(ContentLang.zhTW)
              .map((TutorialEntry e) => e.id),
          <String>[
            'phd2-tuning',
            'nina-night-automation',
            'siril-advanced',
            'planetary-tuning',
          ],
        );

        controller.clearFilters();
        expect(controller.value.hasActiveFilters, isFalse);
        expect(controller.value.filtered(ContentLang.zhTW).length, 22);
      },
    );
  });
}
