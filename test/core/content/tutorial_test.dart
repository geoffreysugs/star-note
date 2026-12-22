import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/content/tutorial.dart';
import 'package:star_note/core/content/tutorial_library.dart';
import 'package:star_note/core/content/tutorial_validator.dart';

Map<String, Object?> entry(
  String id, {
  Map<String, Object?> patch = const {},
}) => <String, Object?>{
  'id': id,
  'title': <String, Object?>{'zh_TW': '標題 $id', 'en': 'Title $id'},
  'summary': <String, Object?>{'zh_TW': '摘要', 'en': 'Summary'},
  'category': 'capture',
  'level': 'beginner',
  'estimatedMinutes': 20,
  'software': <Object?>[
    <String, Object?>{'name': 'SharpCap', 'version': '4.1'},
  ],
  'requires': <Object?>[],
  'links': <Object?>[
    <String, Object?>{
      'url': 'https://www.sharpcap.co.uk/',
      'title': <String, Object?>{'zh_TW': '官方網站', 'en': 'Official site'},
    },
  ],
  'updated': '2026-12-11',
  'solar': false,
  ...patch,
};

String indexJson(List<Map<String, Object?>> entries, {int version = 1}) =>
    jsonEncode(<String, Object?>{
      'formatVersion': version,
      'tutorials': entries,
    });

TutorialIndex parse(List<Map<String, Object?>> entries) =>
    TutorialIndex.parse(indexJson(entries));

Matcher formatErrorAt(String path) =>
    isA<TutorialFormatException>().having((e) => e.path, 'path', path);

void main() {
  group('TutorialIndex.parse', () {
    test('reads every field', () {
      final TutorialIndex index = parse(<Map<String, Object?>>[
        entry(
          'sharpcap-basics',
          patch: <String, Object?>{
            'level': 'advanced',
            'category': 'plate-solving',
          },
        ),
      ]);
      final TutorialEntry t = index.tutorials.single;
      expect(t.id, 'sharpcap-basics');
      expect(t.title.of(ContentLang.zhTW), '標題 sharpcap-basics');
      expect(t.title.of(ContentLang.en), 'Title sharpcap-basics');
      expect(t.category, TutorialCategory.plateSolving);
      expect(t.level, TutorialLevel.advanced);
      expect(t.estimatedMinutes, 20);
      expect(t.software.single.name, 'SharpCap');
      expect(t.software.single.version, '4.1');
      expect(t.links.single.url.host, 'www.sharpcap.co.uk');
      expect(t.updated, DateTime.utc(2026, 12, 11));
      expect(t.solar, isFalse);
      expect(
        t.documentPath(ContentLang.zhTW),
        'assets/content/tutorials/sharpcap-basics/zh_TW.md',
      );
      expect(index.byId('sharpcap-basics'), same(t));
      expect(index.byId('nope'), isNull);
    });

    test('rejects bad JSON and wrong format version', () {
      expect(() => TutorialIndex.parse('{'), throwsA(formatErrorAt(r'$')));
      expect(
        () => TutorialIndex.parse(
          indexJson(<Map<String, Object?>>[], version: 2),
        ),
        throwsA(formatErrorAt(r'$.formatVersion')),
      );
    });

    final Map<String, (Map<String, Object?>, String)> badFields =
        <String, (Map<String, Object?>, String)>{
          'missing language': (
            <String, Object?>{
              'title': <String, Object?>{'zh_TW': '只有中文'},
            },
            'tutorials[0].title.en',
          ),
          'empty text': (
            <String, Object?>{
              'summary': <String, Object?>{'zh_TW': ' ', 'en': 'x'},
            },
            'tutorials[0].summary.zh_TW',
          ),
          'unknown category': (
            <String, Object?>{'category': 'imaging'},
            'tutorials[0].category',
          ),
          'unknown level': (
            <String, Object?>{'level': 'expert'},
            'tutorials[0].level',
          ),
          'zero minutes': (
            <String, Object?>{'estimatedMinutes': 0},
            'tutorials[0].estimatedMinutes',
          ),
          'fractional minutes': (
            <String, Object?>{'estimatedMinutes': 2.5},
            'tutorials[0].estimatedMinutes',
          ),
          'http link': (
            <String, Object?>{
              'links': <Object?>[
                <String, Object?>{
                  'url': 'http://example.com/',
                  'title': <String, Object?>{'zh_TW': 'a', 'en': 'a'},
                },
              ],
            },
            'tutorials[0].links[0].url',
          ),
          'relative link': (
            <String, Object?>{
              'links': <Object?>[
                <String, Object?>{
                  'url': 'www.example.com',
                  'title': <String, Object?>{'zh_TW': 'a', 'en': 'a'},
                },
              ],
            },
            'tutorials[0].links[0].url',
          ),
          'impossible date': (
            <String, Object?>{'updated': '2026-02-30'},
            'tutorials[0].updated',
          ),
          'date without padding': (
            <String, Object?>{'updated': '2026-2-3'},
            'tutorials[0].updated',
          ),
          'misspelt key': (
            <String, Object?>{'require': <Object?>[]},
            'tutorials[0].require',
          ),
          'non-string dependency': (
            <String, Object?>{
              'requires': <Object?>[3],
            },
            'tutorials[0].requires[0]',
          ),
          'software without version': (
            <String, Object?>{
              'software': <Object?>[
                <String, Object?>{'name': 'PHD2'},
              ],
            },
            'tutorials[0].software[0].version',
          ),
        };
    badFields.forEach((String name, (Map<String, Object?>, String) c) {
      test('rejects $name', () {
        expect(
          () => parse(<Map<String, Object?>>[entry('a', patch: c.$1)]),
          throwsA(formatErrorAt(c.$2)),
        );
      });
    });

    test('rejects a missing field', () {
      final Map<String, Object?> e = entry('a')..remove('solar');
      expect(
        () => parse(<Map<String, Object?>>[e]),
        throwsA(formatErrorAt('tutorials[0].solar')),
      );
    });
  });

  group('validateIndex', () {
    test('accepts a well-formed catalogue', () {
      final TutorialIndex index = parse(<Map<String, Object?>>[
        entry(
          'solar-safety',
          patch: <String, Object?>{
            'category': 'safety',
            'solar': true,
            'software': <Object?>[],
            'links': <Object?>[],
          },
        ),
        entry(
          'solar-capture',
          patch: <String, Object?>{
            'solar': true,
            'requires': <Object?>['solar-safety'],
          },
        ),
      ]);
      expect(validateIndex(index), isEmpty);
    });

    test('reports id, dependency and link problems together', () {
      final List<String> problems = validateIndex(
        parse(<Map<String, Object?>>[
          entry('Bad_Id'),
          entry('dup'),
          entry('dup'),
          entry(
            'deps',
            patch: <String, Object?>{
              'requires': <Object?>['deps', 'ghost', 'dup', 'dup'],
            },
          ),
          entry('nolink', patch: <String, Object?>{'links': <Object?>[]}),
          entry(
            'twice',
            patch: <String, Object?>{
              'software': <Object?>[
                <String, Object?>{'name': 'Siril', 'version': '1.4'},
                <String, Object?>{'name': 'Siril', 'version': '1.2'},
              ],
            },
          ),
        ]),
      );
      expect(problems, contains(startsWith('Bad_Id: id must be')));
      expect(problems, contains('dup: id is used more than once'));
      expect(problems, contains('deps: requires itself'));
      expect(problems, contains('deps: requires unknown tutorial "ghost"'));
      expect(problems, contains('deps: requires "dup" twice'));
      expect(problems, contains(startsWith('nolink: software tutorials')));
      expect(problems, contains('twice: software "Siril" listed twice'));
    });

    test('solar tutorials must depend on the safety guide', () {
      final List<String> problems = validateIndex(
        parse(<Map<String, Object?>>[
          entry('solar-safety', patch: <String, Object?>{'category': 'safety'}),
          entry('h-alpha', patch: <String, Object?>{'solar': true}),
        ]),
      );
      expect(problems, contains(startsWith('h-alpha: solar tutorials')));
      expect(problems, contains(startsWith('solar-safety: must have')));
    });

    test('finds dependency cycles', () {
      final List<String> problems = validateIndex(
        parse(<Map<String, Object?>>[
          entry(
            'a',
            patch: <String, Object?>{
              'requires': <Object?>['b'],
            },
          ),
          entry(
            'b',
            patch: <String, Object?>{
              'requires': <Object?>['c'],
            },
          ),
          entry(
            'c',
            patch: <String, Object?>{
              'requires': <Object?>['a'],
            },
          ),
        ]),
      );
      expect(problems, <String>['dependency cycle: a → b → c → a']);
    });
  });

  group('validateDocument', () {
    final TutorialEntry t = parse(<Map<String, Object?>>[entry('cap')])
        .tutorials
        .single;

    ({List<String> problems, DocumentOutline outline}) check(
      String md, {
      ContentLang lang = ContentLang.en,
      Set<String> existing = const <String>{'images/histogram.png'},
    }) => validateDocument(
      entry: t,
      lang: lang,
      markdown: md,
      knownIds: const <String>{'cap', 'phd2-basics'},
      assetExists: existing.contains,
    );

    test('accepts the supported subset', () {
      final result = check(
        '# Title cap\n'
        '\nIntro with a [manual](https://www.sharpcap.co.uk/sharpcap/)'
        ' and [guiding](tutorial:phd2-basics).\n\n'
        '## Exposure\n\n'
        '![Histogram with the peak at one third](images/histogram.png)\n\n'
        '### Gain\n\n'
        '```\n# not a heading <b>\n```\n\n'
        '## Recording\n\n- one\n- two\n',
      );
      expect(result.problems, isEmpty);
      expect(result.outline.sectionCount, 2);
      expect(result.outline.images, <String>['images/histogram.png']);
    });

    test('title must match the index in the same language', () {
      expect(check('# Title cap\n', lang: ContentLang.zhTW).problems, <String>[
        'cap/zh_TW.md:1: must start with "# 標題 cap" (title in index.json)',
      ]);
      expect(check('# 標題 cap\n', lang: ContentLang.zhTW).problems, isEmpty);
      expect(check('').problems, contains('cap/en.md: file is empty'));
    });

    test('reports each unsupported construct with its line', () {
      final List<String> problems = check(
        '# Title cap\n'
        '# Second title\n'
        '#### Too deep\n'
        'Text <br> here\n'
        '![](images/histogram.png)\n'
        '![Shot](images/Missing.PNG)\n'
        '![Shot](images/missing.png)\n'
        '[old](http://example.com)\n'
        '[next](tutorial:ghost)\n'
        '[](https://example.com)\n'
        '```\nunclosed\n',
      ).problems;
      expect(problems, <Object>[
        'cap/en.md:3: use at most ### headings',
        'cap/en.md:4: raw HTML is not rendered; use Markdown',
        'cap/en.md:5: image needs alt text describing it',
        startsWith('cap/en.md:6: image "images/Missing.PNG" must be'),
        'cap/en.md:7: image "images/missing.png" does not exist',
        'cap/en.md:8: link "http://example.com" must be https://…, tutorial:<id> or term:<id>',
        'cap/en.md:9: links to unknown tutorial "ghost"',
        'cap/en.md:10: link needs text',
        'cap/en.md: only one # heading (the title)',
        'cap/en.md: code block is not closed',
      ]);
    });

    test('accepts Windows line endings', () {
      expect(check('# Title cap\r\n\r\n## A\r\n').problems, isEmpty);
    });
  });

  test('compareTranslations flags structural drift', () {
    const DocumentOutline zh = DocumentOutline(
      sectionCount: 3,
      images: <String>['images/a.png', 'images/b.png'],
    );
    const DocumentOutline en = DocumentOutline(
      sectionCount: 2,
      images: <String>['images/b.png', 'images/a.png'],
    );
    expect(
      compareTranslations('x', <ContentLang, DocumentOutline>{
        ContentLang.zhTW: zh,
        ContentLang.en: en,
      }),
      <String>[
        'x: zh_TW has 3 ## sections, en has 2',
        'x: zh_TW and en must use the same images in the same order',
      ],
    );
    expect(
      compareTranslations('x', <ContentLang, DocumentOutline>{
        ContentLang.zhTW: zh,
        ContentLang.en: zh,
      }),
      isEmpty,
    );
  });

  test('ContentLang maps every Chinese variant to zh_TW', () {
    expect(ContentLang.forLanguageCode('zh'), ContentLang.zhTW);
    expect(ContentLang.forLanguageCode('ZH'), ContentLang.zhTW);
    expect(ContentLang.forLanguageCode('en'), ContentLang.en);
    expect(ContentLang.forLanguageCode('ja'), ContentLang.en);
  });

  group('TutorialLibrary', () {
    final Map<String, String> files = <String, String>{
      tutorialIndexPath: indexJson(<Map<String, Object?>>[
        entry('a'),
        entry(
          'b',
          patch: <String, Object?>{
            'requires': <Object?>['a'],
          },
        ),
        entry(
          'c',
          patch: <String, Object?>{
            'requires': <Object?>['b', 'a'],
          },
        ),
      ]),
      '$tutorialsRoot/c/en.md': '# Title c\n',
    };
    Future<String> read(String path) async => files[path]!;

    test('loads documents by id and language', () async {
      final TutorialLibrary lib = await TutorialLibrary.load(read);
      expect(lib.tutorials.map((t) => t.id), <String>['a', 'b', 'c']);
      expect(await lib.document('c', ContentLang.en), '# Title c\n');
      expect(() => lib.document('zz', ContentLang.en), throwsArgumentError);
    });

    test('lists prerequisites deepest first without repeats', () async {
      final TutorialLibrary lib = await TutorialLibrary.load(read);
      expect(lib.prerequisitesOf('c').map((t) => t.id), <String>['a', 'b']);
      expect(lib.prerequisitesOf('a'), isEmpty);
    });
  });

  group('screenshot markers', () {
    final TutorialEntry guide = TutorialIndex.parse(
      File('$tutorialsRoot/index.json').readAsStringSync(),
    ).byId('solar-safety')!;

    ({List<String> problems, DocumentOutline outline}) check(String body) =>
        validateDocument(
          entry: guide,
          lang: ContentLang.en,
          markdown: '# ${guide.title.of(ContentLang.en)}\n\n$body\n',
          knownIds: <String>{'solar-safety'},
          assetExists: (String _) => true,
        );

    test('a whole-line marker is accepted and counted', () {
      final result = check('<!-- screenshot: the main window -->');
      expect(result.problems, isEmpty);
      expect(result.outline.screenshotMarkers, 1);
    });

    test('other HTML, including inline markers, is still rejected', () {
      expect(check('<!-- a comment -->').problems, isNotEmpty);
      expect(check('text <!-- screenshot: x -->').problems, isNotEmpty);
      expect(check('<!-- screenshot: x --><br>').problems, isNotEmpty);
    });

    test('translations must mark the same number of screenshots', () {
      expect(
        compareTranslations('x', <ContentLang, DocumentOutline>{
          ContentLang.zhTW: check('<!-- screenshot: a -->').outline,
          ContentLang.en: check('plain').outline,
        }),
        hasLength(1),
      );
    });
  });
}
